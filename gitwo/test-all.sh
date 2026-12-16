#!/usr/bin/env bash
set -euo pipefail
# Existing fixture assertions deliberately exercise legacy layout compatibility.
# test-universal also unsets this override to exercise the production default.
export GITWO_WORKTREE_NAMING=ticket
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
for script in "$here"/*.sh "$here"/adapters/*.sh; do bash -n "$script"; done
for script in "$here"/*.rb; do ruby -c "$script" >/dev/null; done
"$here/test-universal.sh"
bash "$here/test-freeform.sh"
"$here/test-providers.sh"
bash "$here/test-team-onboard.sh"
bash "$here/test-scopes.sh"
"$here/test-testing.sh"
bash "$here/test-launcher.sh"
ruby "$here/test-ruby-version.rb"
ruby "$here/test-frontend-detection.rb"
ruby "$here/test-frontend-readiness.rb"
ruby "$here/test-supervisor.rb"
"$here/test-workspace-env.sh"
bash "$here/test-application-env.sh"
"$here/test-rails-config.sh"
bash "$here/test-rails-standard.sh"
"$here/test-services.sh"
"$here/test-security.sh"
printf '[PASS] Gitwo %s static and isolated integration regression suite\n' "$(cat "$here/VERSION")"
