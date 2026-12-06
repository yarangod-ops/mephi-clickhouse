#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
as_of=${AS_OF:-$(date -u +%F)}
campaign=${CAMPAIGN_ID:-1}
client=${CLICKHOUSE_CLIENT:-clickhouse-client}
# Remaining arguments, if present, are clickhouse-client connection options.
for sql in 0*.sql; do
    printf '\n=== %s ===\n' "$sql"
    "$client" "$@" --multiquery --param_as_of="$as_of" --param_campaign="$campaign" < "$sql"
done
