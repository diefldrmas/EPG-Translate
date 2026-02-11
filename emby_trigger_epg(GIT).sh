#!/bin/bash

# --- Configuration ---
EMBY_URL="http://localhost:8096"
API_KEY="XXXXXXXXXXXXXXXXXXXXX"


# 1. Get the Task ID
TASK_ID=$(curl -s "$EMBY_URL/emby/ScheduledTasks?api_key=$API_KEY" | \
    python3 -c "import sys, json; data = json.load(sys.stdin); \
    print(next(item['Id'] for item in data if item['Name'] == 'Refresh Guide'))")

if [ -z "$TASK_ID" ]; then
    echo "Error: Could not find 'Refresh Guide' Task ID."
    exit 1
fi

echo "Found Task ID: $TASK_ID"

# 2. Trigger the Refresh
echo "Triggering EPG Refresh..."
curl -s -X POST "$EMBY_URL/emby/ScheduledTasks/Running/$TASK_ID?api_key=$API_KEY" -d "" > /dev/null

# 3. Monitor Status
echo -n "Progress: Starting..."
while true; do
    TASK_INFO=$(curl -s "$EMBY_URL/emby/ScheduledTasks/$TASK_ID?api_key=$API_KEY")
    
    # Python 'get' method allows us to provide a default value (0) if the key is missing
    STATE=$(echo "$TASK_INFO" | python3 -c "import sys, json; print(json.load(sys.stdin).get('State', 'Unknown'))")
    PROGRESS=$(echo "$TASK_INFO" | python3 -c "import sys, json; \
        val = json.load(sys.stdin).get('CurrentProgressPercentage', 0); \
        print(round(float(val), 1))")

    if [ "$STATE" == "Idle" ]; then
        echo -e "\nDone! EPG data is updated."
        break
    else
        printf "\rProgress: %s%% (%s)       " "$PROGRESS" "$STATE"
        sleep 5
    fi
done