# NovaSphere : infrastructure multi-environnements déployée en continu

Une application web servie par un ALB et un groupe d'auto-scaling sur AWS, en deux environnements isolés (`dev` et `prod`). Elle est décrite en Terraform et déployée uniquement par GitHub Actions, qui se connecte à AWS par **OIDC, sans aucune clé stockée**. Le secret applicatif vit dans Parameter Store et n'apparaît nulle part en clair.

- Module de l'équipe : <https://github.com/Yinlong05/terraform-aws-web-stack> (appelé au tag `v1.0.0`)
- Voir aussi [ARCHITECTURE.md](ARCHITECTURE.md), [SECURITE.md](SECURITE.md) et [CONTRIBUTING.md](CONTRIBUTING.md)

Le projet est déployé sur un **compte AWS personnel**, comme le permet le cahier des charges (§2, authentification de la CI) : l'équipe n'a pas d'accès au Learner Lab. La région est **eu-north-1** (Stockholm) : us-east-1 est une contrainte du Learner Lab, et le compte personnel n'autorise que eu-north-1 (politique de contrôle de service du compte).

## 1. Prérequis

| Outil | Version |
|---|---|
| Terraform | 1.14 ou plus |
| AWS CLI | 2.32 ou plus (pour `aws login`) |
| GitHub CLI (`gh`) | authentifié par `gh auth login` |
| Git, Bash, OpenSSL | (Git Bash sous Windows) |
| Compte AWS | région `eu-north-1` |

## 2. Identifiants

- **Poste du référent AWS** (uniquement pour l'amorçage et la destruction), dans Bash :
  ```bash
  aws login --region eu-north-1                                 # connexion par le navigateur, aucune clé longue durée
  eval "$(aws configure export-credentials --format env)"      # identifiants temporaires pour Terraform
  aws sts get-caller-identity
  ```
- **CI :** aucune clé. GitHub Actions obtient des identifiants temporaires en endossant le rôle `novasphere-ci` par OIDC. L'ARN du rôle est dans la variable de dépôt `AWS_ROLE_ARN`.
- **Les autres membres** n'ont besoin d'aucun identifiant AWS. Ils lancent `terraform fmt` et `validate` en local, et lisent le plan dans la pull request.

## 3. Déployer de zéro

```bash
# 1) Backend : bucket S3 versionné, chiffré et privé ; son nom est inscrit dans les backends
./scripts/bootstrap-backend.sh

# 2) Identité de la CI (une seule fois, à la main : la CI ne peut pas créer sa propre identité)
cd bootstrap
terraform init
terraform apply                 # affiche ci_role_arn
cd ..

# 3) Dépôt GitHub : variable du rôle, secrets applicatifs, environnements, protection de main
gh repo create novasphere --public --source=.
./scripts/github-setup.sh "$(cd bootstrap && terraform output -raw ci_role_arn)"
git push -u origin main         # premier déploiement : apply dev, puis prod après approbation
APPROVALS=0 ./scripts/github-setup.sh "$(cd bootstrap && terraform output -raw ci_role_arn)"   # protège main (0 approbation tant qu'un seul membre contribue)
```

Ensuite, tout changement passe par une pull request :
1. on crée une branche, on commite et on pousse ;
2. la CI poste les plans dev et prod en commentaire ;
3. un autre membre relit et approuve, puis on fait le merge ;
4. la CI applique dev, puis prod après approbation de l'environnement `prod`.

Sur un compte neuf, le premier apply peut échouer sur l'ASG (« Access denied when attempting to assume role … AWSServiceRoleForAutoScaling ») : le rôle lié au service vient d'être créé et n'est pas encore propagé. Relancer le job (`gh run rerun <id> --failed`) suffit.

## 4. Vérifier

- Les URL de dev et de prod sont affichées dans le résumé du run *terraform-apply* sur GitHub Actions.
- `curl http://<alb_dns_name>/` affiche « Environnement : dev » et « Secret chargé : oui (empreinte xxxxxxxx) ».
- Pour prouver par Session Manager que l'instance a lu le secret, sans l'afficher : `aws ssm start-session --target <instance-id>`, puis `sudo stat /etc/novasphere/app_secret`.
- Pour la dérive : *Actions*, puis *terraform-apply*, puis *Run workflow*. Le job `drift` échoue si l'infrastructure ne correspond plus au code.

## 5. Détruire, à la fin de chaque session

Un ALB oublié coûte de l'argent. Sur le poste du référent, après le §2 :
```bash
for env in prod dev; do
  (cd envs/$env && cp -n terraform.tfvars.example terraform.tfvars && \
   TF_VAR_app_secret=destroy terraform init -input=false && \
   TF_VAR_app_secret=destroy terraform destroy -auto-approve)
done
```
La valeur passée pour `app_secret` est sans importance pour une destruction. Le bucket de state et le rôle de CI (`bootstrap/`) sont conservés : ils ne coûtent rien.

## 6. Arborescence

```
bootstrap/              fournisseur OIDC GitHub et rôle novasphere-ci (appliqué une fois)
envs/dev, envs/prod     même code ; seules la clé du backend et les variables diffèrent
.github/workflows/      terraform-pr.yml (fmt, validate, scan checkov, plan en commentaire)
                        terraform-apply.yml (apply dev, apply prod protégé, drift)
scripts/                bootstrap-backend.sh, github-setup.sh
```
