#!/bin/bash
# The README's "Extra: Using docker-compose to run both containers", run without a terminal:
# start both services with docker-shell-compose.sh and, inside the CLI container, check that it reaches the
# bucket (cli.py -m) and Label Studio by its service name (cli.py -t -k <token>).
# The token is read from Label Studio's database, never printed, and masked in the output.
# Usage (from the repo folder):  bash scripts/compose_check.sh
set -euo pipefail
cd "$(dirname "$0")/.."    # the repo folder
export MSYS_NO_PATHCONV=1

TOKEN_SQL="import sqlite3; c = sqlite3.connect('file:/label-studio/data/label_studio.sqlite3?mode=ro', uri=True); print(c.execute('select key from authtoken_token where user_id=1').fetchone()[0])"
# Label Studio's data folder is a bind mount, so the token can be read before the container exists.
TOKEN=$(docker run --rm --entrypoint python -v "$(pwd)/docker-volumes/label-studio:/label-studio/data:ro" \
          heartexlabs/label-studio:latest -c "$TOKEN_SQL")
[ ${#TOKEN} -eq 40 ] || { echo "unexpected token length ${#TOKEN}"; exit 1; }

cat <<EOF | bash docker-shell-compose.sh 2>&1 | grep -vE '^#[0-9]+ ' | sed "s/$TOKEN/[token]/g"
echo "--- waiting for data-label-studio:8080"
for i in \$(seq 1 60); do curl -sf http://data-label-studio:8080/health && break; sleep 2; done; echo
python cli.py -m | grep -E '^(Name|Cors|Location):'
python cli.py -t -k $TOKEN | grep -E '^Number of'
EOF
