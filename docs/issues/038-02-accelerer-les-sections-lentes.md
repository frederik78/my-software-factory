---
id: 038-02
titre: Accélérer les 10 sections les plus lentes d'au moins 20 %
prd: docs/prd/038-duree-des-suites.md
besoin: F-56
statut: À faire
depend_de: [038-01]
criteres: [CA-11, CA-12, CA-13, CA-14, CA-15, CA-16, CA-17, CA-18, CA-23, CS-03]
branche: feat/038-02-accelerer-les-sections-lentes
commits: []
revue:
---

## Objectif
Accélérer les 10 sections les plus lentes d'au moins 20 %.

## Périmètre
- Dans : diagnostic mesuré, accélération des sections visées, retrait de la génération de comparaison de CS-04 du PRD 016 (sections 2.2, 2.4, 2.5).
- Hors : optimisation des scripts testés et documentation (038-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 038. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Diagnostic et durées avant / après par section dans les Notes (médiane de 3 suites en conteneur, une sur macOS) ; mêmes titres et lignes `ok` avant et après.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
