#!/bin/bash

# notifier.sh
# Script che gira in background e monitora il file .sdd_events per notifiche
# Quando rileva nuovi eventi, emette un suono

EVENTS_FILE=".sdd_events"
LAST_CONTENT_FILE="/tmp/.sdd_notifier_lastcontent"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${CYAN}=== SDD Notifier ===${NC}"
echo -e "Monitoring ${YELLOW}$(pwd)/$EVENTS_FILE${NC}"
echo -e "Format: [HH:MM:SS] EVENT"
echo -e "Events: BLOCCATA, INPUT, COMPLETATO"
echo -e "${GREEN}Press Ctrl+C to stop${NC}"
echo ""

# Create events file if it doesn't exist
touch "$EVENTS_FILE"

# Initialize last content hash
if [ ! -f "$LAST_CONTENT_FILE" ]; then
    cat "$EVENTS_FILE" 2>/dev/null > "$LAST_CONTENT_FILE"
fi

# Function to play sound (Windows compatible)
play_sound() {
    local event_type="$1"
    
    if command -v powershell &> /dev/null; then
        if [[ "$event_type" == *"INPUT"* ]]; then
            # Due note ascendenti piacevoli (Do-Mi)
            powershell -Command "[console]::beep(523, 150); [console]::beep(659, 200)" 2>/dev/null
        elif [[ "$event_type" == *"COMPLETATO"* ]]; then
            # Tre note ascendenti armoniose (Do-Mi-Sol)
            powershell -Command "[console]::beep(523, 120); [console]::beep(659, 120); [console]::beep(784, 180)" 2>/dev/null
        elif [[ "$event_type" == *"BLOCCATA"* ]]; then
            # Due note discendenti basse (Sol-Do)
            powershell -Command "[console]::beep(392, 250); [console]::beep(262, 350)" 2>/dev/null
        else
            # Nota singola neutra
            powershell -Command "[console]::beep(440, 180)" 2>/dev/null
        fi
    else
        echo -ne '\a'
    fi
    
    echo -e "${GREEN}[$(date '+%H:%M:%S')] NOTIFIED: $event_type${NC}"
}

# Main monitoring loop
echo -e "${CYAN}Waiting for events...${NC}"

while true; do
    if [ -f "$EVENTS_FILE" ]; then
        # Read current content
        CURRENT_CONTENT=$(cat "$EVENTS_FILE" 2>/dev/null)
        LAST_CONTENT=$(cat "$LAST_CONTENT_FILE" 2>/dev/null)
        
        # Check if file has new content
        if [ -n "$CURRENT_CONTENT" ] && [ "$CURRENT_CONTENT" != "$LAST_CONTENT" ]; then
            echo -e "${YELLOW}[$(date '+%H:%M:%S')] New event detected!${NC}"
            echo -e "${CYAN}Content: $CURRENT_CONTENT${NC}"
            
            # Convert to uppercase for matching
            UPPER_CONTENT=$(echo "$CURRENT_CONTENT" | tr '[:lower:]' '[:upper:]')
            
            if [[ "$UPPER_CONTENT" == *"BLOCCATA"* ]]; then
                play_sound "IA SI E BLOCCATA"
            elif [[ "$UPPER_CONTENT" == *"INPUT"* ]]; then
                play_sound "IA RICHIEDE INPUT UTENTE"
            elif [[ "$UPPER_CONTENT" == *"COMPLETATO"* ]]; then
                play_sound "IA HA COMPLETATO IL TASK"
            else
                play_sound "UNKNOWN EVENT"
            fi
            
            # Save current as last and clear file
            echo "$CURRENT_CONTENT" > "$LAST_CONTENT_FILE"
            > "$EVENTS_FILE"
        fi
    fi
    
    # Poll every 1 second (faster response)
    sleep 1
done
