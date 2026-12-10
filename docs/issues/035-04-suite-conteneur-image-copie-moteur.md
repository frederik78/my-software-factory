---
id: 035-04
titre: suite-conteneur.sh, première partie , image et construire, copie du commit, moteur Docker ou Podman (faux moteurs), secrets et noms
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: En cours
depend_de: [035-03, 035-01]
criteres: [CA-13, CA-15, CA-34, CS-05]
branche: feat/035-04-suite-conteneur-image-copie-moteur
commits: []
revue:
---

## Objectif
suite-conteneur.sh, première partie , image et construire, copie du commit, moteur Docker ou Podman (faux moteurs), secrets et noms.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
