#!/usr/bin/env bash
set -euo pipefail

# Export local DB to a dump file.
# Usage: ./scripts/export_local_db.sh /tmp/christmas_gifts.dump

OUT_FILE=${1:-/tmp/christmas_gifts.dump}

echo "Exporting local Postgres (host: localhost:5432, user: postgres, db: christmas_gifts) to $OUT_FILE"

# If the DB is inside the docker container `christmas-db`, use docker exec fallback
if docker ps --format '{{.Names}}' | grep -q '^christmas-db$'; then
  echo "Detected docker container 'christmas-db' — using docker exec pg_dump"
  docker exec -i christmas-db pg_dump --format=custom --no-owner --no-acl -U postgres -d christmas_gifts > "$OUT_FILE"
else
  pg_dump --format=custom --no-owner --no-acl -h localhost -p 5432 -U postgres -d christmas_gifts -f "$OUT_FILE"
fi

echo "Export complete: $OUT_FILE"
