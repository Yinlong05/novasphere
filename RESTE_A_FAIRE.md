# Reste à faire (séance 9)

Items nominatifs, signés par l'équipe en fin de séance 9.

| # | Item | Responsable | État |
|---|---|---|---|
| 1 | Créer le bucket de state (`bootstrap-backend.sh`) et le commiter dans les backends | REFERENT_AWS | [ ] |
| 2 | Appliquer `bootstrap/` (OIDC + rôle CI) ; lancer `github-setup.sh` (variable du rôle, secrets, environnements, protection de main) | REFERENT_AWS | [ ] |
| 3 | Protéger `main` (PR, 1 approbation, annulation au push, pas de force-push, admins inclus) ; inviter les membres et l'intervenant | REFERENT_GIT | [ ] |
| 4 | Publier le module `terraform-aws-web-stack` au tag `v1.0.0` ; vérifier que `terraform test` passe dans la CI | MEMBRE_2 | [ ] |
| 5 | Premier chaînage complet : PR, plan commenté, merge, apply dev, approbation, apply prod ; vérifier les deux URL | MEMBRE_3 | [ ] |
| 6 | Lancer le job de dérive ; provoquer une dérive (ouvrir un port à la main) et montrer la détection | MEMBRE_3 | [ ] |
| 7 | Relire SECURITE.md après le scan checkov de la CI ; vérifier `terraform state pull` sans secret | MEMBRE_2 | [ ] |
| 8 | Suivre le README de zéro sur un poste vierge (README « suivable ») | REFERENT_GIT | [ ] |
| 9 | Préparer la PR de démo (changement visible : `APP_MESSAGE`) ; destruction en fin de session | REFERENT_AWS | [ ] |
| 10 | Poser le tag `rendu-final` avant le gel | REFERENT_GIT | [ ] |

Signatures : ________ ________ ________
