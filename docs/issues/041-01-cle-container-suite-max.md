---
id: 041-01
titre: Clé CONTAINER_SUITE_MAX : lecture, priorité, validation et refus avant toute suite
prd: docs/prd/041-nombre-de-suites-en-conteneur.md
besoin: F-59
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CS-01]
branche: feat/041-01-cle-container-suite-max
commits: [00af558, 1c80804, 4e7e81c, 2caf06a, 99b0d50]
revue: docs/reviews/041-01.md
---

## Objectif
La clé `CONTAINER_SUITE_MAX` (1 à 3, défaut 2) est lue avec la même priorité que les autres clés `CONTAINER_SUITE*`, validée, affichée par `config-factory.sh`, et une valeur invalide est refusée (code 64) avant toute suite.

## Périmètre
- Dans : lecture, priorité, validation, affichage par `config-factory.sh`, refus par `fin-issue.sh` et `lancer-suite.sh lancer` avant toute suite, valeurs hostiles (CS-01).
- Hors : le nombre de créneaux de `lancer-suite.sh` (041-02) ; la preuve réelle et la documentation (041-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 041. Chaque critère doit être couvert par au moins un test
dont le nom ou le `@DisplayName` contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Test qui échoue puis réussit par critère (RED avant le code) ; valeurs invalides et hostiles refusées en 64 sans recopier la valeur ; `scripts/criteres-sans-test.sh 041-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-15 : FIN-ISSUE OK 041-01 99b0d50 : 8194 tests, 0 échec, 0 ignoré ; suite en conteneur
