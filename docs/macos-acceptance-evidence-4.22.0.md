# Gitwo 4.22.0 acceptance evidence

Status: partial real-device sign-off; not a release approval.

## Provenance

- Date: 2026-12-15. Operator-provided terminal transcripts from a real arm64
  Mac, using disposable Rails fixtures and a separate installation prefix.
- Tested candidate: `59e52db3f65f7d67fbdfda5ca10324277726b30d`.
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
| MAC-001 Detached HEAD diagnostic | PASS | targeted retest pending |
| MAC-002 No-origin defaults | PASS | targeted retest pending |
| MAC-003 Resume diagnostic | PASS | targeted retest pending |
| MAC-004 Frozen Bundler | PASS | PASS |
| MAC-005 Native DB guard | PASS | PASS twice |
| MAC-006 Redis ownership diagnostic | PASS | targeted retest pending |
| MAC-007 Direct URL | PASS | targeted retest pending |
| MAC-008 Portless configurable port | PASS | printed URL PASS; live TLS/HTTP on RC pending |
| MAC-009 Compose ENV | PASS | PASS |

Earlier on-device fixture tests verified native and managed Compose isolation,
trusted HTTPS and independent shutdown, but used a manual port correction
before MAC-008. They are not a replacement for live RC HTTPS evidence.

## Remaining gates

- Targeted Mac diagnostics and live HTTPS at port 1355 without manual correction.
- Trusted existing Rails application acceptance with disposable local data and
  reviewed integrations; no production credentials, customer data or external
  job execution. The synthetic fixtures do not satisfy this gate.
- Final CI for the exact post-closeout commit, review, PR, merge and explicit
  publication. Do not equate historical green checks with a changed head.

No personal paths, secrets, or private project identifiers are required in
this record. Raw operator transcripts are retained outside the repository.
