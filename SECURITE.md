# Sécurité

## 1. Secrets : où ils vivent

| Secret | Où il vit | Où il ne doit JAMAIS apparaître |
|---|---|---|
| Secret applicatif dev | GitHub secret `APP_SECRET_DEV`, puis SSM `/novasphere/dev/app_secret` (SecureString, clé KMS `aws/ssm`), puis `/etc/novasphere/app_secret` sur l'instance (600, root) | code, tfvars, tfstate, plan, user_data, logs de CI, page web |
| Secret applicatif prod | GitHub secret `APP_SECRET_PROD`, puis SSM `/novasphere/prod/app_secret` | idem |
| Identifiants AWS de la CI | **Aucun stocké** : jeton OIDC GitHub échangé contre des identifiants temporaires (1 h) du rôle `novasphere-ci` | — |
| Identifiants du référent | Session `aws login` temporaire sur son poste | code, historique Git, logs |

Les mécanismes qui garantissent l'absence de fuite :

- `variable "app_secret"` est déclarée `ephemeral = true` et `sensitive = true`, sans valeur par défaut. Terraform ne l'écrit ni dans le plan ni dans le state.
- `aws_ssm_parameter.value_wo` est en écriture seule. Le state ne contient que `value_wo_version`. On le vérifie avec `terraform state pull | grep -i secret` : seuls le nom du paramètre et la version apparaissent.
- Le script de démarrage reçoit, par `templatefile`, le **nom** de l'environnement et le **chemin** du paramètre, jamais la valeur. Il n'utilise pas `set -x` et n'affiche que l'empreinte `sha256sum | cut -c1-8`.
- Chaque environnement lit son propre chemin. Un secret de dev ne peut pas être lu par la prod.
- `scripts/github-setup.sh` génère les secrets applicatifs avec `openssl rand` et les passe à `gh secret set` par l'entrée standard : la valeur n'est jamais affichée, ni dans `ps`, ni dans l'historique du shell. GitHub masque les secrets dans les logs.
- `.gitignore` exclut `*.tfstate*`, `*.tfvars`, `.terraform/`, `*.pem` et `.env`.

Pour faire tourner le secret : mettre une nouvelle valeur dans le secret GitHub, incrémenter `app_secret_version`, ouvrir une PR, puis faire le merge.

## 2. Politique IAM de l'instance (appliquée, `envs/*/iam.tf`)

Chaque environnement a son propre rôle `novasphere-<env>-web`, attaché par un profil d'instance :

| Permission | Portée | Pourquoi |
|---|---|---|
| `ssm:GetParameter` | `arn:aws:ssm:eu-north-1:<compte>:parameter/novasphere/<env>/*` | lire **uniquement** le secret de son environnement : la prod ne peut pas lire `/novasphere/dev/*` |
| `AmazonSSMManagedInstanceCore` (gérée AWS) | — | Session Manager, sans SSH |

Le déchiffrement passe par la clé gérée `aws/ssm`, dont la politique de clé autorise les principaux du compte via SSM. Aucune permission KMS supplémentaire n'est donc nécessaire.

## 3. Authentification de la CI : OIDC contre clés stockées

| | Learner Lab (modèle du cours) | Compte AWS personnel (notre cas) |
|---|---|---|
| Mécanisme | Les 3 identifiants de session du référent sont stockés en secrets GitHub | Fédération **OIDC** : GitHub émet un jeton signé que `sts:AssumeRoleWithWebIdentity` échange contre des identifiants temporaires |
| Secret stocké | Oui (session de 4 h, à recopier à chaque Start Lab) | **Aucun** (seul l'ARN du rôle, non secret, est en variable) |
| Portée | Tout ce que permet `LabRole` | Rôle `novasphere-ci`, avec une condition sur `sub` |
| Pourquoi ce choix | Le lab refuse le fournisseur OIDC | Nous n'avons pas de Learner Lab ; le cahier des charges exige alors l'OIDC |

Le rôle `novasphere-ci` est défini dans `bootstrap/main.tf` :

- **Confiance :** `aud = sts.amazonaws.com`, et `sub` limité à `repo:Yinlong05@139439343/novasphere@1477882401` (format GitHub à identifiants immuables : un dépôt renommé ou recréé sous le même nom ne peut pas usurper ce rôle) pour une pull request, la branche `main` ou les environnements `dev` et `prod`. Un fork ou un autre dépôt ne peut pas l'endosser.
- **Droits :** `PowerUserAccess` (tous les services sauf IAM). Le droit IAM est **limité** aux rôles et profils `novasphere-*-web` et à `iam:PassRole` sur ces seuls rôles : la CI ne peut ni se donner plus de droits, ni toucher à un autre rôle.
- **Session :** 1 h maximum.

Ce rôle est amorcé une fois à la main, parce que la CI ne peut pas créer l'identité qui lui permet de se connecter. Son state est dans le bucket partagé (clé `novasphere/bootstrap/`).

## 4. Durcissement en place

- IMDSv2 exigé : `http_tokens = "required"`, hop limit 1.
- SG web : entrée 80 depuis le SG de l'ALB uniquement ; aucun port 22 ; sortie limitée à 80 et 443.
- SG ALB : sortie limitée au port 80 vers le SG web.
- `drop_invalid_header_fields = true` sur l'ALB.
- Workflows : `permissions:` minimales (`contents: read`, `id-token: write`, `pull-requests: write` pour le commentaire), jamais de `pull_request_target`.
- Bucket de state : versionné, chiffré (SSE-S3), accès public bloqué, verrou natif `use_lockfile`.
- `main` protégée : PR obligatoire, une approbation, approbations annulées par un nouveau push, pas de force-push, règle appliquée aux administrateurs.

## 5. Scan checkov : résultats et traitement

Commande : `checkov -d . --framework terraform`, exécutée dans le module et dans `envs/`, ainsi qu'à chaque PR (job `scan`). Résultat : **module 39 réussis / 9 échecs, envs/dev 35 réussis / 3 échecs, bootstrap (OIDC et IAM) sans échec**. Chaque échec est traité ci-dessous.

| Contrôle | Ressource | Traitement |
|---|---|---|
| CKV_AWS_260 : port 80 ouvert à 0.0.0.0/0 | `alb_http` | **Accepté** : l'ALB est le point d'entrée public de l'application web. Seul l'ALB est exposé ; les instances ne le sont pas. |
| CKV_AWS_260 | `web_from_alb` | **Faux positif** : la règle référence le SG de l'ALB (`referenced_security_group_id`) et non 0.0.0.0/0. |
| CKV_AWS_2, CKV_AWS_103, CKV2_AWS_20 : listener HTTP, pas de TLS ni de redirection | `aws_lb_listener.http`, `aws_lb.this` | **Accepté** : pas de nom de domaine, donc pas de certificat ACM public. L'extension HTTPS (certificat autosigné importé) n'a pas été retenue, voir CADRAGE. Sur un vrai compte : certificat ACM, listener 443 et redirection 80 vers 443. |
| CKV_AWS_378 : target group en HTTP | `aws_lb_target_group.web` | **Accepté** : trafic ALB vers instances interne au VPC, entre deux SG qui se référencent. |
| CKV_AWS_150 : pas de protection contre la suppression | `aws_lb.this` | **Accepté** : l'infrastructure est détruite à chaque fin de session (coût horaire). À activer en production réelle. |
| CKV_AWS_91 : pas de logs d'accès ALB | `aws_lb.this` | **Accepté** : demanderait un bucket S3 dédié avec politique de bucket. Hors périmètre ; à ajouter en production réelle. |
| CKV2_AWS_28 : pas de WAF | `aws_lb.this` | **Accepté** : coût horaire et hors socle. Sur un vrai compte : AWS WAF avec les règles gérées `AWSManagedRulesCommonRuleSet`. |
| CKV_AWS_337 : SSM sans clé KMS gérée par le client | `aws_ssm_parameter.app_secret` | **Accepté** : chiffrement par la clé gérée AWS `aws/ssm`. Une CMK coûte 1 $/mois et sa politique de clé est à maintenir. À envisager en production réelle. |
| CKV_TF_1 : source de module sans hash de commit | `module.web`, `module.vpc` | **Accepté** : le module de l'équipe est figé par un tag immuable (règle d'équipe : un tag n'est jamais déplacé) ; le VPC est figé par contrainte de version du registre. Durcissement possible : `?ref=<sha>`. |

Aucun constat ne concerne un secret en clair, un port SSH ou l'IMDSv1.
