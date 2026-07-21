import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';

/// Represents a single rule from an ad blocking filter list.
class AdBlockRule {
  final String rawRule;
  final bool isDomain;
  final bool isException;
  final String pattern;

  AdBlockRule(this.rawRule)
      : isDomain = rawRule.startsWith('||') || rawRule.startsWith('@@||') || (rawRule.startsWith('@@') && rawRule.contains('||')),
        isException = rawRule.startsWith('@@'),
        pattern = _extractPattern(rawRule);

  static String _extractPattern(String rule) {
    if (rule.startsWith('@@||')) {
      final end = rule.endsWith('^') ? rule.length - 1 : rule.length;
      return rule.substring(4, end);
    }
    if (rule.startsWith('||')) {
      final end = rule.endsWith('^') ? rule.length - 1 : rule.length;
      return rule.substring(2, end);
    }
    if (rule.startsWith('@@')) {
      return rule.substring(2);
    }
    return rule;
  }

  bool matches(String url, String host) {
    if (isDomain) {
      return host == pattern || host.endsWith('.$pattern');
    }
    return url.contains(pattern);
  }
}

/// Manages downloading, parsing, and applying ad blocking rules
/// in a way inspired by AdGuard.
class AdBlockManager {
  static final AdBlockManager _instance = AdBlockManager._internal();
  factory AdBlockManager() => _instance;

  AdBlockManager._internal();

  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));
  List<AdBlockRule> _rules = [];
  final Set<String> _blockedDomains = {};
  final Set<String> _exceptionDomains = {};
  final List<AdBlockRule> _pathRules = [];
  final List<AdBlockRule> _exceptionPathRules = [];
  String _cssRules = '';
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  String getAdBlockingCSS() => _cssRules;

  static bool isBlocked(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return false;
    final host = uri.host.toLowerCase();
    
    final adHosts = [
      'doubleclick.net',
      'googleadservices.com',
      'googlesyndication.com',
      'amazon-adsystem.com',
    ];
    
    for (final adHost in adHosts) {
      if (host == adHost || host.endsWith('.$adHost')) {
        return true;
      }
    }
    
    return AdBlockManager().shouldBlockRequest(url);
  }

  // List of professional filter lists (like AdGuard uses)
  static const _filterListUrls = [
    'https://easylist.to/easylist/easylist.txt',
    'https://easylist.to/easylist/easyprivacy.txt',
    'https://filters.adtidy.org/extension/ublock/filters/3.txt', // Annoyances
    'https://filters.adtidy.org/extension/ublock/filters/14.txt', // Gambling
    'https://raw.githubusercontent.com/bigdargon/hostsVN/master/option/hosts-VN', // Vietnam specific
  ];

  /// Initialize the ad blocker by downloading and parsing filter lists.
  Future<void> initialize() async {
    if (_isInitialized) return;

    final List<AdBlockRule> allRules = [];
    final List<String> cssRules = [];
    
    for (final url in _filterListUrls) {
      try {
        final rulesText = await _downloadFilterList(url);
        final lines = rulesText.split('\n');

        for (final line in lines) {
          final trimmed = line.trim();
          if (trimmed.isEmpty || trimmed.startsWith('!') || trimmed.startsWith('[')) {
            continue; // Skip comments, headers, etc.
          }
          
          if (trimmed.contains('##')) {
            // CSS rule for hiding elements (limit to 1000 common rules to prevent page lag)
            if (cssRules.length < 1000) {
              cssRules.add(trimmed);
            }
          } else {
            // Network rule for blocking requests
            final rule = AdBlockRule(trimmed);
            // Ignore extremely generic path rules like 'ad', 'ads', 'co' which block normal assets/pages
            if (rule.isDomain || rule.isException || rule.pattern.length >= 6) {
              if (allRules.length < 12000) {
                allRules.add(rule);
                if (rule.isDomain) {
                  if (rule.isException) {
                    _exceptionDomains.add(rule.pattern);
                  } else {
                    _blockedDomains.add(rule.pattern);
                  }
                } else {
                  if (rule.isException) {
                    _exceptionPathRules.add(rule);
                  } else {
                    _pathRules.add(rule);
                  }
                }
              }
            }
          }
        }
      } catch (e) {
        // Handle download error
      }
    }
    
    _rules = allRules;
    _cssRules = _generateCSS(cssRules);
    _isInitialized = true;
  }

  Future<String> _downloadFilterList(String url) async {
    final dir = await getApplicationDocumentsDirectory();
    final filename = Uri.parse(url).pathSegments.last;
    final file = File('${dir.path}/$filename');

    try {
      // Try to load from cache first
      if (await file.exists()) {
        final lastModified = await file.lastModified();
        if (DateTime.now().difference(lastModified).inDays < 1) {
          return await file.readAsString();
        }
      }
      
      // Download new list
      final response = await _dio.get<String>(url);
      if (response.data != null) {
        await file.writeAsString(response.data!);
        return response.data!;
      }
    } catch (e) {
      // Fallback to cached version if download fails
      if (await file.exists()) {
        return await file.readAsString();
      }
    }
    
    return '';
  }

  String _generateCSS(List<String> rawCssRules) {
    final Map<String, List<String>> selectors = {};
    for (final rule in rawCssRules) {
      final parts = rule.split('##');
      if (parts.length != 2) continue;
      
      final domains = parts[0].isEmpty ? ['*'] : parts[0].split(',');
      final selector = parts[1];
      
      for (final domain in domains) {
        selectors.putIfAbsent(selector, () => []).add(domain);
      }
    }
    
    final buffer = StringBuffer();
    selectors.forEach((selector, domains) {
      buffer.write(selector);
      buffer.write(' { display: none !important; }\n');
    });
    
    return buffer.toString();
  }

  /// Check if a URL should be blocked based on network rules.
  bool shouldBlockRequest(String url) {
    if (!_isInitialized) return false;

    final host = Uri.tryParse(url)?.host?.toLowerCase() ?? '';
    if (host.isEmpty) return false;

    // 1. Check exception domains first (fast O(1) lookup)
    if (_exceptionDomains.contains(host)) return false;
    for (final exp in _exceptionDomains) {
      if (host.endsWith('.$exp')) return false;
    }

    // 2. Check blocked domains (fast O(1) lookup)
    if (_blockedDomains.contains(host)) return true;
    for (final block in _blockedDomains) {
      if (host.endsWith('.$block')) return true;
    }

    // 3. Check path exceptions
    for (final rule in _exceptionPathRules) {
      if (url.contains(rule.pattern)) return false;
    }

    // 4. Check path blocks
    for (final rule in _pathRules) {
      if (url.contains(rule.pattern)) return true;
    }

    return false;
  }
  
  /// Check if navigation to a URL should be blocked.
  bool shouldBlockNavigation(String url) {
    return shouldBlockRequest(url);
  }

  static String _makeSafeUrlFilter(String pattern) {
    if (pattern.isEmpty) return '';
    try {
      // Escape regex special chars, but convert '*' to '.*'
      final escaped = pattern.split('').map((char) {
        if (char == '*') return '.*';
        if (const ['.', '+', '?', '^', r'$', '(', ')', '[', ']', '{', '}', '|', '\\'].contains(char)) {
          return '\\$char';
        }
        return char;
      }).join('');
      
      // Verify regex compiles
      RegExp(escaped);
      return escaped;
    } catch (_) {
      return '';
    }
  }

  String _getCleanSelectors() {
    if (_cssRules.isEmpty) return '';
    return _cssRules
        .split('\n')
        .map((s) {
          final idx = s.indexOf('{');
          if (idx != -1) {
            return s.substring(0, idx).trim();
          }
          return s.trim();
        })
        .where((s) => s.isNotEmpty)
        .join(', ');
  }

  /// Get the CSS rules to inject for hiding elements.
  ContentBlocker? getCssContentBlocker() {
    final selectors = _getCleanSelectors();
    if (selectors.isEmpty) return null;

    return ContentBlocker(
      trigger: ContentBlockerTrigger(
        urlFilter: '.*',
      ),
      action: ContentBlockerAction(
        type: ContentBlockerActionType.CSS_DISPLAY_NONE,
        selector: selectors,
      ),
    );
  }
  
  List<ContentBlocker> getContentBlockers() {
    if (!_isInitialized) return [];

    final blockers = <ContentBlocker>[];

    // WebView content blocker limit: ~50k rules. Keep some headroom.
    const int maxNetworkRules = 49_000;

    final networkRules = _rules.where((r) => !r.isException && r.pattern.isNotEmpty).take(maxNetworkRules);
    final exceptionRules = _rules.where((r) => r.isException && r.pattern.isNotEmpty);

    // Blocking rules
    for (final rule in networkRules) {
      String filter;
      if (rule.isDomain) {
        // Match host name boundaries to prevent matching text in paths
        filter = '^https?://([a-zA-Z0-9-]+\\.)*' + RegExp.escape(rule.pattern) + '(:[0-9]+)?/.*';
      } else {
        if (rule.pattern.length < 6) continue;
        filter = _makeSafeUrlFilter(rule.pattern);
      }

      if (filter.isNotEmpty) {
        blockers.add(ContentBlocker(
          trigger: ContentBlockerTrigger(urlFilter: filter),
          action: ContentBlockerAction(type: ContentBlockerActionType.BLOCK),
        ));
      }
    }

    // Exception (allow) rules
    for (final rule in exceptionRules) {
      String filter;
      if (rule.isDomain) {
        filter = '^https?://([a-zA-Z0-9-]+\\.)*' + RegExp.escape(rule.pattern) + '(:[0-9]+)?/.*';
      } else {
        if (rule.pattern.length < 6) continue;
        filter = _makeSafeUrlFilter(rule.pattern);
      }

      if (filter.isNotEmpty) {
        blockers.add(ContentBlocker(
          trigger: ContentBlockerTrigger(urlFilter: filter),
          action: ContentBlockerAction(type: ContentBlockerActionType.IGNORE_PREVIOUS_RULES),
        ));
      }
    }

    // CSS element-hiding rules
    final selectors = _getCleanSelectors();
    if (selectors.isNotEmpty) {
      blockers.add(ContentBlocker(
        trigger: ContentBlockerTrigger(urlFilter: '.*'),
        action: ContentBlockerAction(
          type: ContentBlockerActionType.CSS_DISPLAY_NONE,
          selector: selectors,
        ),
      ));
    }

    debugPrint('AdBlock: ${blockers.length} content blockers active');
    return blockers;
  }
}
