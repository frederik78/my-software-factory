---
id: 032-01
titre: F-50 : test qui reproduit le faux échec
prd: docs/prd/032-correctifs-suite-et-consignation.md
besoin: F-50
statut: À faire
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CS-05]
branche: feat/032-01-f-50-test-qui-reproduit-le-faux-echec
commits: []
revue:
---

## Objectif
F-50 : test qui reproduit le faux échec, 22 vérifications par `grep_entier`, contrôle durable, non-régression, CHANGELOG.

## Périmètre
- Dans : les règles de gestion et les critères listés dans l'en-tête (`criteres`), tels que décrits dans le découpage du PRD 032 : F-50 : test qui reproduit le faux échec, 22 vérifications par `grep_entier`, contrôle durable, non-régression, CHANGELOG.
- Hors : ce que portent les autres issues du PRD 032 (les deux besoins F-50 et F-52 sont indépendants).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 032. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs05_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN (pour F-50, le test de reproduction échoue avant la correction) ; `scripts/criteres-sans-test.sh 032-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : Q-01 à Q-05 du PRD 032 tranchées par l'utilisateur (recommandations retenues).
