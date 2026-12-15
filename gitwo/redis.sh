#!/usr/bin/env bash
# Manage the private Redis processes owned by a particular Gitwo worktree.
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/_common.sh"
source "$GITWO_DIR/_runtime.sh"
usage() { printf 'Usage: redis.sh <start|stop|status> [ENG-5303-feature-1]\n' >&2; }
if [[ "${1:-}" == --help || "${1:-}" == -h ]]; then usage; exit 0; fi
[[ $# -ge 1 ]] || { usage; exit 2; }
action="$1"; shift
[[ "$action" == start || "$action" == stop || "$action" == status ]] || { usage; exit 2; }
[[ $# -le 1 ]] || { usage; exit 2; }
gitwo_check_source
target="$(gitwo_resolve_path "${1:-}")"
gitwo_load_state "$target"
gitwo_runtime_load "$target"
case "$action" in
  start)
    gitwo_redis_start "$target" development
    gitwo_redis_start "$target" test
    ;;
  stop)
    if [[ "$GITWO_SERVICES_BACKEND" == native ]]; then gitwo_need redis-cli; fi
    gitwo_redis_stop "$target" development
    gitwo_redis_stop "$target" test
    ;;
  status)
    printf 'Workspace: %s\n' "$(basename "$target")"
    if [[ "$GITWO_PROXY" == none ]]; then
      printf 'Web URL:   http://127.0.0.1:%s\n' "$WEB_PORT"
    else
      printf 'Web URL:   %s\n' "$(gitwo_web_url "$target")"
    fi
    printf 'Postgres:  %s\n' "$GITWO_DB_DEV"
    for mode in development test; do
      port="$(_gitwo_redis_port "$mode")"
      status="$(gitwo_redis_health "$target" "$mode" "$port")"
      printf 'Redis %-11s 127.0.0.1:%s (%s)\n' "$mode" "$port" "$status"
    done
    printf 'Direct web port: %s (used only with GITWO_PROXY=none)\n' "$WEB_PORT"
    ;;
esac
