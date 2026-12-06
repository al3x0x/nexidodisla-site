#!/usr/bin/env bash
# Pull-based deploy for zeus. Run by nexido-site-update.timer every 5 minutes.
# If a new site image exists: deploy it, health-check it, and roll back automatically on failure.
set -euo pipefail

APP_DIR="${APP_DIR:-/opt/nexidodisla-site}"
IMAGE="${IMAGE:-ghcr.io/al3x0x/nexidodisla-site:latest}"
HEALTH_URL="${HEALTH_URL:-http://127.0.0.1:8080/healthz}"
LOCK="/run/lock/nexido-site-update.lock"

log() { echo "[$(date -Is)] $*"; }

exec 9>"$LOCK"
flock -n 9 || { log "another update is running; exiting"; exit 0; }

cd "$APP_DIR"

current_id="$(docker image inspect --format '{{.Id}}' "$IMAGE" 2>/dev/null || echo none)"
docker pull -q "$IMAGE" >/dev/null
new_id="$(docker image inspect --format '{{.Id}}' "$IMAGE")"

running_id="$(docker inspect --format '{{.Image}}' nexido-site 2>/dev/null || echo none)"
if [[ "$new_id" == "$running_id" ]]; then
  exit 0   # nothing to do
fi
BAD_FILE="$APP_DIR/.bad-image"
if [[ -f "$BAD_FILE" && "$(cat "$BAD_FILE")" == "$new_id" ]]; then
  exit 0   # this image already failed its health check; wait for a newer one
fi

log "new image detected: ${new_id:7:12} (running: ${running_id:7:12})"
if [[ "$current_id" != none && "$current_id" != "$new_id" ]]; then
  docker tag "$current_id" "${IMAGE%:*}:previous"
fi

docker compose up -d --no-deps site

for i in $(seq 1 15); do
  if curl -fsS --max-time 2 "$HEALTH_URL" >/dev/null; then
    log "deploy OK"
    rm -f "$BAD_FILE"
    docker image prune -f >/dev/null
    exit 0
  fi
  sleep 2
done

log "health check FAILED, rolling back"
echo "$new_id" > "$BAD_FILE"
if docker image inspect "${IMAGE%:*}:previous" >/dev/null 2>&1; then
  docker tag "${IMAGE%:*}:previous" "$IMAGE"
  docker compose up -d --no-deps site
  log "rolled back to previous image"
else
  log "no previous image to roll back to"
fi
exit 1
