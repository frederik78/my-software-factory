---
id: 012-02
titre: Échecs identifiables : bloc de verify-clean.sh
prd: docs/prd/012-echecs-identifiables.md
besoin: F-17
statut: Fait
depend_de: [012-01]
criteres: [CA-04, CA-05, CA-06, CA-07, CA-08, CS-02, CS-03, CS-04, CS-05, CS-06, CS-08]
criteres_justification: Onze critères : CS-08 (D-80) porte sur les lignes « ECHEC » et « ok » de la suite que le bloc lit et rend CS-05 tenable ; le livrer dans une autre issue laisserait CS-05 sans garantie.
branche: feat/012-02-bloc-verify-clean
commits: [656da0c, 491c954, 3b3126c, 875cf4c, f5a94d0, e60535a, 215b97d, 284eab8, 368455e, 1035e2d, b37e2f7]
revue: docs/reviews/012-02.md
---

## Objectif
Bloc des échecs dans la sortie de `verify-clean.sh` : lecture stricte, bornes, neutralisation, autres outils de test inchangés ; lignes `  ECHEC` et `  ok` de la suite neutralisées (D-80).

## Périmètre
- Dans : Bloc des échecs dans la sortie de `verify-clean.sh` : lecture stricte, bornes, neutralisation (caractères C1 compris, D-80), autres outils de test inchangés.
- Dans (D-80) : neutralisation, par le même mécanisme, du nom et de la raison des lignes `  ECHEC <nom>` et du nom des lignes `  ok   <nom>` écrites au fil de l'eau par la suite (RG-04 amendée, Q-05 option A) ; définition de « neutraliser » étendue aux caractères C1 encodés en UTF-8 (U+0080 à U+009F), partagée avec le récapitulatif de la suite, qui les retire donc aussi à partir de cette issue (CS-08).
- Hors : les autres issues du PRD 012 (voir le découpage de sa section 9).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, `scripts/criteres-sans-test.sh 012-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-26 : D-80 : CS-08 ajouté (lignes `  ECHEC` et `  ok` neutralisées, caractères C1), CS-02 étendu aux caractères C1 ; RG-04, RG-08, RG-09 du PRD amendés. Q-05 (option A) : lignes `  ok   <nom>` incluses dans CS-08, sans nouveau critère.
- 2026-12-03 : FIN-ISSUE OK 012-02 b37e2f7 : 5330 tests, 0 échec, 0 ignoré
