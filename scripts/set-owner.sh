#!/usr/bin/env bash
# Remplace le propriétaire GitHub fictif (GITHUB_OWNER) par le vrai, dans tout le dépôt.
# Usage : ./scripts/set-owner.sh mon-compte-github
set -euo pipefail
OWNER="${1:?Usage: $0 <compte-ou-organisation-github>}"
cd "$(dirname "$0")/.."
grep -rl --exclude-dir=.git --exclude=set-owner.sh "GITHUB_OWNER" . | xargs sed -i.bak "s/GITHUB_OWNER/${OWNER}/g"
find . -name '*.bak' -not -path './.git/*' -delete
echo "Propriétaire remplacé par ${OWNER}."
