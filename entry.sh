#!/bin/sh
# Blotel container entrypoint.
#
# With BLOTEL_S3_* set, the SQLite file is continuously replicated to an
# S3-compatible bucket (Tigris) by Litestream, and restored from it when
# the local disk is empty (fresh machine, replaced volume). Without them,
# plain blotel on the local disk.
set -e

DB="${BLOTEL_DATA_DIR:-/data}/blotel.db"

if [ -n "$BLOTEL_S3_BUCKET" ]; then
  export BLOTEL_S3_ENDPOINT="${BLOTEL_S3_ENDPOINT:-fly.storage.tigris.dev}"
  export BLOTEL_S3_PREFIX="${BLOTEL_S3_PREFIX:-blotel}"
  export LITESTREAM_ACCESS_KEY_ID="$BLOTEL_S3_ACCESS_KEY"
  export LITESTREAM_SECRET_ACCESS_KEY="$BLOTEL_S3_SECRET_KEY"
  litestream restore -if-db-not-exists -if-replica-exists "$DB"
  exec litestream replicate -exec blotel
fi

exec blotel
