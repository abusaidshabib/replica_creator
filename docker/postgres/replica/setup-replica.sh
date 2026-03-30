# #!/bin/bash
# set -e

# echo "Waiting for primary to be ready..."
# until pg_isready -h db_primary -p 5432 -U postgres; do
#   sleep 2
# done
# echo "Primary is ready!"

# if [ ! -f "$PGDATA/standby.signal" ]; then
#   echo "Setting up replica for first time..."

#   rm -rf "$PGDATA"/*

#   pg_basebackup \
#     -h db_primary \
#     -p 5432 \
#     -U postgres \
#     -D "$PGDATA" \
#     -P \
#     -R \
#     --wal-method=stream \
#     --checkpoint=fast

#   echo "Base backup complete!"

#   # Fix permissions — pg_basebackup runs as root, postgres user needs ownership
#   chown -R postgres:postgres "$PGDATA"
#   chmod 700 "$PGDATA"
# else
#   echo "Replica already initialized, skipping basebackup."
# fi

# echo "Starting replica postgres..."
# exec gosu postgres postgres -D "$PGDATA"

#!/bin/bash
set -e

PGDATA=/var/lib/postgresql/data
PRIMARY_HOST=db_primary
PRIMARY_PORT=5432
REPL_USER=postgres
REPL_PASSWORD=postgres

echo "=== Setting up PostgreSQL Replica ==="

# If data directory is empty, take base backup from primary
if [ ! -s "$PGDATA/PG_VERSION" ]; then
    echo "Data directory empty → performing pg_basebackup from primary..."

    # Remove any partial data
    rm -rf "$PGDATA"/*

    # Take base backup with -R (creates standby.signal + postgresql.auto.conf)
    pg_basebackup \
        -h "$PRIMARY_HOST" \
        -p "$PRIMARY_PORT" \
        -U "$REPL_USER" \
        -D "$PGDATA" \
        -Fp \
        -Xs \
        -P \
        -R \
        --wal-method=stream

    echo "Base backup completed."
else
    echo "Data directory already exists. Skipping base backup."
fi

# Ensure we are in replica mode (standby.signal should already be there from -R)
if [ ! -f "$PGDATA/standby.signal" ]; then
    touch "$PGDATA/standby.signal"
fi

echo "Starting PostgreSQL as replica..."
exec docker-entrypoint.sh postgres