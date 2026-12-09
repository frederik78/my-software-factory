---
id: 028-03
titre: Clôture vers En test et étape fait après la fusion
prd: docs/prd/028-statuts-issue-preuves-et-en-test.md
besoin: F-51
statut: À faire
depend_de: [028-01, 028-02]
criteres: [CA-16, CA-17, CA-18, CA-19, CA-20, CA-21, CS-04]
branche: feat/028-03-cloture-vers-en-test-et-etape-fait
commits: []
revue:
---

## Objectif
`consigner.sh cloturer` écrit `En test` (jamais `Fait`) ; la nouvelle étape `fait`, lancée sur `develop` après la fusion, écrit `Fait` seulement si la branche est fusionnée et si la suite avec l'historique est verte pour le dernier commit.

## Périmètre
- Dans : RG-20, RG-21, RG-25 et RG-26 : clôture vers `En test` et ses préconditions conservées, avis bloquants conservés (CA-01 à CA-04 de 028-01 sur la nouvelle clôture), étape `fait` (statut `En test`, fusion lue dans Git, suite lue par l'état de `lancer-suite.sh`, ligne `SUITE OK avant fusion`, un commit limité au fichier d'issue, `backlog.md` intact), garde commune (main, HEAD détachée, arbre sale, `develop` permise seulement à `fait`), identifiants en liste blanche, passage `En revue` du besoin à la dernière clôture (suffixe de RG-17).
- Hors : table et contrôles de `statuts.sh` (028-02) ; refus sur avis bloquants en soi (028-01) ; étape `suite` (échec réel, relance) (028-04) ; documentation et version (028-05).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 028 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca16_…`, `cs04_…`).

## Preuve attendue
Un test par critère (dépôts jetables, journal de suite simulé par un fichier de test, aucune suite réelle lancée), RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 028-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
