---
id: 038-03
titre: Optimiser les scripts testés à comportement identique, documenter et monter la version
prd: docs/prd/038-duree-des-suites.md
besoin: F-56
statut: À faire
depend_de: [038-02]
criteres: [CA-10, CA-19, CA-20, CA-21, CA-22, CS-04, CS-05]
branche: feat/038-03-optimiser-les-scripts-et-documenter
commits: []
revue:
---

## Objectif
Optimiser les scripts testés à comportement identique, documenter et monter la version.

## Périmètre
- Dans : scripts exécutés par les 10 sections, seulement si la mesure montre que leur temps leur appartient (section 2.3) ; sorties de référence commitées avant la première optimisation ; README, AGENTS.md, CHANGELOG, UPGRADE, version.
- Hors : correction de défauts trouvés en chemin (signalés, pas corrigés).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 038. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Sorties de référence rejouées à l'identique en bash 3.2 et 5 ; durées avant / après par script.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
