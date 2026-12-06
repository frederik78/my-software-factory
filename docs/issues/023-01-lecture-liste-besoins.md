---
id: 023-01
titre: Plusieurs besoins par issue : lecture de la liste et ses erreurs
prd: docs/prd/023-issue-plusieurs-besoins.md
besoin: F-48
statut: Fait
depend_de: []
criteres: [CA-01, CA-08, CA-09, CA-10, CA-11, CA-12, CA-13, CA-14, CS-01, CS-02, CS-05]
criteres_justification: Onze critères sur une seule règle (la lecture de la liste de besoins et ses erreurs), tous testés par le même contrôle de statuts sur des dépôts jetables ; scinder ferait couvrir les mêmes cas de lecture par deux issues.
branche: feat/023-01-lecture-liste-besoins
commits: [8618e95, 5aeba0d, a08456a, f34fc05, 4c55d0c, 5cca579, 996a2bd, 8c5007e, c4abeeb, 9815a74]
revue: docs/reviews/023-01.md
---

## Objectif
`statuts.sh` lit `besoin: [F-28, F-29]` (la forme scalaire reste lue comme avant) et signale par E12 les identifiants inconnus, la liste vide et la liste de plus de 64 identifiants, sans jamais évaluer ni interpréter les valeurs.

## Périmètre
- Dans : forme du champ et lecture de la liste (RG-01 à RG-05), messages E12 nouveaux (RG-14, section 4.1), neutralisation et limite de taille (CS-01, CS-02, CS-05).
- Hors : effet de la liste sur les contrôles de statuts E07, E08, A12 à A15 (023-02) ; `consigner.sh`, dashboard, documentation (023-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 023 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs02_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN, dans `factory/scripts/tests/statuts.sh` (dépôts jetables) ; `scripts/criteres-sans-test.sh 023-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-04 : PRD 023 validé par l'utilisateur ; Q-01, Q-02, Q-03, Q-05 tranchées (section 8), Q-04 décision de la session ; 023-01 scindée en deux à la demande de l'utilisateur (23 critères au lieu de 10).
- 2026-12-05 : revue 1 : verdict APPROUVÉ abaissé à tort par `consigner.sh` (les lignes « BLOQUANT : aucun. » d'un rapport sont lues comme des constats) ; revue 2 de confirmation, constats 1 à 3 refusés comme fantômes. À corriger à la source (`consigner.sh` ou `report-format.md`).
- 2026-12-05 : mineurs de la revue 2, non corrigés : (4) mutation survivante sur la garde CONSTAT_SEP de `besoins_flux` (`cs02_liste` passe sans elle ; test plus exigeant : un champ décalé qui vaudrait F-28) ; (5) guillemet de bord non apparié retiré (`'F-28"` devient `F-28`), sans effet ; (6) en-tête très long borné par la ligne, rien à corriger.
- 2026-12-05 : choix du developer confirmés par la revue : élément hostile cité seul et neutralisé (E12) ; plus de 64 distincts : 64 premiers + E12 de taille ; doublons et vides ignorés sans message.
- 2026-12-05 : FIN-ISSUE OK 023-01 9815a74 : 5975 tests, 0 échec, 0 ignoré
