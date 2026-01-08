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
    
    # Define sound parameters based on event type
    # Windows PowerShell [console]::beep(frequency, duration_ms)
    local freq=1000
    local dur=200
    
    if [[ "$event_type" == *"IA RICHIEDE INPUT UTENTE"* ]]; then
        # High pitch, attention (User Input)
        freq=1600
        dur=300
    elif [[ "$event_type" == *"IA HA COMPLETATO IL TASK"* ]]; then
        # Very high pitch, quick (Success)
        freq=2400
        dur=150
    elif [[ "$event_type" == *"IA SI È BLOCCATA"* ]]; then
        # Low pitch, long (Error/Blocked)
        freq=400
        dur=800
    fi

    if command -v powershell &> /dev/null; then
        # Windows: Single beep with specific frequency/duration
        powershell -Command "[console]::beep($freq, $dur)" 2>/dev/null
    else
        # Linux/Mac fallback (generic beep)
        echo -ne '\a'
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

        # Cleanup if file is too large (keep it lightweight)
        if [ "$CURRENT_LINES" -gt 100 ]; then
            echo -e "${CYAN}🧹 Cleaning up $EVENTS_FILE (limit reached)${NC}"
            > "$EVENTS_FILE"
            echo "0" > "$LAST_LINE_FILE"
        fi
    fi
    
    # Poll every 2 seconds
    sleep 2
done
