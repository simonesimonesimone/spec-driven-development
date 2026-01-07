# Product Context: SDD Helper Script

## 1. Vision
Lo scopo di questo progetto è **automatizzare e semplificare l'adozione dello Spec-Driven Development (SDD)** per l'utente.
Lo script `sdd.sh` agisce come un "assistente personale" (wizard) che:
1.  Verifica che l'ambiente sia pronto (dipendenze).
2.  Configura la struttura del progetto se mancante.
3.  Guida l'utente attraverso le fasi del metodo: Spec → Plan → Task → Implement.

## 2. Target Audience
- **Utente Principale**: Lo sviluppatore stesso (Simone).
- **Livello Tecnico**: Sviluppatore che vuole seguire il metodo senza dover ricordare a memoria tutti i passaggi manuali o i prompt da copia-incollare.

## 3. Core Features (Scope)
- **Environment Check**: Verifica presenza di Git, Spec Kit CLI, Antigravity rules.
- **Interactive Wizard**: Un menu testuale che chiede "Cosa vuoi fare oggi?" (Nuova Feature, Continua Task, ecc.).
- **Scaffolding Automatico**: Creazione automatica delle cartelle `.specify`, `.agent`, ecc.
- **Workflow Guide**: Suggerire il prossimo passo logico (es. "Hai finito la spec, ora fai il plan").

## 4. Out of Scope
- **Non è una GUI**: Rimane uno script da terminale (bash).
- **Non sostituisce l'AI**: Lo script prepara il terreno, ma il lavoro di pensiero (scrivere spec/plan) lo fa l'Agente AI (Antigravity).
- **Non gestisce il deployment**: Focus solo sul ciclo di sviluppo (Dev Loop).

## 5. Success Metrics
- Riduzione del tempo di setup di un nuovo task.
- Zero errori "dimenticanza" (es. dimenticare di aggiornare i task prima di codare).
