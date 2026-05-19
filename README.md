# MongoDB Sizing Audit Toolkit

A small MongoDB operations toolkit to collect database and collection size reports across multiple MongoDB hosts.

This is useful for finding:
- oversized clusters
- badly sized clusters
- clusters with very small data but large infrastructure
- databases with large collections
- candidates for cleanup, right-sizing, or deeper capacity review

## What it does

The toolkit reads host details from `host_info.csv`, connects to each MongoDB host with `mongosh`, runs a MongoDB JavaScript report, and creates one CSV report per host.

## Repo structure

```text
mongodb-sizing-audit-toolkit/
├── README.md
├── .gitignore
├── scripts/
│   ├── d.js
│   ├── run_mongo_reports.sh
│   ├── extract_projects.sh
│   └── extract_host_info_from_automation.sh
└── samples/
    └── host_info.sample.csv
```

## Input file format

Create a file named `host_info.csv` in the repo root.

```csv
pass,FileName,hostname
test123,live,mongo-server-live.test.com
test123,dsw,mongo-server-dsw.test.com
test123,work,mongo-work-live.test.com
test123,node,mongo-node-live.test.com
```

Do not include `http://` or `https://` in the hostname.

## Run the report

```bash
chmod +x scripts/*.sh
./scripts/run_mongo_reports.sh host_info.csv
```

The script creates one CSV per host using the `FileName` column.

Example:

```text
live.csv
dsw.csv
work.csv
node.csv
```

## Report output

Each report includes:

1. All non-system databases with size in MB and GB.
2. For each database, the top 5 largest collections by size.

System databases excluded:

```text
admin
local
config
```

## Connection behavior

The runner uses short timeout settings so unreachable hosts are skipped quickly.

Timeouts used:

```text
connectTimeoutMS=3000
serverSelectionTimeoutMS=3000
```

If a host is unreachable, the script prints `No connection` and does not create a CSV file for that host.

## Cloud Manager / Atlas helper scripts

### Extract projects

```bash
export publicApi="YOUR_PUBLIC_API_KEY"
export privateApi="YOUR_PRIVATE_API_KEY"

./scripts/extract_projects.sh > projects.csv
```

Output:

```csv
project_name,project_id
Example Project,5f...
```

### Extract host info from automation config

This script reads project IDs from a file and tries to extract:

- automation password
- first hostname matching `prod-r`, `pd-r`, or `r-`
- replica set or shard name

```bash
./scripts/extract_host_info_from_automation.sh project_ids.txt > host_info.csv
```

Review `host_info.csv` before running reports.

## Security notes

Do not commit real passwords, API keys, or generated CSVs.

The `.gitignore` file excludes:

```text
host_info.csv
*.csv
.env
```

Only commit the sample file.
