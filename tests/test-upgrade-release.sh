#!/usr/bin/env bash
# Upgrade an exact earlier 4.21.0 tree and restore its paired installer backup.
# Use disposable Git repositories and metadata only; no real services or databases.
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
baseline=1ce021e1d55c4f0cb18cf53154244569f0a65dab
tmp="$(mktemp -d "${TMPDIR:-/tmp}/gitwo-upgrade.XXXXXXXX")"
tmp="$(cd "$tmp" && pwd -P)"
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" GITWO_GLOBAL_STATE_ROOT="$tmp/state"
mkdir -p "$HOME" "$tmp/previous" "$tmp/app" "$tmp/prefix"
git -C "$root" archive "$baseline" | tar -xf - -C "$tmp/previous"
bash "$tmp/previous/install.sh" "$tmp/prefix" > "$tmp/old-install.log"
cli="$tmp/prefix/bin/gitwo"
[[ "$("$cli" --version)" == 'gitwo 4.21.0' ]]
git -C "$tmp/app" init -q -b main
git -C "$tmp/app" config user.email fixture@example.invalid
git -C "$tmp/app" config user.name 'Gitwo upgrade fixture'
mkdir -p "$tmp/app/config" "$tmp/app/db"
printf "source 'https://rubygems.org'\ngem 'rails'\ngem 'pg'\n" > "$tmp/app/Gemfile"
printf '# fixture\n' > "$tmp/app/config/application.rb"
printf '# fixture\n' > "$tmp/app/db/schema.rb"
git -C "$tmp/app" add .
git -C "$tmp/app" commit -qm fixture
cd "$tmp/app"
"$cli" init --scope=local --yes >/dev/null
old_flat="$(GITWO_WORKTREE_NAMING=ticket "$cli" new feature 'Legacy layout' --no-setup)"
old_branch="$("$cli" new feature 'Branch layout' --no-setup)"
[[ "$old_flat" == */legacy-layout-1 && "$old_branch" == */feature/branch-layout ]]
"$cli" list --json > "$tmp/before.json"
config="$("$cli" config path)"
cp "$config" "$tmp/config.before"
# Register metadata as the previous installation would, without running Rails.
(
  source "$tmp/prefix/share/gitwo/_common.sh"
  gitwo_write_state "$old_flat" feature legacy-layout-1
  gitwo_write_state "$old_branch" feature branch-layout
)
cp -R "$tmp/state" "$tmp/state.before"
cd "$tmp"
bash "$root/install.sh" "$tmp/prefix" > "$tmp/upgrade.log"
[[ "$("$cli" --version)" == "gitwo $(cat "$root/gitwo/VERSION")" ]]
cd "$tmp/app"
cmp "$config" "$tmp/config.before"
diff -r "$tmp/state.before" "$tmp/state"
[[ "$("$cli" checkout feature/legacy-layout-1)" == "$old_flat" ]]
[[ "$("$cli" checkout feature/branch-layout)" == "$old_branch" ]]
"$cli" list --json > "$tmp/after.json"
cmp "$tmp/before.json" "$tmp/after.json"
# Restore the matching launcher/share backup pair, never application state.
backups=("$tmp/prefix/share"/gitwo.backup-*)
[[ "${#backups[@]}" == 1 && -d "${backups[0]}" ]]
stamp="${backups[0]##*/gitwo.backup-}"
[[ -f "$tmp/prefix/bin/gitwo.backup-$stamp" ]]
mv "$tmp/prefix/share/gitwo" "$tmp/candidate-share"
mv "$tmp/prefix/bin/gitwo" "$tmp/candidate-cli"
mv "${backups[0]}" "$tmp/prefix/share/gitwo"
mv "$tmp/prefix/bin/gitwo.backup-$stamp" "$tmp/prefix/bin/gitwo"
[[ "$("$cli" --version)" == 'gitwo 4.21.0' ]]
[[ "$("$cli" checkout feature/legacy-layout-1)" == "$old_flat" ]]
[[ "$("$cli" checkout feature/branch-layout)" == "$old_branch" ]]
cmp "$config" "$tmp/config.before"
diff -r "$tmp/state.before" "$tmp/state"
printf '[PASS] actual 4.21.0 upgrade and paired rollback, existing flat/branch worktrees and metadata preserved\n'
