# Reste à faire

Items nominatifs. La contribution de chacun se lit dans l'historique Git.

| # | Item | Responsable | État |
|---|---|---|---|
| 1 | Créer le bucket de state (`bootstrap-backend.sh`) et le renseigner dans les backends | Yinlong LI | [x] |
| 2 | Appliquer `bootstrap/` (OIDC GitHub + rôle `novasphere-ci`) ; corriger la confiance au format `sub` immuable de GitHub | Yinlong LI | [x] |
| 3 | `github-setup.sh` : variable du rôle, secrets applicatifs, environnements, protection de `main` | Yinlong LI | [x] |
| 4 | Publier le module `terraform-aws-web-stack` (v1.0.0, puis v1.1.0 : descriptions de SG compatibles AWS) ; `terraform test` dans la CI du module | Yinlong LI | [x] |
| 5 | Premier déploiement par la CI : apply dev, puis prod après approbation ; vérifier les deux URL | Yinlong LI | [x] |
| 6 | Chaînage complet par pull request : plan commenté, merge, déploiement | Yinlong LI | [ ] |
| 7 | Lancer le job de dérive ; provoquer une dérive (modification à la main) et la montrer | Yinlong LI | [ ] |
| 8 | Vérifier `terraform state pull` sans secret ; relire SECURITE.md après le scan de la CI | Yinlong LI | [ ] |
| 9 | Poser le tag `rendu-final` avant le gel | Yinlong LI | [ ] |
| 10 | Préparer la PR de démo (changement visible : `app_message`) ; détruire l'infrastructure après la soutenance | Yinlong LI | [ ] |
| — | MEMBRE_2 : aucun item tenu à ce jour | MEMBRE_2 | — |
| — | MEMBRE_3 : aucun item tenu à ce jour | MEMBRE_3 | — |
