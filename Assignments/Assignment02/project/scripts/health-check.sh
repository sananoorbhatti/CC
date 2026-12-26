#!/bin/bash

# Backend private IP addresses
backends=("10.0.10.114" "10.0.10.164" "10.0.10.97")

# Backend names
names=("web-1" "web-2" "web-3")

# Log file location
LOG_FILE="/var/log/backend-health.log"

# Check backend health every 30 seconds
while true
do
    for i in "${!backends[@]}"
    do
        IP="${backends[$i]}"
        NAME="${names[$i]}"

        STATUS=$(curl -s -o /dev/null -w "%{http_code}" \
            --connect-timeout 5 --max-time 10 "http://$IP/")

        TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

        if [ "$STATUS" = "200" ]; then
            echo "[$TIMESTAMP] $NAME ($IP): HEALTHY - HTTP $STATUS" | tee -a "$LOG_FILE"
        else
            echo "[$TIMESTAMP] ALERT: $NAME ($IP): FAILED - HTTP $STATUS" | tee -a "$LOG_FILE"
        fi
    done

    sleep 30
done
