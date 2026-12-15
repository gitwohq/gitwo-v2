# ADR 0001: Branch-based workspace paths and stable resource identity

Status: Accepted and implemented on main. Public release 4.22.0 remains gated on final-candidate regression, on-device retest and real-application acceptance.

## Context

The current issue workspace path (e.g. eng-123-feature) omits the branch's
title and reverses its type. Developers must translate a GitHub PR head into a
local name. Freeform workspaces also omit the branch namespace. At present
basename(path) is additionally a resource identifier for state, databases,
runtime ports, Compose, readiness markers and local domains. Simply replacing
the path would break those contracts and can cross-wire isolated resources.

## Decision

Public documentation, tests, fixtures and commit/PR examples must use fictional,
project-neutral identifiers (e.g. ENG-123, example-app, example.invalid).
Never use real customer or employer project names, ticket keys or repository names.

- For newly created workspaces the default is worktrees.naming: branch.
  Preserve the full Git branch relative to the project workspace root, including
  slash-separated components and case. For example, feature/ENG-123-fix-api.
- Support ticket as the legacy policy; branch-flat is an optional later policy
  only if its escaping and collision behavior is unambiguous. Do not implement
  arbitrary executable templates.
- First instance has no numeric suffix; subsequent instances are -2, -3, etc.
  Preserve allocation history, lock concurrent creation and never reset a ref.
  Preserve existing instance values and counters with a versioned migration.
  Do not infer instances from arbitrary trailing digits in issue keys or titles.
- Exact branch selectors are resolved from Git's worktree inventory, never
  by reconstructing a path or parsing an issue. Existing selectors remain valid.
  A missing branch must fail rather than fall back to a similar ticket.
- Separate the public branch/path from immutable, project-scoped workspace ID.
  Allocate a bounded lowercase safe ID using the project and creation path, and persist its versioned ownership record before provisioning. The path remains immutable for this version. Derive PostgreSQL names, runtime state, ports, Compose project
  names, readiness files and DNS labels from that ID, not basename(path).
  Check both project and workspace ownership before destructive operations.
- Legacy workspaces keep their resource names and physical paths. Adopt their
  metadata without renaming or copying data. An explicit rename/move operation
  is out of scope; branch/path drift is reported and never auto-repaired.
- Validate Git refs and each path component; reject unsafe names, symlink
  ancestors, case-folding and ancestor/descendant conflicts, overlong paths,
  and paths outside the canonical workspace root. Never overwrite a directory.
- For an existing checked-out branch, select its existing worktree; do not
  create a second checkout of that branch. Attaching an existing remote branch
  is distinct from allocating a new issue instance and is out of this batch.

## Rollout and acceptance

1. Exact branch selectors on existing workspaces, with positive and negative
   real-Git regression tests. No change to storage or resource names.
2. Versioned identity registry and legacy adoption. Replace resource-name
   derivation in setup, runtime, services, cleanup, remove, status, listing,
   env activation and all readiness markers. Preserve legacy resource ownership.
3. Add the branch policy to strict configuration parsing and onboarding; create
   nested paths safely. Make new allocation counters one-based without recycling
   historical branch names; support preview, resume, issue and freeform flows.
4. Test branch path equality, multi-instance allocation, concurrency, case and
   symlink collisions, prefix conflicts, long names, multiple branch types,
   legacy compatibility, exact selection, isolated development/test databases,
   runtime, Compose and removal/cleanup. Run existing CI and macOS acceptance
   before merging or releasing the new default.

## Consequences

Branch names become human-readable navigation keys, not database or security
identifiers. Nested paths and migration add complexity, but this is isolated
behind a single resolver and versioned identity contract. No existing checkout
or local database is automatically moved, deleted, reset or renamed.
