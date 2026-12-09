---
id: 033-03
titre: Preuve par une suite détachée réelle verte puis levée de la règle
prd: docs/prd/033-suites-detachees-sans-faux-echec.md
besoin: F-54
statut: À faire
depend_de: [033-02]
criteres: [CA-09, CA-10, CS-05]
branche: feat/033-03-preuve-suite-reelle-et-levee-de-la-regle
commits: []
revue:
---

## Objectif
Une suite détachée réelle verte, consignée dans l'issue, lève la règle « suite directement dans le worktree » dans AGENTS.md, son modèle, `factory/README.md` et la skill `deliver`.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 033.
- Hors : ce que portent les autres issues du PRD 033.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 033. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs02_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 033-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : Q-01 et Q-03 du PRD 033 tranchées par l'utilisateur ; Q-02 (LC_ALL du lanceur) et Q-04 (HUP, INT, QUIT, TERM par défaut) : recommandations retenues, à revoir à la validation du PRD.
- 033-03 démarre seulement quand 033-02 est fusionnée dans `develop` ; la preuve exige une suite détachée réelle lancée par la session, sans autre suite en cours ; si elle échoue pour une autre raison, la règle n'est pas levée.
