---
id: 043-03
titre: Suite avec historique découpée de bout en bout, verdict unique
prd: docs/prd/043-suite-decoupee-en-conteneurs.md
besoin: F-57
statut: À faire
depend_de: [043-01, 043-02, 041-02]
criteres: [CA-07, CA-08, CA-09, CA-10, CA-13, CA-14, CS-01, CS-02]
branche: feat/043-03-suite-decoupee-de-bout-en-bout
commits: []
revue:
---

## Objectif
La suite avec l'historique tourne en parties simultanées, chacune dans son conteneur, et rend un seul verdict : un échec ou une partie sans résultat n'est jamais un succès.

## Périmètre
- Dans : places prises toutes ou aucune avec refus immédiat, ressources entières par partie, verdict unique, liste complète des échecs, parties sans résultat, repli sans moteur.
- Hors : build et fin-issue découpés (043-04), interruption et nettoyage (043-05).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 043. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Tests avec faux moteur de conteneur qui échouent puis réussissent, dont une partie rouge, une partie absente et une ligne de succès forgée ; `scripts/criteres-sans-test.sh 043-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
