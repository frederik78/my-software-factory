---
id: 025-02
titre: fin-issue.sh : suite partielle, non-régression, documentation et version
prd: docs/prd/025-fin-issue-resume-suite.md
besoin: F-18
statut: En revue
depend_de: [025-01]
criteres: [CA-05, CA-06, CA-07, CA-08, CA-09, CA-10, CS-03]
branche: feat/025-02-suite-partielle-doc-version
commits: []
revue:
---

## Objectif
Un résumé « TESTS PARTIELS » est toujours refusé avec son propre message ; les autres résumés sont inchangés ; documentation et version à jour.

## Périmètre
- Dans : suite partielle, non-régression, documentation, version, CHANGELOG, UPGRADE, preuve de la suite (PRD 025).
- Hors : lecture du résumé d'échec (025-01).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs02_…`). Texte exact : PRD 025, sections des règles et des critères.

## Preuve attendue
Un test par critère, RED puis GREEN ; non-régression des résumés existants ; scripts/criteres-sans-test.sh 025-02 à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Même zone que 025-01 : après 020-02.
