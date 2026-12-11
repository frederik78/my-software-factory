---
id: 035-06
titre: Intégration dans fin-issue.sh et lancer-suite.sh, deux créneaux, isolation Git, pas de récursion, pas de résultat gardé
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: Fait
depend_de: [035-05]
criteres: [CA-19, CA-20, CA-21, CA-22, CA-23, CA-24, CS-06, CS-07]
branche: feat/035-06-integration-fin-issue-lancer-suite
commits: [8cebd61, e921893, 0b4919b, 2fdde47, 46cc4e7, 32ca5e1, 02f6987, 3deb50a, ad2c84c, 8613e4a, 16a26c5, a91f84f, 6ea8d44, 87faca3, c32a01f, 00cbb47, 0e7f010, bcc9543, dd8ee24, 5bd9689, 99a6434, 1b849ce, 3a6ebbe]
revue: docs/reviews/035-06.md
---

## Objectif
Intégration dans fin-issue.sh et lancer-suite.sh, deux créneaux, isolation Git, pas de récursion, pas de résultat gardé.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-06` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-10 : écarts au PRD 035 tranchés par l'utilisateur (D-168) : créneau gardé tant que le conteneur vit (à corriger ici) ; repli, journal et messages acceptés, à inscrire dans le PRD ; UPGRADE exige la relance d'init-projet.sh (035-07 ou 035-08).
- 2026-12-10 : revue 1, constat 4 (MINEUR) non corrigé : avec une durée courte, la copie d'un repli sur la machine peut expirer pendant la suite (échec à tort, jamais succès).
- 2026-12-10 : FIN-ISSUE OK 035-06 3a6ebbe : 7881 tests, 0 échec, 0 ignoré
