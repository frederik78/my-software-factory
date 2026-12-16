---
id: 043-01
titre: Clés du découpage de la suite : activation et nombre de parties
prd: docs/prd/043-suite-decoupee-en-conteneurs.md
besoin: F-57
statut: En cours
depend_de: [041-01]
criteres: [CA-01, CA-02, CA-03]
branche: feat/043-01-cles-de-decoupage
commits: []
revue:
---

## Objectif
Le découpage s'active par une clé, coupée par défaut, et le nombre de parties se règle ; une valeur invalide est refusée avant toute suite.

## Périmètre
- Dans : lecture, priorité, validation des deux clés (dont parties au-dessus du maximum : code 64), affichage ; non-régression découpage coupé.
- Hors : toute exécution découpée (043-02 à 043-04).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 043. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Tests qui échouent puis réussissent, dont la sortie inchangée avec la clé coupée ; `scripts/criteres-sans-test.sh 043-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
