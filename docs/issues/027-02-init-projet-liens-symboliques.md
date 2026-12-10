---
id: 027-02
titre: init-projet.sh : jamais d'écriture à travers un lien symbolique
prd: docs/prd/027-worktree-issue-branche-exacte.md
besoin: F-20
statut: En revue
depend_de: []
criteres: [CA-06, CA-07, CA-08, CS-03]
branche: feat/027-02-init-projet-liens-symboliques
commits: []
revue:
---

## Objectif
init-projet.sh n'écrit jamais à travers un lien symbolique, même pendant : il traite les autres fichiers puis sort en code 1 avec le nombre de refus.

## Périmètre
- Dans : copie des modèles de init-projet.sh (PRD 027, RG-09 à RG-11).
- Hors : worktree-issue.sh (027-01) ; documentation, version (027-03).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs02_…`). Texte exact : PRD 027, sections des règles et des critères.

## Preuve attendue
Un test par critère, RED puis GREEN ; sortie identique à l'octet sans lien ; scripts/criteres-sans-test.sh 027-02 à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Décision de l'utilisateur : continuer puis code 1 avec le nombre de refus (Q-03).
