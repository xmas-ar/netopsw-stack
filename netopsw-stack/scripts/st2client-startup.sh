#!/bin/bash

counter=0
backoff=10

# st2client startup and registration
while [ "$counter" -lt 5 ]; do
  ACTIONS=$(st2 action list)
  if [ "$?" -ne 0 ]; then
    echo "unable to reach downstream, will try again in $backoff seconds..."
    sleep "$backoff"
    counter=$((counter+1))
    backoff=$(awk -v backoff="$backoff" 'BEGIN{ printf "%.f", backoff * 1.5 }')
  elif [ "$ACTIONS" == "No matching items found" ]; then
    echo "No packs registered, will register"
    st2 pack register
  else
    echo "actions found st2client ready"

    # Ensure required packs are installed
    echo "Checking required packs (ansible, netbox)..."
    if ! st2 action list --pack=ansible >/dev/null 2>&1; then
      echo "Installing 'ansible' pack..."
      st2 pack install https://github.com/StackStorm-Exchange/stackstorm-ansible.git || true
    fi
    if ! st2 action list --pack=netbox >/dev/null 2>&1; then
      echo "Installing 'netbox' pack..."
      st2 pack install https://github.com/StackStorm-Exchange/stackstorm-netbox.git || true
    fi

    echo "Registering packs to pick up any changes..."
    st2 pack register
    sleep infinity
  fi
done

echo "Error! No packs were able to be registered due to st2 connect failures! You may need to load them manually."
sleep infinity
