\# PRODUCTION.md



Generic production-readiness framework for Flutter applications.



Purpose:



Catch important engineering, product, testing, security, privacy, platform,

monetization, operational, and release concerns even when the developer

does not already know to ask about them.



This is a BASELINE, not an exhaustive catalog.



Apply only domains relevant to actual project capabilities.



When a capability is not adequately covered, use the Production Discovery

Rule from AGENTS.md.



\---



\# 1. STATUS



TODO

PASS

FAIL

BLOCKED

N/A

UNVERIFIED



PASS requires evidence.



N/A requires a reason.



Do not manufacture PASS from code existence alone.



Version-sensitive requirements must be checked against current official

documentation.



\---



\# 2. RELEASE PRIORITIES



P0

Severe security/privacy/data-loss/money risk or fundamental release blocker.



P1

Required before production.



P2

Important quality/reliability improvement.



P3

Optional improvement.



\---



\# 3. CAPABILITY DISCOVERY



For each actual capability identify applicable concerns involving:



\- product behavior;

\- failure;

\- recovery;

\- testing;

\- security;

\- privacy;

\- data integrity;

\- concurrency;

\- lifecycle;

\- reliability;

\- performance;

\- accessibility;

\- platform behavior;

\- store requirements;

\- legal/content concerns;

\- monitoring;

\- operations;

\- rollback/recovery.



Record project-specific findings in PROJECT.md.



Do not assume absence from this document means absence of risk.



\---



\# 4. RELEASE GATE



Before production:



\- \[ ] Critical user journeys appropriately verified.

\- \[ ] P0 blockers resolved.

\- \[ ] P1 release blockers resolved.

\- \[ ] Production configuration verified.

\- \[ ] Appropriate automated checks pass.

\- \[ ] Required manual/device verification completed.

\- \[ ] Security reviewed.

\- \[ ] Privacy reviewed.

\- \[ ] Data integrity risks reviewed.

\- \[ ] Release artifact verified.

\- \[ ] Platform/store requirements verified.

\- \[ ] Monitoring/recovery strategy appropriate.

\- \[ ] Known limitations understood.



\---



\# 5. TEST STRATEGY



Testing should protect meaningful behavior.



Prioritize:

\- critical user journeys;

\- business rules;

\- important state transitions;

\- failure/recovery;

\- security;

\- privacy-sensitive behavior;

\- data integrity;

\- expensive regressions.



Avoid:

\- meaningless test-count goals;

\- coverage theater;

\- brittle implementation-detail tests;

\- tests for framework behavior.



Do not postpone all testing until project completion.



Do not automatically test every small UI change.



\---



\# 6. UNIT TESTING



Where valuable:



\- \[ ] Business rules protected.

\- \[ ] Important validation/parsing protected.

\- \[ ] Important calculations protected.

\- \[ ] Important state transitions protected.

\- \[ ] Data transformations protected.

\- \[ ] Failure/retry logic protected.

\- \[ ] Security-sensitive deterministic logic protected.

\- \[ ] Regression-prone stable logic protected.



\---



\# 7. WIDGET / COMPONENT TESTING



Where valuable:



\- \[ ] Important states render correctly.

\- \[ ] Meaningful interactions behave correctly.

\- \[ ] Important navigation behavior verified.

\- \[ ] Loading/error/empty behavior verified where useful.

\- \[ ] Tests avoid unnecessary widget-tree coupling.

\- \[ ] Tests protect user-visible behavior rather than implementation trivia.



\---



\# 8. INTEGRATION / JOURNEY TESTING



For critical journeys consider applicable:



\- \[ ] Successful path.

\- \[ ] Meaningful failure.

\- \[ ] Interruption.

\- \[ ] Cancellation.

\- \[ ] Retry.

\- \[ ] Recovery.

\- \[ ] Duplicate action.

\- \[ ] Persistence.

\- \[ ] Lifecycle.

\- \[ ] External service failure.

\- \[ ] Data consistency.

\- \[ ] Authentication/session transitions.



Not every journey requires every scenario.



Use risk.



\---



\# 9. MANUAL / EXPLORATORY QA



Before significant releases:



\- \[ ] Critical journeys exercised as a user.

\- \[ ] High-risk non-happy paths explored.

\- \[ ] Confusing/dead-end flows reviewed.

\- \[ ] Device-only behavior verified.

\- \[ ] Production/release build exercised where relevant.

\- \[ ] Expensive checks batched efficiently.



Automation does not prove good product UX.



\---



\# 10. STATIC QUALITY



\- \[ ] Static analysis passes appropriately.

\- \[ ] Important warnings reviewed.

\- \[ ] Debug behavior removed.

\- \[ ] Release TODO/FIXME reviewed.

\- \[ ] Placeholder UI/data reviewed.

\- \[ ] Sensitive logs removed.

\- \[ ] Critical errors not silently swallowed.

\- \[ ] Dead user-facing controls reviewed.



\---



\# 11. CI



Minimum useful CI should consider:



\- \[ ] Controlled Flutter/Dart version.

\- \[ ] Dependency resolution.

\- \[ ] Static analysis.

\- \[ ] Valuable automated tests.

\- \[ ] Build validation when justified.

\- \[ ] Failures visible.

\- \[ ] Secrets protected.

\- \[ ] CI remains maintainable for project size.



Do not create expensive CI theater.



\---



\# 12. CD / RELEASE AUTOMATION



Where appropriate:



\- \[ ] Release process repeatable.

\- \[ ] Versioning defined.

\- \[ ] Signing protected.

\- \[ ] Artifacts traceable.

\- \[ ] Environment selection controlled.

\- \[ ] Production deployment intentional.

\- \[ ] Rollout/halt process understood.

\- \[ ] Automation cannot casually publish unintended builds.



\---



\# 13. ENVIRONMENTS / CONFIGURATION



Where applicable:



\- \[ ] Development configuration separated.

\- \[ ] Test/staging separated when useful.

\- \[ ] Production configuration verified.

\- \[ ] Debug endpoints absent from production.

\- \[ ] Feature flags/defaults appropriate.

\- \[ ] Environment mistakes difficult to ship silently.

\- \[ ] Production identifiers verified.



\---



\# 14. SECRETS



\- \[ ] No privileged secrets committed.

\- \[ ] No privileged backend secret embedded in client.

\- \[ ] CI secrets protected.

\- \[ ] Signing credentials protected.

\- \[ ] Exposed secrets rotated.

\- \[ ] Repository history considered after leaks.

\- \[ ] Logs do not expose secrets.



Assume client-side code can be inspected by attackers.



\---



\# 15. AUTHENTICATION



If applicable:



\- \[ ] Signup/login behavior verified.

\- \[ ] Logout verified.

\- \[ ] Session/token lifecycle handled.

\- \[ ] Expiration handled.

\- \[ ] Refresh handled where relevant.

\- \[ ] Revocation handled where relevant.

\- \[ ] Recovery handled where relevant.

\- \[ ] Account switching handled if supported.

\- \[ ] Authentication failures safe.

\- \[ ] Credentials/tokens not unnecessarily logged.



\---



\# 16. AUTHORIZATION



If applicable:



\- \[ ] Authorization enforced at trusted boundary.

\- \[ ] Client UI is not treated as security boundary.

\- \[ ] Cross-user access prevented.

\- \[ ] Privileged actions protected.

\- \[ ] Least privilege applied.

\- \[ ] Unauthorized failures handled safely.



\---



\# 17. BACKEND / CLOUD



If applicable:



\- \[ ] Client input treated as untrusted.

\- \[ ] Authentication appropriate.

\- \[ ] Authorization enforced.

\- \[ ] Abuse controls considered.

\- \[ ] Rate limiting considered.

\- \[ ] Production/dev resources separated appropriately.

\- \[ ] Secrets protected.

\- \[ ] Failure behavior defined.

\- \[ ] Backup/recovery considered.

\- \[ ] Cost-abuse risks considered.

\- \[ ] Resource/security rules reviewed where applicable.



\---



\# 18. DATABASE / PERSISTENT DATA



If applicable:



\- \[ ] Data model reviewed.

\- \[ ] Constraints protect integrity where appropriate.

\- \[ ] Migrations tested.

\- \[ ] Upgrade path tested.

\- \[ ] Destructive migration risk reviewed.

\- \[ ] Concurrent updates considered.

\- \[ ] Corruption/failure recovery considered.

\- \[ ] Backup strategy appropriate.

\- \[ ] Restore strategy understood.

\- \[ ] Partial writes considered where relevant.



\---



\# 19. LOCAL STORAGE



If applicable:



\- \[ ] Sensitive data stored appropriately.

\- \[ ] Cache and durable data distinguished.

\- \[ ] Cleanup strategy exists.

\- \[ ] Corrupted data handled.

\- \[ ] Upgrade/migration handled.

\- \[ ] Logout/account switching handles data correctly.

\- \[ ] Storage growth bounded where relevant.



\---



\# 20. NETWORKING



If applicable:



\- \[ ] Secure transport used.

\- \[ ] TLS errors not bypassed.

\- \[ ] Timeouts defined.

\- \[ ] Retry bounded.

\- \[ ] Offline behavior intentional.

\- \[ ] Server failures handled.

\- \[ ] Cancellation handled where relevant.

\- \[ ] Large transfers handled safely.

\- \[ ] Sensitive network data not logged.

\- \[ ] Connectivity changes considered where relevant.



\---



\# 21. INPUT / EXTERNAL DATA



\- \[ ] External input treated as untrusted.

\- \[ ] Invalid/malformed data handled.

\- \[ ] Security-sensitive validation occurs at trusted boundary.

\- \[ ] Unexpected server/SDK responses handled.

\- \[ ] User-controlled URLs/paths/content handled safely where relevant.

\- \[ ] Untrusted structured data parsed safely.



\---



\# 22. FILES / MEDIA / STORAGE ACCESS



If applicable:



\- \[ ] Paths handled safely.

\- \[ ] Names handled safely.

\- \[ ] File collisions handled.

\- \[ ] Partial operations handled.

\- \[ ] Cancellation handled.

\- \[ ] Insufficient storage handled.

\- \[ ] Temporary files cleaned.

\- \[ ] Untrusted files not executed.

\- \[ ] Large files avoid unnecessary memory risk.

\- \[ ] User deletion behavior predictable.

\- \[ ] File lifecycle understood.



\---



\# 23. PERMISSIONS



For every requested platform permission:



\- \[ ] Actual feature requires it.

\- \[ ] Least privilege used.

\- \[ ] Requested at appropriate time.

\- \[ ] Denial handled.

\- \[ ] Permanent denial handled where relevant.

\- \[ ] Optional denial does not unnecessarily break app.

\- \[ ] Unused permissions removed.

\- \[ ] User explanation accurate.

\- \[ ] Current platform/store requirements verified.



\---



\# 24. PLATFORM COMPONENTS



If applicable review:



\- activities;

\- services;

\- receivers;

\- providers;

\- intents;

\- URL schemes;

\- app links;

\- deep links;

\- background workers;

\- extensions.



Verify:



\- \[ ] Exposure/export rules intentional.

\- \[ ] External input validated.

\- \[ ] Lifecycle understood.

\- \[ ] Current platform restrictions verified.



\---



\# 25. BACKGROUND WORK



If applicable:



\- \[ ] Current platform execution limits understood.

\- \[ ] Lifecycle behavior verified.

\- \[ ] Cancellation handled.

\- \[ ] Retry bounded.

\- \[ ] Harmful duplicate work prevented.

\- \[ ] Persistence/recovery appropriate.

\- \[ ] Battery/resource impact acceptable.

\- \[ ] User expectations clear.

\- \[ ] Foreground requirements handled where applicable.



\---



\# 26. NOTIFICATIONS / PUSH



If applicable:



\- \[ ] Permission flow handled.

\- \[ ] Token lifecycle handled.

\- \[ ] Invalid/expired tokens handled.

\- \[ ] Notification tap behavior verified.

\- \[ ] Deep-link destination safe.

\- \[ ] Duplicate notifications considered.

\- \[ ] Sensitive content exposure considered.

\- \[ ] Opt-out/settings appropriate.

\- \[ ] Foreground/background/terminated behavior considered.

\- \[ ] Current platform requirements verified.



\---



\# 27. DEEP LINKS / APP LINKS



If applicable:



\- \[ ] Links validated.

\- \[ ] Crafted links cannot bypass authorization.

\- \[ ] Missing/invalid parameters handled.

\- \[ ] Authentication state handled.

\- \[ ] Navigation stack sensible.

\- \[ ] Cold/warm start behavior verified.

\- \[ ] Unsupported destinations fail safely.



\---



\# 28. WEBVIEW / EMBEDDED WEB CONTENT



If applicable:



\- \[ ] Untrusted content treated as untrusted.

\- \[ ] Navigation controlled appropriately.

\- \[ ] Dangerous bridges avoided.

\- \[ ] File/content access reviewed.

\- \[ ] External links handled intentionally.

\- \[ ] Authentication/session implications reviewed.

\- \[ ] TLS errors not bypassed.

\- \[ ] Current platform security guidance verified.



\---



\# 29. CAMERA / MICROPHONE / LOCATION / SENSORS



If applicable:



\- \[ ] Permission justified.

\- \[ ] Permission timing appropriate.

\- \[ ] Denial handled.

\- \[ ] Background access justified where relevant.

\- \[ ] Privacy disclosure accurate.

\- \[ ] Resource lifecycle handled.

\- \[ ] Sensitive data minimized.

\- \[ ] Platform/store restrictions verified.



\---



\# 30. ADVERTISING



If applicable:



\- \[ ] Provider/SDK reviewed.

\- \[ ] Test ads used during development.

\- \[ ] Production identifiers correct.

\- \[ ] Loading/no-fill/failure handled.

\- \[ ] Placement avoids accidental interaction.

\- \[ ] Ads do not obstruct critical UX.

\- \[ ] Consent requirements reviewed.

\- \[ ] Privacy disclosures accurate.

\- \[ ] Data Safety/store declarations accurate.

\- \[ ] Target-audience restrictions reviewed.

\- \[ ] Child-directed implications reviewed where applicable.

\- \[ ] Current provider/store policies verified.



\---



\# 31. PURCHASES / PAYMENTS / SUBSCRIPTIONS



If applicable:



\- \[ ] Current platform/payment rules verified.

\- \[ ] Correct billing mechanism used.

\- \[ ] Products configured correctly.

\- \[ ] Test purchases verified.

\- \[ ] Success handled.

\- \[ ] Failure handled.

\- \[ ] Cancellation handled.

\- \[ ] Pending state handled.

\- \[ ] Acknowledgement/consumption handled where applicable.

\- \[ ] Restore/recovery handled.

\- \[ ] Refund/revocation handled.

\- \[ ] Subscription expiration handled.

\- \[ ] Subscription cancellation handled.

\- \[ ] Entitlement not trusted solely to easily forged client state.

\- \[ ] Server verification evaluated where appropriate.

\- \[ ] Duplicate delivery prevented.

\- \[ ] Account/device changes considered.

\- \[ ] Pricing/disclosures accurate.

\- \[ ] Privacy/store declarations updated.



\---



\# 32. ANALYTICS / ATTRIBUTION



If applicable:



\- \[ ] Collection has product purpose.

\- \[ ] Sensitive data excluded/minimized.

\- \[ ] Event schema intentional.

\- \[ ] Debug data separated where practical.

\- \[ ] Consent/privacy requirements reviewed.

\- \[ ] Data Safety/store declarations accurate.

\- \[ ] Third-party SDK behavior understood.

\- \[ ] User identity linkage intentional.



\---



\# 33. CRASH / ERROR MONITORING



\- \[ ] Monitoring decision made.

\- \[ ] Production errors traceable to version.

\- \[ ] Sensitive data excluded.

\- \[ ] Symbolication/deobfuscation handled if needed.

\- \[ ] Important non-fatal failures observable where useful.

\- \[ ] Serious reports have a response process.



\---



\# 34. LOGGING



\- \[ ] Log levels appropriate.

\- \[ ] Secrets absent.

\- \[ ] Sensitive user data minimized.

\- \[ ] Production noise controlled.

\- \[ ] Logs useful for diagnosis.

\- \[ ] Debug-only logs not accidentally relied upon for product behavior.



\---



\# 35. REMOTE CONFIG / FEATURE FLAGS / EXPERIMENTS



If applicable:



\- \[ ] Safe defaults exist.

\- \[ ] Missing/invalid configuration handled.

\- \[ ] Rollout behavior understood.

\- \[ ] Security decisions do not rely on client flags.

\- \[ ] Removed flags eventually cleaned.

\- \[ ] Emergency disable strategy considered.

\- \[ ] Experiments do not create unsafe/inconsistent states.

\- \[ ] Analytics/privacy implications reviewed.



\---



\# 36. RELIABILITY / RECOVERY



\- \[ ] Critical operations expose understandable states.

\- \[ ] Loading cannot remain stuck indefinitely.

\- \[ ] Failure has sensible recovery.

\- \[ ] Duplicate actions handled.

\- \[ ] Restart/resume behavior reasonable.

\- \[ ] Partial state handled.

\- \[ ] Irreversible operations appropriately protected.

\- \[ ] User understands meaningful failure.

\- \[ ] Retry does not create unintended duplicate effects.



\---



\# 37. CONCURRENCY / RACE CONDITIONS



Where relevant:



\- \[ ] Duplicate submissions considered.

\- \[ ] Simultaneous operations considered.

\- \[ ] Older state cannot casually overwrite newer state.

\- \[ ] Cancellation races handled.

\- \[ ] Background/foreground overlap considered.

\- \[ ] Important server operations consider idempotency.

\- \[ ] Multi-device/account concurrency considered where relevant.



\---



\# 38. PERFORMANCE



Review relevant areas:



\- startup;

\- rendering;

\- scrolling/lists;

\- images;

\- media;

\- networking;

\- storage;

\- database;

\- background work;

\- memory;

\- battery;

\- rebuild frequency.



Verify:



\- \[ ] Critical journeys responsive.

\- \[ ] Obvious jank investigated.

\- \[ ] Large resources handled efficiently.

\- \[ ] Controllers/resources disposed.

\- \[ ] Heavy work avoids blocking UI.

\- \[ ] Memory growth/leaks considered.

\- \[ ] Optimize based on evidence.



\---



\# 39. ACCESSIBILITY



\- \[ ] Important controls accessible.

\- \[ ] Contrast usable.

\- \[ ] Text scaling considered.

\- \[ ] Touch targets practical.

\- \[ ] Semantics meaningful.

\- \[ ] Critical state not communicated by color alone.

\- \[ ] Focus/navigation sensible where applicable.

\- \[ ] Reduced motion considered where relevant.



\---



\# 40. LOCALIZATION / INTERNATIONALIZATION



If applicable:



\- \[ ] User-visible strings handled appropriately.

\- \[ ] Long translations handled.

\- \[ ] RTL considered if supported.

\- \[ ] Dates/times localized.

\- \[ ] Numbers localized.

\- \[ ] Currency handled correctly.

\- \[ ] Time zones handled where relevant.

\- \[ ] Locale-specific assumptions avoided.

\- \[ ] Pluralization handled where applicable.



\---



\# 41. TIME / DATE / TIME ZONES



If applicable:



\- \[ ] UTC/local boundaries deliberate.

\- \[ ] DST considered.

\- \[ ] Device-clock assumptions reviewed.

\- \[ ] Server timestamps used where integrity/security requires.

\- \[ ] Formatting separated from stored representation.

\- \[ ] Expiration/scheduling behavior verified.



\---



\# 42. PRIVACY / DATA INVENTORY



For relevant data identify:



\- what is collected;

\- why;

\- where stored;

\- who receives it;

\- retention;

\- deletion.



Verify:



\- \[ ] Collection minimized.

\- \[ ] Privacy policy matches actual behavior.

\- \[ ] Third-party SDK collection understood.

\- \[ ] Analytics included in inventory.

\- \[ ] Ads included in inventory.

\- \[ ] Crash tools included in inventory.

\- \[ ] Sensitive logging minimized.

\- \[ ] Consent/notice handled where required.

\- \[ ] Data deletion handled where applicable.

\- \[ ] Store privacy declarations accurate.



\---



\# 43. ACCOUNT LIFECYCLE



If accounts exist:



\- \[ ] Signup verified.

\- \[ ] Login verified.

\- \[ ] Logout verified.

\- \[ ] Recovery handled where applicable.

\- \[ ] Account switching handled if supported.

\- \[ ] Account deletion handled where required.

\- \[ ] Local data after logout/deletion handled.

\- \[ ] Backend deletion/retention understood.

\- \[ ] Reauthentication handled for sensitive actions where appropriate.



\---



\# 44. DEPENDENCIES / SUPPLY CHAIN



\- \[ ] Dependencies justified.

\- \[ ] Unused dependencies reviewed.

\- \[ ] Maintenance status reasonable.

\- \[ ] Known vulnerabilities reviewed.

\- \[ ] Native behavior/permissions understood.

\- \[ ] Licenses reviewed where relevant.

\- \[ ] Version upgrades deliberate.

\- \[ ] Critical abandoned dependencies have a plan.

\- \[ ] Dependency sources trusted.



\---



\# 45. BUILD REPRODUCIBILITY



\- \[ ] Flutter/Dart versions known.

\- \[ ] Dependency versions controlled appropriately.

\- \[ ] Required generation process known.

\- \[ ] Build does not depend on undocumented local state.

\- \[ ] CI/release environment can reproduce artifact.

\- \[ ] Environment-specific configuration controlled.



\---



\# 46. APP LIFECYCLE



Where relevant verify:



\- \[ ] Cold start.

\- \[ ] Warm start.

\- \[ ] Background.

\- \[ ] Foreground.

\- \[ ] Termination.

\- \[ ] Restoration.

\- \[ ] Interrupted operation.

\- \[ ] Low-memory/resource recreation.

\- \[ ] State restoration behavior.



\---



\# 47. INSTALL / UPDATE / REINSTALL



Where applicable:



\- \[ ] Fresh install works.

\- \[ ] Upgrade from supported prior version works.

\- \[ ] Migrations work.

\- \[ ] Persisted state survives appropriately.

\- \[ ] Reinstall behavior understood.

\- \[ ] Account/session restoration appropriate.

\- \[ ] Old configuration/cache does not corrupt new version.



\---



\# 48. DEVICE / OS COMPATIBILITY



\- \[ ] Minimum supported OS verified.

\- \[ ] Current target requirements verified.

\- \[ ] Representative devices tested.

\- \[ ] Small/large screens considered.

\- \[ ] Platform-specific behavior reviewed.

\- \[ ] Unsupported capabilities fail gracefully.

\- \[ ] OEM/device-specific risk considered when relevant.



\---



\# 49. BACKUP / RESTORE / SYNC



If applicable:



\- \[ ] Backup need determined.

\- \[ ] Platform backup behavior understood.

\- \[ ] Backend backup appropriate.

\- \[ ] Restore procedure understood.

\- \[ ] Sensitive-data backup implications reviewed.

\- \[ ] Sync conflict behavior defined.

\- \[ ] Offline/online reconciliation considered.

\- \[ ] Data loss/duplication scenarios considered.



\---



\# 50. USER-GENERATED / EXTERNAL CONTENT



If applicable:



\- \[ ] Untrusted content handled safely.

\- \[ ] Abuse/moderation requirements considered.

\- \[ ] Reporting/blocking considered where relevant.

\- \[ ] Content ownership/licensing considered.

\- \[ ] Illegal/prohibited content implications considered.

\- \[ ] External URLs/media handled safely.

\- \[ ] Store policy implications reviewed.



\---



\# 51. LEGAL / CONTENT / LICENSING



Where applicable:



\- \[ ] App identity/affiliation truthful.

\- \[ ] Assets licensed/permitted.

\- \[ ] Fonts licensed.

\- \[ ] Third-party notices handled.

\- \[ ] Package/SDK licenses reviewed where needed.

\- \[ ] User-generated/external content risks considered.

\- \[ ] Relevant service terms reviewed.

\- \[ ] Copyright/content risks considered.

\- \[ ] Store claims match actual functionality.



Do not invent legal certainty.



Escalate uncertainty when professional/legal review is appropriate.



\---



\# 52. RELEASE CONFIGURATION



\- \[ ] Application/package ID correct.

\- \[ ] App name correct.

\- \[ ] Version correct.

\- \[ ] Build number/version code correct.

\- \[ ] Signing correct.

\- \[ ] Production environment correct.

\- \[ ] Debug tools absent.

\- \[ ] Release logging appropriate.

\- \[ ] Release artifact builds.

\- \[ ] Release artifact installs.

\- \[ ] App icon correct.

\- \[ ] Startup/splash assets correct.

\- \[ ] Required metadata correct.

\- \[ ] Obfuscation/minification deliberate.

\- \[ ] Monitoring compatible with release build.



\---



\# 53. STORE READINESS



For target stores verify CURRENT official requirements.



Potential domains:



\- target OS/API requirements;

\- artifact format;

\- signing;

\- listing metadata;

\- screenshots;

\- graphics;

\- descriptions;

\- privacy policy;

\- data/privacy declarations;

\- content rating;

\- ads declaration;

\- target audience;

\- sensitive permissions;

\- account deletion;

\- payments;

\- subscriptions;

\- testing tracks;

\- distribution regions;

\- policy declarations;

\- developer/account verification;

\- current submission requirements.



Do NOT hardcode changing store rules as permanent truth.



\---



\# 54. INTERNAL / PRE-RELEASE TESTING



\- \[ ] Release build distributed appropriately.

\- \[ ] Fresh install verified.

\- \[ ] Upgrade verified where relevant.

\- \[ ] Critical journeys verified.

\- \[ ] Production-like configuration verified.

\- \[ ] Monitoring verified if used.

\- \[ ] Tester feedback recorded.

\- \[ ] Release blockers tracked.

\- \[ ] Device/platform coverage appropriate for risk.



\---



\# 55. ROLLOUT



\- \[ ] Release notes prepared.

\- \[ ] Rollout strategy chosen.

\- \[ ] Staged rollout considered.

\- \[ ] Halt procedure understood.

\- \[ ] Monitoring planned.

\- \[ ] Backend compatibility considered.

\- \[ ] Severe regression response defined.

\- \[ ] Feature-flag rollback considered where available.



\---



\# 56. ROLLBACK / HOTFIX / INCIDENT RESPONSE



\- \[ ] Rollout can be halted where platform permits.

\- \[ ] Hotfix process understood.

\- \[ ] Backend rollback understood.

\- \[ ] Migration recovery considered.

\- \[ ] Critical incident response path exists.

\- \[ ] Data-loss response understood where applicable.

\- \[ ] Credential/secret compromise response understood.

\- \[ ] User communication considered for severe incidents.



\---



\# 57. POST-RELEASE



\- \[ ] Crashes monitored.

\- \[ ] Serious errors monitored.

\- \[ ] User feedback reviewed.

\- \[ ] Reproducible defects tracked.

\- \[ ] Severe regressions prioritized.

\- \[ ] Performance regressions monitored where useful.

\- \[ ] Platform/dependency changes periodically reviewed.

\- \[ ] Production review repeated for significant releases.



\---



\# 58. PRODUCTION AUDIT PROCEDURE



When performing a full production audit:



1\. Do not immediately fix everything.

2\. Identify actual project capabilities.

3\. Map capabilities to relevant domains.

4\. Apply relevant checklist sections.

5\. Perform Production Discovery for gaps.

6\. Mark reviewed items:

&#x20;  PASS

&#x20;  FAIL

&#x20;  BLOCKED

&#x20;  N/A

&#x20;  UNVERIFIED

7\. Explain N/A.

8\. Verify version-sensitive requirements using current official sources.

9\. Prioritize findings:

&#x20;  P0

&#x20;  P1

&#x20;  P2

&#x20;  P3

10\. Record project-specific findings in PROJECT.md.

11\. Convert P0/P1 findings into focused executable tasks.

12\. Report unreviewed or unverifiable areas.

13\. Stop before broad implementation unless explicitly requested.



The goal is reliable release knowledge, not checklist theater.

