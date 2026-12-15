---
id: 040-03
titre: Tests de coût à limite large ou en rapport, borne de 120 s, réécriture des PRD 011 et 037
prd: docs/prd/040-tests-sans-faux-echec.md
besoin: F-61
statut: Fait
depend_de: []
criteres: [CA-09, CA-10, CA-17]
branche: feat/040-03-tests-de-cout
commits: [2d80144, 0ec4472, 98565e0, 6208242, 52fa1a4, 4bd402f, b252aad, bc301ec, bdcd2c1, 0710a82, 11c1448, bed6a0f, 8c5ea5c, eb211d5, 7e26b9c]
revue: docs/reviews/040-03.md
---

## Objectif
Les tests de coût C-01 à C-08 ne donnent plus de faux échec quand deux suites tournent, et échouent toujours devant le défaut de coût qu'ils protègent.

## Périmètre
- Dans : C-01 à C-08 (`suite.sh`, `verify-clean.sh`, `statuts.sh` sous `factory/scripts/tests/`) ; règles RG-08 à RG-10 et RG-15 (borne de 120 s pour C-07 et pour le test de 037 CS-04 : s'il existe, il passe à 120 s, sinon il naîtra avec 120 s ; limite de sécurité de ces exécutions strictement supérieure à 120 s) ; vérifier pour C-06 si le titre « 30 s » correspond à une comparaison réelle.
- Dans : relecture complète des fichiers touchés et inventaire complété (RG-12) ; titres qui annoncent une durée disparue ou changée corrigés.
- Dans, réécriture des anciens PRD (PRD 040, section 10) : PRD 011 CS-04 (et sa reprise plus loin dans le document) et PRD 037 CS-04 : borne de 40 s portée à 120 s.
- Hors : toute autre borne écrite dans un PRD sans accord de l'utilisateur (RG-10) ; modification d'un script de la factory (RG-11) ; attentes (040-01, 040-02) ; reste de I-02 et I-03, version, CHANGELOG et preuve réelle (040-04) ; réduire la durée des suites (PRD 038).
- À remonter : si le code juste dépasse 60 s sur un cas à 120 s avec deux suites en cours (RG-15).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 040. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca09_…`, `ca10_…`). Aucune vérification supprimée, ignorée ni relancée jusqu'au succès (RG-13).

## Preuve attendue
Tableau dans « Notes », un cas C-01 à C-08 par ligne : durée ou rapport mesuré sur le code juste seul, sur le code juste avec deux suites, et avec le défaut injecté (copie jetable, jamais commité), avec la commande ; le cas échoue avec le défaut (C-07 : défaut qui dépasse 120 s) ; CA-17 : texte avant / après des PRD 011 et 037 ; `scripts/criteres-sans-test.sh 040-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).

2026-12-15 : tableau de mesures du developer (rapport du 2026-12-11, deux suites complètes de charge : 7925 vérifications OK chacune). Durées en ms, rapports sans unité. Colonnes : code juste seul / code juste avec 2 suites / défaut injecté (copie jetable, jamais commité) / limite du test. Commande : section du cas via `factory/scripts/tests/run.sh --section <texte>`.

| Cas | Seul | 2 suites | Défaut | Limite |
|---|---|---|---|---|
| C-01 | 68 | 73 | 98205 | 20 s |
| C-02 | 88 | 125 | 100127 | 20 s |
| C-03 (rapport) | 2,12 | 2,27 | 7,73 | 3 |
| C-04 (rapport) | 3,81 | 3,84 | 7,55 | 5,5 (était 4,75) |
| C-05 | 98 | 130 | 22200 | 10 s |
| C-06 | 3309 | 4036 | 38605 à 45623 | 30 s |
| C-07 | 22348 / 19755 / 13978 | 35932 / 21879 / 14920 | > 180 s | 120 s |
| C-08 | 12985 | 13265 | 62444 à 63028 | 40 s |

Limites : C-04 passe de 4,75 à 5,5 avec un montage modifié (le défaut de référence ne dépassait pas 4,75 sous gawk), écart avec le PRD 011 CS-04 à décider par l'utilisateur. Le test de 037 CS-04 n'existe pas encore (il naîtra avec 120 s).
- 2026-12-15 : FIN-ISSUE OK 040-03 7e26b9c : 7951 tests, 0 échec, 0 ignoré ; suite en conteneur
