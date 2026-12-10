---
id: 035-03
titre: Clés CONTAINER_SUITE et réglages , lecture, priorité, validation, choix du moteur, config-factory.sh, .factory.conf, modèle
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: En cours
depend_de: []
criteres: [CA-09, CA-10, CA-11, CA-12, CA-32, CS-03]
branche: feat/035-03-cles-suite-conteneur
commits: []
revue:
---

## Objectif
Clés CONTAINER_SUITE et réglages , lecture, priorité, validation, choix du moteur, config-factory.sh, .factory.conf, modèle.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
