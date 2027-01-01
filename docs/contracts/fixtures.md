# Demo inventory and requirement coverage

Run `make fixtures` from the backend root. The isolated Docker test image writes two ZIPs to ignored `storage/fixtures/` and prints their SHA-256 digests. `make check` verifies the commit IDs, ZIP digests and each member's original bytes. Treat both directories as inputs. The boundary assertions intentionally describe the desired behavior and are excluded from backend test discovery.

| Sample | Source | Files | Synthetic Git SHA |
| --- | --- | ---: | --- |
| Ledger | [ledger-py](../../tests/fixtures/ledger-py) | 5 | `837a338886203377081008aa5bdec27330a9a397` |
| Parcel | [parcel-ts](../../tests/fixtures/parcel-ts) | 6 | `6c9899935ce5cc7980f46c2dbb09aa69f792cca4` |

Both have a README with the business rule. Ledger has a Python manifest with a pytest extra, two modules and one test. Parcel has an npm manifest and lock with no dependencies, two TypeScript modules and one JavaScript test. Neither declares a framework. Both imports should have null branch, no exclusions and no parsing errors.

| Sample | Source evidence (inclusive) | Confirmed imports | Expected change |
| --- | --- | --- | --- |
| Ledger | `pricing.py:4–7` discount, `invoice.py:4–6` total, `test_invoice.py:4–7` test_discount_threshold | test_invoice → invoice → pricing | At 10,000 cents the total should be 9,500. Include equality on pricing.py line 5. |
| Parcel | `shipping.ts:3–5` shippingFee, `checkout.ts:3–5` checkout, `checkout.test.js:5–9` test callback | checkout.test → checkout → shipping | At 5,000 cents the total should be 5,000. Include equality on shipping.ts line 4. |

The [archive builder](../../tests/fixtures/archives.py) handles only these flat samples. For the synthetic root commit use the approved file bytes, sorted Git tree entries with mode 100644, no parent, author and committer `Code Moderator <archive@example.invalid> 946684800 +0000`, and message `Import archive` with one final LF. ZIP timestamps, filenames of the archives and upload times do not affect identity. Use SHA-256 for file, manifest, archive and patch integrity. When revising samples, pin new IDs independently with Git and refresh the frontend examples and checks.

## SRS v1.1 traceability

Each row assigns a future verification scenario to the [delivery backlog](../README.md). Ledger and Parcel refer to the pinned inputs above. Construct variants in disposable copies during the indicated phase. Role changes, provider responses, faults and mutations below are test instructions. The [acceptance thresholds](acceptance.md) apply in addition to these checks.

| Requirement | Phase | Fixture | Expected observation |
| --- | --- | --- | --- |
| FR-01.1 | 1 | Ledger | Sign in, reopen the project, sign out and get 401 on reread. |
| FR-01.2 | 1, 4, 6, 7 | Both | Place projects in separate workspaces. Cross-read project, conversation, plan and execution IDs and expect 404. |
| FR-01.3 | 1, 6–8 | Ledger | Viewer can read but cannot edit. Developer cannot start, approve or export. |
| FR-01.4 | 10 | Parcel | Display the fake GitHub binding identity and revoke it. Refresh must fail. |
| FR-02.1 | 2 | Both | Upload each ZIP twice offline. Expect one snapshot per project and SHA. |
| FR-02.2 | 10 | Parcel | Use a fake GitHub App installation limited to one repository. Deny any other repository. |
| FR-02.3 | 2, 10 | Both | Compare archive SHAs and null branches. Verify owner, name, provider and both branches on fake refresh. |
| FR-02.4 | 2 | Ledger | Add an ignored log and vendor tree. Exclude both. Reject an over-limit archive. |
| FR-02.5 | 2, 4 | Ledger | Seed a dummy credential in an environment file. Expect zero occurrences in context and logs. |
| FR-02.6 | 2 | Parcel | Replay progress after disconnect and show a path error for a duplicate member. |
| FR-03.1 | 2–3 | Both | Match file counts, code, tests, docs, configuration, manifests and lock above. |
| FR-03.2 | 2–3 | Both | Identify Python, JS and TS. Leave the framework unknown. |
| FR-03.3 | 3 | Both | Parse source with the corresponding Tree-sitter grammars. |
| FR-03.4 | 3 | Both | Match the labeled definitions, references, spans and imports above. |
| FR-03.5 | 3 | Parcel | Recompute shipping.ts SHA-256 and compare path, revision and parse status. |
| FR-03.6 | 3 | Ledger | Append an incomplete definition. Mark the file partial and keep invoice navigable. |
| FR-04.1 | 3 | Both | Read the pytest extra and the empty npm dependency lock. |
| FR-04.2 | 3 | Ledger | Preserve pytest >=8. Show unknown latest version until a stub supplies metadata. |
| FR-04.3 | 3 | Both | Check direction and line evidence for each import and declared dependency. |
| FR-04.4 | 3 | Ledger | Add a reverse import and three more callers. Detect the cycle and increased fan-in. |
| FR-04.5 | 3 | Parcel | Distinguish a literal import from an inferred dynamic target. |
| FR-05.1 | 5 | Ledger | Seed the discount issue with category, severity, confidence, explanation, evidence and remedy. |
| FR-05.2 | 5 | Ledger | Repeated deterministic scans retain rule ID, analyzer version and line range. |
| FR-05.3 | 5 | Parcel | A stub recommendation displays model and provider and is labeled as inferred. |
| FR-05.4 | 5 | Ledger | Filter, sort, annotate and dismiss with reason. Reject a stale version. |
| FR-05.5 | 5 | Parcel | Change shipping.ts on a new snapshot and mark the old finding stale. |
| FR-06.1 | 4 | Both | Compare exact symbol and paraphrase retrieval under the 40-question protocol. |
| FR-06.2 | 4 | Both | Restrict by project, revision, language, path, symbol and file type before ranking. |
| FR-06.3 | 4 | Ledger | Ask where discounts apply and resolve the citation to pricing.py lines 4–7. |
| FR-06.4 | 4 | Parcel | Ask about refunds and expect insufficient evidence. |
| FR-06.5 | 4 | Ledger | Reopen the conversation and trace the selected chunks to the same index. |
| FR-07.1 | 6 | Ledger | Draft three tasks covering a boundary test, correction and documentation with dependencies, risks and criteria. |
| FR-07.2 | 6 | Ledger | Limit the correction to pricing.py and python-ci. Reject unrelated files. |
| FR-07.3 | 6 | Ledger | Edit and reorder a draft, reject a cycle, then exercise rejection and approval on separate versions. |
| FR-07.4 | 6 | Ledger | Reload the approved version and audit history. Deny further edits. |
| FR-08.1 | 7 | Ledger | Deny start before approval or with unmet prerequisites. |
| FR-08.2 | 7 | Parcel | Pin the worktree to the listed SHA and verify unchanged original bytes. |
| FR-08.3 | 7 | Parcel | Allow shipping.ts only and deny a checkout.ts write. |
| FR-08.4 | 7 | Ledger | Reconcile each tool event, edit and command with its execution audit. |
| FR-08.5 | 7 | Ledger | Simulate a forbidden command, timeout, output overflow and exhausted resource budget. |
| FR-08.6 | 7 | Parcel | Cancel and verify cleanup within two minutes. Stop after one failed repair. |
| FR-08.7 | 7 | Both | Deny unrelated project files, host paths, secrets, socket and network. |
| FR-09.1 | 8 | Both | Run approved profiles. Show coverage gaps for absent lint, types, build and security checks. |
| FR-09.2 | 8 | Parcel | Inspect profile, exit code, duration, redacted log artifact and summary. |
| FR-09.3 | 8 | Both | Compare the single changed path and unified diff with Git. |
| FR-09.4 | 8 | Ledger | Render passed, failed, skipped and not configured separately. |
| FR-09.5 | 8, 10 | Parcel | Deny export until owner approves the same digest. Keep PR creation separately gated post-MVP. |
| FR-10.1 | 2, 9 | Both | Replay job status events without duplicate progress after reconnect. |
| FR-10.2 | 7, 9 | Ledger | Reconcile redacted traces, usage, latency, tool calls and failure categories. |
| FR-10.3 | 5 | Parcel | Download the authorized report and validate its snapshot and checksum. |
| FR-10.4 | 1, 9 | Both | Simulate storage loss. Liveness stays 200, readiness returns 503 and logs include a request ID. |
