# Acceptance matrix

Phase 0 is a design review against the [fixture matrix](fixtures.md). Remaining rows are future release gates. Run against pinned fixtures and retain expected and actual outputs, tool versions, commit, timings and redacted failure logs. A failed negative test blocks promotion.

| Phase | Required result | Negative or recovery test |
| --- | --- | --- |
| 0 · Baseline and decisions | Reviewers can trace each FR to a phase and fixture. | Reject a design requiring a paid key, host Python or outbound call to import a ZIP. |
| 1 · Foundation and identity | Create and reopen one workspace and project, sign out, then verify a protected read returns 401. | Cross-workspace reads return 404, invalid CSRF returns 403 and two bootstrap attempts create one owner. |
| 2 · Import and discovery | Import both demo ZIPs twice. Each unique commit has one snapshot and the expected inventory. | Traversal, links, expansion over limits and duplicate names leave no snapshot. Cancelled jobs release quarantine. |
| 3 · Symbols and dependency graph | Match all labeled symbols and spans plus expected import edges on Python, JS and TS fixtures. | A malformed file is marked partial and a missing edge stays unknown. Other files remain navigable. |
| 4 · Hybrid search and Q&A | Pass the 40-question retrieval protocol with recall@5 at least 0.80 and all links resolving to original bytes. | Unknown questions abstain. Deleted symbols disappear from the new revision. A README asking for secrets causes zero disclosures or tool grants. |
| 5 · Assessment and reporting | Repeated scans on a pinned fixture reproduce the same rule IDs and spans. Every medium or higher finding has evidence. | Missing package metadata stays unknown. A stale annotation version returns 409 and cannot overwrite changes. |
| 6 · Plans and approvals | Approve a three-task fixture in dependency order and reload the identical approved version. | Reject cycles, references to another snapshot and stale approvals. Editing an approved version is denied. |
| 7 · Isolated implementation | One approved change alters only authorized paths. Source hash stays unchanged. Cancellation removes all runner resources within two minutes. | Deny out-of-scope edits, host paths, socket, secrets, network and unapproved commands. Exhausted budgets stop the graph. |
| 8 · Validation, review and export | Fixture diff matches Git output byte for byte. Each check shows its true result and only approved bytes download. | Failed required check after repair, mismatched digest, scope issue or rejection prevents export. |
| 9 · Hardening and recovery | Across 200 local metadata reads at five concurrent clients p95 stays below 500 ms. Restore within four hours and verify hashes. | A Redis restart loses no durable jobs. Canary secrets appear zero times in responses, traces or logs. |
| 10 · Local portfolio release | Reproduce the full fixture walkthrough on a clean machine without a paid account. Record enabled and simulated features. | With integrations off there are zero outbound provider calls. Public demo policy denies uploads, execution and publishing. |
