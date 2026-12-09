---
id: 027-01
titre: worktree-issue.sh : branche exacte, préfixes, lien symbolique, détaché
prd: docs/prd/027-worktree-issue-branche-exacte.md
besoin: F-20
statut: En revue
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CS-01, CS-02]
branche: feat/027-01-branche-exacte-refus
commits: []
revue:
---

## Objectif
creer et nettoyer ne touchent que la branche que l'issue nomme exactement : casse, préfixes refs/ et heads/, dossier cible en lien symbolique, worktree détaché au chemin inattendu, develop en rebase sont refusés sans rien modifier.

## Périmètre
- Dans : worktree-issue.sh (PRD 027, RG-01 à RG-08).
- Hors : init-projet.sh (027-02) ; test du fetch MASTER, documentation, version (027-03).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs02_…`). Texte exact : PRD 027, sections des règles et des critères.

## Preuve attendue
Un test par critère, RED puis GREEN ; références et arbre comparés avant / après chaque refus ; scripts/criteres-sans-test.sh 027-01 à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Entrées externes : champ branche: et chemins non fiables ; owasp-check A01, A03, A04.
