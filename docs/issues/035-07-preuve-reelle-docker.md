---
id: 035-07
titre: Preuve réelle sous Docker, une et deux suites en parallèle, moteur arrêté ; consignée dans l'issue (aucun code)
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: À faire
depend_de: [035-06, 035-02, 040-04]
criteres: [CA-25, CA-26, CA-27]
branche: feat/035-07-preuve-reelle-docker
commits: []
revue:
---

## Objectif
Preuve réelle sous Docker, une et deux suites en parallèle, moteur arrêté ; consignée dans l'issue (aucun code).

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-07` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
