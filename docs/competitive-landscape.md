# Gitwo competitive landscape

Reviewed 2026-12-22 against [Gitwo v2 at 11011d1](https://github.com/gitwohq/gitwo-v2/tree/11011d187993e917a2ca03a10457121b8864ae38). This review compares published documentation and source code. The integration ideas below have not been benchmarked or accepted for implementation.

**The deciding test is what happens to the other checkout.** A developer runs Rails in one worktree while an agent resets the test database in another. Can both keep working, and can the agent stop its services without touching the developer's data?

- **Closest alternatives for that test** include Worktree Compose for an existing Compose stack, herdr-devenv-worktree for provisioning, and mise daemons for checkout-specific services.
- **For a mixed macOS and Linux team**, try mise bootstrap first if the problem is maintaining two package lists. Try Devbox if the team also needs a shared package resolution without writing Nix. Compare devenv when the team wants to describe the whole service graph.
- **Gitwo's role** is to connect a task to a checkout and verify where Rails actually reads and writes. Package selection, process supervision and database isolation require different checks.

## What Gitwo does today

[Gitwo](../README.md) runs Rails through [mise with the project's Ruby pin](../gitwo/_common.sh). Its service backends are native and [Gitwo-managed Compose](../gitwo/_services.sh). The latter creates a separate Compose project for each workspace, leaves the application's Compose files alone and preserves the PostgreSQL volume on shutdown.

[Workspace activation](workspace-activation.md) checks development and test database targets separately before generating an optional local direnv file. The [runtime](../gitwo/_runtime.sh) selects Redis by mode and checks ownership before stopping a native Redis process. Neither a unique port nor a Git worktree alone establishes that Rails is using the intended database. Worktrees share the user's OS permissions.

## Worktrees and running services

| Tool | What overlaps with Gitwo | What to check before reuse |
| --- | --- | --- |
| [Worktree Compose](https://github.com/mostafasudo/worktree-compose) | Adapts an existing Compose file for each worktree, assigns ports and volumes, and exposes an MCP server. | Its doctor flags settings such as fixed volume names and host networking. Its `down` can remove volumes. Preserve Gitwo's stop versus delete distinction. |
| [herdr-devenv-worktree](https://github.com/sample-usr/herdr-devenv-worktree) | Reserves port blocks, persists assignments, provisions databases and runs setup through a standalone Ruby script. | Study how the registry survives checkout deletion and how setup retries avoid duplicate provisioning. Test cleanup when a process outlives its directory. |
| [mise daemons](https://mise.jdx.dev/daemons/worktrees.html) (experimental) | Gives linked worktrees separate daemon IDs, state directories, URLs and deterministic port offsets through [Pitchfork](https://github.com/jdx/pitchfork). | The offset uses one of 511 slots. A collision can prevent startup. A second allocator must not silently change the advertised endpoint. |
| [mise PostgreSQL provider](https://mise.jdx.dev/daemons/sharing.html) (experimental) | Shares one server while creating a database per checkout and daemon name. Provider cleanup can drop generated databases after checkout deletion. | Give development and test distinct targets within each checkout. Moving a checkout can change its generated database name. Verify ownership before cleanup. |
| [devenv processes](https://devenv.sh/processes/) | Can allocate the next free port and expose it to dependents, or reject collisions in strict mode. Supports readiness checks and local HTTPS. | Use the resolved port in every client. Check a fresh terminal, the running server and Sidekiq after a restart. |

The port policies differ in a useful way. If another process owns the expected port, mise can report a conflict, devenv can move to the next port, and the Herdr plugin can reuse its recorded block. In all three cases the client needs the endpoint that the service actually bound.

## Development environments for macOS and Linux

| Approach | What the team commits | Practical trade-off for Rails |
| --- | --- | --- |
| [mise bootstrap](https://mise.jdx.dev/bootstrap/packages/) | `mise.toml` with `[bootstrap.packages]` and optional per-manager names | One entry can map Homebrew's `libpq` to apt's `libpq-dev`. The host package managers still choose the available builds. |
| [Nix flakes](https://nix.dev/manual/nix/stable/command-ref/new-cli/nix3-flake.html) | `flake.nix` and `flake.lock` | Pin the Nixpkgs input and define a shell for each target. Check that the selected packages build on both operating systems. |
| [mise with jdix](https://github.com/jdx/mise/releases/tag/v2026.12.15) (experimental) | `mise.toml` and `mise.lock` for tools, plus the flake files when using a dev shell | [jdix](https://github.com/jdx/jdix) provides a private store without a system Nix installation. [Flake exports take priority](https://mise.jdx.dev/cli/exec.html), including conflicting variables and executable paths. |
| [Devbox](https://www.jetify.com/docs/devbox/quickstart) | `devbox.json` and `devbox.lock` | JSON package selection on top of [Nix](https://www.jetify.com/docs/devbox/installing-devbox). The [PostgreSQL plugin](https://www.jetify.com/docs/devbox/devbox-examples/databases/postgres) can set `PGHOST` and `PGDATA`. Disable it when Gitwo owns the database. |
| [devenv](https://devenv.sh/getting-started/) | `devenv.nix`, `devenv.yaml` and `devenv.lock` | Combines [Ruby and Bundler](https://devenv.sh/languages/ruby/), [PostgreSQL initialization](https://devenv.sh/services/postgres/) and process definitions. Reading `.ruby-version` needs the nixpkgs-ruby input. A maintainer must be able to review Nix code. |
| [Flox](https://flox.dev/docs/man/manifest.toml) | `.flox/env/manifest.toml` and `.flox/env/manifest.lock` | TOML and per-system resolutions suit shared environments. Teams can use [Git or FloxHub](https://flox.dev/docs/tutorials/sharing-environments). Test which process owns service startup and shutdown. |

**Intel Mac caveat.** [Nixpkgs 26.05](https://nixos.org/blog/announcements/2026/nixos-2605/) is the last supported Intel Mac release. [Flox 1.21.1](https://github.com/flox/flox/releases/tag/v1.21.1) dropped Intel Mac builds, and [mise's built-in brew manager](https://mise.jdx.dev/bootstrap/packages/brew.html) skips Intel Macs. Keep an explicit fallback for those developers, such as a Linux development host. A shared lockfile does not imply identical binaries across platforms.

## Other tools from the worktree review

| Workflow | References | Design question for Gitwo |
| --- | --- | --- |
| Worktree CLI | [Worktrunk](https://worktrunk.dev/hook/) lifecycle hooks, [GTR](https://github.com/coderabbitai/git-worktree-runner) editor and agent launch, [gwq](https://github.com/d-kuro/gwq) fuzzy selection, [wtp](https://github.com/satococoa/wtp) setup hooks | Can interactive selection and headless commands resolve the same workspace identity? |
| Fast setup | [Clove](https://github.com/pierre-borckmans/clove) checkpoints, [Rift](https://github.com/anomalyco/rift) copy-on-write workspaces, [Grove](https://github.com/chrisbanes/grove) warm build caches | Which files are safe to reuse after a Ruby, architecture or lockfile change? Exclude secrets, live database files and process state from shared caches. |
| Agent sessions | [bb](https://github.com/get-bb/bb) agent handoff, [Conductor](https://www.conductor.build/docs/concepts/workspaces-and-branches) workspace scripts, [Workroom](https://github.com/joelmoss/workroom) per-task terminals and diffs | Can a developer resume a task from another terminal without starting a second stack? See [session RFC #26](https://github.com/gitwohq/gitwo-v2/issues/26) and [Rex RFC #31](https://github.com/gitwohq/gitwo-v2/issues/31). |
| Review and delivery | [Sidebranch](https://github.com/cristobalwee/sidebranch) side-by-side review, [Gitto research in RFC #27](https://github.com/gitwohq/gitwo-v2/issues/27) branch navigation, [git-mq](https://github.com/stefanpenner/git-mq) merge queues | Can reviewers tell which revision and dataset each pane uses? See the [browser review proposal](https://github.com/gitwohq/gitwo/issues/1). |

## Proposed evaluation before adding an adapter

Keep environment selection separate from service ownership. Start with the existing mise runner and change one layer at a time. Keep [team onboarding](team-onboarding.md) read-only during discovery.

1. **Establish a baseline.** Run the same Rails fixture on Apple Silicon and Linux x86_64 with native and managed Compose services. Record cold setup, warm startup, peak memory and disk use. Load the Ruby gems `pg` and `ruby-vips` and exercise a query and an image operation.
2. **Run five worktrees concurrently.** Give each development and test database a unique marker. Check the effective database through Active Record and the Redis endpoint through the application. Run tests in one workspace and confirm every other marker survives.
3. **Force a conflict.** Occupy one port and provide a conflicting `DATABASE_URL` pointing to a disposable fixture. Require correct routing or a clear failure before migrations, seeds or resets. Never print credentials.
4. **Exercise recovery.** Interrupt setup, retry, restart from a fresh shell, then stop one workspace. Confirm sibling services remain healthy and the stopped workspace retains its data. Preview removal and verify that only owned resources are eligible.

A candidate passes only if both hosts preserve the same isolation guarantees. Compare timings and resource use after those checks pass. See [RFC #17](https://github.com/gitwohq/gitwo-v2/issues/17) for the separate question of running application-owned Compose or Dev Container files.
