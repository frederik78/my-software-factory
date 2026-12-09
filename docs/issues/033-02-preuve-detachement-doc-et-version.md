---
id: 033-02
titre: Preuve sur les quatre tests réels, non-régression du détachement, documentation et version correctif
prd: docs/prd/033-suites-detachees-sans-faux-echec.md
besoin: F-54
statut: À faire
depend_de: [033-01]
criteres: [CA-06, CA-07, CA-08, CS-04]
branche: feat/033-02-preuve-detachement-doc-et-version
commits: []
revue:
---

## Objectif
Les quatre tests en échec passent par `lancer-suite.sh`, le détachement (D-126) et les sécurités de la 021 restent garantis, documentation et version correctif.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 033.
- Hors : ce que portent les autres issues du PRD 033.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 033. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs02_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 033-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : Q-01 et Q-03 du PRD 033 tranchées par l'utilisateur ; Q-02 (LC_ALL du lanceur) et Q-04 (HUP, INT, QUIT, TERM par défaut) : recommandations retenues, à revoir à la validation du PRD.
