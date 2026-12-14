#!/usr/bin/env bash
# Human or JSON inventory of linked Git worktrees. Read-only.
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/_common.sh"
if [[ "${1:-}" == --help || "${1:-}" == -h ]]; then
  printf 'Usage: gitwo list [--json]\nList linked Git worktrees.\n'
  exit 0
fi
[[ $# -eq 0 || ( $# -eq 1 && "$1" == --json ) ]] || gitwo_die 'Usage: gitwo list [--json]'
gitwo_check_source
if [[ "${1:-}" != --json ]]; then
  git -C "$GITWO_SOURCE" --no-pager worktree list
  exit 0
fi
git -C "$GITWO_SOURCE" worktree list --porcelain | GITWO_JSON_ROOT="$GITWO_ROOT" GITWO_JSON_SOURCE="$GITWO_SOURCE" GITWO_JSON_STATE="$GITWO_STATE" GITWO_JSON_PROJECT="$GITWO_PROJECT_ID" ruby -rjson -rdigest -e '
    root=ENV.fetch("GITWO_JSON_ROOT")
    source=ENV.fetch("GITWO_JSON_SOURCE")
    state=ENV.fetch("GITWO_JSON_STATE")
    list=STDIN.read.split(/\n\s*\n/).map do |block|
      data={}
      block.lines.each do |line|
        key,value=line.strip.split(" ",2)
        data[key]=value || true if key
      end
      path=data["worktree"]
      next unless path
      slug=File.basename(path)
      relative=path.delete_prefix(root+"/")
      id=slug
      if path.start_with?(root+"/") && relative.include?("/")
        candidate="w-"+Digest::SHA256.hexdigest(ENV.fetch("GITWO_JSON_PROJECT")+"\n"+path)[0,20]+"-id"
        record=File.join(state,"identities",candidate+".identity")
        if File.file?(record) && !File.symlink?(record) && !File.symlink?(File.dirname(record))
          lines=File.readlines(record,chomp:true)
          if lines.length==4 && lines[0]=="1" && lines[1]==path && lines[2]==relative
            id=candidate
            slug=relative
          end
        end
      end
      created=File.join(state,id+".created-at")
      timestamp=File.file?(created) && !File.symlink?(created) ? File.read(created).strip : nil
      {"workspace"=>slug,"resource_id"=>id,"path"=>path,"branch"=>data["branch"]&.sub(%r{\Arefs/heads/}, ""),
        "head"=>data["HEAD"],"base"=>path==source,"created_at"=>timestamp}
    end
    puts JSON.pretty_generate(list.compact)
  '
