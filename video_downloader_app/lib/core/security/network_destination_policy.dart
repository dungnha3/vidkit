import 'dart:io';

enum NetworkDestinationFailure { invalid, privateAddress, unavailable }

class NetworkDestinationException implements Exception {
  const NetworkDestinationException(
    this.message, {
    this.kind = NetworkDestinationFailure.invalid,
  });

  final String message;
  final NetworkDestinationFailure kind;

  @override
  String toString() => message;
}

class NetworkDestinationPolicy {
  const NetworkDestinationPolicy._();

  static const allowedSchemes = {'https'};
  static const maxRedirects = 5;

  static bool isSyntacticallyAllowed(Uri uri) {
    return allowedSchemes.contains(uri.scheme.toLowerCase()) &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        (uri.port == 0 || uri.port == 443);
  }

  static Future<Uri> validate(Uri uri) async {
    if (!isSyntacticallyAllowed(uri)) {
      throw const NetworkDestinationException(
        'Only public HTTPS destinations are allowed.',
        kind: NetworkDestinationFailure.invalid,
      );
    }

    await resolvePublicAddresses(uri);
    return uri;
  }

  static Future<List<InternetAddress>> resolvePublicAddresses(Uri uri) async {
    if (!isSyntacticallyAllowed(uri)) {
      throw const NetworkDestinationException(
        'Only public HTTPS destinations are allowed.',
        kind: NetworkDestinationFailure.invalid,
      );
    }

    late final List<InternetAddress> addresses;
    try {
      addresses = await InternetAddress.lookup(uri.host);
    } on SocketException catch (error) {
      throw NetworkDestinationException(
        'Destination lookup failed: ${error.message}',
        kind: NetworkDestinationFailure.unavailable,
      );
    }
    if (addresses.isEmpty || addresses.any(_isBlockedAddress)) {
      throw const NetworkDestinationException(
        'Local and private network destinations are blocked.',
        kind: NetworkDestinationFailure.privateAddress,
      );
    }
    return addresses;
  }

  /// Resolves and connects in one boundary so the socket cannot perform a
  /// second attacker-controlled DNS lookup after validation.
  static HttpClient createPinnedHttpClient() {
    final client = HttpClient()..findProxy = (_) => 'DIRECT';
    client.connectionFactory = (uri, proxyHost, proxyPort) async {
      if (proxyHost != null || proxyPort != null) {
        throw const NetworkDestinationException('Proxies are not allowed.');
      }
      final addresses = await resolvePublicAddresses(uri);
      return Socket.startConnect(addresses.first, uri.port);
    };
    return client;
  }

  static Future<Uri> validateRedirect(Uri from, String location) async {
    final target = from.resolve(location);
    return validate(target);
  }

  static bool _isBlockedAddress(InternetAddress address) {
    if (address.isLoopback || address.isLinkLocal || address.isMulticast) {
      return true;
    }
    final bytes = address.rawAddress;
    if (address.type == InternetAddressType.IPv4) {
      final a = bytes[0];
      final b = bytes[1];
      return a == 0 ||
          a == 10 ||
          a == 127 ||
          (a == 169 && b == 254) ||
          (a == 172 && b >= 16 && b <= 31) ||
          (a == 192 && b == 168) ||
          a >= 224;
    }

    final isUnspecified = bytes.every((value) => value == 0);
    final isUniqueLocal = (bytes[0] & 0xfe) == 0xfc;
    final isIpv4Mapped =
        bytes.take(10).every((value) => value == 0) &&
        bytes[10] == 0xff &&
        bytes[11] == 0xff;
    if (isIpv4Mapped) {
      return _isBlockedAddress(
        InternetAddress.fromRawAddress(bytes.sublist(12)),
      );
    }
    return isUnspecified || isUniqueLocal;
  }
}
