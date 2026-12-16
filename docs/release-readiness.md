# GitWO runtime integration - release evidence

This integration consolidates process supervision from #21, frontend
readiness diagnostics from #22, and reviewed workflow action pins
from Dependabot #2, #3 and #4 into a single release candidate.

## Delivered

- Opt-in `gitwo up --detach --json` for Rails, Foreman and compatible
  `bin/dev` launchers. A private process group, session identity and
  process-start fingerprint protect `gitwo down` from foreign PIDs.
- `gitwo status --check-frontend --json` checks independent frontend
  pipelines. Importmap requires no bundler, watcher build artifacts are
  observed without reading source, and explicit local frontend endpoints
  can be probed over HTTP and a WebSocket handshake.
- Cross-platform regression suites and native/Compose/Portless Rails E2E,
  with installer checksums protecting shipped files.
- Pinned updates for actions/checkout, actions/setup-node, jdx/mise-action
  applied to the current full workflow, not an outdated Dependabot base.

## Evidence is not full readiness

| Observation | What it proves | What remains unverified |
| --- | --- | --- |
| Supervisor `starting` | Owner/session initialized | HTTP and frontend health |
| Rails HTTP status | Loopback/Portless HTTP response | User flows |
| Watcher `artifacts_observed` | Generated file exists | Current build freshness |
| WebSocket `transport_verified` | RFC6455 handshake succeeded | Actual browser HMR events |
| Importmap `not_applicable` | No bundler is necessary | App behavior |

## Explicit limits

Detached Overmind/tmux and arbitrary daemonizing `bin/dev` scripts are
not owned by this version's process-group adapter. Existing application
Compose/Dev Containers remain discovery-only (#17). Full HMR event
verification, initial build freshness and multiple active frontend server
mapping remain tracked in #19. Remote/tunnel exposure is never automatic.

## Merge gate

Only merge after complete green CI on the combined commit: static checks,
Linux/macOS regression and installer, Rails/PostgreSQL, managed Compose,
macOS Portless HTTPS, Rails 8.1 native/Compose E2E, and release packaging. Do not treat
cancelled, hanging, or skipped checks as success.

## 4.22.0 release candidate

The MAC-001 through MAC-009 integration commit
`61fbbc34b0edf2673522ba8c80db9dd281cbab12` completed all eight jobs in
[CI run 49437128087](https://github.com/gitwohq/gitwo-v2/actions/runs/49437128087).
That evidence applies to that commit, not to future release preparation changes.

Real macOS fixture acceptance demonstrated native and OrbStack Compose
PostgreSQL/Redis isolation, direnv, Minitest, volume persistence and independent
shutdown. HTTPS transport used port 1355 with a manual URL correction before the
fix. The pinned release candidate subsequently passed live HTTPS on port 1355
without a workaround.

The 4.22.0 candidate commit
`59e52db3f65f7d67fbdfda5ca10324277726b30d` passed nine jobs including
upgrade/rollback on both OSes and packaging in
[CI run 49525248924, attempt 2](https://github.com/gitwohq/gitwo-v2/actions/runs/49525248924/attempts/2).
Subsequent documentation and workflow changes do not inherit that commit's CI
status. The temporary candidate branch push trigger is removed; use manual
workflow dispatch or PR CI to verify the final head.

On-device upgrade, Compose persistence, frozen Bundler, ENV, opt-in
native database guard, targeted diagnostics and live HTTPS passed.
See [recorded acceptance evidence](macos-acceptance-evidence-4.22.0.md)
for the exact tested revisions, scope and limitations.
The corrected MAC-010 candidate passed all core runtime checks on a trusted
existing Rails application (two worktrees, PostgreSQL/Redis isolation, test
probes, HTTPS and independent shutdown). The application had no committed
application-owned tests; overall acceptance is PARTIAL (exit 2). The release
coverage gate remains open until application-owned tests pass on a suitable
app or the limitation is explicitly accepted. Final-head CI remains required.
An unpublished CI artifact is not a public release.
