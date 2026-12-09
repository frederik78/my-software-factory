---
id: 021-03
titre: Procédures de deliver en scripts : fusionner-issue.sh, préparation (préconditions, develop dans la branche, suite)
prd: docs/prd/021-procedures-deliver-en-scripts.md
besoin: F-42
statut: Fait
depend_de: [021-01]
criteres: [CA-11, CA-12, CA-13, CA-14, CS-04, CS-06]
branche: feat/021-03-fusionner-issue-preparation
commits: [4c52aa3, c7e3974, 5f30907, a47ab2a, a15c9ed, eb50272, a559075, 4323915, 2acc2a6, 144705a, 9b95eac, c3f3192, 8feb7e9, c254a2a, 86ef303, 2529303, d898b37, 68cb3fe, 4142361, bde7ced]
revue: docs/reviews/021-03.md
---

## Objectif
`scripts/fusionner-issue.sh <issue>` vérifie que l'issue est prête (revue approuvée sur le dernier commit de code, aucun constat sérieux ouvert, dossiers propres), fusionne `develop` dans la branche (conflit : `git merge --abort`, code 2), lance la suite `avant-fusion` par `lancer-suite.sh` et rend « en attente » (code 3) ou « échec » (code 1) selon son état (RG-15 à RG-18 ; D-86, D-124).

## Périmètre
- Dans : préconditions et motifs de refus, `FUSION DÉJÀ FAITE` (RG-15) ; fusion de `develop` dans la branche, conflit annulé et fichiers listés neutralisés (RG-16) ; lancement, attente et échec de la suite `avant-fusion` lus par `lancer-suite.sh etat` (RG-17, RG-18) ; commande relancée sans état caché ; validation de `<issue>`, lecture du fichier de revue comme donnée (RG-01, RG-02) ; lien `scripts/fusionner-issue.sh` ; en-tête du script (partie préparation).
- Hors : clôture, fusion contrôlée dans `develop`, verrou de fusion, nettoyage, besoin (021-04) ; `fusionner-docs.sh` (021-05) ; skill et documentation (021-06).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca11_…`, `cs04_…`). Texte exact : PRD 021, section 5 (CA-11 à CA-14) et section 6 (CS-04, CS-06).

## Preuve attendue
Un test par critère, RED constaté puis GREEN, dans des dépôts jetables en structure bare avec issue `En revue`, fichier de revue fabriqué (tête, itérations, `Commit relu :`, tableau) et suite factice ; références, index et arbre comparés avant et après chaque refus et chaque conflit ; `scripts/criteres-sans-test.sh 021-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-29 : D-126 (Q-02) : la suite `avant-fusion` est `fin-issue.sh` puis la suite avec l'historique, en série sous un même verrou.
- 2026-11-29 : dépend aussi, par 021-01, de la fin du PRD 013 (`consigner.sh`, forme du fichier de revue avec `Commit relu :`).
- 2026-12-09 : `factory/README.md` : entrée de `fusionner-issue.sh` et compte de scripts (trente-deux, groupe de 18), exigés par ca34.
- 2026-12-09 : FIN-ISSUE OK 021-03 68cb3fe : 6265 tests, 0 échec, 0 ignoré
