#!/usr/bin/env bash
# Regression test of independent projects using real temporary Git repositories.
set -euo pipefail
# Exercise both policies, independent of the caller's environment.
export GITWO_WORKTREE_NAMING=ticket
source_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/gitwo-projects.XXXXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config"
mkdir -p "$HOME" "$tmp/work" "$tmp/prefix/bin" "$tmp/prefix/share/gitwo"
cp -R "$source_dir/." "$tmp/prefix/share/gitwo/"
cp "$source_dir/../bin/gitwo" "$tmp/prefix/bin/gitwo"
chmod +x "$tmp/prefix/bin/gitwo"
export PATH="$tmp/prefix/bin:$PATH"
for project in alpha beta; do
  git init -q --bare "$tmp/work/$project-remote.git"
  git init -q -b main "$tmp/work/$project"
  git -C "$tmp/work/$project" config user.email fixture@example.com
  git -C "$tmp/work/$project" config user.name Fixture
  mkdir -p "$tmp/work/$project/config" "$tmp/work/$project/db"
  printf "source 'https://rubygems.org'\ngem 'rails'\ngem 'pg'\n" > "$tmp/work/$project/Gemfile"
  printf '    rails (8.0.0)\n    pg (1.5.0)\n' > "$tmp/work/$project/Gemfile.lock"
  printf '# fixture\n' > "$tmp/work/$project/config/application.rb"
  printf '# fixture\n' > "$tmp/work/$project/db/schema.rb"
  git -C "$tmp/work/$project" add .
  git -C "$tmp/work/$project" commit -qm initial
  git -C "$tmp/work/$project" remote add origin "$tmp/work/$project-remote.git"
  git -C "$tmp/work/$project" push -q -u origin main
  cd "$tmp/work/$project"
  gitwo init --scope=team --yes > /dev/null
  [[ -s gitwo.yml ]]
  [[ "$(ruby -ryaml -e 'puts YAML.load_file("gitwo.yml").dig("worktrees", "naming")')" == branch ]]
  [[ "$(ruby -ryaml -e 'puts YAML.load_file("gitwo.yml").dig("issues", "provider")')" == none ]]
  [[ "$(ruby -ryaml -e 'puts YAML.load_file("gitwo.yml").dig("database", "bootstrap")')" == schema ]]
  gitwo config validate >/dev/null
  gitwo new feature ENG-42 --title "Fix $project" --no-setup >/dev/null 2>/dev/null
  # The no-provider fallback must not be treated as an explicit --offline on resume.
  numbered="$(gitwo new feature ENG-42 --instance 1 --no-setup)"
  [[ "$(basename "$numbered")" == eng-42-feature-1 ]]
  [[ "$(gitwo new feature ENG-42 --instance 1 --resume --no-setup)" == "$numbered" ]]
  [[ "$(gitwo checkout "feature/ENG-42-fix-$project")" == "$tmp/work/.gitwo-workspaces/$project/eng-42-feature" ]]
  numbered_branch="$(git -C "$numbered" branch --show-current)"
  [[ "$(gitwo checkout "$numbered_branch")" == "$numbered" ]]
  if gitwo checkout "feature/ENG-42-does-not-exist" >/dev/null 2>&1; then
    echo "Missing exact branch unexpectedly resolved" >&2; exit 1
  fi
  git worktree add -q -b "feature/ENG-99-foreign" "$tmp/work/$project-foreign" main
  if gitwo checkout "feature/ENG-99-foreign" >/dev/null 2>&1; then
    echo "Unmanaged branch worktree unexpectedly accepted" >&2; exit 1
  fi
  git worktree remove "$tmp/work/$project-foreign"
  if gitwo new feature ENG-42 --instance 1 --resume --offline --no-setup > "$tmp/invalid-resume.out" 2> "$tmp/invalid-resume.err"; then
    echo 'Explicit --offline unexpectedly accepted with --resume' >&2; exit 1
  fi
  grep -Fq -- '--resume does not accept --title or --offline' "$tmp/invalid-resume.err"
  if gitwo new feature ENG-42 --instance 1 --resume --title "No" --no-setup > "$tmp/invalid-title.out" 2> "$tmp/invalid-title.err"; then
    echo 'Explicit --title unexpectedly accepted with --resume' >&2; exit 1
  fi
  grep -Fq -- '--resume does not accept --title or --offline' "$tmp/invalid-title.err"
  gitwo new develop --no-setup >/dev/null 2>/dev/null
  [[ -d "$tmp/work/.gitwo-workspaces/$project/eng-42-feature" ]]
  [[ -d "$tmp/work/.gitwo-workspaces/$project/develop-1" ]]
  gitwo list --json | grep -q "eng-42-feature"
  gitwo doctor >/dev/null
  gitwo init --scope=team --yes > "$tmp/reinit.log"
  grep -q 'Existing configuration validated' "$tmp/reinit.log"
  [[ "$(git -C "$tmp/work/$project" branch --show-current)" == main ]]
done
# Branch refs are evidence of a probable GitFlow configuration, not proof.
git -C "$tmp/work/beta" branch develop
git -C "$tmp/work/beta" push -q origin develop
GITWO_PROJECT_ROOT="$tmp/work/beta" gitwo detect --json > "$tmp/beta-detection.json"
ruby -rjson -e 'd=JSON.parse(File.read(ARGV.fetch(0))); abort "workflow not inferred" unless d.dig("inferred", "workflow", "value")=="gitflow"' "$tmp/beta-detection.json"
[[ "$(ruby -e 'dir=ARGV.fetch(0); puts Dir.children(dir).count { |name| File.directory?(File.join(dir,name)) }' "$HOME/.local/state/gitwo/projects")" == 2 ]]
# An invocation outside a Git repo does not pick a project silently.
cd "$tmp/work"
if gitwo list > /dev/null 2> "$tmp/error"; then echo 'Expected ambiguous project rejection' >&2; exit 1; fi
grep -q 'project not found' "$tmp/error"
GITWO_PROJECT_ROOT="$tmp/work/alpha" gitwo list --json | grep -q 'eng-42-feature'
# Global state is not accidentally written into either Git repo.
[[ ! -e "$tmp/work/alpha/.state" && ! -e "$tmp/work/beta/.state" ]]
# Sequential creation lock avoids colliding names, including concurrent callers.
cd "$tmp/work/alpha"
gitwo new develop --no-setup >/dev/null 2> "$tmp/parallel-1.err" & pid_a=$!
gitwo new develop --no-setup >/dev/null 2> "$tmp/parallel-2.err" & pid_b=$!
wait "$pid_a"; wait "$pid_b"
[[ -d "$tmp/work/.gitwo-workspaces/alpha/develop-2" && -d "$tmp/work/.gitwo-workspaces/alpha/develop-3" ]]
# Preserve a freeform workspace created before a naming policy switch.
legacy_freeform="$(gitwo new feature 'Legacy resume' --no-setup)"
# Newly initialized configuration defaults to branch paths.
(
  unset GITWO_WORKTREE_NAMING
  cd "$tmp/work/alpha"
  root="$(pwd -P)/../.gitwo-workspaces/alpha"
  root="$(cd "$(dirname "$root")" && pwd -P)/alpha"
  first="$(gitwo new feature ENG-77 --title 'Fix API' --no-setup)"
  second="$(gitwo new feature ENG-77 --title 'Fix API' --no-setup)"
  [[ "$first" == "$root/feature/ENG-77-fix-API" ]]
  [[ "$second" == "$root/feature/ENG-77-fix-API-2" ]]
  [[ "$(gitwo checkout feature/ENG-77-fix-API)" == "$first" ]]
  [[ "$(gitwo new feature ENG-77 --instance 2 --resume --no-setup)" == "$second" ]]
  [[ "$(gitwo checkout feature/ENG-42-fix-alpha)" == "$root/eng-42-feature" ]]
  [[ "$(gitwo new feature 'Legacy resume' --resume --instance 1 --no-setup)" == "$legacy_freeform" ]]
  [[ "$(gitwo checkout develop-1)" == "$root/develop-1" ]]
  local_first="$(gitwo new feature 'Branch naming' --no-setup)"
  local_second="$(gitwo new feature 'Branch naming' --no-setup)"
  [[ "$local_first" == "$root/feature/branch-naming" && "$local_second" == "$root/feature/branch-naming-2" ]]
  [[ "$(gitwo new feature 'Branch naming' --resume --instance 1 --no-setup)" == "$local_first" ]]
  experiment="$(gitwo new develop --no-setup)"
  [[ "$experiment" == "$root/experiment/develop-4" ]]
  [[ "$(gitwo checkout experiment/develop-4)" == "$experiment" ]]
  [[ "$(gitwo checkout develop-4)" == "$experiment" ]]
  [[ "$(GITWO_WORKTREE_NAMING=ticket gitwo new feature 'Branch naming' --resume --instance 1 --no-setup)" == "$local_first" ]]
  [[ "$(GITWO_WORKTREE_NAMING=ticket gitwo new develop --resume --instance 4 --no-setup)" == "$experiment" ]]
  (
    source "$tmp/prefix/share/gitwo/_common.sh"
    a="$(gitwo_resource_id "$first")"; b="$(gitwo_resource_id "$second")"
    [[ "$a" =~ ^w-[a-f0-9]{20}-id$ && "$a" != "$b" ]]
    [[ "$(gitwo_expected_db_name "$first" development)" != "$(gitwo_expected_db_name "$second" development)" ]]
    [[ "$(gitwo_resource_id "$root/eng-42-feature")" == eng-42-feature ]]
    gitwo_write_state "$first" feature ENG-77
    [[ "$GITWO_PATH" == "$first" && "$GITWO_DB_DEV" == "$(gitwo_expected_db_name "$first" development)" ]]
  )
  gitwo list --json | ruby -rjson -e 'a=JSON.parse(STDIN.read).find { |x| x["branch"]=="feature/ENG-77-fix-API" }; abort unless a && a["workspace"]=="feature/ENG-77-fix-API" && a["created_at"] && a["resource_id"].start_with?("w-")'
  mkdir -p "$root/feature/ENG-78-FIX-API"
  if gitwo new feature ENG-78 --title 'Fix API' --no-setup >/dev/null 2>&1; then
    echo 'Case-folded collision accepted' >&2; exit 1
  fi
  ln -s "$tmp" "$root/bugfix"
  if gitwo new bugfix ENG-79 --title 'Fix API' --no-setup >/dev/null 2>&1; then
    echo 'Symlink namespace accepted' >&2; exit 1
  fi
  [[ -z "$(git branch --list 'feature/ENG-78-*' 'bugfix/ENG-79-*')" ]]
  gitwo clean --json | ruby -rjson -e 'abort unless JSON.parse(STDIN.read)["orphaned_workspace_metadata"].empty?'
  # Existing config without the optional naming key also uses the default.
  ruby -ryaml -e 'p=ARGV.fetch(0); y=YAML.safe_load_file(p); y.delete("worktrees"); File.write(p,YAML.dump(y))' gitwo.yml
  fallback="$(gitwo new feature ENG-80 --title 'Default path' --no-setup)"
  [[ "$fallback" == "$root/feature/ENG-80-default-path" ]]
)
printf '[PASS] two project roots, independent metadata and worktrees, idempotent init, concurrency\n'
