#!/bin/bash

set -u

: "${publicApi:?ERROR: publicApi environment variable is required}"
: "${privateApi:?ERROR: privateApi environment variable is required}"

BASE_URL="https://cloud.mongodb.com/api/public/v1.0/groups"
PAGE=1

echo "project_name,project_id"

while true; do
    response=$(curl --user "$publicApi:$privateApi" --digest \
        --header "Accept: application/json" \
        --silent --show-error \
        --request GET "$BASE_URL?itemsPerPage=100&pageNum=$PAGE")

    count=$(echo "$response" | grep -o '"id"[[:space:]]*:[[:space:]]*"[^"]*"' | wc -l | xargs)

    if [[ "$count" == "0" ]]; then
        break
    fi

    echo "$response" \
        | tr -d '\n' \
        | sed 's/},{/}\n{/g' \
        | awk -F'"' '
            {
                name="";
                id="";
                for (i=1; i<=NF; i++) {
                    if ($i == "name") { name=$(i+2) }
                    if ($i == "id") { id=$(i+2) }
                }
                if (name != "" && id != "") {
                    print name "," id
                }
            }'

    PAGE=$((PAGE + 1))
done
