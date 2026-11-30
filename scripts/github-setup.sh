#!/usr/bin/env bash
# Configure le dépôt GitHub pour la CI. À lancer une fois, depuis la racine du dépôt,
# après « terraform apply » dans bootstrap/.
#
#   ./scripts/github-setup.sh <ARN du rôle CI> [relecteurs prod, séparés par des virgules]
#   ex. : ./scripts/github-setup.sh arn:aws:iam::123456789012:role/novasphere-ci Yinlong05,coequipier
#
# - variable AWS_ROLE_ARN (pas un secret : l'OIDC remplace les clés) ;
# - secrets APP_SECRET_DEV / APP_SECRET_PROD générés aléatoirement, jamais affichés ;
# - environnements dev et prod (prod protégé par relecteurs requis) ;
# - protection de main : PR obligatoire, approbations annulées au push, pas de force-push, admins inclus.
#   APPROVALS=0 si vous êtes seul (GitHub interdit d'approuver sa propre PR).
set -euo pipefail

ROLE_ARN="${1:?Usage: $0 <arn-role-ci> [relecteurs-prod]}"
REVIEWERS="${2:-$(gh api user -q .login)}"
APPROVALS="${APPROVALS:-1}"
REPO="$(gh repo view --json nameWithOwner -q .nameWithOwner)"

gh variable set AWS_ROLE_ARN --repo "$REPO" --body "$ROLE_ARN"
echo "Variable AWS_ROLE_ARN définie."

for env in DEV PROD; do
  if gh secret list --repo "$REPO" | grep -q "^APP_SECRET_${env}\b"; then
    echo "APP_SECRET_${env} existe déjà, conservé."
  else
    openssl rand -base64 32 | tr -d '\n' | gh secret set "APP_SECRET_${env}" --repo "$REPO"
    echo "APP_SECRET_${env} généré (valeur jamais affichée)."
  fi
done

# Environnement dev : sans protection.
gh api -X PUT "repos/${REPO}/environments/dev" --silent

# Environnement prod : relecteurs requis.
ids=""
IFS=',' read -ra users <<<"$REVIEWERS"
for u in "${users[@]}"; do
  id=$(gh api "users/${u}" -q .id)
  ids="${ids:+$ids,}{\"type\":\"User\",\"id\":${id}}"
done
echo "{\"reviewers\":[${ids}]}" | gh api -X PUT "repos/${REPO}/environments/prod" --input - --silent
echo "Environnement prod protégé (relecteurs : ${REVIEWERS})."

# Protection de main (la branche doit exister : relancer le script après le premier push).
if ! gh api "repos/${REPO}/branches/main" --silent 2>/dev/null; then
  echo "Branche main absente : poussez le code puis relancez ce script pour protéger main."
  exit 0
fi
cat <<JSON | gh api -X PUT "repos/${REPO}/branches/main/protection" --input - --silent
{
  "required_status_checks": null,
  "enforce_admins": true,
  "required_pull_request_reviews": {
    "required_approving_review_count": ${APPROVALS},
    "dismiss_stale_reviews": true
  },
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
JSON
echo "Branche main protégée (PR obligatoire, ${APPROVALS} approbation(s), admins inclus)."
