#!/bin/bash

# notifier.sh
# Script che gira in background e monitora il file .sdd_events per notifiche
# Quando rileva nuovi eventi, emette un suono

EVENTS_FILE=".sdd_events"
LAST_LINE_FILE="/tmp/.sdd_notifier_lastline"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}=== SDD Notifier 🔔 ===${NC}"
echo -e "Monitoring ${YELLOW}$EVENTS_FILE${NC} for AI events..."
echo -e "Events: 'ia si è bloccata', 'ia richiede input utente', 'ia ha completato il task'"
echo -e "${GREEN}Press Ctrl+C to stop${NC}"
echo ""

# Create events file if it doesn't exist
touch "$EVENTS_FILE"

# Initialize last line counter
if [ ! -f "$LAST_LINE_FILE" ]; then
    wc -l < "$EVENTS_FILE" > "$LAST_LINE_FILE"
fi

# Function to play sound (Windows compatible)
play_sound() {
    local event_type="$1"
    
    # Triple beep for attention
    if command -v powershell &> /dev/null; then
        powershell -Command "
            [console]::beep(800, 200)
            Start-Sleep -Milliseconds 100
            [console]::beep(1000, 200)
            Start-Sleep -Milliseconds 100
            [console]::beep(1200, 300)
        " 2>/dev/null
    else
        # Linux/Mac fallback
        for i in 1 2 3; do
            echo -ne '\a'
            sleep 0.2
        done
    fi
    
    echo -e "${YELLOW}🔔 [$(date '+%H:%M:%S')] $event_type${NC}"
}

# Main monitoring loop
while true; do
    if [ -f "$EVENTS_FILE" ]; then
        CURRENT_LINES=$(wc -l < "$EVENTS_FILE")
        LAST_LINES=$(cat "$LAST_LINE_FILE" 2>/dev/null || echo "0")
        
        if [ "$CURRENT_LINES" -gt "$LAST_LINES" ]; then
            # New lines detected - read them
            NEW_EVENTS=$(tail -n $((CURRENT_LINES - LAST_LINES)) "$EVENTS_FILE")
            
            # Check for known events
            while IFS= read -r line; do
                if [[ "$line" == *"ia si è bloccata"* ]]; then
                    play_sound "IA SI È BLOCCATA"
                elif [[ "$line" == *"ia richiede input utente"* ]]; then
                    play_sound "IA RICHIEDE INPUT UTENTE"
                elif [[ "$line" == *"ia ha completato il task"* ]]; then
                    play_sound "IA HA COMPLETATO IL TASK"
                elif [[ -n "$line" ]]; then
                    # Generic event
                    play_sound "$line"
                fi
            done <<< "$NEW_EVENTS"
            
            # Update last line counter
            echo "$CURRENT_LINES" > "$LAST_LINE_FILE"
        fi
    fi
    
    # Poll every 2 seconds
    sleep 2
done
