# Spec-Driven Development (SDD) con Spec Kit + Antigravity

Questa guida spiega **come usare Spec-Driven Development (SDD)** in modo pratico usando:
- **Spec Kit** (tool e struttura)
- **Antigravity** (agente AI)

La guida è divisa in:
1. Pre-step (installazione, una sola volta)
2. Creazione di un nuovo progetto
3. Utilizzo quotidiano (workflow SDD)

---

## 1️⃣ Cos’è Spec-Driven Development (SDD)

Spec-Driven Development è un approccio in cui **il codice è l’ultimo step**, non il primo.

**Flusso obbligatorio:**
`Constitution → Spec → Plan → Tasks → Implement`

**Obiettivi:**
- Evitare scope creep
- Rendere le decisioni esplicite
- Mantenere tracciabilità tra requisiti e codice
- Usare l’AI come esecutore, non come improvvisatore

### 1.1 Il Segreto dei "Comandi"

**Cosa devi capire subito:**
Quelli che vedi in Spec Kit (es. `/speckit.specify`) **NON sono comandi reali** da terminale (Spec Kit non intercetta slash command).

Questi "comandi" sono **Prompt Concettuali**.
Stanno dicendo: *"Se usi un AI agent, ecco cosa devi chiedergli per seguire il metodo."*

👉 **Spec Kit documenta il metodo.**
👉 **Antigravity esegue il lavoro.**

Con Antigravity, questi comandi diventano:
- **Workflow** (se li configuri)
- **Prompt in chat** (istruzioni manuali)


---

## 2️⃣ PRE-STEP (una sola volta)

Questi step si fanno **una sola volta sulla macchina**.

### 2.1 Requisiti
- Git installato
- Git Bash / terminale
- Antigravity installato

### 2.2 Installare `uv`
`uv` è il tool consigliato per installare la CLI di Spec Kit.

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

Riavvia il terminale oppure esegui:
```bash
source ~/.local/bin/env
```

Verifica:
```bash
uv --version
```

### 2.3 Installare Spec Kit (CLI specify)
```bash
uv tool install specify-cli --from git+https://github.com/github/spec-kit.git
```

Verifica:
```bash
specify check
```

> **⚠️ Nota importante:**
> NON serve tenere clonato il repo spec-kit. La CLI viene installata globalmente (`~/.local/bin/specify`).

---

## 3️⃣ Creare un nuovo progetto con Spec Kit

### 3.1 Creare il progetto (repo)
```bash
mkdir my-new-project
cd my-new-project
git init
```

### 3.2 Aprire il progetto in Antigravity
Apri Antigravity e carica come workspace:
- `my-new-project/`

> **⚠️ Attenzione:** Non aprire il repo `spec-kit`.

### 3.3 Inizializzare Spec Kit nel progetto
Dal terminale nel root del progetto:
```bash
specify init . --ai gemini --ignore-agent-tools
```

**Risultato:**
```text
my-new-project/
├── .specify/
│   ├── memory/
│   │   └── constitution.md
│   ├── scripts/
│   └── templates/
└── .git/
```

Spec Kit ora è attivo nel progetto.

---

## 4️⃣ Preparare Antigravity per SDD (consigliato)

### 4.1 Creare struttura agent
```bash
mkdir -p .agent/workflows
mkdir -p .agent/rules
```

### 4.2 Regola SDD fondamentale
File: `.agent/rules/sdd.md`

```markdown
- Segui sempre il flusso Spec-Driven:
  Constitution → Spec → Plan → Tasks → Implement.
- I file sotto .specify/ sono la fonte di verità.
- Non implementare codice senza spec e task approvati.
- Chiedi conferma prima di eseguire comandi di terminale.
```

Questa regola evita che l’agente parta “a intuito”.

---

## 5️⃣ Utilizzo: flusso Spec-Driven Development

### 5.1 Constitution (1 volta per progetto)
**Scopo:** definire regole di qualità, architettura, test.

**Output:** `.specify/memory/constitution.md`

**Comando (concettuale):**
```text
/speckit.constitution
```

🤖 **Come usarlo con Antigravity:**
> "Agisci come Spec Kit. Aiutami a scrivere la constitution del progetto e salvala in .specify/memory/constitution.md. Chiedimi le domande necessarie, ma non decidere al posto mio."


### 5.2 Spec (per ogni feature)
**Scopo:** definire cosa va fatto e perché (niente decisioni tecniche premature).

**Output:** `.specify/specs/<id>-<feature>/spec.md`

**Contiene:**
- Overview
- Goals / Non-goals
- User stories
- Requisiti funzionali
- Edge case
- Edge case
- Acceptance criteria

🤖 **Come usarlo con Antigravity:**
> "Voglio creare una nuova feature. Guidami nella scrittura di una spec seguendo Spec Kit e salvala sotto .specify/specs/. Chiedimi tutto ciò che serve, senza inventare requisiti."


### 5.3 Plan
**Scopo:** decidere come implementare la spec.

**Output:** `.specify/specs/<feature>/plan.md`

**Include:**
- Architettura
- Moduli
- Data model / API
- Strategia test
- Rischi e trade-off

🤖 **Come usarlo con Antigravity:**
> "Usando la spec corrente e la constitution, crea un plan tecnico. Esplicita trade-off e alternative. Salva in plan.md."


### 5.4 Tasks
**Scopo:** spezzare il piano in unità eseguibili.

**Output:** `.specify/specs/<feature>/tasks.md`

**Ogni task ha:**
- Scopo
- File da toccare
- Dipendenze
- Acceptance criteria
- Marker `[P]` se parallelizzabile

🤖 **Come usarlo con Antigravity:**
> "Scomponi il plan in task eseguibili. Ogni task deve avere scopo, file coinvolti e acceptance criteria."


### 5.5 Implement
**Scopo:** scrivere codice solo seguendo i task.

**Regole:**
- Un task alla volta
- Niente extra fuori scope
- Test obbligatori
- Comandi terminale solo previa conferma

**Output:**
- Codice
- Test
- Riepilogo finale

🤖 **Come usarlo con Antigravity:**
> "Implementa i task in ordine. Non aggiungere nulla fuori scope. Chiedi conferma prima di eseguire comandi."

### 5.6 Prompt "Enhancement" (Superpoteri Opzionali)

Questi comandi non fanno avanzare il flusso, ma ne migliorano drasticamente la qualità.

#### 🔍 `/speckit.clarify` — Ridurre Ambiguità
**Cosa fa:** L'AI analizza la spec e ti fa domande per trovare "buchi" logici.
**Quando:** Requisiti vaghi, domini complessi.
**Prompt:**
> "Analizza la spec e fammi domande di chiarimento prima di pianificare."

#### 🧠 `/speckit.checklist` — Qualità e Completezza
**Cosa fa:** Genera una checklist di verifica per essere sicuri di non aver dimenticato nulla.
**Quando:** Dopo il plan, prima dei tasks.
**Prompt:**
> "Genera una checklist per verificare che il plan copra tutti i requisiti della spec."

#### 🔎 `/speckit.analyze` — Coerenza Globale
**Cosa fa:** Confronta Spec, Plan e Task per trovare incoerenze o rischi.
**Quando:** Prima di implementare (l'ultima linea di difesa).
**Prompt:**
> "Analizza spec, plan e tasks e segnalami incongruenze o rischi prima di implementare."


---

## 6️⃣ Regole d’oro

1. **La spec è più importante del codice.**
2. **Se qualcosa non è nella spec → è fuori scope.**
3. **Se il plan è debole → l’implementazione sarà fragile.**
4. **L’AI non decide il perché, solo il come.**

---

## 7️⃣ Struttura finale di un progetto SDD

```text
my-project/
├── .specify/
│   ├── memory/
│   │   └── constitution.md
│   ├── specs/
│   │   └── 001-feature-name/
│   │       ├── spec.md
│   │       ├── plan.md
│   │       └── tasks.md
│   ├── scripts/
│   └── templates/
├── .agent/
│   ├── rules/
│   └── workflows/
├── src/
└── README.md
```

---

## 8️⃣ Quando usare SDD

**SDD è ideale per:**
- Progetti medi / grandi
- Lavoro con AI
- Team
- Sistemi che evolvono nel tempo

**Non è ideale per:**
- Script throw-away
- POC di 30 minuti
