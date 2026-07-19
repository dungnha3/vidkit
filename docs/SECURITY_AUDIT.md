# 🔒 SECURITY AUDIT REPORT
**Project**: VideoDowload  
**Date**: 2026-07-19  
**Auditor**: Security Review (Automated + Manual)  
**Scope**: Backend API, Flutter App, Data Storage, Third-party Integrations

---

## EXECUTIVE SUMMARY

**Overall Security Score: 6.5/10** ⚠️

The application has **moderate security posture** with critical vulnerabilities that must be addressed before production deployment:

- ✅ **Strengths**: Input validation, SQL parameterization, logging redaction, rate limiting
- ⚠️ **Critical Issues**: 4 high-severity vulnerabilities found
- 🔧 **Recommendation**: Fix all P0 issues before public release

---

## THREAT MODEL

### Trust Boundaries
1. **Client → Backend API** (HTTP/HTTPS)
   - Untrusted input: URLs, cookies, headers, user agent
   - Protected by: TypeBox validation, AppCheck, rate limiting
   
2. **Backend → External Sites** (HTTP scraping)
   - Untrusted output: HTML, video URLs, metadata
   - Protected by: Domain blocklist, timeout limits
   
3. **User → Local Storage** (SQLite, Files, Vault)
   - Sensitive data: Downloads history, encrypted videos, PINs
   - Protected by: AES encryption (weak key), file permissions

4. **Backend → yt-dlp/ffmpeg** (subprocess execution)
   - Command injection risk
   - Protected by: execFile (not shell), parameterized args

### Assets Worth Protecting
- User's browsing history (privacy)
- Downloaded video files (copyright, privacy)
- Vault PIN codes (authentication)
- Firebase API keys (service access)
- Backend extractor modules (IP)

---

## CRITICAL VULNERABILITIES (P0 - MUST FIX)

### 🔴 CRITICAL #1: Firebase API Keys Hardcoded in Source
**File**: \ideo_downloader_app/lib/firebase_options.dart\  
**Severity**: HIGH  
**OWASP**: A02:2021 - Cryptographic Failures

**Finding**:
\\\dart
static const FirebaseOptions web = FirebaseOptions(
  apiKey: 'AIzaSyBnqE1e9hcpY3lcy1qGSFNBw70bHLIZcng',  // EXPOSED
  appId: '1:439658372202:web:95ec7ec7606980aae83e13',
  projectId: 'videodownloader-app-dmluc',
);
\\\

**Impact**:
- API keys visible in source code and Git history
- Anyone can extract keys from APK decompilation
- Potential for quota abuse or unauthorized Firebase access
- **This is standard practice for Firebase client SDKs**, but keys should be restricted via Firebase Console

**Remediation**:
\\\ash
# Firebase Console → Project Settings → API Restrictions:
1. Enable "Application restrictions" → Android apps only
2. Add SHA-1/SHA-256 fingerprints of your signing key
3. Enable "API restrictions" → Firebase services only
4. Rotate keys if already public in Git history
\\\

**Risk Level**: MEDIUM (if properly restricted in Firebase Console)  
**Status**: ⚠️ **REQUIRES VERIFICATION** - Check Firebase Console restrictions

---

### 🔴 CRITICAL #2: Weak Vault Encryption Key
**File**: \ideo_downloader_app/lib/services/vault_service.dart:7\  
**Severity**: CRITICAL  
**OWASP**: A02:2021 - Cryptographic Failures

**Finding**:
\\\dart
static final _key = encrypt.Key.fromLength(32);  // Static hardcoded key
\\\

**Impact**:
- All users share THE SAME encryption key
- Anyone with the APK can extract the key and decrypt ALL vaults
- Vault "security" is completely broken
- Decoy PIN feature is meaningless if encryption is broken

**Remediation**:
\\\dart
// GOOD: Derive key from user's PIN using PBKDF2
import 'package:pointycastle/key_derivators/pbkdf2.dart';

static encrypt.Key _deriveKey(String pin) {
  final salt = await _getUserSalt(); // Store per-user random salt
  final pbkdf2 = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
    ..init(Pbkdf2Parameters(salt, 100000, 32)); // 100k iterations
  
  return encrypt.Key(pbkdf2.process(utf8.encode(pin)));
}
\\\

**Alternative (Better)**:
\\\dart
// Use flutter_secure_storage to generate & store per-device key
final storage = FlutterSecureStorage();
String? keyString = await storage.read(key: 'vault_key');
if (keyString == null) {
  keyString = base64.encode(encrypt.Key.fromSecureRandom(32).bytes);
  await storage.write(key: 'vault_key', value: keyString);
}
final _key = encrypt.Key.fromBase64(keyString);
\\\

**Risk Level**: CRITICAL  
**Status**: ❌ **IMMEDIATE FIX REQUIRED**

---

### 🔴 CRITICAL #3: Insecure VM Sandbox
**File**: \ackend/src/extractors/sandbox.ts:12\  
**Severity**: HIGH  
**OWASP**: A03:2021 - Injection

**Finding**:
\\\	ypescript
// vm.Script does not provide true isolation
const context = vm.createContext(sandbox);
const script = new vm.Script(wrapper, { timeout: 40_000 });
script.runInContext(context, { timeout: 40_000 });
\\\

**Impact**:
- Node.js \m\ module is NOT a security boundary
- Malicious extractor scripts can:
  - Access \process\, \equire\, and escape the sandbox
  - Read files from disk
  - Make arbitrary network requests
  - DoS the backend via infinite loops (despite timeout)

**Remediation Options**:

**Option 1: isolated-vm (Recommended)**
\\\ash
npm install isolated-vm
\\\
\\\	ypescript
import ivm from 'isolated-vm';

const isolate = new ivm.Isolate({ memoryLimit: 128 });
const context = await isolate.createContext();
const script = await isolate.compileScript(decodedScript);
await script.run(context, { timeout: 40000 });
\\\

**Option 2: Worker Threads with restricted permissions**
\\\	ypescript
import { Worker } from 'worker_threads';
// Run extractor in separate thread with no filesystem access
\\\

**Option 3: Docker containers per extraction (production grade)**
\\\ash
docker run --rm --network=none --memory=256m extractor:latest
\\\

**Risk Level**: HIGH  
**Status**: ⚠️ **UPGRADE TO isolated-vm BEFORE ACCEPTING UNTRUSTED EXTRACTORS**

---

### 🔴 CRITICAL #4: Permissive CORS Configuration
**File**: \ackend/src/index.ts:23\  
**Severity**: MEDIUM  
**OWASP**: A05:2021 - Security Misconfiguration

**Finding**:
\\\	ypescript
await app.register(cors, { origin: true });  // Accepts ALL origins
\\\

**Impact**:
- Any website can make requests to your backend API
- Bypasses Firebase AppCheck if attacker extracts token from legitimate app
- Enables CSRF attacks (though AppCheck mitigates this somewhat)

**Remediation**:
\\\	ypescript
await app.register(cors, {
  origin: [
    'https://videodownloader-app-dmluc.web.app',
    'https://videodownloader-app-dmluc.firebaseapp.com',
    // Add your production domain here
  ],
  credentials: true,
});
\\\

**For Development**:
\\\	ypescript
const allowedOrigins = env.NODE_ENV === 'production'
  ? ['https://your-production-domain.com']
  : true; // Allow all in dev

await app.register(cors, { origin: allowedOrigins });
\\\

**Risk Level**: MEDIUM  
**Status**: ⚠️ **FIX BEFORE PRODUCTION DEPLOY**

---

## HIGH SEVERITY ISSUES (P1 - FIX SOON)

### ⚠️ HIGH #1: PIN Storage in Plaintext
**File**: \ideo_downloader_app/lib/services/vault_service.dart:27-30\  
**Severity**: MEDIUM-HIGH

**Finding**:
\\\dart
static Future<bool> verifyPin(String pin) async {
  final file = await _pinFile();
  return await file.readAsString() == pin;  // Plaintext comparison
}
\\\

**Impact**:
- PINs stored in plaintext in app private storage
- Rooted devices or ADB backups can extract PINs
- No protection against offline brute-force

**Remediation**:
\\\dart
import 'package:crypto/crypto.dart';

static Future<void> setPin(String pin) async {
  final hashed = sha256.convert(utf8.encode(pin + SALT)).toString();
  await (await _pinFile()).writeAsString(hashed);
}

static Future<bool> verifyPin(String pin) async {
  final file = await _pinFile();
  if (!await file.exists()) return false;
  final stored = await file.readAsString();
  final hashed = sha256.convert(utf8.encode(pin + SALT)).toString();
  return stored == hashed;
}
\\\

**Better: Use flutter_secure_storage**
\\\dart
final storage = FlutterSecureStorage();
await storage.write(key: 'vault_pin_hash', value: hashedPin);
\\\

---

### ⚠️ HIGH #2: No HTTPS Enforcement
**File**: Backend deployment config  
**Severity**: MEDIUM

**Finding**:
- Code uses HTTPS for external requests
- No verification that backend itself is served over HTTPS
- No HSTS header configured

**Remediation**:
\\\	ypescript
// backend/src/index.ts
await app.register(helmet, {
  hsts: {
    maxAge: 31536000, // 1 year
    includeSubDomains: true,
    preload: true,
  },
});

// Redirect HTTP → HTTPS in production
if (env.NODE_ENV === 'production') {
  app.addHook('onRequest', async (request, reply) => {
    if (request.headers['x-forwarded-proto'] !== 'https') {
      reply.redirect(301, \https://\\\);
    }
  });
}
\\\

---

### ⚠️ HIGH #3: Insufficient Input Validation on URLs
**File**: \ackend/src/api/extract.route.ts:23\  
**Severity**: MEDIUM

**Finding**:
\\\	ypescript
url: Type.String({ minLength: 1 }),  // Only checks non-empty
\\\

**Impact**:
- Can accept \ile://\, \javascript:\, \data:\ schemes
- Potential SSRF to internal services (\http://localhost:6379\)
- No URL format validation

**Remediation**:
\\\	ypescript
url: Type.String({
  minLength: 1,
  pattern: '^https?://',  // Only HTTP(S)
}),

// In extract.route.ts:
const parsedUrl = new URL(url);
if (!['http:', 'https:'].includes(parsedUrl.protocol)) {
  return reply.code(400).send(errorResponse('BAD_REQUEST', 'Only HTTP(S) URLs allowed'));
}

// Block internal IPs (SSRF protection)
const hostname = parsedUrl.hostname;
if (
  hostname === 'localhost' ||
  hostname.startsWith('127.') ||
  hostname.startsWith('192.168.') ||
  hostname.startsWith('10.') ||
  hostname.startsWith('172.')
) {
  return reply.code(403).send(errorResponse('DOMAIN_BLOCKED', 'Internal IPs not allowed'));
}
\\\

---

## MEDIUM SEVERITY ISSUES (P2 - IMPROVE)

### 🟡 MEDIUM #1: Ad Unit IDs Hardcoded
**File**: \ideo_downloader_app/lib/services/ad_service.dart:13-16\

**Finding**:
\\\dart
static const bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
\\\

**Impact**:
- Ad IDs visible in source code (not a secret but best practice to externalize)
- Harder to rotate or A/B test ad placements

**Remediation**:
- Move to \.env\ file (already has \.env.example\)
- Load via \lutter_dotenv\

---

### 🟡 MEDIUM #2: No Content-Security-Policy for Web Build
**File**: Backend helmet config

**Finding**:
- Web build (if deployed) has no CSP headers

**Remediation**:
\\\	ypescript
await app.register(helmet, {
  contentSecurityPolicy: {
    directives: {
      defaultSrc: ["'self'"],
      scriptSrc: ["'self'", "'unsafe-inline'"], // Adjust as needed
      styleSrc: ["'self'", "'unsafe-inline'"],
      imgSrc: ["'self'", 'data:', 'https:'],
      connectSrc: ["'self'", 'https://firebaseapp.com'],
    },
  },
});
\\\

---

### 🟡 MEDIUM #3: Extractor Scripts Base64 Encoded Only
**File**: \ackend/src/extractors/sandbox.ts:14\

**Finding**:
\\\	ypescript
const decodedScript = Buffer.from(script, 'base64').toString('utf-8');
\\\

**Impact**:
- No signature verification on extractor bundles
- Man-in-the-middle can inject malicious extractors if EXTRACTOR_BUNDLE_URL is HTTP

**Remediation**:
\\\	ypescript
import crypto from 'crypto';

// Sign bundles with HMAC
const expectedSignature = request.headers['x-bundle-signature'];
const computedSignature = crypto
  .createHmac('sha256', env.BUNDLE_SECRET)
  .update(script)
  .digest('hex');

if (expectedSignature !== computedSignature) {
  throw new Error('Invalid bundle signature');
}
\\\

---

## LOW SEVERITY ISSUES (P3 - NICE TO HAVE)

### 🟢 LOW #1: Error Messages Expose Internal Logic
**File**: Various error responses

**Finding**:
- Some errors expose internal state: \"Extractor returned no result"\

**Remediation**:
- Use generic error messages for users
- Log detailed errors server-side only

---

### 🟢 LOW #2: No Dependency Vulnerability Scanning
**File**: CI/CD pipeline

**Finding**:
- No automated \
pm audit\ or \lutter pub outdated\ in CI

**Remediation**:
\\\yaml
# .github/workflows/security.yml
- name: Audit dependencies
  run: |
    npm audit --audit-level=high
    cd video_downloader_app && flutter pub outdated
\\\

---

## SECURITY CHECKLIST COMPLIANCE

### ✅ Authentication & Authorization
- [x] No passwords (app is anonymous)
- [x] Session tokens N/A
- [x] Firebase AppCheck for API protection
- [⚠️] Vault PIN stored insecurely (plaintext)

### ✅ Input Validation
- [x] TypeBox schema validation
- [x] SQL queries parameterized (sqflite)
- [⚠️] URL scheme validation missing
- [⚠️] SSRF protection missing

### ⚠️ Cryptography
- [❌] Static encryption key (CRITICAL)
- [❌] Plaintext PIN storage
- [x] AES-256 algorithm (correct choice)
- [⚠️] No IV uniqueness verification

### ⚠️ Infrastructure
- [x] Rate limiting (30 req/min)
- [❌] CORS accepts all origins
- [x] Helmet security headers
- [⚠️] No HSTS configured
- [x] Logging redacts sensitive fields

### ⚠️ Supply Chain
- [⚠️] No automated dependency audits
- [x] Lockfiles committed
- [⚠️] Extractor bundles not signed
- [❌] Firebase keys in source code

### ⚠️ AI/LLM (N/A - No LLM features)
- N/A

---

## PENETRATION TEST SCENARIOS

### Scenario 1: Vault Decryption Attack
**Attack**: Extract APK → Decompile → Extract hardcoded AES key → Decrypt all vaults  
**Result**: ❌ **SUCCESSFUL** - All users' vaults compromised  
**Fix**: Use per-user key derivation (CRITICAL #2)

### Scenario 2: SSRF to Redis
**Attack**: POST /extract with \url=http://localhost:6379\  
**Result**: ⚠️ **PARTIAL** - Domain rules block localhost, but IP bypass possible  
**Fix**: Add IP range validation (HIGH #3)

### Scenario 3: Malicious Extractor Module
**Attack**: MitM EXTRACTOR_BUNDLE_URL → Inject script with \equire('fs')\  
**Result**: ⚠️ **PARTIAL** - VM sandbox weak, but network isolation limits damage  
**Fix**: Upgrade to isolated-vm (CRITICAL #3)

### Scenario 4: Firebase Quota Abuse
**Attack**: Extract API key from APK → Make 1M Firebase requests  
**Result**: ⚠️ **DEPENDS** - Check Firebase Console restrictions  
**Fix**: Verify SHA fingerprint restrictions (CRITICAL #1)

---

## REMEDIATION ROADMAP

### Sprint 1 (Week 1) - CRITICAL FIXES
- [ ] **Day 1-2**: Fix vault encryption key (use flutter_secure_storage)
- [ ] **Day 3**: Verify Firebase API key restrictions in Console
- [ ] **Day 4**: Restrict CORS to production domains
- [ ] **Day 5**: Add URL scheme validation + SSRF protection

### Sprint 2 (Week 2) - HIGH PRIORITY
- [ ] Hash vault PINs with SHA-256 + salt
- [ ] Add HSTS headers and HTTPS redirect
- [ ] Upgrade to isolated-vm for sandbox
- [ ] Sign extractor bundles with HMAC

### Sprint 3 (Week 3) - HARDENING
- [ ] Add CSP headers for web build
- [ ] Implement dependency audit in CI
- [ ] Move ad unit IDs to .env
- [ ] Add security e2e tests

---

## VERIFICATION COMMANDS

### Backend Security Check
\\\ash
# Check for secrets in code
git grep -i 'password\|secret\|api_key' backend/src

# Dependency audit
cd backend && npm audit --audit-level=moderate

# Check security headers (after deploy)
curl -I https://your-api.com/health
\\\

### Flutter Security Check
\\\ash
# Check for hardcoded secrets
rg -i "AIzaSy|sk-|ghp_" video_downloader_app/lib

# Decompile APK and search for keys
apktool d app-release.apk
grep -r "encrypt.Key" app-release/

# Check app permissions
aapt dump permissions app-release.apk
\\\

---

## RISK ACCEPTANCE

**If you choose NOT to fix these issues immediately**, document the risk acceptance:

| Issue | Risk Accepted By | Date | Rationale | Mitigation |
|---|---|---|---|---|
| Static vault key | — | — | — | — |
| CORS wildcard | — | — | — | — |

---

## REFERENCES

- OWASP Top 10 2021: https://owasp.org/Top10/
- Flutter Security Best Practices: https://docs.flutter.dev/security
- Firebase Security Rules: https://firebase.google.com/docs/rules
- Node.js Security Checklist: https://cheatsheetseries.owasp.org/cheatsheets/Nodejs_Security_Cheat_Sheet.html

---

**Last Updated**: 2026-07-19  
**Next Review**: Before production deployment  
**Contact**: Security team

**Status**: ⚠️ **NOT READY FOR PRODUCTION** - Fix P0 issues first.
