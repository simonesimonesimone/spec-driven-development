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
echo -e "Events: 'IA SI E BLOCCATA', 'IA RICHIEDE INPUT UTENTE', 'IA HA COMPLETATO IL TASK'"
echo -e "${GREEN}Press Ctrl+C to stop${NC}"
echo ""

# Create events file if it doesn't exist
touch "$EVENTS_FILE"

# Initialize last line counter
if [ ! -f "$LAST_LINE_FILE" ]; then
    wc -l < "$EVENTS_FILE" > "$LAST_LINE_FILE"
fi

# Function to play sound (Windows compatible)
# Suoni più piacevoli con frequenze armoniose (scala musicale)
play_sound() {
    local event_type="$1"
    
    if command -v powershell &> /dev/null; then
        if [[ "$event_type" == *"IA RICHIEDE INPUT UTENTE"* ]]; then
            # Due note ascendenti piacevoli (Do-Mi) - richiede attenzione
            powershell -Command "[console]::beep(523, 150); [console]::beep(659, 200)" 2>/dev/null
        elif [[ "$event_type" == *"IA HA COMPLETATO IL TASK"* ]]; then
            # Tre note ascendenti armoniose (Do-Mi-Sol) - successo!
            powershell -Command "[console]::beep(523, 120); [console]::beep(659, 120); [console]::beep(784, 180)" 2>/dev/null
        elif [[ "$event_type" == *"IA SI E BLOCCATA"* ]] || [[ "$event_type" == *"BLOCCATA"* ]]; then
            # Due note discendenti basse (Sol-Do) - problema
            powershell -Command "[console]::beep(392, 250); [console]::beep(262, 350)" 2>/dev/null
        else
            # Nota singola neutra (La 440Hz - nota di riferimento)
            powershell -Command "[console]::beep(440, 180)" 2>/dev/null
        fi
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
            
            # Check for known events (case-insensitive matching)
            shopt -s nocasematch
            while IFS= read -r line; do
                # Pattern senza accenti per massima compatibilità
                if [[ "$line" == *"BLOCCATA"* ]] || [[ "$line" == *"SI E BLOCCATA"* ]]; then
                    play_sound "IA SI E BLOCCATA"
                elif [[ "$line" == *"INPUT UTENTE"* ]] || [[ "$line" == *"RICHIEDE INPUT"* ]]; then
                    play_sound "IA RICHIEDE INPUT UTENTE"
                elif [[ "$line" == *"COMPLETATO"* ]] || [[ "$line" == *"HA COMPLETATO IL TASK"* ]]; then
                    play_sound "IA HA COMPLETATO IL TASK"
                elif [[ -n "$line" ]]; then
                    # Generic event - stampa la riga originale
                    play_sound "$line"
                fi
            done <<< "$NEW_EVENTS"
            shopt -u nocasematch
            
            # Cancella le righe processate dal file eventi
            > "$EVENTS_FILE"
            echo "0" > "$LAST_LINE_FILE"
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
