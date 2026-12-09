---
id: 026-02
titre: consigner.sh : note sur la sortie d'erreur, ligne « Aucun constat. », entrées hostiles
prd: docs/prd/026-consigner-lignes-absence.md
besoin: F-52
statut: En cours
depend_de: [026-01]
criteres: [CA-08, CA-11, CS-01, CS-04]
branche: feat/026-02-note-stderr-entrees-hostiles
commits: []
revue:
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
