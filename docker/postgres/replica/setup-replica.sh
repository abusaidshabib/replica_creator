#!/bin/bash
set -e

echo "Waiting for primary to be ready..."
until pg_isready -h db_primary -p 5432 -U postgres; do
  sleep 2
done
echo "Primary is ready!"

if [ ! -f "$PGDATA/standby.signal" ]; then
  echo "Setting up replica for first time..."

  rm -rf "$PGDATA"/*

  pg_basebackup \
    -h db_primary \
    -p 5432 \
    -U postgres \
    -D "$PGDATA" \
    -P \
    -R \
    --wal-method=stream \
    --checkpoint=fast

  echo "Base backup complete!"

  # Fix permissions — pg_basebackup runs as root, postgres user needs ownership
  chown -R postgres:postgres "$PGDATA"
  chmod 700 "$PGDATA"
else
  echo "Replica already initialized, skipping basebackup."
fi

echo "Starting replica postgres..."
exec gosu postgres postgres -D "$PGDATA"