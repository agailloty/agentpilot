# Deployment Reference

For quick-start installation, see the root [README.md](../README.md).

## Configuration (`.env` & Server Environment Variables)

The root [`docker-compose.yml`](../docker-compose.yml) reads `.env` (copy from [`.env.example`](../.env.example), never commit `.env`).

| Variable | Default | Description |
| --- | --- | --- |
| `AGENTPILOT_BIND_IP` | `127.0.0.1` | Host IP published by Docker Compose (set to your Tailscale or LAN IP, never `0.0.0.0`). |
| `AGENTPILOT_PORT` | `8080` | Host port published by Docker Compose. |
| `MOBILE_TOKEN` | *(required in Compose)* | Bearer secret for the web UI / mobile API (`mobile` scope). |
| `RUNNER_TOKEN` | *(required in Compose)* | Bearer secret for `agentpilot-runner` (`runner` scope). |
| `AGENTPILOT_VERSION` | `latest` | GHCR image tag (`latest`, semver like `0.2.0`, or `sha-<commit>`). |
| `AGENTPILOT_NTFY_URL` | *(empty)* | Optional self-hosted ntfy base URL (LAN/Tailscale only). |
| `AGENTPILOT_NTFY_TOPIC` | *(empty)* | Optional ntfy topic for approval and session-end alerts. |
| `AGENTPILOT_APPROVAL_IDLE_MS` | `1500` | Idle delay (ms) before raising an approval alert. |
| `AGENTPILOT_TOKENS` | *(built by Compose)* | Direct server format: comma-separated `name:scope:secret` entries. |
| `AGENTPILOT_LISTEN_ADDR` | `127.0.0.1:8080` | Server TCP listen address (`0.0.0.0:8080` inside container only). |
| `AGENTPILOT_DATA_DIR` | `./data` | SQLite DB and session snapshot directory (`/data` in container). |
| `AGENTPILOT_MANIFESTS_DIR` | `../docs/AgentManifests` | Agent JSON manifests directory (`/app/manifests` in container). |
| `AGENTPILOT_WEB_DIR` | *(empty)* | Built React SPA directory (`/app/web` in container). |

## Runner Flags / Environment Variables

| Flag | Environment Variable | Description |
| --- | --- | --- |
| `--server` | `AGENTPILOT_SERVER_URL` | Server URL (`http(s)://` or `ws(s)://`, required). |
| `--token` | `AGENTPILOT_RUNNER_TOKEN` | Runner-scope Bearer secret (required). |
| `--name` | `AGENTPILOT_MACHINE_NAME` | Machine display name (default: hostname). |
| `--roots` | `AGENTPILOT_PROJECT_ROOTS` | Comma-separated project root directories. |

## Persistent Data

The Docker volume `agentpilot_data` is mounted at `/data` and holds the SQLite database (`agentpilot.db`, including hashed tokens) and compressed session snapshots.

## Building Locally

```sh
docker build -f deploy/Dockerfile -t ghcr.io/agailloty/agentpilot-server:latest .
docker compose up -d
```

## Security Rails

- Never expose `agentpilot-server` to the public Internet or bind `0.0.0.0` on the host.
- Every `/api/*`, `/ws/*`, and `/healthz` request requires a valid `Authorization: Bearer <token>` (or WebSocket `bearer.<token>` subprotocol); unauthenticated requests return `401`.
- Tokens are stored only as SHA-256 hashes in SQLite. Additional tokens can be created or revoked from **Settings** in the web UI.
- `agentpilot-runner` connects outbound only and never opens a listening socket.
