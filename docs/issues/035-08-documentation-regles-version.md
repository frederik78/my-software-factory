---
id: 035-08
titre: README, CHANGELOG, UPGRADE, version, tableau Windows ; AGENTS.md, son modèle, skill deliver ; tests de texte
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: En revue
depend_de: [035-07, 041-01]
criteres: [CA-28, CA-29, CA-30, CA-31, CS-08, CS-09]
branche: feat/035-08-documentation-regles-version
commits: []
revue:
---

## Objectif
README, CHANGELOG, UPGRADE, version, tableau Windows ; AGENTS.md, son modèle, skill deliver ; tests de texte.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-08` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).

2026-12-15 : dépend aussi de 041-01 (décision de l'utilisateur) : la documentation écrit « au plus `CONTAINER_SUITE_MAX` (2 par défaut) » et non « deux créneaux » (PRD 041, section 9).
