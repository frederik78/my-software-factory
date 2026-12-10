---
id: 035-06
titre: Intégration dans fin-issue.sh et lancer-suite.sh, deux créneaux, isolation Git, pas de récursion, pas de résultat gardé
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: En cours
depend_de: [035-05]
criteres: [CA-19, CA-20, CA-21, CA-22, CA-23, CA-24, CS-06, CS-07]
branche: feat/035-06-integration-fin-issue-lancer-suite
commits: []
revue:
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
