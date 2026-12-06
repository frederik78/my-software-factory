---
id: 023-03
titre: Plusieurs besoins par issue : consigner.sh, dashboard et documentation
prd: docs/prd/023-issue-plusieurs-besoins.md
besoin: F-48
statut: À faire
depend_de: [023-02]
criteres: [CA-18, CA-19, CA-20, CA-21, CA-22, CA-23, CA-24, CA-27, CS-03, CS-06]
branche: feat/023-03-consigner-dashboard-doc-besoins
commits: []
revue:
---

## Objectif
`consigner.sh demarrer` et `cloturer` enchaînent tous les besoins listés, le dashboard les affiche et compte leurs issues, et la documentation décrit la forme liste.

## Périmètre
- Dans : RG-15 à RG-21 et RG-23 : `consigner.sh`, dashboard, `factory/README.md`, `docs/issues/_template.md`, version et CHANGELOG / UPGRADE (dernière issue du PRD).
- Hors : `statuts.sh` (023-01 et 023-02).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 023 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs02_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN, dans `factory/scripts/tests/consigner.sh` et `dashboard.sh` ; `scripts/criteres-sans-test.sh 023-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-04 : PRD 023 validé par l'utilisateur ; Q-01, Q-02, Q-03, Q-05 tranchées (section 8), Q-04 décision de la session ; 023-01 scindée en deux à la demande de l'utilisateur (23 critères au lieu de 10).
