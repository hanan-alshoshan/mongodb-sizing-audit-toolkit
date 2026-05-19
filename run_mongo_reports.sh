#!/bin/bash

set -u

HOST_FILE="${1:-host_info.csv}"
MONGOSH_BIN="${MONGOSH_BIN:-/var/lib/mongodb-mms-automation/bin/mongosh}"
JS_FILE="${JS_FILE:-scripts/d.js}"
CONNECT_TIMEOUT_MS="${CONNECT_TIMEOUT_MS:-3000}"
SERVER_SELECTION_TIMEOUT_MS="${SERVER_SELECTION_TIMEOUT_MS:-3000}"

if [[ ! -f "$HOST_FILE" ]]; then
    echo "ERROR: Input file not found: $HOST_FILE"
    exit 1
fi

if [[ ! -f "$JS_FILE" ]]; then
    echo "ERROR: JavaScript report file not found: $JS_FILE"
    exit 1
fi

if [[ ! -x "$MONGOSH_BIN" ]]; then
    echo "ERROR: mongosh not found or not executable: $MONGOSH_BIN"
    echo "Set MONGOSH_BIN if your mongosh path is different."
    exit 1
fi

tail -n +2 "$HOST_FILE" | while IFS=',' read -r pass FileName hostname; do
    pass=$(echo "$pass" | xargs)
    FileName=$(echo "$FileName" | xargs)
    hostname=$(echo "$hostname" | xargs)

    if [[ -z "$pass" || -z "$FileName" || -z "$hostname" ]]; then
        echo "Skipping invalid line: pass=$pass FileName=$FileName hostname=$hostname"
        continue
    fi

    clean_hostname=$(echo "$hostname" | sed 's#^https\?://##' | sed 's#/$##')

    CONNECTION_URI="mongodb://mms-automation:${pass}@${clean_hostname}:27017/admin?connectTimeoutMS=${CONNECT_TIMEOUT_MS}&serverSelectionTimeoutMS=${SERVER_SELECTION_TIMEOUT_MS}&directConnection=true"

    echo "Checking connection: $clean_hostname"

    if "$MONGOSH_BIN" "$CONNECTION_URI" --eval "db.runCommand({ ping: 1 })" --quiet > /dev/null 2>&1; then
        echo "Connected: $clean_hostname"
        echo "Running report: ${FileName}.csv"

        "$MONGOSH_BIN" "$CONNECTION_URI" "$JS_FILE" --quiet > "${FileName}.csv"

        if [[ $? -eq 0 && -s "${FileName}.csv" ]]; then
            echo "Saved: ${FileName}.csv"
        else
            echo "Report failed or empty for $clean_hostname"
            rm -f "${FileName}.csv"
        fi
    else
        echo "No connection: $clean_hostname. Skipping and no CSV created."
    fi

    echo "----------------------------------------"
done
