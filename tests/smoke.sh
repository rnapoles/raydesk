#!/bin/sh
# End-to-end check of the CLI: receive, store, filter and delete.
set -eu
CLI=./bin/raydesk-cli
PORT=${PORT:-23999}
DIR=$(mktemp -d)
DB="$DIR/test.sqlite"
"$CLI" --config "$DIR/none.ini" --db "$DB" --port "$PORT" >"$DIR/out" 2>&1 &
PID=$!
trap 'kill $PID 2>/dev/null || true; rm -rf "$DIR"' EXIT
sleep 1

fail() { echo "FAIL: $1"; cat "$DIR/out"; exit 1; }
post() {
    curl -sf -H 'Content-Type: application/json' -d "$1" "http://127.0.0.1:$PORT/" >/dev/null
}
history() { "$CLI" "$@" --config "$DIR/none.ini" --db "$DB" 2>/dev/null; }

post '{"uuid":"a","payloads":[{"type":"log","content":{"values":["Olá AÇÃO"]}}]}'
post '{"uuid":"a","payloads":[{"type":"color","content":{"color":"red"}}]}'
post '{"uuid":"b","payloads":[{"type":"executed_query","content":{"sql":"select 1"}}]}'
post '{"uuid":"c","payloads":[{"type":"create_lock","content":{"name":"L1"}}]}'
sleep 1

curl -s "http://127.0.0.1:$PORT/locks/L1" | grep -q '"active" *: *false' || fail "lock not released"
history list | grep -q 'select 1' || fail "entry not stored"
history list --search ação | grep -q 'AÇÃO' || fail "unicode search"
history list --color red | grep -q 'AÇÃO' || fail "color filter"
post '{"uuid":"u","payloads":[{"type":"log","content":{"values":["\u65e5\u672c \ud83d\ude00"]}}]}'
sleep 1
history list | grep -q '日本 😀' || fail "escaped unicode"
history delete --search 日本 --yes | grep -q '^Deleted 1 ' || fail "delete by text"
history delete --type Query | grep -q '^1 entries match' || fail "preview"
history delete --type Query --yes | grep -q '^Deleted 1 ' || fail "delete"
if history delete >/dev/null; then fail "unfiltered delete accepted"; fi
if history delete --search= --yes >/dev/null; then fail "empty filter accepted"; fi
history delete --all --yes | grep -q '^Deleted 2 ' || fail "delete all"

kill -TERM $PID
wait $PID || fail "unclean shutdown"
echo "All smoke tests passed"
