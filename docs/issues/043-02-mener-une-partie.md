---
id: 043-02
titre: Mener une partie de la suite et contrôler la couverture des sections
prd: docs/prd/043-suite-decoupee-en-conteneurs.md
besoin: F-57
statut: Fait
depend_de: []
criteres: [CA-05, CA-06, CS-03]
branche: feat/043-02-mener-une-partie
commits: [2f6bec1]
revue: docs/reviews/043-02.md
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

- 2026-12-16 : close par lot (décision de l'utilisateur du 2026-12-16) : pas de contrôle de fin d'issue séparé. Les six issues 035-08, 039-01, 041-02, 042-02, 043-01 et 043-02, assemblées en e0f2d8c, ont passé ensemble un contrôle de fin d'issue en conteneur (lancé pour 035-08 : 9004 tests, 0 échec) et la suite complète avec historique (9033 vérifications, 0 échec).
