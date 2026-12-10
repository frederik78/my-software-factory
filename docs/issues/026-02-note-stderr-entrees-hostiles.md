---
id: 026-02
titre: consigner.sh : note sur la sortie d'erreur, ligne « Aucun constat. », entrées hostiles
prd: docs/prd/026-consigner-lignes-absence.md
besoin: F-52
statut: Fait
depend_de: [026-01]
criteres: [CA-08, CA-11, CS-01, CS-04]
branche: feat/026-02-note-stderr-entrees-hostiles
commits: [97e8ca7, fa48553, 644b1fc, 02cb020, 913226f]
revue: docs/reviews/026-02.md
---

## Objectif
Chaque ligne ignorée écrit une note neutralisée et bornée sur la sortie d'erreur ; rien n'est perdu en silence.

## Périmètre
- Dans : note stderr (RG-12), ligne « Aucun constat. », entrées hostiles (PRD 026).
- Hors : lecture des lignes d'absence (026-01) ; prompts et version (026-03).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs02_…`). Texte exact : PRD 026, sections des règles et des critères.

## Preuve attendue
Un test par critère, RED puis GREEN ; scripts/criteres-sans-test.sh 026-02 à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Décision de l'utilisateur : règle littérale plus note sur stderr (Q-01 du PRD 026).
- 2026-12-09 : FIN-ISSUE OK 026-02 913226f : 6658 tests, 0 échec, 0 ignoré
