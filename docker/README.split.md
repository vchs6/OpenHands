# Independent OpenHands images

Build from the repository root. The backend versions come from
`config/defaults.json`, the same source used for the all-in-one image.

```sh
agent_version=$(node -p "require('./config/defaults.json').versions.agentServer")
agent_image=$(node -p "require('./config/defaults.json').images.agentServer")
automation_version=$(node -p "require('./config/defaults.json').versions.automation")

docker build -f docker/Dockerfile.frontend -t openhands-frontend:local .
docker build -f docker/Dockerfile.agent-server -t openhands-agent-server:local \
  --build-arg AGENT_SERVER_IMAGE="$agent_image:$agent_version-python" .
docker build -f docker/Dockerfile.automation -t openhands-automation:local \
  --build-arg AGENT_SERVER_VERSION="$agent_version" \
  --build-arg AUTOMATION_VERSION="$automation_version" .
```

The frontend serves the SPA by itself. To connect the full stack, provide the
backend URLs to the frontend container and publish only the frontend port.
This local example also mounts a shared workspace so Automation can dispatch
conversations that use files staged in its workspace.

```sh
docker network create openhands-split
docker volume create openhands-workspaces

session_key=$(openssl rand -hex 32)
# Keep these two encryption keys in your deployment secrets across restarts.
agent_secret=$(openssl rand -hex 32)
automation_secret=$(openssl rand -hex 32)

docker run -d --name agent-server --network openhands-split \
  -v openhands-agent-state:/home/openhands/.openhands \
  -v openhands-workspaces:/home/openhands/.openhands/agent-canvas/workspaces \
  -e OH_SESSION_API_KEYS_0="$session_key" -e OH_SECRET_KEY="$agent_secret" \
  openhands-agent-server:local

docker run -d --name automation --network openhands-split \
  -v openhands-automation-state:/data \
  -v openhands-workspaces:/home/openhands/.openhands/agent-canvas/workspaces \
  -e AUTOMATION_WORKSPACE_BASE=/home/openhands/.openhands/agent-canvas/workspaces \
  -e AUTOMATION_AGENT_SERVER_URL=http://agent-server:18000 \
  -e AUTOMATION_AGENT_SERVER_API_KEY="$session_key" \
  -e AUTOMATION_LOCAL_API_KEY="$session_key" \
  -e AUTOMATION_KV_SECRET="$automation_secret" \
  -e AUTOMATION_BASE_URL=http://frontend:8000 \
  openhands-automation:local

docker run -d --name frontend --network openhands-split \
  -p 127.0.0.1:8000:8000 \
  -e AGENT_SERVER_URL=http://agent-server:18000 \
  -e AUTOMATION_URL=http://automation:18001 \
  -e VSCODE_URL=http://agent-server:8001 \
  -e SESSION_API_KEY="$session_key" \
  openhands-frontend:local --allow-lan-session-key

curl -fsS http://127.0.0.1:8000/alive
curl -fsS http://127.0.0.1:8000/api/automation/health
```

Open `http://127.0.0.1:8000/`. Use session-key injection only with a trusted
loopback deployment because it makes the key available to the browser.
Set `AUTOMATION_BASE_URL` to an address reachable by callback consumers if
they run outside this Docker network. Automation uses SQLite under `/data`
by default. Set `AUTOMATION_DB_URL` to use PostgreSQL.

Build with `--build-arg VITE_BASE_PATH=/canvas` to serve the SPA under
`/canvas/`. The API and WebSocket routes remain at the origin root.
