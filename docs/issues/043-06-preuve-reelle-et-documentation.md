---
id: 043-06
titre: Suite découpée : preuve réelle sous Docker, gain mesuré, documentation et version
prd: docs/prd/043-suite-decoupee-en-conteneurs.md
besoin: F-57
statut: À faire
depend_de: [043-04, 043-05]
criteres: [CA-17, CA-18, CA-19]
branche: feat/043-06-preuve-reelle-et-documentation
commits: []
revue:
---

## Objectif
Sur la vraie suite, le découpage donne le même verdict et le même nombre de vérifications qu'en un seul conteneur ; le gain est mesuré et la factory est documentée.

## Périmètre
- Dans : preuve réelle sous Docker avec durées comparées, documentation, règles, version.
- Hors : allumer la clé par défaut (décision de l'utilisateur après la preuve).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 043. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Commandes, verdicts, nombres de vérifications et durées avec et sans découpage, aucun conteneur ni copie restant ; `scripts/criteres-sans-test.sh 043-06` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
