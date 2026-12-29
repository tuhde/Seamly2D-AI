#!/bin/sh
# Starts the program with the MCP server switched on and checks over HTTP that the tools are there and answer.
# Needs a display (run it under xvfb-run) and curl. Usage: smoke_test.sh path/to/seamly2d
set -eu
BIN=${1:?usage: smoke_test.sh path/to/seamly2d}
work=$(mktemp -d)
pid=
cleanup() { [ -z "$pid" ] || kill "$pid" 2>/dev/null || true; rm -rf "$work"; }
trap cleanup EXIT
fail() { echo "FAIL: $1" >&2; exit 1; }

# settings without the first-run welcome dialog, which would block the start
mkdir -p "$work/data/settings/Seamly2DTeam" "$work/data/logs/seamly2d"
printf '[configuration]\nshowWelcome=true\n' > "$work/data/settings/Seamly2DTeam/qt6_seamly2d.ini"
port=$((20000 + $$ % 20000))
token=smoke-test-token
SEAMLY_DATA_DIR="$work/data" SEAMLY_MCP=1 SEAMLY_MCP_PORT=$port SEAMLY_MCP_TOKEN=$token \
    SEAMLY_MCP_INSTANCE_DIR="$work/windows" LANG=C LC_ALL=C "$BIN" >"$work/log" 2>&1 &
pid=$!

rpc() {
    curl -sS --max-time 20 -H "Authorization: Bearer $token" -H 'Content-Type: application/json' \
        -d "$1" "http://127.0.0.1:$port/mcp"
}
tools=
for _ in $(seq 1 60); do
    kill -0 "$pid" 2>/dev/null || { cat "$work/log" >&2; fail "the program ended"; }
    tools=$(rpc '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' 2>/dev/null || true)
    case "$tools" in *get_pattern_info*) break ;; esac
    sleep 1
done
case "$tools" in *get_pattern_info*) ;; *) cat "$work/log" >&2; fail "the MCP server did not answer" ;; esac

for name in add_point add_piece export_layout list_patterns; do
    case "$tools" in *"\"$name\""*) ;; *) fail "tool $name is missing" ;; esac
done
info=$(rpc '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"get_pattern_info","arguments":{}}}')
case "$info" in *'"isError":true'*|"") fail "get_pattern_info failed: $info" ;; esac
# a wrong token must be refused
code=$(curl -sS -o /dev/null -w '%{http_code}' --max-time 20 -H 'Authorization: Bearer wrong' \
    -d '{"jsonrpc":"2.0","id":3,"method":"tools/list"}' "http://127.0.0.1:$port/mcp")
[ "$code" = 401 ] || fail "a wrong token gave HTTP $code instead of 401"
echo "OK"
