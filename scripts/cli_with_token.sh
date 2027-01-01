#!/bin/bash
# The README's "View Annotations using CLI": python cli.py -p -k <token> and python cli.py -t -k <token>.
# Instead of copying the Access Token from Label Studio's Account & Settings page, read the same token
# (your user's API token) from Label Studio's database into a variable. It is never printed: any copy of it
# in the output is replaced by [token]. Label Studio 1.23 turns legacy tokens off by default, so first turn on
# Organization > API Tokens Settings > Legacy Tokens, or cli.py gets 401 (see Findings in the README).
# Needs Label Studio running (docker-shell.sh). Usage (from the repo folder):  bash scripts/cli_with_token.sh
set -euo pipefail
cd "$(dirname "$0")/.."    # the repo folder (docker-shell-CLI.sh uses it as the build context)
export MSYS_NO_PATHCONV=1

TOKEN=$(docker exec data-label-studio python -c "
import sqlite3
c = sqlite3.connect('file:/label-studio/data/label_studio.sqlite3?mode=ro', uri=True)
print(c.execute('select key from authtoken_token where user_id=1').fetchone()[0])
")
[ ${#TOKEN} -eq 40 ] || { echo "unexpected token length ${#TOKEN}"; exit 1; }

printf 'python cli.py -p -k %s\npython cli.py -t -k %s\n' "$TOKEN" "$TOKEN" \
  | bash docker-shell-CLI.sh 2>&1 \
  | grep -vE '^#[0-9]+ ' \
  | sed "s/$TOKEN/[token]/g"
