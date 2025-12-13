#!/usr/bin/env bash
set -euo pipefail

# Usage: ./scripts/migrate_to_neon.sh /tmp/christmas_gifts.dump "postgresql://USER:PASS@HOST:PORT/DB?sslmode=require"

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <local-dump-file> <NEON_CONNECTION_STRING>"
  exit 2
fi

DUMP_FILE="$1"
NEON_CONN="$2"

if [ ! -f "$DUMP_FILE" ]; then
  echo "Dump file not found: $DUMP_FILE"
  exit 3
fi

echo "Restoring $DUMP_FILE to Neon..."

# Try a direct pg_restore using the NEON connection string
pg_restore --verbose --no-owner --no-acl --dbname="$NEON_CONN" "$DUMP_FILE"

echo "Restore completed."

echo "If there were errors about missing extensions, connect to Neon and run: CREATE EXTENSION IF NOT EXISTS \"uuid-ossp\";"
