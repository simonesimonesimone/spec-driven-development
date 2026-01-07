# Plan: 001-analyze-sdd

## Overview
Questo piano descrive come analizzare l'implementazione attuale di `sdd.sh` per verificare correttezza e organizzazione.

## Approccio

### 1. Analisi Dipendenze (AC-001, AC-002)
- Eseguire `sdd.sh` da una directory pulita (senza `.specify/`, `.agent/`).
- Verificare che Git, uv, e Spec Kit vengano rilevati/installati correttamente.
- Verificare che le directory vengano create.

### 2. Analisi Organizzazione Codice (AC-003, AC-004)
- Leggere `sdd.sh` e verificare:
  - Esistenza di funzioni modulari (`check_dependencies`, `ensure_scaffolding`).
  - Ordine corretto delle operazioni nel flusso di selezione feature (Branch → Prompt).
  - Messaggi user-friendly.

### 3. Fix Errore grep (AC-005)
- Identificare la riga che causa l'errore `grep: unknown option`.
- Proporre un fix.

## Verification Plan

### Test Manuale
1. Da una **nuova directory vuota**, eseguire `bash sdd.sh`.
2. Verificare che:
   - Non ci siano errori di dipendenza.
   - `.specify/` e `.agent/rules/sdd.md` vengano creati.
   - Selezionando una feature, il branch venga gestito correttamente (switch se esiste, create se no).
   - Il prompt AI venga mostrato DOPO la gestione del branch.
3. Verificare che l'errore `grep: unknown option` non appaia più (dopo il fix).
