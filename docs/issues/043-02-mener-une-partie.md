---
id: 043-02
titre: Mener une partie de la suite et contrôler la couverture des sections
prd: docs/prd/043-suite-decoupee-en-conteneurs.md
besoin: F-57
statut: En cours
depend_de: []
criteres: [CA-05, CA-06, CS-03]
branche: feat/043-02-mener-une-partie
commits: []
revue:
---

## Objectif
La suite sait mener une partie donnée ; la répartition est déterministe et chaque section appartient à exactement une partie.

## Périmètre
- Dans : exécution d'une partie, répartition déterministe, contrôle qu'aucune section n'est perdue ni doublée.
- Hors : conteneurs, places et verdict unique (043-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 043. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Tests qui échouent puis réussissent, dont une section perdue et une section doublée détectées ; `scripts/criteres-sans-test.sh 043-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
