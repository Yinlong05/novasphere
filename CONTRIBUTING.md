# Règles d'équipe

## Git

- On ne pousse jamais directement sur `main` : on passe par une branche puis une pull request.
- Les branches se nomment `feat/…`, `fix/…`, `docs/…` ou `chore/…`. On travaille dans le dépôt de l'équipe, **jamais dans un fork** : un fork ne reçoit pas les secrets de la CI.
- Les messages de commit suivent le format `type: description courte`, au présent (`feat: ajoute le job de dérive`).
- Chacun commite **depuis son poste, sous son propre nom** (`git config user.name`, `git config user.email`).
- Toute modification passe par une pull request : `main` est protégée (pas de push direct, pas de force-push, règle appliquée aux administrateurs). Un nouveau push annule l'approbation.
- Relecture : un **autre** membre approuve la PR. Tant qu'un seul membre contribue, le nombre d'approbations requises est à 0 (GitHub interdit d'approuver sa propre PR) ; il repasse à 1 dès qu'un second membre contribue (`APPROVALS=1 ./scripts/github-setup.sh <arn>`).
- On ne fusionne pas si `fmt`, `validate` ou `plan` est en échec, ou si le plan contient une destruction inattendue.

## Terraform

- On lance `terraform fmt -recursive` et `terraform validate` avant chaque push.
- `envs/dev` et `envs/prod` restent identiques : une différence se règle par une variable, jamais par du code divergent.
- On ne fait jamais d'apply à la main sur l'infrastructure partagée : seule la CI déploie. Les exceptions (destruction de fin de session, diagnostic) se font sur le poste du référent AWS ou en sa présence.
- Pour faire évoluer le module : PR dans `terraform-aws-web-stack`, `terraform test` au vert, nouveau tag (`v1.1.0`), puis PR dans ce dépôt pour changer `ref=`. **Un tag publié n'est jamais déplacé ni supprimé.**

## Secrets

- On ne met jamais de secret dans le code, dans un tfvars, dans un commentaire, sur Slack ou dans un message de commit.
- On ne met jamais `set -x` dans un script qui manipule un secret, et on n'affiche jamais un secret pour « vérifier ».
- On n'utilise jamais `pull_request_target`, et les `permissions:` des workflows restent minimales.
- Seuls les membres de l'équipe et l'intervenant sont collaborateurs du dépôt.

## Compte AWS

- La CI se connecte par OIDC : aucune clé AWS ne circule dans l'équipe.
- Les opérations hors CI (amorçage `bootstrap/`, destruction de fin de session, diagnostic) se font sur le poste du référent AWS ou en sa présence, après `aws login`.
- **On détruit tout en fin de session** (README §5).
