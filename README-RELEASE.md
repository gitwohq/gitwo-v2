# Gitwo 4.22.0 - Release candidate

**Not published.** Candidate version for the branch-based workspace milestone
and ten findings from macOS fixture and real-application acceptance.

## Highlights

- Branch names are the default worktree paths. For example, first use
  `feature/ENG-123-fix-search`, then `feature/ENG-123-fix-search-2`.
- Stable resource identities keep databases, ports, logs and Compose services
  independent of human-readable workspace names. Existing worktrees are not
  moved or renamed. Use `worktrees.naming: ticket` for legacy flat paths.
- Zero-config ticket and develop workspaces support a checkout without origin.
- Detached HEAD and resume diagnostics are explicit.
- Gitwo-managed Rails provisioning uses frozen Bundler settings.
- Exact MRI versions in `.ruby-version` accept both `3.4.4` and `ruby-3.4.4`.
- Opt-in native database integration rejects inactive linked worktrees in
  development/test. Primary checkout fallbacks and production parsing remain.
  Existing opt-in configurations need explicit reintegration to gain this guard.
- Shared Redis ownership diagnostics distinguish verified native processes from
  foreign ones. Direct URLs use the assigned local port.
- Portless HTTPS uses `runtime.proxy_port` (default 443), with
  `PORTLESS_PORT` override. Start the selected trusted proxy explicitly.
- Compose `gitwo env --json` selects the correct workspace and does not
  print PostgreSQL passwords or start services.

## Build and verification

From a clean committed checkout of the candidate:

```sh
bash scripts/package-release.sh "$PWD/dist"
(cd dist && shasum -a 256 -c gitwo-4.22.0.tar.gz.sha256)
bash tests/test-release-package.sh
bash tests/test-upgrade-release.sh
```

The upgrade test requires the exact 4.21.0 baseline commit to be present locally.
The source-only archive has no bundled credentials, application data or databases.
CI verifies the archive and uploads an unpublished candidate artifact.
Check the artifact's commit and SHA-256 before installing it.

## Upgrade and rollback

1. Record the existing CLI version, install prefix, workspace list and local config.
   Stop only the Gitwo-owned active launchers before replacing their scripts.
2. Verify the archive checksum, extract into a fresh directory, and run
   `bash install.sh /absolute/install/prefix` (default: ~/.local).
3. The installer preserves the old launcher and shared scripts in a pair of
   timestamped `gitwo.backup-*` paths. It does not migrate project state.
4. For rollback, stop owned launchers, move the candidate launcher and shared
   scripts aside, then restore both backups with the same timestamp suffix.
   Do not delete worktrees, databases, Compose volumes or configuration.
5. The opt-in Rails database integration is application code. Review it and
   revert its own commit separately if needed; restoring the CLI does not revert
   a project's tracked configuration. Do not blindly overwrite local changes.

## Release gate

- All nine jobs (including release artifact packaging) must pass on the final candidate commit.
- See [recorded macOS evidence](docs/macos-acceptance-evidence-4.22.0.md).
  All nine original fixture findings and MAC-010 have been retested on real macOS.
- Core runtime acceptance on a trusted existing Rails application passed.
  Overall acceptance remains PARTIAL (exit 2): no application-owned tests.
  Complete this coverage gate on an app with committed tests, or explicitly
  accept the documented limitation before release. Synthetic CI and independent
  isolation probes are not application regression coverage.
- No public tag or release until sign-off. See docs/macos-acceptance.md and
  docs/release-readiness.md.

The earlier 4.21.0 multi-project foundation, provider support, team onboarding,
local configuration scopes, process supervision and managed service contracts
remain supported. See the README and dedicated documentation for details.
