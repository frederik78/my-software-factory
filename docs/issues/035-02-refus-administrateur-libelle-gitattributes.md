---
id: 035-02
titre: run.sh refusé en administrateur (échec fermé), libellé de la ligne 778, .gitattributes
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: En revue
depend_de: []
criteres: [CA-06, CA-07, CA-08, CA-33, CS-02]
branche: feat/035-02-refus-administrateur-libelle-gitattributes
commits: []
revue:
---

## Objectif
run.sh refusé en administrateur (échec fermé), libellé de la ligne 778, .gitattributes.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
