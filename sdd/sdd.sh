#!/bin/bash

# sdd_status.sh
# The "Wizard" for Spec-Driven Development.
# Automatically detects project state and guides you to the next step.

SPEC_DIR=".specify"
MEMORY_DIR="$SPEC_DIR/memory"
SPECS_DIR="$SPEC_DIR/specs"
CONTEXT_FILE=".sdd_context"
RULES_DIR=".agent/rules"
EVENTS_FILE=".sdd_events"

# Standard notification instruction to append to all AI prompts
# Eventi supportati: IA HA COMPLETATO IL TASK, IA RICHIEDE INPUT UTENTE, IA SI E BLOCCATA
NOTIFY_INSTRUCTION="ISTRUZIONI NOTIFICA: Scrivi nel file .sdd_events (root del progetto) con formato [HH:MM:SS] EVENTO.
QUANDO SCRIVERE:
1. Scrivi [HH:MM:SS] IA RICHIEDE INPUT UTENTE - ogni volta che hai bisogno di una risposta/decisione dall'utente
2. Scrivi [HH:MM:SS] IA HA COMPLETATO IL TASK - quando hai finito tutto il lavoro richiesto
3. Scrivi [HH:MM:SS] IA SI E BLOCCATA - se non riesci a procedere per errori/problemi
NON usare emoji. Sovrascrivi il file ad ogni nuovo evento."

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== SDD Wizard 🧙 ===${NC}"

# --- PHASE 1: DEPENDENCY CHECKS & STATE MANAGEMENT ---

INSTALL_STATE_FILE=".sdd_install_status.md"

# Helper function
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check if we can skip installation checks
SKIP_INSTALL_CHECKS=false
if [ -f "$INSTALL_STATE_FILE" ]; then
    # Verify all dependencies are marked as complete
    if grep -q -- "- \[x\] Git" "$INSTALL_STATE_FILE" && \
       grep -q -- "- \[x\] uv" "$INSTALL_STATE_FILE" && \
       grep -q -- "- \[x\] Spec Kit" "$INSTALL_STATE_FILE"; then
        SKIP_INSTALL_CHECKS=true
        echo -e "${GREEN}✓ Dependencies verified (cached)${NC}"
    fi
fi

if [ "$SKIP_INSTALL_CHECKS" = false ]; then
    echo -e "${CYAN}Checking dependencies...${NC}"
    
    # Track installation status
    GIT_OK=false
    UV_OK=false
    SPECKIT_OK=false
    
    # 1. Check Git
    if command_exists git; then
        echo -e "${GREEN}✓ Git: $(git --version | head -n 1)${NC}"
        GIT_OK=true
    else
        echo -e "${RED}❌ Git not installed${NC}"
        echo -e "${YELLOW}Install: https://git-scm.com/download/win${NC}"
        exit 1
    fi
    
    # 2. Check uv
    if command_exists uv; then
        echo -e "${GREEN}✓ uv: $(uv --version)${NC}"
        UV_OK=true
    else
        echo -e "${YELLOW}⚠️  uv not found. Installing...${NC}"
        curl -LsSf https://astral.sh/uv/install.sh | sh
        
        # Source environment
        [ -f "$HOME/.local/bin/env" ] && source "$HOME/.local/bin/env"
        [ -f "$HOME/.cargo/env" ] && source "$HOME/.cargo/env"
        
        if command_exists uv; then
            echo -e "${GREEN}✓ uv installed: $(uv --version)${NC}"
            UV_OK=true
        else
            echo -e "${YELLOW}⚠️  uv installed but not in PATH. Restart terminal.${NC}"
        fi
    fi
    
    # 3. Check Spec Kit
    if command_exists specify; then
        echo -e "${GREEN}✓ Spec Kit installed${NC}"
        SPECKIT_OK=true
    else
        if uv tool list 2>/dev/null | grep -q "specify-cli"; then
            echo -e "${YELLOW}⚠️  Spec Kit installed but not in PATH${NC}"
            SPECKIT_OK=true
        else
            echo -e "${YELLOW}⚠️  Installing Spec Kit...${NC}"
            uv tool install specify-cli --from git+https://github.com/github/spec-kit.git
            if [ $? -eq 0 ]; then
                echo -e "${GREEN}✓ Spec Kit installed${NC}"
                SPECKIT_OK=true
            fi
        fi
    fi
    
    # Save installation state
    cat > "$INSTALL_STATE_FILE" <<EOF
# SDD Installation Status

Generated: $(date '+%Y-%m-%d %H:%M:%S')

## Dependencies

- [$([ "$GIT_OK" = true ] && echo "x" || echo " ")] Git
- [$([ "$UV_OK" = true ] && echo "x" || echo " ")] uv
- [$([ "$SPECKIT_OK" = true ] && echo "x" || echo " ")] Spec Kit

EOF
    
    [ "$GIT_OK" = true ] && [ "$UV_OK" = true ] && [ "$SPECKIT_OK" = true ] && \
        echo -e "${GREEN}✓ All dependencies ready${NC}"
fi

# Initialize Git repo if needed
if [ ! -d ".git" ]; then
    echo -e "${YELLOW}Initializing Git repository...${NC}"
    git init
    echo -e "${GREEN}✓ Git repository initialized${NC}"
fi

# 3.3 Check Spec Kit
if [ ! -d "$SPEC_DIR" ]; then
    echo -e "${RED}Step 3.3: Spec Kit not initialized.${NC}"
    read -p "Initialize Spec Kit now? (y/n) " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        specify init . --ai gemini --ignore-agent-tools
    else
        echo "Aborted."
        exit 1
    fi

    # Strict Check: Did initialization actually succeed?
    if [ ! -d "$SPEC_DIR" ]; then
        echo -e "${RED}❌ Spec Kit initialization failed or was not completed.${NC}"
        exit 1
    fi
    echo -e "${GREEN}✓ Spec Kit initialized${NC}"
else
    echo -e "${GREEN}✓ Spec Kit initialized (already present)${NC}"
fi

# 4.1 & 4.2 Agent Setup
if [ ! -d "$RULES_DIR" ]; then
    echo -e "${YELLOW}Step 4.1: Creating Agent structure...${NC}"
    mkdir -p .agent/workflows
    mkdir -p .agent/rules
fi

if [ ! -f "$RULES_DIR/sdd.md" ]; then
    echo -e "${YELLOW}Step 4.2: Creating SDD Rules for Agent...${NC}"
    cat <<EOF > "$RULES_DIR/sdd.md"
- Segui sempre il flusso Spec-Driven:
  Constitution → Spec → Plan → Tasks → Implement.
- I file sotto .specify/ sono la fonte di verità.
- Non implementare codice senza spec e task approvati.
- Chiedi conferma prima di eseguire comandi di terminale.
EOF
    echo -e "${GREEN}✓ Agent rules created${NC}"
else
    echo -e "${GREEN}✓ Agent rules present${NC}"
fi

# --- PHASE 2: AI WORKFLOW ---

# 5.1 Constitution
if [ ! -f "$MEMORY_DIR/constitution.md" ]; then
    echo -e "\n${RED}Step 5.1: Constitution missing.${NC}"
    echo -e "${CYAN}👉 IN ANTIGRAVITY CHAT, paste this:${NC}"
    echo -e "${YELLOW}\"Agisci come Tech Lead. Esegui /speckit.constitution analizzando i file del progetto per dedurre stack e stile. Crea una Constitution snella in .specify/memory/constitution.md. Fammi solo domande essenziali."
    echo -e ""
    echo -e "$NOTIFY_INSTRUCTION\"${NC}"
    exit 0
else
    echo -e "${GREEN}✓ Constitution present${NC}"
    
    # Check if it's still a template
    if grep -q "\[PRINCIPLE_" "$MEMORY_DIR/constitution.md"; then
        echo -e "\n${YELLOW}⚠️  Constitution is still a template (contains placeholders).${NC}"
        echo -e "${CYAN}👉 IN ANTIGRAVITY CHAT, paste this:${NC}"
        echo -e "${YELLOW}\"Agisci come Tech Lead. Esegui /speckit.constitution analizzando i file del progetto per dedurre stack e stile. Aggiorna .specify/memory/constitution.md. Fammi solo domande essenziali."
        echo -e ""
        echo -e "$NOTIFY_INSTRUCTION\"${NC}"
        exit 0
    fi
fi

# Context Management
CURRENT_FEATURE=""
START_TIME=""
if [ -f "$CONTEXT_FILE" ]; then
    # Format: feature-name|timestamp
    CONTEXT_LINE=$(cat "$CONTEXT_FILE" | grep -v '^\s*$' | tr -d '\r' | head -n 1)
    CURRENT_FEATURE=$(echo "$CONTEXT_LINE" | cut -d'|' -f1)
    START_TIME=$(echo "$CONTEXT_LINE" | cut -d'|' -f2)
    
    # Validate: if context exists but feature directory doesn't, it's corrupted
    if [ -n "$CURRENT_FEATURE" ] && [ ! -d "$SPECS_DIR/$CURRENT_FEATURE" ]; then
        echo -e "${YELLOW}⚠️  Context points to missing feature: '${CURRENT_FEATURE}'${NC}"
        echo -e "${CYAN}Clearing invalid context...${NC}"
        rm "$CONTEXT_FILE"
        CURRENT_FEATURE=""
        START_TIME=""
        echo -e "${GREEN}✓ Context cleared. You can now select a valid feature.${NC}"
        echo ""
    fi
fi

if [ -z "$CURRENT_FEATURE" ] || [ ! -d "$SPECS_DIR/$CURRENT_FEATURE" ]; then
    echo -e "\n${YELLOW}No active feature selected.${NC}"
    
    # ALWAYS check feature_list.md for next feature
    if [ ! -f "$MEMORY_DIR/product_context.md" ]; then
         echo -e "\n${YELLOW}Product Context missing.${NC}"
         echo -e "${CYAN}👉 IN ANTIGRAVITY CHAT, paste this:${NC}"
         echo -e "${YELLOW}\"Agisci come Product Owner. Intervistami per capire di cosa tratta l'applicazione e genera il file .specify/memory/product_context.md."
         echo -e ""
         echo -e "$NOTIFY_INSTRUCTION\"${NC}"
         exit 0
    fi
    
    FEATURE_LIST="$MEMORY_DIR/feature_list.md"
    if [ ! -f "$FEATURE_LIST" ]; then
         echo -e "\n${YELLOW}Feature List missing.${NC}"
         echo -e "${CYAN}👉 IN ANTIGRAVITY CHAT, paste this:${NC}"
         echo -e "${YELLOW}\"Agisci come Product Owner. Basandoti su .specify/memory/product_context.md, genera una lista prioritarizzata delle feature da implementare e salvala in .specify/memory/feature_list.md. Usa il formato markdown checklist per ogni feature: - [ ] 00X-nome-feature: Descrizione breve task."
         echo -e ""
         echo -e "$NOTIFY_INSTRUCTION\"${NC}"
         exit 0
    fi

    # Feature List Handling
    if [ ! -f "$FEATURE_LIST" ]; then
         # ... [Creation logic separate if needed, but assuming exists for now]
         echo -e "\n${YELLOW}Feature List missing.${NC}"
         exit 1
    fi

    echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CYAN}📋 BACKLOG FEATURE${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "Seleziona una feature da implementare."
    echo -e "Ogni feature segue il flusso: ${YELLOW}Spec → Plan → Tasks → Implement${NC}"
    echo ""
    
    declare -a F_NAMES
    declare -a F_DESCS
    declare -a F_STATUS
    declare -a F_MENU_LABELS

    # Read all feature lines
    while IFS= read -r line || [[ -n "$line" ]]; do
        # regex to match "- [x] name: desc" or "- [ ] name: desc"
        # permissive matching
        if [[ "$line" =~ -\ \[(.)\]\ ([^:]+):?(.*) ]]; then
            status_char="${BASH_REMATCH[1]}"
            name="${BASH_REMATCH[2]}"
            desc="${BASH_REMATCH[3]}"
            
            # Clean up whitespace
            # Clean up whitespace using bash parameter expansion
            name="${name#"${name%%[![:space:]]*}}"}"
            name="${name%"${name##*[![:space:]]}"}"
            desc="${desc#"${desc%%[![:space:]]*}}"}"
            desc="${desc%"${desc##*[![:space:]]}"}"
            
            F_NAMES+=("$name")
            F_DESCS+=("$desc")
            F_STATUS+=("$status_char")
            
            if [ "$status_char" == "x" ] || [ "$status_char" == "X" ]; then
                F_MENU_LABELS+=("[DONE] $name")
            else
                F_MENU_LABELS+=("[TODO] $name")
            fi
        fi
    done < "$FEATURE_LIST"

    if [ ${#F_NAMES[@]} -eq 0 ]; then
        echo "No features found in feature_list.md."
        exit 1
    fi

    echo -e "${CYAN}Select which feature to work on (DONE features are marked):${NC}"
    
    # Find first TODO feature as default suggestion
    DEFAULT_IDX=""
    for i in "${!F_STATUS[@]}"; do
        if [ "${F_STATUS[$i]}" != "x" ] && [ "${F_STATUS[$i]}" != "X" ]; then
            DEFAULT_IDX="$((i+1))"
            break
        fi
    done
    
    # Print custom colored menu with descriptions
    for i in "${!F_MENU_LABELS[@]}"; do
        label="${F_MENU_LABELS[$i]}"
        desc="${F_DESCS[$i]}"
        suggested=""
        if [ "$((i+1))" == "$DEFAULT_IDX" ]; then
            suggested=" ${BLUE}⭐${NC}"
        fi
        
        # Truncate description if too long
        if [ ${#desc} -gt 50 ]; then
            desc="${desc:0:47}..."
        fi
        
        if [[ "$label" == "[DONE]"* ]]; then
             echo -e "  ${GREEN}$((i+1)))${NC} ✅ ${F_NAMES[$i]}$suggested"
             echo -e "      ${GREEN}$desc${NC}"
        else
             echo -e "  ${YELLOW}$((i+1)))${NC} ⏳ ${F_NAMES[$i]}$suggested"
             echo -e "      $desc"
        fi
    done
    echo ""

    # Add option to create new feature (aligned with other options)
    echo -e "  ${CYAN}A)${NC} ➕ Aggiungi nuova feature"
    echo ""
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "📌 Inserisci un numero, premi ${YELLOW}Invio${NC} per il default, o ${CYAN}A${NC} per nuova feature."

    # Accept empty input as default
    if [ -n "$DEFAULT_IDX" ]; then
        read -p "Scelta [$DEFAULT_IDX]: " -r
        # If empty, use default
        if [ -z "$REPLY" ]; then
            REPLY="$DEFAULT_IDX"
        fi
    else
        read -p "Scelta: " -r
    fi

    # Handle "A" for new feature
    if [[ "$REPLY" =~ ^[Aa]$ ]]; then
        echo ""
        read -p "Nome feature (es: 003-mia-feature): " -r NEW_NAME
        read -p "Descrizione: " -r NEW_DESC
        echo "- [ ] $NEW_NAME: $NEW_DESC" >> "$FEATURE_LIST"
        echo -e "${GREEN}✓ Feature '$NEW_NAME' aggiunta a feature_list.md${NC}"
        echo -e "${CYAN}Ricarico il wizard...${NC}"
        exec bash "${BASH_SOURCE[0]}"
    fi
    if [[ "$REPLY" =~ ^[0-9]+$ ]] && [ "$REPLY" -ge 1 ] && [ "$REPLY" -le "${#F_MENU_LABELS[@]}" ]; then
        idx=$((REPLY-1))
        SELECTED_NAME="${F_NAMES[$idx]}"
        SELECTED_DESC="${F_DESCS[$idx]}"
        SELECTED_STATUS="${F_STATUS[$idx]}"
            
        echo -e "\n${BLUE}Selected: $SELECTED_NAME${NC}"
        
        if [ "$SELECTED_STATUS" == "x" ] || [ "$SELECTED_STATUS" == "X" ]; then
            echo -e "${GREEN}This feature is marked as completed.${NC}"
            read -p "Do you want to work on it anyway? (y/n) " -n 1 -r
            echo ""
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                 exit 0
            fi
        fi

        # 1. Handle Git Branch FIRST
        BRANCH_NAME="feature/$SELECTED_NAME"
        if git rev-parse --verify "$BRANCH_NAME" >/dev/null 2>&1; then
             echo -e "\n${YELLOW}Branch '$BRANCH_NAME' already exists.${NC}"
             if git checkout "$BRANCH_NAME" 2>/dev/null; then
                 echo -e "${GREEN}✓ Switched to existing branch '$BRANCH_NAME'${NC}"
             else
                 echo -e "${RED}Could not switch to branch (dirty state?).${NC}"
             fi
        else
             echo ""
             read -p "Create Git branch '$BRANCH_NAME'? (y/n) " -n 1 -r
             echo ""
             if [[ $REPLY =~ ^[Yy]$ ]]; then
                 if git checkout -b "$BRANCH_NAME" 2>/dev/null; then
                     echo -e "${GREEN}✓ Branch created and checked out${NC}"
                 else
                     echo -e "${RED}Failed to create branch.${NC}"
                 fi
             fi
        fi

        # 2. Save context with timestamp for time tracking
        echo "$SELECTED_NAME|$(date +%s)" > "$CONTEXT_FILE"

        # 3. Show AI Prompt (Now that we are on the correct branch)
        echo -e "\n${CYAN}👉 IN ANTIGRAVITY CHAT, paste this prompt to run the FULL workflow:${NC}"
        echo -e "${YELLOW}\"Esegui questi 3 comandi in sequenza per la feature '$SELECTED_NAME':"
        echo -e "1. /speckit.specify $SELECTED_NAME $SELECTED_DESC"
        echo -e "2. /speckit.plan"
        echo -e "3. /speckit.tasks"
        echo -e ""
        echo -e "IMPORTANTE: FERMATI DOPO LO STEP 3. NON IMPLEMENTARE CODICE ORA."
        echo -e ""
        echo -e "$NOTIFY_INSTRUCTION\"${NC}"
        
        exit 0
    else
        echo "Invalid selection."
        exit 1
    fi
    
    # Fallback/Dead code (menu loops until exit)
fi


echo -e "Active Feature: ${BLUE}$CURRENT_FEATURE${NC}"

# Show feature description from feature_list.md
if [ -f "$MEMORY_DIR/feature_list.md" ]; then
    FEATURE_DESC=$(grep "$CURRENT_FEATURE:" "$MEMORY_DIR/feature_list.md" | sed -n "s/.*$CURRENT_FEATURE: \(.*\)/\1/p")
    if [ -n "$FEATURE_DESC" ]; then
        echo -e "${CYAN}Description:${NC} $FEATURE_DESC"
    fi
fi

# Show elapsed time if timestamp exists
if [ -n "$START_TIME" ] && [[ "$START_TIME" =~ ^[0-9]+$ ]]; then
    CURRENT_TIME=$(date +%s)
    ELAPSED=$((CURRENT_TIME - START_TIME))
    HOURS=$((ELAPSED / 3600))
    MINUTES=$(((ELAPSED % 3600) / 60))
    if [ $ELAPSED -lt 60 ]; then
        echo -e "${YELLOW}⏱️  Working on this for: <1 minute${NC}"
    elif [ $HOURS -eq 0 ]; then
        echo -e "${YELLOW}⏱️  Working on this for: ${MINUTES}m${NC}"
    else
        echo -e "${YELLOW}⏱️  Working on this for: ${HOURS}h ${MINUTES}m${NC}"
    fi
fi

FEATURE_PATH="$SPECS_DIR/$CURRENT_FEATURE"

# 5.2 Spec
if [ ! -f "$FEATURE_PATH/spec.md" ]; then
    echo -e "\n${RED}Step 5.2: Spec missing.${NC}"
    echo -e "${CYAN}👉 IN ANTIGRAVITY CHAT, type:${NC}"
    echo -e "${YELLOW}\"/speckit.specify [your feature description]"
    echo -e ""
    echo -e "$NOTIFY_INSTRUCTION\"${NC}"
    
    echo ""
    read -p "Press Enter to exit, or 's' to switch feature: " -n 1 -r
    if [[ $REPLY =~ ^[Ss]$ ]]; then
       rm "$CONTEXT_FILE"
       echo -e "\n${GREEN}✓ Context cleared. Restarting wizard...${NC}"
       exec bash "${BASH_SOURCE[0]}"
    fi
    exit 0
else
    echo -e "${GREEN}✓ Spec present${NC}"
fi

# 5.3 Plan
if [ ! -f "$FEATURE_PATH/plan.md" ]; then
    echo -e "\n${RED}Step 5.3: Plan missing.${NC}"
    echo -e "${CYAN}👉 IN ANTIGRAVITY CHAT, type:${NC}"
    echo -e "${YELLOW}\"/speckit.plan"
    echo -e ""
    echo -e "$NOTIFY_INSTRUCTION\"${NC}"
    
    echo ""
    read -p "Press Enter to exit, or 's' to switch feature: " -n 1 -r
    if [[ $REPLY =~ ^[Ss]$ ]]; then
       rm "$CONTEXT_FILE"
       echo -e "\n${GREEN}✓ Context cleared. Restarting wizard...${NC}"
       exec bash "${BASH_SOURCE[0]}"
    fi
    exit 0
else
    echo -e "${GREEN}✓ Plan present${NC}"
fi

# 5.4 Tasks
if [ ! -f "$FEATURE_PATH/tasks.md" ]; then
    echo -e "\n${RED}Step 5.4: Tasks missing.${NC}"
    echo -e "${CYAN}👉 IN ANTIGRAVITY CHAT, type:${NC}"
    echo -e "${YELLOW}\"/speckit.tasks"
    echo -e ""
    echo -e "FORMATO RICHIESTO: Ogni task deve essere una checkbox: - [ ] Nome Task"
    echo -e ""
    echo -e "$NOTIFY_INSTRUCTION\"${NC}"
    
    echo ""
    read -p "Press Enter to exit, or 's' to switch feature: " -n 1 -r
    if [[ $REPLY =~ ^[Ss]$ ]]; then
       rm "$CONTEXT_FILE"
       echo -e "\n${GREEN}✓ Context cleared. Restarting wizard...${NC}"
       exec bash "${BASH_SOURCE[0]}"
    fi
    exit 0
else
    # Validate tasks.md format: must contain at least one checkbox
    TOTAL_TASKS=$(grep -cE "^\s*-\s*\[([ xX])\]" "$FEATURE_PATH/tasks.md" 2>/dev/null || echo "0")
    if [ "$TOTAL_TASKS" -eq 0 ]; then
        echo -e "${YELLOW}⚠️  Tasks file exists but has no valid checkboxes!${NC}"
        echo -e "${RED}Format required: - [ ] Task Name (with description below)${NC}"
        echo -e "${CYAN}👉 IN ANTIGRAVITY CHAT, regenerate with:${NC}"
        echo -e "${YELLOW}\"/speckit.tasks"
        echo -e ""
        echo -e "FORMATO RICHIESTO: Ogni task deve essere una checkbox: - [ ] Nome Task"
        echo -e ""
        echo -e "$NOTIFY_INSTRUCTION\"${NC}"
        
        echo ""
        read -p "Press Enter to exit, or 's' to switch feature: " -n 1 -r
        if [[ $REPLY =~ ^[Ss]$ ]]; then
           rm "$CONTEXT_FILE"
           echo -e "\n${GREEN}✓ Context cleared. Restarting wizard...${NC}"
           exec bash "${BASH_SOURCE[0]}"
        fi
        exit 0
    fi
    echo -e "${GREEN}✓ Tasks present ($TOTAL_TASKS tasks)${NC}"
fi

# 5.5 Implement
UNFINISHED=$(grep -cE "^\s*-\s*\[ \]" "$FEATURE_PATH/tasks.md" 2>/dev/null || echo "0")
if [ "$UNFINISHED" -gt 0 ]; then
    echo -e "\n${YELLOW}Step 5.5: Implementation in progress ($UNFINISHED tasks left).${NC}"
    echo -e "${CYAN}👉 IN ANTIGRAVITY CHAT, type:${NC}"
    echo -e "${YELLOW}\"/speckit.implement"
    echo -e ""
    echo -e "REGOLA: Dopo aver completato ogni task, aggiorna $FEATURE_PATH/tasks.md cambiando [ ] in [x] per i task completati."
    echo -e ""
    echo -e "$NOTIFY_INSTRUCTION\"${NC}"
    
    echo ""
    read -p "Press Enter to exit, or 's' to switch feature: " -n 1 -r
    if [[ $REPLY =~ ^[Ss]$ ]]; then
       rm "$CONTEXT_FILE"
       echo -e "\n${GREEN}✓ Context cleared. Restarting wizard...${NC}"
       exec bash "${BASH_SOURCE[0]}"
    fi
    exit 0
else
    echo -e "${GREEN}✓ All tasks completed!${NC}"
fi

# 5.6 Enhancement
echo -e "\n${BLUE}🎉 Feature '$CURRENT_FEATURE' is complete!${NC}"

# Show total time spent
if [ -n "$START_TIME" ] && [[ "$START_TIME" =~ ^[0-9]+$ ]]; then
    CURRENT_TIME=$(date +%s)
    TOTAL_ELAPSED=$((CURRENT_TIME - START_TIME))
    TOTAL_HOURS=$((TOTAL_ELAPSED / 3600))
    TOTAL_MINUTES=$(((TOTAL_ELAPSED % 3600) / 60))
    if [ $TOTAL_ELAPSED -lt 60 ]; then
        echo -e "${CYAN}⏱️  Total time: <1 minute${NC}"
    elif [ $TOTAL_HOURS -eq 0 ]; then
        echo -e "${CYAN}⏱️  Total time: ${TOTAL_MINUTES}m${NC}"
    else
        echo -e "${CYAN}⏱️  Total time: ${TOTAL_HOURS}h ${TOTAL_MINUTES}m${NC}"
    fi
fi

# Ask to complete feature
echo -e "\n${YELLOW}Next Actions:${NC}"
read -p "Mark '$CURRENT_FEATURE' as done in feature_list.md? (y/n) " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    # Update feature list
    sed -i "s/- \[ \] $CURRENT_FEATURE/- [x] $CURRENT_FEATURE/" "$MEMORY_DIR/feature_list.md"
    echo -e "${GREEN}✓ Marked as done in feature_list.md${NC}"
    
    # Offer to commit changes
    echo ""
    read -p "Commit your work now? (y/n) " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        git add -A
        git commit -m "Complete feature $CURRENT_FEATURE"
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}✓ Changes committed${NC}"
        else
            echo -e "${RED}Commit failed (may be nothing to commit)${NC}"
        fi
    fi

    # Offer to generate changelog
    echo ""
    read -p "Generate changelog for this feature? (y/n) " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        CHANGELOG_FILE="$FEATURE_PATH/CHANGELOG.md"
        echo "# Changelog: $CURRENT_FEATURE" > "$CHANGELOG_FILE"
        echo "" >> "$CHANGELOG_FILE"
        echo "**Completed**: $(date '+%Y-%m-%d %H:%M')" >> "$CHANGELOG_FILE"
        
        if [ -n "$START_TIME" ] && [[ "$START_TIME" =~ ^[0-9]+$ ]]; then
            DURATION_TEXT="${TOTAL_HOURS}h ${TOTAL_MINUTES}m"
            [ $TOTAL_HOURS -eq 0 ] && DURATION_TEXT="${TOTAL_MINUTES}m"
            echo "**Duration**: $DURATION_TEXT" >> "$CHANGELOG_FILE"
        fi
        
        echo "" >> "$CHANGELOG_FILE"
        echo "## Files Modified" >> "$CHANGELOG_FILE"
        git diff --stat HEAD~5 HEAD 2>/dev/null >> "$CHANGELOG_FILE" || echo "(Git stats unavailable)" >> "$CHANGELOG_FILE"
        
        echo "" >> "$CHANGELOG_FILE"
        echo "## Summary" >> "$CHANGELOG_FILE"
        if [ -f "$FEATURE_PATH/spec.md" ]; then
            grep "^## Goal" -A 3 "$FEATURE_PATH/spec.md" | tail -n +2 >> "$CHANGELOG_FILE" 2>/dev/null || echo "See spec.md for details." >> "$CHANGELOG_FILE"
        else
            echo "Feature implementation completed. See spec.md and plan.md for details." >> "$CHANGELOG_FILE"
        fi
        
        echo "" >> "$CHANGELOG_FILE"
        echo "## Related Documents" >> "$CHANGELOG_FILE"
        echo "- [Spec](file:///$FEATURE_PATH/spec.md)" >> "$CHANGELOG_FILE"
        echo "- [Plan](file:///$FEATURE_PATH/plan.md)" >> "$CHANGELOG_FILE"
        echo "- [Tasks](file:///$FEATURE_PATH/tasks.md)" >> "$CHANGELOG_FILE"
        
    echo -e "${GREEN}✓ Changelog created: $CHANGELOG_FILE${NC}"
    fi
    
    # Offer to commit changelog/final changes
    echo ""
    read -p "Commit changelog/final changes? (y/n) " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        git add -A
        git commit -m "Add changelog for feature $CURRENT_FEATURE"
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}✓ Changes committed${NC}"
        else
            echo -e "${RED}Commit failed (may be nothing to commit)${NC}"
        fi
    fi
    
    # Offer to merge branch if on a feature branch
    CURRENT_BRANCH=$(git branch --show-current 2>/dev/null)
    if [[ "$CURRENT_BRANCH" == "feature/$CURRENT_FEATURE" ]]; then
        echo ""
        read -p "Merge to master and delete feature branch? (y/n) " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            git checkout master 2>/dev/null
            git merge "feature/$CURRENT_FEATURE" --no-ff -m "Merge feature $CURRENT_FEATURE"
            if [ $? -eq 0 ]; then
                git branch -d "feature/$CURRENT_FEATURE"
                echo -e "${GREEN}✓ Merged to master and cleaned up${NC}"
            else
                echo -e "${RED}Merge failed, staying on feature branch${NC}"
                git checkout "feature/$CURRENT_FEATURE" 2>/dev/null
            fi
        fi
    fi
fi

echo -e ""
read -p "Start the next feature? (This will clear current context) (y/n) " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    rm "$CONTEXT_FILE"
    echo -e "${GREEN}✓ Context cleared. Restarting wizard...${NC}"
    echo "---------------------------------------------------"
    exec bash "${BASH_SOURCE[0]}" # Restart the script
else
    echo -e "${CYAN}Optional Enhancement Commands:${NC}"
    echo -e "1. ${YELLOW}/speckit.analyze${NC} - Cross-check spec/plan/tasks for inconsistencies"
    echo -e "2. ${YELLOW}/speckit.checklist${NC} - Generate quality validation checklist"
    echo -e "3. ${YELLOW}/speckit.clarify${NC} - Ask structured questions to de-risk ambiguous areas"
fi
