---
id: 043-04
titre: Build et fin-issue découpés via lancer-suite.sh
prd: docs/prd/043-suite-decoupee-en-conteneurs.md
besoin: F-57
statut: À faire
depend_de: [043-03]
criteres: [CA-04, CA-11, CA-12]
branche: feat/043-04-build-et-fin-issue-decoupes
commits: []
revue:
---

## Objectif
Le build de fin d'issue et la suite d'avant fusion profitent du découpage quand ils passent par lancer-suite.sh.

## Périmètre
- Dans : build et fin-issue via lancer-suite.sh, avant-fusion, étapes non découpables ; fin-issue.sh et suite-conteneur.sh lancés directement restent en un conteneur, sans place prise.
- Hors : interruption et nettoyage (043-05), preuve réelle (043-06).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 043. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Tests qui échouent puis réussissent, découpage allumé et coupé ; `scripts/criteres-sans-test.sh 043-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
