---
id: 033-01
titre: Sondes de lancer-suite.sh, signaux par défaut et environnement de la suite
prd: docs/prd/033-suites-detachees-sans-faux-echec.md
besoin: F-54
statut: En cours
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CS-01, CS-02, CS-03]
branche: feat/033-01-sondes-signaux-et-environnement
commits: []
revue:
---

## Objectif
La suite lancée par `lancer-suite.sh` reçoit les signaux par défaut et un environnement sans la variable interne, avec la langue du lanceur ; la commande interne reste refusée ; test sonde qui échoue avant la correction (RED).

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 033.
- Hors : ce que portent les autres issues du PRD 033.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 033. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs02_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 033-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : Q-01 et Q-03 du PRD 033 tranchées par l'utilisateur ; Q-02 (LC_ALL du lanceur) et Q-04 (HUP, INT, QUIT, TERM par défaut) : recommandations retenues, à revoir à la validation du PRD.
