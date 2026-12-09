---
id: 032-02
titre: F-52 : lecture des lignes de gravité de `consigner.sh` (absence
prd: docs/prd/032-correctifs-suite-et-consignation.md
besoin: F-52
statut: Abandonnée
depend_de: []
criteres: [CA-06, CA-07, CA-08, CA-09, CA-10, CA-11, CA-12, CA-13, CS-01, CS-02]
branche: feat/032-02-f-52-lecture-des-lignes-de-gravite-de-consigner
commits: []
revue:
---

## Objectif
F-52 : lecture des lignes de gravité de `consigner.sh` (absence, constats réels, mélange, modes, plafond, itérations), non-régression, sécurité.

## Périmètre
- Dans : les règles de gestion et les critères listés dans l'en-tête (`criteres`), tels que décrits dans le découpage du PRD 032 : F-52 : lecture des lignes de gravité de `consigner.sh` (absence, constats réels, mélange, modes, plafond, itérations), non-régression, sécurité.
- Hors : ce que portent les autres issues du PRD 032 (les deux besoins F-50 et F-52 sont indépendants).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 032. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs05_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN (pour F-50, le test de reproduction échoue avant la correction) ; `scripts/criteres-sans-test.sh 032-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : Q-01 à Q-05 du PRD 032 tranchées par l'utilisateur (recommandations retenues).
- 2026-12-09 : Abandonnée sur décision de l'utilisateur : le doublon F-52 est tranché en faveur du PRD 026 (issues 026-01 à 026-03) ; le reste du PRD 032 (F-50, issue 032-01) est inchangé.
