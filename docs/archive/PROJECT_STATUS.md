# Project status

Updated: 2026-08-21

VidKit is a client-only Flutter application targeting Android and iOS. The
repository does not contain or require an application backend.

## Completed

- Removed obsolete backend, JavaScript and template artifacts.
- Enforced Vault authentication for routes, lifecycle changes and sensitive
  file operations.
- Persisted PIN lockout and migrated PIN verification to versioned PBKDF2.
- Restricted browser and download destinations to public HTTPS endpoints.
- Consolidated downloads on the Dart engine and enforced a 4 GB limit,
  response-range validation, deadlines and a 256 MiB disk reserve.
- Made production configuration and Android signing fail closed.
- Added explicit analytics consent and aligned the privacy policy.
- Split the largest UI entry points without changing their public routes or
  providers.
- Centralized user-facing messages in generated localization resources.
- Added download-socket DNS pinning, iOS Vault privacy shielding and storage
  capacity checks.

Static analysis currently reports no issues in `lib/`. Android Kotlin sources
also compile successfully with the local Android toolchain.

## Remaining verification

- Run the complete unit, widget and integration test suite when the test phase
  is authorized.
- Build and exercise the iOS application on macOS and real/simulated devices.
- Produce signed Android and iOS release candidates with real production
  identifiers and verify their certificates.
- Re-run the repository security scan after platform and runtime verification.

## Known limitations

- WebView navigation applies public-address validation, but the embedded
  WebView API cannot pin its final socket peer. Download requests do pin the
  validated address. Closing this gap completely would require a local proxy
  and could break cookies, media streams or DRM.
- Web, Windows, Linux and macOS folders may exist for Flutter tooling, but they
  are not supported release targets.
- Test coverage and runtime behavior are not yet final evidence because tests
  were intentionally deferred.

## Release readiness

The project is implementation-complete for the reviewed scope, but it is not
release-ready until the remaining verification above succeeds. Do not publish
test counts, coverage percentages or iOS build claims without fresh command or
CI output.
