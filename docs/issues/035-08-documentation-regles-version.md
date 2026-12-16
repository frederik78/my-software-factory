---
id: 035-08
titre: README, CHANGELOG, UPGRADE, version, tableau Windows ; AGENTS.md, son modèle, skill deliver ; tests de texte
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: Fait
depend_de: [035-07, 041-01]
criteres: [CA-28, CA-29, CA-30, CA-31, CS-08, CS-09]
branche: feat/035-08-documentation-regles-version
commits: [119cd6b, c4d5ba0, ab85407, 7ebf723, d60ea9b, b6cdc3b, 67f661d, ea8b185, 8c5fcca, 4af4f1f, 9231d9e, 1fedf70, aa3f08c, 71a57fb, a32dadf, 26767ca, 1c64f90, 47f8b2a, d0aa805, eaf97a6, bd6a15c, 1c91456, d2a0d1e, d9c7693, c2b1d4b, 8c23b1c, 23376b6, dfdc8c0, e4d30aa, 668f8ee, 07ec85f, 64f99aa, baee907, 04323e5, 3ffe80f, dfab318, 4e338a1, 4593560, ca26485, 75b82fb, 373a43b, b6ca0d3, 585dc8c, 9e7fd45, 482c749, 5231360, a68f479, c4ab07a, aae2453, 708fa97, c678e99, c3cea6b, b477fd8, 1fa0152, d1a45b8, fe08491, 7356e45, 5fe23b3, da5bd99, 2f6bec1, ae2349d, b4051eb, 7c57531, dc34a2d, a7b1de7, e9409cb, e0f2d8c]
revue: docs/reviews/035-08.md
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
- 2026-12-16 : FIN-ISSUE OK 035-08 e0f2d8c : 9004 tests, 0 échec, 0 ignoré ; suite en conteneur
