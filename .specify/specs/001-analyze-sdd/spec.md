# Spec: 001-analyze-sdd

## Goal
Analizzare le feature implementate del progetto `sdd.sh` e verificare che siano corrette e ben organizzate, in particolare:
- Controllo delle dipendenze (Git, uv, Spec Kit)
- Creazione e gestione di `.specify/`
- Creazione e gestione di `.agent/rules/`

## User Scenarios

### Scenario 1: Analisi di Correttezza
L'utente esegue `sdd.sh`. Lo script deve:
1. Verificare che i controlli delle dipendenze funzionino correttamente.
2. Verificare che la struttura `.specify/` sia creata e popolata.
3. Verificare che `.agent/rules/sdd.md` esista e contenga le regole SDD.

### Scenario 2: Analisi di Organizzazione
L'utente vuole assicurarsi che il codice `sdd.sh` sia ben strutturato:
- Funzioni modulari (`check_dependencies`, `ensure_scaffolding`).
- Ordine logico delle operazioni (Branch prima del Prompt).
- Messaggi chiari all'utente.

## Acceptance Criteria
- [ ] `sdd.sh` passa tutti i controlli di dipendenza senza errori.
- [ ] La struttura `.specify/` viene creata correttamente al primo run.
- [ ] `.agent/rules/sdd.md` viene creato con le regole corrette.
- [ ] Il flusso Git (check/create/switch branch) funziona senza confusione per l'utente.
- [ ] L'errore `grep: unknown option` è risolto.

## Out of Scope
- Non è richiesta l'implementazione di nuove feature.
- Non è richiesta la modifica del flusso AI (solo analisi).
