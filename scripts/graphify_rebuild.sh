#!/usr/bin/env bash
#
# graphify_rebuild.sh — baut den graphify-Graphen sequenziell neu.
#
# Warum es das gibt:
# graphify extrahiert ab 20 ungecachten Dateien parallel über einen
# ProcessPoolExecutor. Dessen POSIX-Semaphoren blockt die nono-Sandbox mit
# "SemLock: [Errno 1] Operation not permitted". Kleine Commits laufen deshalb
# im post-commit-Hook durch, große Umbauten (viele Moves, Massen-Edits) nicht —
# der Graph bleibt dann still veraltet. Dieses Skript zwingt die sequenzielle
# Extraktion und baut den Graphen vollständig neu.
#
# Nutzung:
#   scripts/graphify_rebuild.sh            # normal
#   scripts/graphify_rebuild.sh --force    # auch schreiben, wenn der Graph
#                                          # weniger Knoten hat (nach Löschungen)
#
# Der Python-Interpreter des graphify-Tools wird aus der Shebang-Zeile des
# `graphify`-Befehls gelesen, damit uv-Updates automatisch mitgehen.
# Überschreibbar mit GRAPHIFY_PYTHON=/pfad/zu/python.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

if [ -z "${GRAPHIFY_PYTHON:-}" ]; then
    GRAPHIFY_BIN="$(command -v graphify || true)"
    if [ -z "$GRAPHIFY_BIN" ]; then
        echo "graphify nicht gefunden. Installieren oder GRAPHIFY_PYTHON setzen." >&2
        exit 1
    fi
    GRAPHIFY_PYTHON="$(head -n 1 "$GRAPHIFY_BIN" | sed 's/^#!//')"
fi

if [ ! -x "$GRAPHIFY_PYTHON" ]; then
    echo "Kein ausführbarer Python-Interpreter: $GRAPHIFY_PYTHON" >&2
    exit 1
fi

# force nur durchreichen, wenn ausdrücklich verlangt
FORCE=false
for arg in "$@"; do
    case "$arg" in
        --force) FORCE=true ;;
        -h|--help)
            sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "Unbekanntes Argument: $arg" >&2
            exit 2
            ;;
    esac
done

FORCE="$FORCE" PYTHONHASHSEED=0 "$GRAPHIFY_PYTHON" - <<'PY'
import os
import sys
from pathlib import Path

import graphify.extract as extract_mod

# Ab dieser Schwelle parallelisiert graphify. Hochsetzen = sequenziell.
extract_mod._PARALLEL_THRESHOLD = 10 ** 9

from graphify.watch import _rebuild_code

force = os.environ.get("FORCE", "").lower() == "true"
ok = _rebuild_code(Path("."), force=force)
sys.exit(0 if ok else 1)
PY
