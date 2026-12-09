# PBUX-025 durable metadata recovery

Approved scope: repair file-mutation metadata recovery, including app restart.
No feature removal, unrelated audit, dependency addition, commit or broad build.

## Contract
- Persist a prepared operation in a private SQLite journal before filesystem work.
- Persist the exact returned outcome before DAO/playlist propagation; clear only
  after both durable stores and the in-memory projection settle.
- Serialize operations; reject duplicate in-flight source operations.
- Retry committed journal entries performs metadata work only. A reconstructed
  coordinator replays the same entries; no path-existence-based rename inference.
- Prepared rename/move/restore with missing source is uncertain: keep the journal
  and show generic recovery warning, never repeat destructive filesystem work.
  Prepared entries with an existing source can be abandoned without touching
  either file. Prepared delete with confirmed absence may finish metadata only.
- SQLite journal write failure before mutation leaves files untouched. Failure
  after FS commit retains the known result in memory until journal retry; crash
  in that acknowledgement gap stays explicitly uncertain, not false success.
- Startup replay runs before UI. A global, localized retry banner reports a
  pending/uncertain recovery without showing private paths or Vault names.

## Implementation sequence
1. Regression: real temporary rename/delete, throw during DAO or playlist save,
   reconstruct coordinator and retry; expect one FS action and repaired stores.
   Also cover journal rejection, clear rejection, duplicate action, uncertainty.
2. Add `FileMutationJournal` and SQLite implementation in
   `lib/services/file_mutation_journal.dart`; record fields are source key,
   operation, requested destination, committed bool and exact result path.
3. Update `file_mutation_coordinator.dart`: constructor injection for journal,
   `recoverPending()`, serialized prepare/execute/record/propagate/clear protocol.
   Existing mutations keep their signatures; replay never calls FS operations.
4. Replay through the existing startup ProviderContainer. Add generic recovery
   status/banner and Retry in MainShell. Keep Files refresh/list metadata consumers
   consistent when replay succeeds; no success feedback before recovery settles.
5. Verify focused journal/coordinator tests, Flow006 path propagation, playlist
   mutation and no-clobber regressions; targeted analysis and scoped diff check.
   Update PROJECT and current handoff only with actual results/limitations.
