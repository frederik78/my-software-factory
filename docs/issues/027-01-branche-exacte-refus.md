---
id: 027-01
titre: worktree-issue.sh : branche exacte, préfixes, lien symbolique, détaché
prd: docs/prd/027-worktree-issue-branche-exacte.md
besoin: F-20
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CS-01, CS-02]
branche: feat/027-01-branche-exacte-refus
commits: [d7c3240, 6854d86, 9640dee, c9bc900, 0dc3b3e]
revue: docs/reviews/027-01.md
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
- 2026-12-09 : FIN-ISSUE OK 027-01 0dc3b3e : 6463 tests, 0 échec, 0 ignoré
