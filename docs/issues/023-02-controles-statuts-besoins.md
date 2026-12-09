---
id: 023-02
titre: Plusieurs besoins par issue : contrôles de statuts et non-régression
prd: docs/prd/023-issue-plusieurs-besoins.md
besoin: F-48
statut: Fait
depend_de: [023-01]
criteres: [CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CA-15, CA-16, CA-17, CA-25, CA-26, CS-04]
criteres_justification: Douze critères sur une seule règle (une issue listée compte pour chacun de ses besoins dans les contrôles de statuts) et sa non-régression, tous vérifiés par les mêmes dépôts jetables et les mêmes fichiers de référence ; scinder ferait couvrir les mêmes cas par deux issues.
branche: feat/023-02-controles-statuts-besoins
commits: [a63b77c, ac2cced, 557e579, 4eaab98, 7067a8b, 41c0f1b]
revue: docs/reviews/023-02.md
---

## Objectif
Une issue qui liste un besoin compte pour lui, principal ou secondaire, dans tous les contrôles de `statuts.sh` (E07, E08, A12, A13, A15, A14 sur le principal) ; F-29 peut passer à Fait ; les sorties pour un besoin scalaire sont identiques octet pour octet.

## Périmètre
- Dans : RG-06 à RG-13, RG-22 et RG-24 : contrôles de statuts, comparaison avant / après par fichiers de référence (`golden/`), mesure de coût CS-04 comme le cas `cs04_volumes`, scripts inchangés (CA-26).
- Hors : lecture de la liste et messages E12 (023-01) ; `consigner.sh`, dashboard, documentation (023-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 023 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs02_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; comparaison avant / après de CA-25 sur la version précédente ; chiffres de CS-04 avec leur commande ; `scripts/criteres-sans-test.sh 023-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-04 : PRD 023 validé par l'utilisateur ; Q-01, Q-02, Q-03, Q-05 tranchées (section 8), Q-04 décision de la session ; 023-01 scindée en deux à la demande de l'utilisateur (23 critères au lieu de 10).
- 2026-12-08 : FIN-ISSUE OK 023-02 41c0f1b : 5991 tests, 0 échec, 0 ignoré
