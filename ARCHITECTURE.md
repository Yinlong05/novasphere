# Architecture

## Schéma

```
                     Internet
                        │ HTTP 80
            ┌───────────▼───────────┐
            │  ALB  (SG alb : 80 ←  │   un par environnement
            │        0.0.0.0/0)     │
            └─────┬───────────┬─────┘
       listener 80 → target group (health check /)
   ┌──────────────▼──┐     ┌──▼──────────────┐
   │ subnet public A │     │ subnet public B │   VPC 10.10.0.0/16 (dev)
   │  EC2 (ASG)      │     │  EC2 (ASG)      │       10.20.0.0/16 (prod)
   │  SG web : 80 ←  │     │  SG web : 80 ←  │   pas de NAT Gateway
   │  SG alb seul    │     │  SG alb seul    │   aucun port SSH
   └────────┬────────┘     └────────┬────────┘
            │ IMDSv2 + rôle novasphere-<env>-web
            ▼
   SSM Parameter Store  /novasphere/<env>/app_secret  (SecureString)

   State : s3://novasphere-tfstate-<compte>/novasphere/{dev,prod}/terraform.tfstate
           versionné, chiffré, verrou natif (use_lockfile)
   CI    : GitHub Actions ─OIDC→ rôle novasphere-ci (aucune clé stockée)
           → PR : fmt, validate, checkov, plan commenté
                          → merge : apply dev → approbation → apply prod ; drift manuel
```

## Décisions et alternatives écartées

| Décision | Raison | Alternative écartée |
|---|---|---|
| Un module d'équipe `terraform-aws-web-stack` dans son propre dépôt, appelé par tag | dev et prod déploient exactement la même version ; une évolution se publie par un nouveau tag | Code dupliqué dans chaque env (divergence) ; source locale `../modules` (pas de versionnement) |
| VPC par le module public `terraform-aws-modules/vpc/aws` | Module maintenu et éprouvé, inutile de réécrire le réseau | VPC écrit à la main |
| Répertoires `envs/dev` et `envs/prod` | State et backend séparés, lisibles, environnement GitHub protégé par répertoire | Workspaces : refusés par le cahier des charges, et un même code avec un état implicite est plus risqué |
| Subnets publics, sans NAT Gateway | Une NAT Gateway coûte à l'heure ; les instances ont besoin d'Internet (dnf, SSM) | Subnets privés + NAT Gateway |
| SG web qui n'accepte que le SG de l'ALB, sans SSH | Les instances ne sont joignables que par l'ALB ; l'administration passe par Session Manager | SSH avec paire de clés |
| `health_check_type = "ELB"` et `instance_refresh` | Une instance qui ne sert pas la page est remplacée ; un nouveau Launch Template remplace les instances progressivement | Health check EC2 seul (une instance « running » sans nginx resterait en place) |
| Secret en `value_wo` et variable `ephemeral` | Le secret n'entre ni dans le plan ni dans le state | `value` classique : le secret serait en clair dans le tfstate |
| Amorçage par `user_data` court (nginx + lecture du secret) | Simple, reproductible, sans image à maintenir | AMI Packer (temps de construction) |
| Compte AWS personnel, CI par OIDC (`bootstrap/`) | Aucun accès au Learner Lab dans l'équipe ; l'OIDC évite toute clé stockée dans GitHub | Utilisateur IAM avec clés d'accès en secrets GitHub (clés longue durée, risque de fuite) |
| Un rôle IAM par environnement, limité à `/novasphere/<env>/*` | Moindre privilège : la prod ne peut pas lire le secret de dev | Rôle unique partagé |
| Région eu-north-1 (Stockholm) | Seule région autorisée sur le compte personnel (politique de contrôle de service du compte) ; proche de la France | us-east-1 : imposée par le Learner Lab uniquement, refusée sur ce compte |
| Apply depuis un fichier de plan | Ce qui est appliqué est exactement ce qui a été planifié dans le job | `apply -auto-approve` sans plan |

## Extension choisie : tests de module (`terraform test`)

Le dépôt du module contient `tests/module.tftest.hcl`, exécuté par `.github/workflows/test.yml` à chaque PR et push. Les tests utilisent un `mock_provider` : ils ne demandent aucun accès AWS et ne coûtent rien. Ils vérifient :

- le nommage de l'ALB ;
- `health_check_type = "ELB"` et au moins 2 instances ;
- IMDSv2 exigé ;
- seul le port 80 ouvert sur les instances ;
- le refus d'un environnement autre que dev ou prod (`expect_failures`) ;
- le refus d'un seul subnet.

Nous l'avons choisie parce qu'elle protège directement le socle : une régression du module est détectée avant la publication d'un tag. Elle n'ajoute aucune ressource facturée.
