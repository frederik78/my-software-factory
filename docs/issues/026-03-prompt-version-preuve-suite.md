---
id: 026-03
titre: report-format.md, empreintes de prompts, version et preuve de la suite
prd: docs/prd/026-consigner-lignes-absence.md
besoin: F-52
statut: À faire
depend_de: [026-02]
criteres: [CA-09, CA-10, CS-03]
branche: feat/026-03-prompt-version-preuve-suite
commits: []
revue:
---

## Objectif
report-format.md ne demande une ligne de gravité que pour un constat réel ; empreintes, version, CHANGELOG, UPGRADE à jour ; la suite prouve les critères des deux autres issues.

## Périmètre
- Dans : report-format.md, empreintes de prompts (ca44), version, CHANGELOG, UPGRADE, suite (PRD 026).
- Hors : comportement de consigner.sh (026-01, 026-02).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs02_…`). Texte exact : PRD 026, sections des règles et des critères.

## Preuve attendue
Un test par critère, RED puis GREEN ; suite complète ; scripts/criteres-sans-test.sh 026-03 à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Les prompts sont figés par des tests d'empreinte : texte et empreintes se mettent à jour ensemble.
