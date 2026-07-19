import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';

/// Represents a single rule from an ad blocking filter list.
class AdBlockRule {
  final String rawRule;
  final bool isDomain;
  final bool isException;
  final String pattern;

  AdBlockRule(this.rawRule)
      : isDomain = rawRule.startsWith('||') && rawRule.endsWith('^'),
        isException = rawRule.startsWith('@@'),
        pattern = _extractPattern(rawRule);

  static String _extractPattern(String rule) {
    if (rule.startsWith('@@||')) return rule.substring(4, rule.length - 1);
    if (rule.startsWith('||')) return rule.substring(2, rule.length - 1);
    if (rule.startsWith('@@')) return rule.substring(2);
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
            // CSS rule for hiding elements
            cssRules.add(trimmed);
          } else {
            // Network rule for blocking requests
            allRules.add(AdBlockRule(trimmed));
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

    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    if (host.isEmpty) return false;
    
    final matchingRules = _rules.where((rule) => rule.matches(url, host)).toList();
    if (matchingRules.isEmpty) return false;

    // If there's an exception rule, don't block
    if (matchingRules.any((rule) => rule.isException)) {
      return false;
    }
    
    return true;
  }
  
  /// Check if navigation to a URL should be blocked.
  bool shouldBlockNavigation(String url) {
    // Re-use request blocking logic, but can be expanded for navigation-specific rules
    return shouldBlockRequest(url);
  }

  /// Get the CSS rules to inject for hiding elements.
  ContentBlocker getCssContentBlocker() {
    return ContentBlocker(
      trigger: ContentBlockerTrigger(
        urlFilter: '.*', // Apply to all pages
      ),
      action: ContentBlockerAction(
        type: ContentBlockerActionType.CSS_DISPLAY_NONE,
        selector: _cssRules.split('\n').where((s) => s.isNotEmpty).join(', '),
      ),
    );
  }
  
  /// Get all rules as InAppWebView ContentBlockers
  List<ContentBlocker> getContentBlockers() {
    if (!_isInitialized) return [];
    
    final blockers = <ContentBlocker>[];
    
    final networkRules = _rules.where((r) => !r.isException);
    final exceptionRules = _rules.where((r) => r.isException);
    
    // Create blocking rules
    for (final rule in networkRules) {
      blockers.add(ContentBlocker(
        trigger: ContentBlockerTrigger(urlFilter: rule.pattern),
        action: ContentBlockerAction(type: ContentBlockerActionType.BLOCK),
      ));
    }
    
    // Create exception (allow) rules
    for (final rule in exceptionRules) {
      blockers.add(ContentBlocker(
        trigger: ContentBlockerTrigger(
          urlFilter: rule.pattern,
          ifDomain: ['*'], // Apply everywhere
        ),
        action: ContentBlockerAction(type: ContentBlockerActionType.IGNORE_PREVIOUS_RULES),
      ));
    }
    
    // Add CSS hiding rules
    if (_cssRules.isNotEmpty) {
      final selectors = _cssRules.split('\n')
          .map((s) => s.replaceAll('{ display: none !important; }', '').trim())
          .where((s) => s.isNotEmpty)
          .join(', ');
          
      if(selectors.isNotEmpty) {
        blockers.add(ContentBlocker(
          trigger: ContentBlockerTrigger(urlFilter: '.*'),
          action: ContentBlockerAction(
            type: ContentBlockerActionType.CSS_DISPLAY_NONE,
            selector: selectors,
          ),
        ));
      }
    }
    
    return blockers;
  }
}
