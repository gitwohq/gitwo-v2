# Changelog

## 4.22.0 (unreleased candidate)

### Added
- Default branch-based workspace paths and stable isolated resource identity.
- Configurable Portless proxy port and preflight diagnostics.
- Opt-in fail-closed development/test database configuration for linked worktrees.
- Reproducible source archive verification and exact-baseline upgrade/rollback tests.

### Fixed
- Detached HEAD diagnostics, no-origin defaults, resume status.
- Gitwo-managed frozen Bundler behavior during setup and Rails verification.
- Redis ownership reporting and direct-mode URLs.
- Read-only Compose environment lookup with no credential output.
- Normalize both exact MRI .ruby-version formats (3.4.4 and ruby-3.4.4) consistently in discovery and runtime.

### Compatibility
- Existing worktrees and state are retained; legacy flat naming remains selectable.
- Existing native Rails integration must be explicitly upgraded for the new guard.
- Public release requires final CI and real-device/real-application acceptance.

## 4.21.0
- Multi-project local/team configuration, Rails isolation, optional issue providers,
  managed Compose services, process supervision and Portless integration.
