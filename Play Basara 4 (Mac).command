#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
PY=$(command -v python3 || echo /usr/bin/python3)
for cand in /opt/homebrew/bin/python3 /usr/local/bin/python3; do
    if [[ -x $cand ]] && "$cand" -c 'import tkinter' 2>/dev/null; then
        PY=$cand
        break
    fi
done
exec "$PY" launcher/basara4_launcher.py "$@"
