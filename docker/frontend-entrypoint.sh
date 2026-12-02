#!/bin/sh
set -eu

if [ -n "${AGENT_SERVER_URL:-}" ]; then
  for route in /api /server_info /sockets /alive /health /ready /docs /redoc /openapi.json; do
    set -- "$@" --route "$route=${AGENT_SERVER_URL}"
  done
fi

if [ -n "${AUTOMATION_URL:-}" ]; then
  set -- "$@" --route "/api/automation=${AUTOMATION_URL}"
fi

if [ -n "${VSCODE_URL:-}" ]; then
  set -- "$@" --route "/vscode=${VSCODE_URL}" --vscode-base-path /vscode --no-referrer-prefix /vscode
fi

exec node /opt/agent-canvas/static-server.mjs \
  --host 0.0.0.0 --port "${PORT:-8000}" --dir /opt/agent-canvas/frontend \
  --base-path "$AGENT_CANVAS_BASE_PATH" "$@"
