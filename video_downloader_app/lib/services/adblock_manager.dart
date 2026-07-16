class AdBlockManager {
  AdBlockManager._();

  static const _blocked = [
    'doubleclick.net',
    'googleadservices.com',
    'googlesyndication.com',
    'googleanalytics.com',
    'amazon-adsystem.com',
    'facebook.com/tr',
    'outbrain.com',
    'taboola.com',
    'adservice.google.com',
    'googletagmanager.com',
    'scorecardresearch.com',
    'quantserve.com',
    'pubmatic.com',
    'criteo.com',
    'rubiconproject.com',
    'openx.net',
    'appnexus.com',
  ];

  static bool isBlocked(String url) {
    final host = Uri.tryParse(url)?.host ?? '';
    return _blocked.any((d) => host.contains(d));
  }
}
