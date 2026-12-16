---
id: 043-01
titre: Clés du découpage de la suite : activation et nombre de parties
prd: docs/prd/043-suite-decoupee-en-conteneurs.md
besoin: F-57
statut: Fait
depend_de: [041-01]
criteres: [CA-01, CA-02, CA-03]
branche: feat/043-01-cles-de-decoupage
commits: [5fe23b3]
revue: docs/reviews/043-01.md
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
- 2026-12-16 : la part « deux clés » de CS-03 est couverte ici (le reste de CS-03 est en 043-02).
- 2026-12-16 : mineurs de la revue 1 laissés ouverts : titre d'un test 041-01 étendu sur trois lignes par un remplacement de texte ; l'échéance factory-suite.fin est entièrement masquée dans la référence de CA-03.
- 2026-12-16 : pour 043-03 : CONFIG_DECOUPAGE n'est pas forcé à no dans le conteneur (RG-08).

- 2026-12-16 : close par lot (décision de l'utilisateur du 2026-12-16) : pas de contrôle de fin d'issue séparé. Les six issues 035-08, 039-01, 041-02, 042-02, 043-01 et 043-02, assemblées en e0f2d8c, ont passé ensemble un contrôle de fin d'issue en conteneur (lancé pour 035-08 : 9004 tests, 0 échec) et la suite complète avec historique (9033 vérifications, 0 échec).
