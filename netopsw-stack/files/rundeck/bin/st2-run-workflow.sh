#!/usr/bin/env bash
set -euo pipefail

# This script runs inside the Rundeck container to trigger a StackStorm action
# Requires env vars: ST2_AUTH_URL, ST2_API_URL, ST2_USERNAME, ST2_PASSWORD

if [[ -z "${ST2_AUTH_URL:-}" || -z "${ST2_API_URL:-}" ]]; then
  echo "Missing ST2 endpoints" >&2
  exit 1
fi

USER=${ST2_USERNAME:-st2admin}
PASS=${ST2_PASSWORD:-Ch@ngeMe}
WAIT=${ST2_WAIT_EXECUTION:-1}

ACTION_REF="$1"; shift || true
PARAMS_JSON="$1"; shift || true

if [[ -z "$ACTION_REF" || -z "$PARAMS_JSON" ]]; then
  echo "Usage: st2-run-workflow.sh <action.ref> '<json-params>'" >&2
  exit 2
fi

# Authenticate to ST2 and get a token (no jq dependency)
AUTH_RESP=$(curl -s -k -X POST "${ST2_AUTH_URL%/}/tokens" \
  -H 'Content-Type: application/json' \
  -d "{\"username\":\"$USER\",\"password\":\"$PASS\"}")
TOKEN=$(echo "$AUTH_RESP" | sed -n 's/.*"token"\s*:\s*"\([^"]\+\)".*/\1/p')

if [[ -z "$TOKEN" || "$TOKEN" == "null" ]]; then
  echo "Failed to obtain ST2 auth token" >&2
  exit 3
fi

# Trigger action
EXEC=$(curl -s -k -X POST "${ST2_API_URL%/}/executions" \
  -H "X-Auth-Token: $TOKEN" \
  -H 'Content-Type: application/json' \
  -d "{\"action\":\"$ACTION_REF\",\"parameters\":$PARAMS_JSON}")

# Extract execution id without jq
EXEC_ID=$(echo "$EXEC" | sed -n 's/.*"id"\s*:\s*"\([^"]\+\)".*/\1/p')
if [[ -z "$EXEC_ID" || "$EXEC_ID" == "null" ]]; then
  echo "Failed to start execution: $EXEC" >&2
  exit 4
fi

echo "Started execution: $EXEC_ID"

if [[ "$WAIT" == "1" ]]; then
  # Poll until completed
  while true; do
    STATE=$(curl -s -k -H "X-Auth-Token: $TOKEN" "${ST2_API_URL%/}/executions/$EXEC_ID" | sed -n 's/.*"status"\s*:\s*"\([^"]\+\)".*/\1/p')
    echo "Status: $STATE"
    case "$STATE" in
      succeeded|failed|canceled|abandoned)
        break
        ;;
      *)
        sleep 2
        ;;
    esac
  done
  curl -s -k -H "X-Auth-Token: $TOKEN" "${ST2_API_URL%/}/executions/$EXEC_ID"
fi
