# Fiche de cadrage d'équipe (séance 8)

**Équipe :** Equipe 7 **Classe :** 5SRC2

| Membre | Rôle | Compte GitHub |
|---|---|---|
| Yinlong LI | Référent Git et référent AWS | Yinlong05 |
| Adrien CHIANTALASSA | Membre | — |
| Sylvain WONG | Membre | — |
| Kaci DJOUDI | Membre | — |

**Compte AWS de l'équipe (référent AWS) :** compte AWS personnel de Yinlong LI (aucun membre n'a accès au Learner Lab ; CI par OIDC, cf. CdC §2) **Suppléant :** aucun (seul membre disposant d'un compte AWS) ; le code permet de tout redéployer depuis un autre compte (`bootstrap-backend.sh`, `bootstrap/`, `github-setup.sh`)

**Dépôts publics :**
- projet : `Yinlong05/novasphere`
- module : `Yinlong05/terraform-aws-web-stack`

Collaborateurs : les membres de l'équipe et l'intervenant, personne d'autre.

## Le contexte

- **Application :** NovaSphere, le portail d'accueil d'une plateforme de services numériques. Nous gardons le contexte du cours.
- **Ce que servent les instances :** une page web statique (nginx). Elle affiche le message d'accueil, l'environnement, l'identifiant de l'instance et la preuve que le secret a été chargé (empreinte tronquée).
- **Région :** eu-north-1 (Stockholm), seule région autorisée sur le compte personnel ; us-east-1 est propre au Learner Lab.
- **Environnements :** `dev` (déployé automatiquement au merge) et `prod` (déployé après approbation).
- **Ressources :** préfixe `novasphere-<env>-`.

## L'extension choisie (une seule)

[x] **Tests de module** (`terraform test`)

Ce qu'elle exige en plus du socle :

- **Ressources :** aucune ressource AWS. Les tests utilisent un `mock_provider`.
- **Coût horaire :** 0 €.
- **Temps estimé :** 1 h. Fichier `tests/module.tftest.hcl` et workflow `test.yml` dans le dépôt du module.

## Ce que l'équipe écarte, et pourquoi

- **HTTPS :** il faudrait un certificat autosigné importé dans ACM. Sans domaine, le navigateur affiche un avertissement, et l'autorisation d'ACM dans le lab n'est pas garantie.
- **RDS :** coût horaire et temps de création élevés, sans lien avec la page servie.
- **Packer et Ansible :** temps de construction et outillage supplémentaires. Un `user_data` court suffit au socle.
- **NAT Gateway, subnets privés :** coût horaire sur un compte personnel. Les instances sont en subnet public, protégées par un SG qui n'accepte que l'ALB.

## Validation

Validée par l'intervenant le ________ : [ ] telle quelle [ ] réduite à : ________

Signature de l'équipe : ________ Signature de l'intervenant : ________
