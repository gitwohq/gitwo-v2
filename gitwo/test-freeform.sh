#!/usr/bin/env bash
# Verify freeform features without an issue tracker or Git remote.
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/gitwo-freeform.XXXXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
# macOS TMPDIR may be reached through /var or /private/var.
# Compare physical paths, matching Gitwo's canonical workspace paths.
tmp="$(cd -- "$tmp" && pwd -P)"
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config"
mkdir -p "$HOME" "$tmp/project/config" "$tmp/project/db" "$tmp/bin" "$tmp/share"
git init -q -b main "$tmp/project"
git -C "$tmp/project" config user.name 'Gitwo fixture'
git -C "$tmp/project" config user.email fixture@example.invalid
printf "source 'https://rubygems.org'\ngem 'rails'\ngem 'pg'\n" > "$tmp/project/Gemfile"
printf '# fixture\n' > "$tmp/project/config/application.rb"
printf '# fixture\n' > "$tmp/project/db/schema.rb"
git -C "$tmp/project" add .
git -C "$tmp/project" commit -qm 'Create standalone project'
cp "$here/../bin/gitwo" "$tmp/bin/gitwo"
ln -s "$here" "$tmp/share/gitwo"
chmod +x "$tmp/bin/gitwo"
export PATH="$tmp/bin:$PATH"
cd "$tmp/project"

# Real projects can pin MRI with the conventional ruby- prefix.
printf 'ruby-3.4.4\n' > "$tmp/project/.ruby-version"
git add .ruby-version
git commit -qm 'Pin prefixed MRI version'
gitwo detect --json | ruby -rjson -e 'abort "Discovery mismatch" unless JSON.parse(STDIN.read).dig("detected", "ruby_version", "value") == "3.4.4"'
(
  source "$here/_common.sh"
  gitwo_ruby_version "$tmp/project"
  [[ "$GITWO_RUBY_VERSION" == 3.4.4 ]]
)
[[ "$(cat "$tmp/project/.ruby-version")" == ruby-3.4.4 ]]

# Zero-configuration creation is possible before running gitwo init at all.
[[ -z "$(git remote)" ]]
zero="$(unset GITWO_WORKTREE_NAMING; gitwo new feature 'Zero config' --no-setup)"
[[ "$zero" == */feature/zero-config ]]
[[ "$(git -C "$zero" branch --show-current)" == feature/zero-config ]]
# Ticket and develop workflows also work with no origin or local config.
ticket="$(unset GITWO_WORKTREE_NAMING; gitwo new feature ENG-123 --title 'Fix search' --no-setup)"
[[ "$(git -C "$ticket" branch --show-current)" == feature/ENG-123-fix-search ]]
develop="$(unset GITWO_WORKTREE_NAMING; gitwo new develop --no-setup)"
[[ "$(git -C "$develop" branch --show-current)" == experiment/develop-1 ]]
(unset GITWO_WORKTREE_NAMING; gitwo new feature 'Zero config' --resume --instance=1 --no-setup) > "$tmp/resumed.out" 2> "$tmp/resumed.err"
grep -Fq '[RESUMED]' "$tmp/resumed.err"
git -C "$tmp/project" checkout --detach -q
if gitwo config validate > "$tmp/detached.out" 2>&1; then
  echo 'Detached primary checkout unexpectedly accepted' >&2; exit 1
fi
grep -Fq 'detached HEAD' "$tmp/detached.out"
git -C "$tmp/project" checkout -q main
[[ "$(PORTLESS_PORT=1355 GITWO_PROXY=portless gitwo open "$zero" --print)" == *:1355 ]]
[[ "$(PORTLESS_PORT=443 GITWO_PROXY=portless gitwo open "$zero" --print)" != *:443 ]]
if PORTLESS_PORT=65536 gitwo config validate >/dev/null 2>&1; then
  echo 'Invalid proxy port accepted' >&2; exit 1
fi
# Retain the legacy fixture assertions below, even when run independently.
export GITWO_WORKTREE_NAMING=ticket
[[ ! -e gitwo.yml ]]
[[ -z "$(git status --porcelain --untracked-files=all)" ]]

# Optional personal YAML initialization must work without origin.
gitwo init --scope=local --yes > "$tmp/init.log"
[[ -z "$(git status --porcelain --untracked-files=all)" ]]
[[ ! -e gitwo.yml ]]
[[ "$(ruby -ryaml -e 'puts YAML.safe_load_file(ARGV[0]).fetch("branches").fetch("feature_base")' "$(gitwo config path)")" == main ]]
gitwo config validate >/dev/null
config_file="$(gitwo config path)"
cp "$config_file" "$tmp/config-before-proxy.yml"
ruby -ryaml -e 'p=ARGV.fetch(0); c=YAML.safe_load_file(p); c.fetch("runtime")["proxy_port"]=1355; File.write(p,YAML.dump(c))' "$config_file"
[[ "$(GITWO_PROXY=portless gitwo open "$zero" --print)" == *:1355 ]]
[[ "$(PORTLESS_PORT=443 GITWO_PROXY=portless gitwo open "$zero" --print)" != *:443 ]]
cp "$tmp/config-before-proxy.yml" "$config_file"
# A failed proxy diagnostic must stop before provisioning or allocating ports.
printf '#!/usr/bin/env bash\nexit 1\n' > "$tmp/bin/portless"
chmod +x "$tmp/bin/portless"
if GITWO_PROXY=portless PORTLESS_PORT=1355 gitwo up "$zero" --detach --json > "$tmp/proxy-fail.out" 2> "$tmp/proxy-fail.err"; then
  echo 'Portless failure unexpectedly accepted' >&2; exit 1
fi
grep -Fq 'Portless preflight failed' "$tmp/proxy-fail.err"
[[ ! -s "$tmp/proxy-fail.out" ]]
rm "$tmp/bin/portless"
gitwo new feature 'Improve search' --preview > "$tmp/preview.log"
grep -Fq 'Base:     main' "$tmp/preview.log"
grep -Fq 'feature/improve-search-1' "$tmp/preview.log"
gitwo new feature "Improve the very long and descriptive search interface" --preview > "$tmp/long-preview.log"
ruby -e '
  branch = File.read(ARGV.fetch(0)).lines.find { |line| line.start_with?("Branch:") }.split.last
  abort "Invalid shortened branch: #{branch}" unless branch.match?(/\Afeature\/[a-z][a-z0-9-]{0,23}-1\z/)
' "$tmp/long-preview.log"
[[ ! -d "$tmp/.gitwo-workspaces/project/improve-search-1" ]]

first="$(gitwo new feature 'Improve search' --no-setup)"
[[ "$first" == "$tmp/.gitwo-workspaces/project/improve-search-1" ]]
[[ "$(git -C "$first" branch --show-current)" == feature/improve-search-1 ]]
[[ "$(gitwo checkout improve-search-1)" == "$first" ]]
[[ "$(gitwo checkout feature/improve-search-1)" == "$first" ]]
# Headless launcher discovery must not allocate ports or start any services.
# Pin the mode under test: init intentionally detects installed Portless.
GITWO_PROXY=none gitwo up improve-search-1 --dry-run --json > "$tmp/up-plan.json"
ruby -rjson -e '
  r=JSON.parse(File.read(ARGV.fetch(0)))
  abort r.inspect unless r.fetch("status")=="plan" &&
    r.fetch("workspace")=="improve-search-1" &&
    r.fetch("launcher")=="rails" &&
    r.fetch("proxy")=="none"
' "$tmp/up-plan.json"
GITWO_PROXY=portless PORTLESS_PORT=1355 gitwo up improve-search-1 --dry-run --json > "$tmp/up-proxy-plan.json"
ruby -rjson -e 'r=JSON.parse(File.read(ARGV.fetch(0))); abort r.inspect unless r["status"]=="plan" && r["proxy"]=="portless" && r.fetch("url").end_with?(".localhost:1355")' "$tmp/up-proxy-plan.json"
[[ "$(find "$HOME/.local/state/gitwo/projects" -name "*.ports" | wc -l | tr -d " ")" == 0 ]]
if gitwo up improve-search-1 --launcher=overmind --dry-run > "$tmp/launcher-no-procfile" 2>&1; then
  echo 'Unsupported explicit process manager unexpectedly accepted' >&2; exit 1
fi
mkdir -p "$first/bin"
cat > "$first/bin/dev" <<'SH'
#!/usr/bin/env bash
exit 0
SH
chmod +x "$first/bin/dev"
gitwo up --dry-run --json improve-search-1 > "$tmp/dev-plan.json"
ruby -rjson -e 'r=JSON.parse(File.read(ARGV.fetch(0))); abort r.inspect unless r["launcher"]=="bin-dev"' "$tmp/dev-plan.json"
gitwo up improve-search-1 --launcher=rails --dry-run --json > "$tmp/rails-plan.json"
ruby -rjson -e 'r=JSON.parse(File.read(ARGV.fetch(0))); abort r.inspect unless r["launcher"]=="rails"' "$tmp/rails-plan.json"
[[ "$(find "$HOME/.local/state/gitwo/projects" -name "*.ports" | wc -l | tr -d " ")" == 0 ]]
second="$(gitwo new feature 'Improve search' --no-setup)"
[[ "$second" == "$tmp/.gitwo-workspaces/project/improve-search-2" ]]
[[ "$(git -C "$second" branch --show-current)" == feature/improve-search-2 ]]
gitwo list --json | grep -Fq 'feature/improve-search-2'
[[ "$(git -C "$tmp/project" branch --show-current)" == main ]]
[[ -z "$(git status --porcelain --untracked-files=all)" ]]

[[ "$(gitwo new feature 'Improve search' --resume --instance=1 --no-setup)" == "$first" ]]
# Redirect stdin as well: interactive terminal runs otherwise take the prompt path.
if gitwo new feature --no-setup < /dev/null > "$tmp/noninteractive.out" 2> "$tmp/noninteractive.err"; then
  echo 'Expected missing feature name to fail without TTY' >&2; exit 1
fi
grep -Fq 'Enter a feature name' "$tmp/noninteractive.err"

# Exercise prompting from a real pseudo-terminal.
ruby -rpty -rtimeout - "$tmp/bin/gitwo" "$tmp/project" <<'RUBY'
cli, project = ARGV
Dir.chdir(project)
reader, writer, pid = PTY.spawn(cli, 'new', 'feature', '--no-setup')
output = ''
begin
  Timeout.timeout(20) do
    until output.include?('Feature name (no Jira or GitHub issue required)')
      output << reader.readpartial(4096)
    end
    writer.write("Improve dashboard\n")
    loop do
      begin
        output << reader.readpartial(4096)
      rescue EOFError, Errno::EIO
        break
      end
    end
  end
  status = Process.waitpid2(pid)[1]
  abort "Interactive named feature failed: #{output}" unless status.success?
ensure
  reader.close unless reader.closed?
  writer.close unless writer.closed?
end
RUBY
[[ -d "$tmp/.gitwo-workspaces/project/improve-dashboard-1" ]]

gitwo new feature 'Not yet provisioned' --no-setup > "$tmp/created.out" 2> "$tmp/created.err"
grep -Fq '[CREATED] Created (not provisioned):' "$tmp/created.err"
if grep -Fq '[READY]' "$tmp/created.err"; then
  echo 'Unprovisioned workspace incorrectly displayed a READY badge' >&2; exit 1
fi

fake="$tmp/.gitwo-workspaces/project/foreign-1"
mkdir -p "$fake"
if gitwo checkout foreign-1 > /dev/null 2>&1; then
  echo 'Foreign path accepted as Gitwo worktree' >&2; exit 1
fi
printf '[PASS] named features: no origin, local YAML, sequential worktrees, TTY prompt\n'
