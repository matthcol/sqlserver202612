#!/bin/bash
# mssql n'a pas de convention docker-entrypoint-initdb.d comme Postgres/MySQL :
# ce script tourne dans un service "mssql-init" a part (depends_on mssql healthy),
# et ne rejoue pas les scripts si la base dbmovie existe deja.
set -e

SQLCMD="/opt/mssql-tools18/bin/sqlcmd -S mssql -U sa -P $MSSQL_SA_PASSWORD -C -b"

EXISTS=$($SQLCMD -h -1 -Q "SET NOCOUNT ON; SELECT CASE WHEN DB_ID('dbmovie') IS NULL THEN 0 ELSE 1 END")
EXISTS=$(echo "$EXISTS" | tr -d '[:space:]')

if [ "$EXISTS" = "1" ]; then
  echo "$0: dbmovie already exists, skipping."
  exit 0
fi

$SQLCMD -Q "CREATE DATABASE dbmovie"

for f in /scripts-sql/*.sql; do
  echo "$0: running $f"
  $SQLCMD -d dbmovie -i "$f"
done
