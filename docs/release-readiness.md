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
macOS Portless HTTPS, and Rails 8.1 native/Compose E2E. Do not treat
cancelled, hanging, or skipped checks as success.

## 4.22.0 release candidate

The MAC-001 through MAC-009 integration commit
`61fbbc34b0edf2673522ba8c80db9dd281cbab12` completed all eight jobs in
[CI run 49437128087](https://github.com/gitwohq/gitwo-v2/actions/runs/49437128087).
That evidence applies to that commit, not to future release preparation changes.

Real macOS fixture acceptance demonstrated native and OrbStack Compose
PostgreSQL/Redis isolation, direnv, Minitest, volume persistence and independent
shutdown. HTTPS transport used port 1355 with a manual URL correction before the
fix. The final candidate must repeat the corrected behavior without a workaround.

Remaining gates: final candidate CI, on-device regression retest, real trusted
Rails application acceptance, review and merge, then explicit publication.
The installer upgrade/rollback regression exercises 4.21.0 worktree paths and
metadata without starting a database; live data continuity is a separate
on-device check. A release artifact is not a published release.
