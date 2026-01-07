# Shell Project Constitution

## Core Principles

### I. Safety First (Strict Mode)
Every script MUST start with the "Safe Mode" header to fail fast on errors:
```bash
set -euo pipefail
```
- **e**: Exit immediately if a command exits with a non-zero status.
- **u**: Treat unset variables as an error.
- **o pipefail**: Return value of a pipeline is the value of the last (rightmost) command to exit with a non-zero status.

### II. Portability & Compatibility
- Target **Bash 4.0+** (standard on most modern systems).
- Avoid OS-specific tools (like MacOS `sed` vs GNU `sed`) without checks.
- If a dependency (like `jq`, `curl`) is required, **check for its existence** at the start of the script.

### III. Idempotency
- Scripts should be safe to run multiple times.
- Check if a directory exists before creating it.
- Check if a line exists in a file before appending it.
- Use `mkdir -p` instead of `mkdir`.

### IV. Explicit is Better than Implicit
- Use long flags for readability in scripts (e.g., use `--force` instead of `-f` where possible/reasonable, or comment them).
- Variables should have descriptive names.
- Essential arguments must be validated at the start.

## Development Workflow

### 1. Help Text
Every script must have a `--help` or `-h` function that prints usage instructions.

### 2. Logging
- Use standard streams correctly:
  - Output results to `stdout`.
  - Log errors/warnings to `stderr`.

### 3. No "Magic" Side Effects
- Do not touch files outside the project directory or `/tmp` unless explicitly stated in the command purpose.
- Clean up temporary files on exit (use `trap`).
