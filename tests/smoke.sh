#!/usr/bin/env bash
set -euo pipefail

root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
export XDG_STATE_HOME="$root/state"

"$(dirname "$0")/../bin/agent-status" codex waiting
test "$(jq -r '.agents[0].pending' "$XDG_STATE_HOME/agent-status/index.json")" = 1
"$(dirname "$0")/../bin/agent-status" codex waiting
test "$(jq -r '.agents[0].pending' "$XDG_STATE_HOME/agent-status/index.json")" = 2
"$(dirname "$0")/../bin/agent-status" codex done
test "$(jq -r '.agents[0].status' "$XDG_STATE_HOME/agent-status/index.json")" = done
echo "agent-status smoke test passed"
