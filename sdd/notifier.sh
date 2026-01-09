#!/bin/bash

# notifier.sh
# Script che gira in background e monitora il file .sdd_events per notifiche
# Quando rileva l'evento COMPLETATO, emette un suono

EVENTS_FILE=".sdd_events"
LAST_CONTENT_FILE="/tmp/.sdd_notifier_lastcontent"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}=== SDD Notifier ===${NC}"
echo -e "Monitoring ${YELLOW}$(pwd)/$EVENTS_FILE${NC}"
echo -e "Event: COMPLETATO"
echo -e "${GREEN}Press Ctrl+C to stop${NC}"
echo ""

# Create events file if it doesn't exist
touch "$EVENTS_FILE"

# Initialize last content
cat "$EVENTS_FILE" 2>/dev/null > "$LAST_CONTENT_FILE"

# Function to play completion sound (Windows compatible)
play_sound() {
    if command -v powershell &> /dev/null; then
        # Tre note ascendenti armoniose (Do-Mi-Sol) - successo!
        powershell -Command "[console]::beep(523, 120); [console]::beep(659, 120); [console]::beep(784, 180)" 2>/dev/null
    else
        echo -ne '\a'
    fi
    
    echo -e "${GREEN}[$(date '+%H:%M:%S')] NOTIFIED: IA HA COMPLETATO IL TASK${NC}"
}

# Main monitoring loop
echo -e "${CYAN}Waiting for events...${NC}"

while true; do
    if [ -f "$EVENTS_FILE" ]; then
        CURRENT_CONTENT=$(cat "$EVENTS_FILE" 2>/dev/null)
        LAST_CONTENT=$(cat "$LAST_CONTENT_FILE" 2>/dev/null)
        
        # Check if file has new content with COMPLETATO
        if [ -n "$CURRENT_CONTENT" ] && [ "$CURRENT_CONTENT" != "$LAST_CONTENT" ]; then
            UPPER_CONTENT=$(echo "$CURRENT_CONTENT" | tr '[:lower:]' '[:upper:]')
            
            if [[ "$UPPER_CONTENT" == *"COMPLETATO"* ]]; then
                echo -e "${YELLOW}[$(date '+%H:%M:%S')] Event detected: $CURRENT_CONTENT${NC}"
                play_sound
            fi
            
            # Save and clear
            echo "$CURRENT_CONTENT" > "$LAST_CONTENT_FILE"
            > "$EVENTS_FILE"
        fi
    fi
    
    sleep 1
done
