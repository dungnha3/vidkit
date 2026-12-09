import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';

/// Protection aggressiveness for Brave Shields.
enum ShieldLevel { standard, aggressive }

/// Represents a network rule from an AdBlock-compatible filter list.
class AdBlockRule {
  AdBlockRule(this.rawRule)
      : isException = rawRule.startsWith('@@'),
        isDomain = _isDomainRule(rawRule),
        pattern = _extractPattern(rawRule),
        options = _extractOptions(rawRule);

  static const _thirdPartyOptions = <String>{'third-party', '3p', '~1p'};
  static const _firstPartyOptions = <String>{'~third-party', '1p', '~3p'};
  static const _popupOptions = <String>{'popup'};
  static const _documentOptions = <String>{'document', 'doc', 'all'};
  static const _supportedNetworkOptions = <String>{
    ..._thirdPartyOptions,
    ..._firstPartyOptions,
    ..._popupOptions,
    ..._documentOptions,
    'important',
  };

  final String rawRule;
  final bool isDomain;
  final bool isException;
  final String pattern;
  final Set<String> options;

  bool get hasOptions => options.isNotEmpty;
  bool get isPopupRule => options.any(_popupOptions.contains);
  bool get isDocumentRule => options.any(_documentOptions.contains);
  bool get requiresThirdParty => options.any(_thirdPartyOptions.contains);
  bool get requiresFirstParty => options.any(_firstPartyOptions.contains);

  /// Whether all modifiers on this rule can be evaluated accurately without
  /// Chromium subresource type metadata (e.g. `$third-party`, `$popup`, `$all`).
  bool get hasSupportedOptions =>
      !hasOptions ||
      (options.every(_supportedNetworkOptions.contains) &&
          !(requiresThirdParty && requiresFirstParty));

  bool matchesContext({
    required String requestHost,
    String? pageHost,
    required bool isNavigation,
    required bool isPopup,
  }) {
    if (!hasSupportedOptions) return false;

    final hasAll = options.contains('all');
    if (isPopupRule && !hasAll && !isDocumentRule && !isPopup) {
      final isThirdPartyRedirect =
          isNavigation &&
          (pageHost ?? '').trim().isNotEmpty &&
          _isThirdPartyHost(requestHost, pageHost!);
      if (!isThirdPartyRedirect) return false;
    }
    if (isDocumentRule && !hasAll && !isNavigation && !isPopup) {
      return false;
    }

    if (requiresThirdParty || requiresFirstParty) {
      final normalizedPageHost = (pageHost ?? '').trim().toLowerCase();
      if (normalizedPageHost.isEmpty || requestHost.isEmpty) {
        return false;
      }
      final isThirdParty = _isThirdPartyHost(requestHost, normalizedPageHost);
      if (requiresThirdParty && !isThirdParty) return false;
      if (requiresFirstParty && isThirdParty) return false;
    }

    return true;
  }

  static bool _isDomainRule(String rule) {
    final normalized = rule.startsWith('@@') ? rule.substring(2) : rule;
    return normalized.startsWith('||');
  }

  static Set<String> _extractOptions(String rule) {
    final normalized = rule.startsWith('@@') ? rule.substring(2) : rule;
    final optionIndex = normalized.indexOf(r'$');
    if (optionIndex < 0 || optionIndex == normalized.length - 1) {
      return const <String>{};
    }
    return normalized
        .substring(optionIndex + 1)
        .split(',')
        .map((option) => option.trim().toLowerCase())
        .where((option) => option.isNotEmpty)
        .toSet();
  }

  static String _extractPattern(String rule) {
    var normalized = rule.startsWith('@@') ? rule.substring(2) : rule;
    if (normalized.startsWith('||')) {
      normalized = normalized.substring(2);
      var end = normalized.length;
      for (final separator in const ['^', r'$', '/', '|']) {
        final index = normalized.indexOf(separator);
        if (index >= 0 && index < end) end = index;
      }
      normalized = normalized.substring(0, end);
      if (normalized.startsWith('*.')) normalized = normalized.substring(2);
      return normalized.trim().toLowerCase();
    }

    final optionIndex = normalized.indexOf(r'$');
    if (optionIndex >= 0) normalized = normalized.substring(0, optionIndex);
    if (normalized.startsWith('|')) normalized = normalized.substring(1);
    if (normalized.endsWith('|')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized.trim().toLowerCase();
  }

  bool matches(String url, String host) {
    if (pattern.isEmpty) return false;
    if (isDomain) return _hostMatchesDomain(host.toLowerCase(), pattern);

    final normalizedUrl = url.toLowerCase();
    if (!pattern.contains('*') && !pattern.contains('^')) {
      return normalizedUrl.contains(pattern);
    }

    final buffer = StringBuffer();
    for (final char in pattern.split('')) {
      if (char == '*') {
        buffer.write('.*');
      } else if (char == '^') {
        buffer.write(r'(?:[^A-Za-z0-9_.%-]|$)');
      } else {
        buffer.write(RegExp.escape(char));
      }
    }
    return RegExp(
      buffer.toString(),
      caseSensitive: false,
    ).hasMatch(normalizedUrl);
  }
}

class _CosmeticRule {
  _CosmeticRule({
    required this.selector,
    required this.includedDomains,
    required this.excludedDomains,
    required this.isException,
  });

  final String selector;
  final List<String> includedDomains;
  final List<String> excludedDomains;
  final bool isException;

  bool appliesToHost(String host) {
    final normalizedHost = host.toLowerCase();
    if (normalizedHost.isEmpty) return includedDomains.isEmpty;

    for (final excluded in excludedDomains) {
      if (_hostMatchesDomain(normalizedHost, excluded)) return false;
    }
    if (includedDomains.isEmpty) return true;
    for (final included in includedDomains) {
      if (_hostMatchesDomain(normalizedHost, included)) return true;
    }
    return false;
  }
}

class _ParsedData {
  _ParsedData({
    required this.rules,
    required this.cosmeticRules,
    required this.blockedDomains,
    required this.exceptionDomains,
  });

  final List<AdBlockRule> rules;
  final List<_CosmeticRule> cosmeticRules;
  final Set<String> blockedDomains;
  final Set<String> exceptionDomains;
}

bool _hostMatchesDomain(String host, String domain) {
  if (host.isEmpty || domain.isEmpty) return false;
  return host == domain || host.endsWith('.$domain');
}

const _multiPartSuffixPrefixes = <String>{
  'ac',
  'co',
  'com',
  'edu',
  'gov',
  'mil',
  'ne',
  'net',
  'or',
  'org',
};

String _registrableDomain(String host) {
  var normalized = host.trim().toLowerCase();
  while (normalized.endsWith('.')) {
    normalized = normalized.substring(0, normalized.length - 1);
  }
  if (normalized.isEmpty) return '';
  if (normalized.contains(':') ||
      RegExp(r'^\d+(?:\.\d+){3}$').hasMatch(normalized)) {
    return normalized;
  }
  final labels = normalized.split('.');
  if (labels.length <= 2) return normalized;
  final last = labels[labels.length - 1];
  final secondLast = labels[labels.length - 2];
  if (last.length == 2 && _multiPartSuffixPrefixes.contains(secondLast)) {
    return '${labels[labels.length - 3]}.$secondLast.$last';
  }
  return '$secondLast.$last';
}

bool _isThirdPartyHost(String requestHost, String pageHost) {
  final reqBase = _registrableDomain(requestHost);
  final pageBase = _registrableDomain(pageHost);
  if (reqBase.isEmpty || pageBase.isEmpty) return false;
  return reqBase != pageBase;
}

String? _hostsFileDomain(String line) {
  final fields = line.split(RegExp(r'\s+'));
  if (fields.length < 2) return null;
  final address = fields.first;
  if (address != '0.0.0.0' && address != '127.0.0.1' && address != '::1') {
    return null;
  }
  final host = fields[1].trim().toLowerCase();
  if (host.isEmpty || host == 'localhost' || host.contains('#')) return null;
  final uri = Uri.tryParse('https://$host');
  if (uri == null || uri.host != host || !host.contains('.')) return null;
  return host;
}

_CosmeticRule? _parseCosmeticRule(String line) {
  final isException = line.contains('#@#');
  final separator = isException ? '#@#' : '##';
  final separatorIndex = line.indexOf(separator);
  if (separatorIndex < 0) return null;

  final selector = line.substring(separatorIndex + separator.length).trim();
  if (selector.isEmpty || selector.contains('{') || selector.contains('}')) {
    return null;
  }

  final domainPart = line.substring(0, separatorIndex).trim();
  final included = <String>[];
  final excluded = <String>[];
  if (domainPart.isNotEmpty) {
    for (final rawDomain in domainPart.split(',')) {
      final domain = rawDomain.trim().toLowerCase();
      if (domain.isEmpty) continue;
      if (domain.startsWith('~')) {
        final value = domain.substring(1);
        if (value.isNotEmpty) excluded.add(value);
      } else {
        included.add(domain);
      }
    }
  }

  return _CosmeticRule(
    selector: selector,
    includedDomains: included,
    excludedDomains: excluded,
    isException: isException,
  );
}

_ParsedData _parseRulesInIsolate(String rulesText) {
  final rules = <AdBlockRule>[];
  final cosmeticRules = <_CosmeticRule>[];
  final blockedDomains = <String>{};
  final exceptionDomains = <String>{};
  final seenNetworkRules = <String>{};
  final seenCosmeticRules = <String>{};

  for (final rawLine in rulesText.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('!') || line.startsWith('[')) continue;

    final hostsDomain = _hostsFileDomain(line);
    if (hostsDomain != null) {
      final rawRule = '||$hostsDomain^';
      if (seenNetworkRules.add(rawRule)) {
        final rule = AdBlockRule(rawRule);
        rules.add(rule);
        blockedDomains.add(rule.pattern);
      }
      continue;
    }

    if (line.contains('#?#') || line.contains(r'#$#') || line.contains('#%#')) {
      // Extended cosmetic/scriptlet syntax cannot be represented safely as CSS.
      continue;
    }
    if (line.contains('##') || line.contains('#@#')) {
      final cosmetic = _parseCosmeticRule(line);
      if (cosmetic != null &&
          seenCosmeticRules.add(
            '${cosmetic.isException}|${cosmetic.includedDomains.join(',')}|'
            '${cosmetic.excludedDomains.join(',')}|${cosmetic.selector}',
          )) {
        cosmeticRules.add(cosmetic);
      }
      continue;
    }

    final rule = AdBlockRule(line);
    if (rule.pattern.isEmpty ||
        !rule.hasSupportedOptions ||
        (!rule.isDomain && rule.pattern.length < 6)) {
      continue;
    }
    if (!seenNetworkRules.add('${rule.isException}|${rule.rawRule}')) continue;
    rules.add(rule);
    if (rule.isDomain && !rule.hasOptions) {
      if (rule.isException) {
        exceptionDomains.add(rule.pattern);
      } else {
        blockedDomains.add(rule.pattern);
      }
    }
  }

  return _ParsedData(
    rules: rules,
    cosmeticRules: cosmeticRules,
    blockedDomains: blockedDomains,
    exceptionDomains: exceptionDomains,
  );
}

/// Downloads, compiles and applies AdBlock-compatible filter rules.
///
/// The request hot path intentionally performs only label-count domain lookups.
/// Path/regex rules are delegated to native WebView content blockers so the
/// Dart UI isolate does not scan thousands of filters for every resource.
class AdBlockManager {
  factory AdBlockManager() => _instance;

  AdBlockManager._internal();
  static final AdBlockManager _instance = AdBlockManager._internal();

  static const _hardcodedAdHosts = <String>{
    'doubleclick.net',
    'googleadservices.com',
    'googlesyndication.com',
    'amazon-adsystem.com',
  };

  static const _aggressiveThirdPartyTrackerHosts = <String>{
    'analytics.google.com',
    'stats.wp.com',
    'connect.facebook.net',
    'bat.bing.com',
    'snap.licdn.com',
    'px.ads.linkedin.com',
    'hotjar.com',
    'mixpanel.com',
    'segment.io',
    'amplitude.com',
    'clarity.ms',
    'mc.yandex.ru',
    'analytics.tiktok.com',
  };

  static const _aggressiveThirdPartyPathSnippets = <String>[
    '/fbevents.js',
    '/gtag/js',
    '/gtm.js',
    '/analytics.js',
    '/pagead/',
    '/collect?',
    '/tr?id=',
  ];

  static const _trackingQueryParams = <String>{
    'utm_source',
    'utm_medium',
    'utm_campaign',
    'utm_term',
    'utm_content',
    'utm_id',
    'utm_cid',
    'fbclid',
    'gclid',
    'dclid',
    'gbraid',
    'wbraid',
    'yclid',
    'mc_cid',
    'mc_eid',
    'igshid',
    'mkt_tok',
    '_hsenc',
    '_hsmi',
    'msclkid',
    'twclid',
    'vero_id',
    'oly_enc_id',
    'oly_anon_id',
    's_cid',
    'ref_src',
    'ref_url',
  };

  static const _filterListUrls = [
    'https://easylist.to/easylist/easylist.txt',
    'https://easylist.to/easylist/easyprivacy.txt',
    'https://filters.adtidy.org/extension/ublock/filters/3.txt',
    'https://filters.adtidy.org/extension/ublock/filters/14.txt',
    'https://raw.githubusercontent.com/bigdargon/hostsVN/master/option/hosts-VN',
    'https://pgl.yoyo.org/adservers/serverlist.php?hostformat=hosts&showintro=0&mimetype=plaintext',
  ];

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );
  List<AdBlockRule> _rules = const [];
  List<_CosmeticRule> _cosmeticRules = const [];
  Set<String> _blockedDomains = const {};
  Set<String> _exceptionDomains = const {};
  Map<String, List<AdBlockRule>> _optionBlockedDomains = const {};
  Map<String, List<AdBlockRule>> _optionExceptionDomains = const {};
  Map<String, List<AdBlockRule>> _indexedBlockRules = const {};
  Map<String, List<AdBlockRule>> _indexedExceptionRules = const {};
  Set<String> _globalCosmeticBlocks = const {};
  Set<String> _globalCosmeticExceptions = const {};
  List<_CosmeticRule> _conditionalGlobalCosmetics = const [];
  Map<String, List<_CosmeticRule>> _cosmeticsByDomain = const {};
  final Map<String, String> _cssByHost = <String, String>{};
  List<ContentBlocker>? _cachedContentBlockers;
  Future<void>? _initializing;
  DateTime? _lastUpdatedAt;
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  int get networkRuleCount => _rules.length;
  int get cosmeticRuleCount => _cosmeticRules.length;
  int get blockedDomainCount => _blockedDomains.length + _hardcodedAdHosts.length;
  DateTime? get lastUpdatedAt => _lastUpdatedAt;

  /// Backward-compatible global cosmetic CSS. Prefer [getAdBlockingCSSForHost].
  String getAdBlockingCSS() => getAdBlockingCSSForHost('');

  String getAdBlockingCSSForHost(String host) {
    if (!_isInitialized) return '';
    final normalizedHost = host.trim().toLowerCase();
    final cached = _cssByHost[normalizedHost];
    if (cached != null) return cached;

    final exceptions = <String>{..._globalCosmeticExceptions};
    final hostSelectors = <String>{};

    if (normalizedHost.isNotEmpty) {
      for (final rule in _conditionalGlobalCosmetics) {
        if (!rule.appliesToHost(normalizedHost)) continue;
        if (rule.isException) {
          exceptions.add(rule.selector);
        } else {
          hostSelectors.add(rule.selector);
        }
      }
    }

    var candidate = normalizedHost;
    while (candidate.isNotEmpty) {
      final rules = _cosmeticsByDomain[candidate];
      if (rules != null) {
        for (final rule in rules) {
          if (!rule.appliesToHost(normalizedHost)) continue;
          if (rule.isException) {
            exceptions.add(rule.selector);
          } else {
            hostSelectors.add(rule.selector);
          }
        }
      }
      final dot = candidate.indexOf('.');
      if (dot < 0) break;
      candidate = candidate.substring(dot + 1);
    }

    final selectors = <String>[];
    for (final selector in hostSelectors) {
      if (!exceptions.contains(selector)) selectors.add(selector);
      if (selectors.length >= 600) break;
    }
    if (selectors.length < 600) {
      for (final selector in _globalCosmeticBlocks) {
        if (!exceptions.contains(selector)) selectors.add(selector);
        if (selectors.length >= 600) break;
      }
    }

    final css = selectors
        .map((selector) => '$selector { display: none !important; }')
        .join('\n');
    if (_cssByHost.length >= 64) _cssByHost.clear();
    _cssByHost[normalizedHost] = css;
    return css;
  }

  static String? _networkRuleBucketKey(AdBlockRule rule) {
    if (rule.isDomain || !rule.hasSupportedOptions || rule.pattern.length < 6) {
      return null;
    }
    final pattern = rule.pattern;
    if (pattern.length > 2 && pattern.startsWith('/') && pattern.endsWith('/')) {
      // Raw ABP regular expressions are intentionally left to native engines;
      // interpreting arbitrary regex on the Dart request hot path is unsafe.
      return null;
    }

    final literalParts = pattern
        .split(RegExp(r'[\*\^]+'))
        .where((part) => part.length >= 6)
        .toList(growable: false);
    if (literalParts.isEmpty) return null;
    literalParts.sort((a, b) => b.length.compareTo(a.length));
    return literalParts.first.substring(0, 6).toLowerCase();
  }

  void _rebuildNetworkIndex() {
    final blocks = <String, List<AdBlockRule>>{};
    final exceptions = <String, List<AdBlockRule>>{};
    final optionBlockDomains = <String, List<AdBlockRule>>{};
    final optionExceptionDomains = <String, List<AdBlockRule>>{};

    for (final rule in _rules) {
      if (!rule.hasSupportedOptions) continue;
      if (rule.isDomain) {
        if (rule.hasOptions) {
          final target = rule.isException
              ? optionExceptionDomains
              : optionBlockDomains;
          target.putIfAbsent(rule.pattern, () => <AdBlockRule>[]).add(rule);
        }
        continue;
      }
      final key = _networkRuleBucketKey(rule);
      if (key == null) continue;
      final target = rule.isException ? exceptions : blocks;
      target.putIfAbsent(key, () => <AdBlockRule>[]).add(rule);
    }

    _optionBlockedDomains = Map<String, List<AdBlockRule>>.unmodifiable(
      optionBlockDomains.map<String, List<AdBlockRule>>(
        (domain, rules) =>
            MapEntry(domain, List<AdBlockRule>.unmodifiable(rules)),
      ),
    );
    _optionExceptionDomains = Map<String, List<AdBlockRule>>.unmodifiable(
      optionExceptionDomains.map<String, List<AdBlockRule>>(
        (domain, rules) =>
            MapEntry(domain, List<AdBlockRule>.unmodifiable(rules)),
      ),
    );
    _indexedBlockRules = Map<String, List<AdBlockRule>>.unmodifiable(
      blocks.map<String, List<AdBlockRule>>(
        (key, rules) => MapEntry(key, List<AdBlockRule>.unmodifiable(rules)),
      ),
    );
    _indexedExceptionRules = Map<String, List<AdBlockRule>>.unmodifiable(
      exceptions.map<String, List<AdBlockRule>>(
        (key, rules) => MapEntry(key, List<AdBlockRule>.unmodifiable(rules)),
      ),
    );
  }

  static bool _matchesIndexedRules(
    Map<String, List<AdBlockRule>> index,
    String url,
    String host, {
    String? pageHost,
    required bool isNavigation,
    required bool isPopup,
  }) {
    const bucketWidth = 6;
    final normalizedUrl = url.toLowerCase();
    if (normalizedUrl.length < bucketWidth || index.isEmpty) return false;

    final visitedBuckets = <String>{};
    for (var i = 0; i <= normalizedUrl.length - bucketWidth; i++) {
      final key = normalizedUrl.substring(i, i + bucketWidth);
      if (!visitedBuckets.add(key)) continue;
      final candidates = index[key];
      if (candidates == null) continue;
      for (final rule in candidates) {
        if (rule.matchesContext(
              requestHost: host,
              pageHost: pageHost,
              isNavigation: isNavigation,
              isPopup: isPopup,
            ) &&
            rule.matches(normalizedUrl, host)) {
          return true;
        }
      }
    }
    return false;
  }

  static bool _matchesOptionDomainMap(
    Map<String, List<AdBlockRule>> index,
    String host, {
    String? pageHost,
    required bool isNavigation,
    required bool isPopup,
  }) {
    if (index.isEmpty) return false;
    var candidate = host;
    while (candidate.isNotEmpty) {
      final rules = index[candidate];
      if (rules != null) {
        for (final rule in rules) {
          if (rule.matchesContext(
            requestHost: host,
            pageHost: pageHost,
            isNavigation: isNavigation,
            isPopup: isPopup,
          )) {
            return true;
          }
        }
      }
      final dot = candidate.indexOf('.');
      if (dot < 0) break;
      candidate = candidate.substring(dot + 1);
    }
    return false;
  }

  void _rebuildCosmeticIndex() {
    final globalBlocks = <String>{};
    final globalExceptions = <String>{};
    final conditionalGlobals = <_CosmeticRule>[];
    final byDomain = <String, List<_CosmeticRule>>{};

    for (final rule in _cosmeticRules) {
      if (rule.includedDomains.isEmpty) {
        if (rule.excludedDomains.isEmpty) {
          if (rule.isException) {
            globalExceptions.add(rule.selector);
          } else {
            globalBlocks.add(rule.selector);
          }
        } else {
          conditionalGlobals.add(rule);
        }
        continue;
      }

      for (final domain in rule.includedDomains) {
        byDomain.putIfAbsent(domain, () => <_CosmeticRule>[]).add(rule);
      }
    }

    _globalCosmeticBlocks = Set.unmodifiable(globalBlocks);
    _globalCosmeticExceptions = Set.unmodifiable(globalExceptions);
    _conditionalGlobalCosmetics = List.unmodifiable(conditionalGlobals);
    _cosmeticsByDomain = Map<String, List<_CosmeticRule>>.unmodifiable(
      byDomain.map<String, List<_CosmeticRule>>(
        (domain, rules) =>
            MapEntry(domain, List<_CosmeticRule>.unmodifiable(rules)),
      ),
    );
    _cssByHost.clear();
  }

  static bool isBlocked(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return false;
    final host = uri.host.toLowerCase();
    if (_matchesDomainSet(_hardcodedAdHosts, host)) return true;
    return AdBlockManager().shouldBlockRequest(url);
  }

  Future<void> initialize() {
    if (_isInitialized) return Future<void>.value();
    final active = _initializing;
    if (active != null) return active;
    final future = _initializeInternal();
    _initializing = future;
    return future.whenComplete(() {
      if (identical(_initializing, future)) _initializing = null;
    });
  }

  /// Forces an immediate refresh of all filter lists, bypassing the 3-day cache TTL.
  Future<void> forceUpdate() async {
    final active = _initializing;
    if (active != null) {
      await active;
    }
    final future = _initializeInternal(forceRefresh: true);
    _initializing = future;
    await future.whenComplete(() {
      if (identical(_initializing, future)) _initializing = null;
    });
  }

  Future<void> _initializeInternal({bool forceRefresh = false}) async {
    final rules = <AdBlockRule>[];
    final cosmeticRules = <_CosmeticRule>[];
    final blockedDomains = <String>{};
    final exceptionDomains = <String>{};
    final seenRules = <String>{};
    final seenCosmetics = <String>{};

    for (final url in _filterListUrls) {
      try {
        final rulesText = await _downloadFilterList(
          url,
          forceRefresh: forceRefresh,
        );
        if (rulesText.isEmpty) continue;
        final parsed = await compute(_parseRulesInIsolate, rulesText);
        for (final rule in parsed.rules) {
          final key = '${rule.isException}|${rule.rawRule}';
          if (seenRules.add(key)) rules.add(rule);
        }
        for (final rule in parsed.cosmeticRules) {
          final key = '${rule.isException}|${rule.includedDomains.join(',')}|'
              '${rule.excludedDomains.join(',')}|${rule.selector}';
          if (seenCosmetics.add(key)) cosmeticRules.add(rule);
        }
        blockedDomains.addAll(parsed.blockedDomains);
        exceptionDomains.addAll(parsed.exceptionDomains);
      } catch (error) {
        debugPrint('AdBlock filter load failed for $url: $error');
      }
    }

    _rules = List.unmodifiable(rules);
    _cosmeticRules = List.unmodifiable(cosmeticRules);
    _blockedDomains = Set.unmodifiable(blockedDomains);
    _exceptionDomains = Set.unmodifiable(exceptionDomains);
    _rebuildNetworkIndex();
    _rebuildCosmeticIndex();
    _cachedContentBlockers = null;
    _lastUpdatedAt = DateTime.now();
    _isInitialized = true;
  }

  Future<String> _downloadFilterList(
    String url, {
    bool forceRefresh = false,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final uri = Uri.parse(url);
    final filename = uri.pathSegments.isEmpty
        ? 'filter_${url.hashCode}.txt'
        : '${uri.host}_${uri.pathSegments.last}';
    final file = File('${dir.path}/$filename');

    try {
      if (!forceRefresh && await file.exists()) {
        final lastModified = await file.lastModified();
        if (DateTime.now().difference(lastModified) < const Duration(days: 3)) {
          return file.readAsString();
        }
      }

      final response = await _dio.get<String>(url);
      final data = response.data;
      if (data != null && data.isNotEmpty) {
        await file.writeAsString(data, flush: true);
        return data;
      }
    } catch (error) {
      debugPrint('AdBlock download failed for $url: $error');
      if (await file.exists()) return file.readAsString();
    }
    return '';
  }

  /// Fast request check. Domain exceptions always win over downloaded blocks.
  ///
  /// The small built-in denylist stays available before downloaded lists finish
  /// initializing so a newly-created WebView is never completely unprotected.
  bool shouldBlockRequest(
    String url, {
    String? pageHost,
    ShieldLevel level = ShieldLevel.standard,
  }) => _evaluateBlocking(
    url,
    pageHost: pageHost,
    isNavigation: false,
    isPopup: false,
    level: level,
  );

  bool shouldBlockNavigation(
    String url, {
    String? pageHost,
    bool isPopup = false,
    ShieldLevel level = ShieldLevel.standard,
  }) => _evaluateBlocking(
    url,
    pageHost: pageHost,
    isNavigation: true,
    isPopup: isPopup,
    level: level,
  );

  bool _evaluateBlocking(
    String url, {
    String? pageHost,
    required bool isNavigation,
    required bool isPopup,
    ShieldLevel level = ShieldLevel.standard,
  }) {
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    if (host.isEmpty) return false;
    if (_matchesDomainSet(_hardcodedAdHosts, host)) return true;

    // Exception rules must win before any downloaded or aggressive block is considered.
    if (_isInitialized &&
        (_matchesDomainSet(_exceptionDomains, host) ||
            _matchesOptionDomainMap(
              _optionExceptionDomains,
              host,
              pageHost: pageHost,
              isNavigation: isNavigation,
              isPopup: isPopup,
            ) ||
            _matchesIndexedRules(
              _indexedExceptionRules,
              url,
              host,
              pageHost: pageHost,
              isNavigation: isNavigation,
              isPopup: isPopup,
            ))) {
      return false;
    }

    if (_isInitialized) {
      if (_matchesDomainSet(_blockedDomains, host)) return true;
      if (_matchesOptionDomainMap(
        _optionBlockedDomains,
        host,
        pageHost: pageHost,
        isNavigation: isNavigation,
        isPopup: isPopup,
      )) {
        return true;
      }
      if (_matchesIndexedRules(
        _indexedBlockRules,
        url,
        host,
        pageHost: pageHost,
        isNavigation: isNavigation,
        isPopup: isPopup,
      )) {
        return true;
      }
    }

    if (level == ShieldLevel.aggressive &&
        pageHost != null &&
        pageHost.trim().isNotEmpty &&
        _isThirdPartyHost(host, pageHost)) {
      if (_matchesDomainSet(_aggressiveThirdPartyTrackerHosts, host)) {
        return true;
      }
      final urlLower = url.toLowerCase();
      for (final snippet in _aggressiveThirdPartyPathSnippets) {
        if (urlLower.contains(snippet)) return true;
      }
    }

    return false;
  }

  /// Strips known ad-tech / analytics tracking query parameters (e.g. `fbclid`,
  /// `gclid`, `utm_*`) while preserving functional parameters and fragments.
  static ({String url, int strippedCount}) stripTrackingParamsWithCount(
    String rawUrl,
  ) {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || uri.queryParametersAll.isEmpty) {
      return (url: rawUrl, strippedCount: 0);
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return (url: rawUrl, strippedCount: 0);
    }

    var removed = 0;
    final kept = <String, List<String>>{};
    for (final entry in uri.queryParametersAll.entries) {
      if (_trackingQueryParams.contains(entry.key.toLowerCase())) {
        removed += entry.value.isEmpty ? 1 : entry.value.length;
      } else {
        kept[entry.key] = entry.value;
      }
    }
    if (removed == 0) {
      return (url: rawUrl, strippedCount: 0);
    }

    final cleaned = Uri(
      scheme: uri.scheme,
      userInfo: uri.userInfo.isEmpty ? null : uri.userInfo,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: uri.path,
      queryParameters: kept.isEmpty ? null : kept,
      fragment: uri.hasFragment ? uri.fragment : null,
    );
    return (url: cleaned.toString(), strippedCount: removed);
  }

  static String stripTrackingParams(String rawUrl) =>
      stripTrackingParamsWithCount(rawUrl).url;

  /// Builds an idempotent privacy & anti-fingerprinting JavaScript payload.
  static String buildPrivacyProtectionScript({
    required bool fingerprintProtection,
    required bool aggressive,
  }) {
    return '''
      (function() {
        try {
          Object.defineProperty(Navigator.prototype, 'globalPrivacyControl', {
            get: function() { return true; },
            configurable: true
          });
        } catch (_) {}
        try {
          Object.defineProperty(Navigator.prototype, 'doNotTrack', {
            get: function() { return '1'; },
            configurable: true
          });
        } catch (_) {}
        window.__vidkitFingerprintProtection = ${fingerprintProtection ? 'true' : 'false'};
        if (window.__vidkitFingerprintProtection && !window.__vidkitFingerprintGuardInstalled) {
          window.__vidkitFingerprintGuardInstalled = true;
          try {
            var origToDataURL = HTMLCanvasElement.prototype.toDataURL;
            HTMLCanvasElement.prototype.toDataURL = function() {
              try {
                if (this.width > 0 && this.height > 0) {
                  var ctx = this.getContext('2d');
                  if (ctx) {
                    var pixel = ctx.getImageData(0, 0, 1, 1);
                    pixel.data[0] = pixel.data[0] ^ 1;
                    ctx.putImageData(pixel, 0, 0);
                  }
                }
              } catch (_) {}
              return origToDataURL.apply(this, arguments);
            };
          } catch (_) {}
          try {
            Object.defineProperty(Navigator.prototype, 'hardwareConcurrency', {
              get: function() { return 4; },
              configurable: true
            });
          } catch (_) {}
          try {
            Object.defineProperty(Navigator.prototype, 'deviceMemory', {
              get: function() { return 4; },
              configurable: true
            });
          } catch (_) {}
        }
        if (${aggressive ? 'true' : 'false'}) {
          try {
            var hasDialog = !!document.querySelector('[role="dialog"], dialog[open], [aria-modal="true"]');
            if (!hasDialog) {
              if (document.documentElement && document.documentElement.style.overflow === 'hidden') {
                document.documentElement.style.overflow = '';
              }
              if (document.body && document.body.style.overflow === 'hidden') {
                document.body.style.overflow = '';
              }
            }
          } catch (_) {}
        }
      })();
    ''';
  }

  static bool _matchesDomainSet(Set<String> domains, String host) {
    var candidate = host;
    while (candidate.isNotEmpty) {
      if (domains.contains(candidate)) return true;
      final dot = candidate.indexOf('.');
      if (dot < 0) break;
      candidate = candidate.substring(dot + 1);
    }
    return false;
  }

  static String _makeSafeUrlFilter(String pattern) {
    if (pattern.isEmpty) return '';
    try {
      final escaped = pattern.split('').map((char) {
        if (char == '*') return '.*';
        if (char == '^') return r'[^A-Za-z0-9_.%-]';
        if (const [
          '.',
          '+',
          '?',
          r'$',
          '(',
          ')',
          '[',
          ']',
          '{',
          '}',
          '|',
          r'\',
        ].contains(char)) {
          return '\\$char';
        }
        return char;
      }).join();
      RegExp(escaped);
      return escaped;
    } catch (_) {
      return '';
    }
  }

  /// Global element-hiding rules that are safe to apply before the page host
  /// is known. Host-scoped cosmetics are injected after navigation completes.
  ContentBlocker? getCssContentBlocker() {
    if (!_isInitialized) return null;

    final globalExceptions = _cosmeticRules
        .where(
          (rule) =>
              rule.isException &&
              rule.includedDomains.isEmpty &&
              rule.excludedDomains.isEmpty,
        )
        .map((rule) => rule.selector)
        .toSet();
    final selectors = _cosmeticRules
        .where(
          (rule) =>
              !rule.isException &&
              rule.includedDomains.isEmpty &&
              rule.excludedDomains.isEmpty &&
              !globalExceptions.contains(rule.selector),
        )
        .map((rule) => rule.selector)
        .where(_isSafeNativeCosmeticSelector)
        .take(300)
        .join(', ');
    if (selectors.isEmpty) return null;
    return ContentBlocker(
      trigger: ContentBlockerTrigger(urlFilter: '.*'),
      action: ContentBlockerAction(
        type: ContentBlockerActionType.CSS_DISPLAY_NONE,
        selector: selectors,
      ),
    );
  }

  static bool _isSafeNativeCosmeticSelector(String selector) {
    if (selector.isEmpty || selector.length > 256) return false;
    // A single unsupported pseudo selector can invalidate a combined native
    // CSS rule. More complex selectors still run through per-page CSS where
    // the browser can discard an invalid rule independently.
    if (selector.contains(':') || selector.contains(',')) return false;
    return !selector.contains('\n') && !selector.contains('\r');
  }

  /// Builds native WebView blockers without weakening filter-list exceptions.
  ///
  /// Android's `flutter_inappwebview` content-blocker implementation does not
  /// support `IGNORE_PREVIOUS_RULES`. Compiling ABP network exceptions there
  /// would therefore turn exception-bearing lists into false-positive blocks.
  /// On Android (and other platforms without that action) network blocking stays
  /// on the O(host-labels) Dart domain path and native blockers are used only
  /// for safe global cosmetic CSS. iOS/macOS can additionally use bounded
  /// native network rules with exception actions.
  List<ContentBlocker> getContentBlockers() {
    if (!_isInitialized) return const [];
    final cached = _cachedContentBlockers;
    if (cached != null) return cached;

    final blockers = <ContentBlocker>[];
    final supportsNativeExceptions =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;

    if (supportsNativeExceptions) {
      const maxNetworkRules = 6_000;
      const maxExceptionRules = 1_500;

      final blockRules = _rules
          .where(
            (rule) =>
                !rule.isException &&
                rule.pattern.isNotEmpty &&
                !rule.hasOptions,
          )
          .take(maxNetworkRules);
      for (final rule in blockRules) {
        final filter = rule.isDomain
            ? '^https?://([a-zA-Z0-9-]+\\.)*${RegExp.escape(rule.pattern)}'
                r'(?::[0-9]+)?(?:/|$).*'
            : _makeSafeUrlFilter(rule.pattern);
        if (filter.isEmpty) continue;
        blockers.add(
          ContentBlocker(
            trigger: ContentBlockerTrigger(urlFilter: filter),
            action: ContentBlockerAction(type: ContentBlockerActionType.BLOCK),
          ),
        );
      }

      final exceptionRules = _rules
          .where(
            (rule) =>
                rule.isException &&
                rule.pattern.isNotEmpty &&
                !rule.hasOptions,
          )
          .take(maxExceptionRules);
      for (final rule in exceptionRules) {
        final filter = rule.isDomain
            ? '^https?://([a-zA-Z0-9-]+\\.)*${RegExp.escape(rule.pattern)}'
                r'(?::[0-9]+)?(?:/|$).*'
            : _makeSafeUrlFilter(rule.pattern);
        if (filter.isEmpty) continue;
        blockers.add(
          ContentBlocker(
            trigger: ContentBlockerTrigger(urlFilter: filter),
            action: ContentBlockerAction(
              type: ContentBlockerActionType.IGNORE_PREVIOUS_RULES,
            ),
          ),
        );
      }
    }

    final cssBlocker = getCssContentBlocker();
    if (cssBlocker != null) blockers.add(cssBlocker);

    debugPrint(
      'AdBlock: ${blockers.length} native blockers, '
      '${_blockedDomains.length} indexed domain rules, '
      '${_cosmeticRules.length} cosmetic rules',
    );
    return _cachedContentBlockers = List.unmodifiable(blockers);
  }

  @visibleForTesting
  void loadRulesForTesting(String rulesText) {
    final parsed = _parseRulesInIsolate(rulesText);
    _rules = List.unmodifiable(parsed.rules);
    _cosmeticRules = List.unmodifiable(parsed.cosmeticRules);
    _blockedDomains = Set.unmodifiable(parsed.blockedDomains);
    _exceptionDomains = Set.unmodifiable(parsed.exceptionDomains);
    _rebuildNetworkIndex();
    _rebuildCosmeticIndex();
    _cachedContentBlockers = null;
    _isInitialized = true;
  }

  @visibleForTesting
  void resetForTesting() {
    _rules = const [];
    _cosmeticRules = const [];
    _blockedDomains = const {};
    _exceptionDomains = const {};
    _optionBlockedDomains = const {};
    _optionExceptionDomains = const {};
    _indexedBlockRules = const {};
    _indexedExceptionRules = const {};
    _globalCosmeticBlocks = const {};
    _globalCosmeticExceptions = const {};
    _conditionalGlobalCosmetics = const [];
    _cosmeticsByDomain = const {};
    _cssByHost.clear();
    _cachedContentBlockers = null;
    _initializing = null;
    _lastUpdatedAt = null;
    _isInitialized = false;
  }
}
