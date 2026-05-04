# 🐛 Troubleshooting

## Container won't start

```bash
docker compose logs warpgate
```

The most common causes are an incorrect path to `warpgate.yaml` or a volume permission issue.

## Port already in use

```bash
sudo ss -tlnp | grep <port>
```

Fix: change the port in `.env` (e.g. `SSH_PORT=2223`) and recreate the container:

```bash
docker compose up -d --force-recreate
```

## Admin UI not reachable

1. Check your firewall: `sudo ufw status` — make sure port `8888` is allowed.
2. Confirm the container is running: `docker compose ps`.
3. Make sure you are using **https**, not http.

## SSH: `Connection refused`

- Make sure `SSH_PORT` is open: `sudo ufw allow 2222/tcp`.
- Confirm the SSH listener is enabled: `ssh.enable: true` in `warpgate.yaml`.

## SSH: `Permission denied`

- Make sure the user has a role that is listed in the target's `allow_roles`.
- Double-check the credentials (password or SSH key) are correct.

## Reset all data

> ⚠️ This removes all users, targets, and session recordings!

```bash
docker compose down -v
docker compose up -d
```

## Inspect the database

```bash
docker exec -it warpgate sqlite3 /data/db ".tables"
```
