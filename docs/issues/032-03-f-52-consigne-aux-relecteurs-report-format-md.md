---
id: 032-03
titre: F-52 : consigne aux relecteurs (`report-format.md`
prd: docs/prd/032-correctifs-suite-et-consignation.md
besoin: F-52
statut: Abandonnée
depend_de: [032-02]
criteres: [CA-14, CA-15, CS-03, CS-04]
branche: feat/032-03-f-52-consigne-aux-relecteurs-report-format-md
commits: []
revue:
---

## Objectif
F-52 : consigne aux relecteurs (`report-format.md`, briefs, skill), documentation et version, durcissement du fichier de revue et coût.

## Périmètre
- Dans : les règles de gestion et les critères listés dans l'en-tête (`criteres`), tels que décrits dans le découpage du PRD 032 : F-52 : consigne aux relecteurs (`report-format.md`, briefs, skill), documentation et version, durcissement du fichier de revue et coût.
- Hors : ce que portent les autres issues du PRD 032 (les deux besoins F-50 et F-52 sont indépendants).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 032. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs05_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN (pour F-50, le test de reproduction échoue avant la correction) ; `scripts/criteres-sans-test.sh 032-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : Q-01 à Q-05 du PRD 032 tranchées par l'utilisateur (recommandations retenues).
- 2026-12-09 : Abandonnée sur décision de l'utilisateur : le doublon F-52 est tranché en faveur du PRD 026 (issues 026-01 à 026-03) ; le reste du PRD 032 (F-50, issue 032-01) est inchangé.
