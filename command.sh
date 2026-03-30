# Build and start
docker compose up -d

# Watch replica setup logs
docker logs pg_replica -f

# Verify replication on primary
docker exec -it pg_primary psql -U postgres -c \
  "SELECT client_addr, state FROM pg_stat_replication;"

# Verify replica is in recovery mode
docker exec -it pg_replica psql -U postgres -c \
  "SELECT pg_is_in_recovery();"
```

Expected output:
```
# On primary — should show replica connected
 client_addr  |   state
--------------+-----------
 172.x.x.x   | streaming

# On replica — should return true
 pg_is_in_recovery
-------------------
 t