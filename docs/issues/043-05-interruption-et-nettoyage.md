---
id: 043-05
titre: Suite découpée : interruption, lanceur tué, nettoyage, isolation
prd: docs/prd/043-suite-decoupee-en-conteneurs.md
besoin: F-57
statut: À faire
depend_de: [043-03]
criteres: [CA-15, CA-16, CS-04]
branche: feat/043-05-interruption-et-nettoyage
commits: []
revue:
---

## Objectif
Une suite découpée interrompue ou dont le lanceur est tué ne laisse ni conteneur, ni copie, ni place prise, et ne touche pas aux autres suites.

## Périmètre
- Dans : signaux, lanceur tué, suppression des conteneurs et copies, libération des places, isolation d'avec les autres suites.
- Hors : preuve réelle (043-06).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 043. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Tests qui échouent puis réussissent, avec l'état restant mesuré (conteneurs, copies, places) ; `scripts/criteres-sans-test.sh 043-05` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
