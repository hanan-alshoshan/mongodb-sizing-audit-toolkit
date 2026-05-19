#!/bin/bash

set -u

PROJECT_FILE="${1:-project_ids.txt}"

: "${publicApi:?ERROR: publicApi environment variable is required}"
: "${privateApi:?ERROR: privateApi environment variable is required}"

if [[ ! -f "$PROJECT_FILE" ]]; then
    echo "ERROR: Project file not found: $PROJECT_FILE" >&2
    exit 1
fi

echo "pass,FileName,hostname"

while IFS= read -r PROJECT_ID; do
    PROJECT_ID=$(echo "$PROJECT_ID" | xargs)

    if [[ -z "$PROJECT_ID" || "$PROJECT_ID" == project_id ]]; then
        continue
    fi

    response=$(curl --user "$publicApi:$privateApi" --digest \
      --header "Accept: application/json" \
      --silent --show-error \
      --request GET "https://cloud.mongodb.com/api/public/v1.0/groups/$PROJECT_ID/automationConfig?pretty=true")

    password=$(echo "$response" | sed -n 's/.*"autoPwd"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)

    hostname=$(echo "$response" \
        | grep -o '"hostname"[[:space:]]*:[[:space:]]*"[^"]*\(pd-r\|prod-r\|r-\)[^"]*"' \
        | head -n 1 \
        | cut -d '"' -f 4)

    replica_name=$(echo "$response" | sed -n '/"replicaSets"/,/}/s/.*"_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
    shard_name=$(echo "$response" | sed -n '/"sharding"/,/}/s/.*"name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)

    if [[ -n "$shard_name" ]]; then
        file_name="$shard_name"
    elif [[ -n "$replica_name" ]]; then
        file_name="$replica_name"
    else
        file_name="$PROJECT_ID"
    fi

    if [[ -n "$password" && -n "$hostname" ]]; then
        echo "$password,$file_name,$hostname"
    else
        echo "WARNING: Missing password or hostname for project $PROJECT_ID" >&2
    fi

done < "$PROJECT_FILE"
