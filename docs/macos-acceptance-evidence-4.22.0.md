# Gitwo 4.22.0 acceptance evidence

Status: original fixture findings and MAC-010 retested successfully; real-application core runtime PASS, application-owned test coverage PARTIAL; not a release approval.

## Provenance

- Date: 2026-12-15. Operator-provided terminal transcripts from a real arm64
  Mac, using disposable Rails fixtures and a separate installation prefix.
- Tested candidate: `59e52db3f65f7d67fbdfda5ca10324277726b30d`.
- Targeted closeout regression source: `790047b5123d6903c206ee432e7c4c0aef1bc35d`.
  Installed runtime remained the pinned candidate; intervening changes were
  documentation, CI trigger cleanup and test harness corrections.
- Previous 4.21.0 baseline: `1ce021e1d55c4f0cb18cf53154244569f0a65dab`.
- [Candidate CI, attempt 2](https://github.com/gitwohq/gitwo-v2/actions/runs/49525248924/attempts/2):
  9/9 successful, including Linux/macOS upgrade and rollback and release packaging.
  The first attempt had a cancelled macOS job and skipped packaging.
- [Unpublished artifact](https://github.com/gitwohq/gitwo-v2/actions/runs/49525248924/artifacts/16877880730).
- Locally built archive SHA-256 reported by operator:
  `588ba67d50aaffa8d92561688aeb640f58180c1bf3a10907111ca76a8de2bf3c`.
  This is the local tar.gz digest, not the CI artifact ZIP digest.

## Environment

Earlier fixture acceptance used macOS 26.5 arm64, Ruby 3.3.14 via mise,
Rails 7.2.4, Bundler 4.1.1, PostgreSQL 18.7 client, Redis 8.10.3,
Docker 29.8.2 / Compose 5.5.0 via OrbStack, Portless 0.18.1 and direnv 2.38.2.
Versions are from the earlier lab inventory, not a fresh version probe
in every RC transcript. OrbStack occupied 443; shared proxy used 1355.

## On-device evidence for the candidate

| Check | Result | Evidence |
| --- | --- | --- |
| Upgrade / integrity | PASS | Local archive checksum OK; installed 4.22.0 over 4.21.0; previous install backed up |
| Existing configuration and worktrees | PASS | Valid config; main and both original feature branches preserved |
| Compose ENV | PASS | Correct dev/test database targets and ports 23000 / 23001; no credentials in URLs |
| Portless URL | PASS | Both printed HTTPS URLs contain :1355; no manual URL correction |
| Live Compose data | PASS | Original development rows compose-A / compose-B persisted separately |
| Native direnv test targets | PASS | Both test databases empty, correct database name and actual port |
| Frozen Bundler | PASS | Frozen mode reported; existing Gemfile.lock bytes unchanged |
| Independent service shutdown | PASS | First Compose project removed; second remains usable and retains its record; second then stopped |
| Opt-in native DB guard | PASS twice | Two separate disposable clones: dry-run, explicit apply and backup, idempotent reintegration, primary fallbacks, inactive linked checkout rejected, activated dev/test config resolved correctly |

The guard evidence verifies configuration resolution, not universal interception
of Rails or rejection of arbitrary stale/incorrect environment variables.
No writes to the primary database were required for these guard checks.
Existing projects must explicitly integrate the new guard.

## Finding disposition

| Finding | Candidate CI | Real-device RC |
| --- | --- | --- |
| MAC-001 Detached HEAD diagnostic | PASS | PASS |
| MAC-002 No-origin defaults | PASS | PASS |
| MAC-003 Resume diagnostic | PASS | PASS |
| MAC-004 Frozen Bundler | PASS | PASS |
| MAC-005 Native DB guard | PASS | PASS twice |
| MAC-006 Redis ownership diagnostic | PASS | PASS |
| MAC-007 Direct URL | PASS | PASS |
| MAC-008 Portless configurable port | PASS | PASS (printed URL and live verified HTTPS) |
| MAC-009 Compose ENV | PASS | PASS |

## Targeted closeout

The corrected freeform regression completed with PASS on real macOS:
detached HEAD rejection, no-origin creation, resume diagnostics, local YAML,
sequential worktrees, interactive PTY and explicit noninteractive stdin,
and both direct and Portless dry-run modes. Three test-only defects were
corrected: temporary-directory path aliases, environment-dependent proxy
defaults, and inherited terminal stdin.

Live native acceptance confirmed Portless 0.18.1 on port 1355 with a trusted
CA, doctor reporting zero failures and warnings, and verified HTTPS on the
reported workspace URL without manual correction. The supervised Rails
launcher and owned development Redis were running, and the test Redis was
reported stopped/unreachable, consistently across the status commands.
Direct-mode diagnostics reported http://127.0.0.1:12000. Shutdown stopped the
owned launcher and development Redis, leaving the shared proxy unchanged.

This live run covered the owned Redis case, not a new foreign-process
injection test. Direct URL reporting was verified, not a new direct-mode
HTTP probe. The status transcript reports one Git change in the existing
fixture; the diff was not supplied, so no claim of a clean checkout is made.

## Real-application follow-up (MAC-010)

Real Rails application acceptance reached both branch-based worktrees, but
provisioning stopped before Rails boot: the committed `.ruby-version` was
`ruby-3.4.4`, which the candidate incorrectly rejected. The original checkout
snapshot remained unchanged. The earlier missing committed schema snapshot
had been resolved by the operator. This is a runtime compatibility defect,
not evidence of database isolation failure.

The correction shares one exact MRI version parser between discovery and
runtime, accepts an optional `ruby-` prefix, rejects aliases and alternate
engines, and does not rewrite the application file. MAC-010 passed on the corrected
candidate in real-application provisioning. Prior fixture evidence applies
to the earlier pinned runtime. Final-head CI remains required.

## Real-application core runtime acceptance

Operator-provided V4 acceptance transcript, corrected candidate
`74738b5ccb64fa0311a91e87a076077f07f02cce`, on real macOS.
The runner verified 81 installed runtime files and passed the version-parser
regression, detected MRI 3.4.4, and verified runtime normalization without
rewriting the application file.

| Check | Result |
| --- | --- |
| Committed-source clone, discovery, local config, doctor | PASS |
| Two branch-based worktrees and full schema-only provisioning | PASS |
| Four distinct development/test databases and two PostgreSQL ports | PASS |
| Actual database connections; separate development marker writes and reads | PASS |
| Four separate managed Redis instances with isolated marker data | PASS |
| Independent Minitest probes | PASS: 1 run, 7 assertions per workspace, zero failures/errors/skips |
| Application-owned tests | NO_APPLICATION_TESTS: zero committed test/spec files in both worktrees |
| Two simultaneous Rails-only HTTPS servers | PASS: HTTP 200 for each |
| Managed Redis status and four responding ports | PASS |
| Direct URL reporting | PASS |
| Frontend diagnostic command | PASS; no browser or asset-watcher E2E claim |
| Independent shutdown, remaining workspace HTTPS and database read | PASS |
| Shared proxy PID unchanged | PASS |
| Tracked files, Gemfile.lock, original HEAD, diff hash and Git status | PASS |

All ten runner stages completed. The runner explicitly reported core runtime
and isolation PASS, overall PARTIAL (exit 2) because application-owned tests
were absent. The independent probes are not application regression coverage.
No seeds, jobs, existing application Compose integration, browser HMR or
production integrations were exercised. No full network/OS sandbox is claimed.

## Remaining gates

- Complete application-owned test coverage on a trusted existing Rails app
  with committed tests, disposable local data and reviewed integrations, or
  obtain explicit sign-off on the documented coverage limitation. Core
  real-application runtime acceptance has passed; overall result remains PARTIAL.
- Final CI for the exact post-closeout commit, review, PR, merge and explicit
  publication. Do not equate historical green checks with a changed head.

No personal paths, secrets, or private project identifiers are required in
this record. Raw operator transcripts are retained outside the repository.
