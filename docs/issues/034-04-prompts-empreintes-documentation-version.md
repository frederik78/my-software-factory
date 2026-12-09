---
id: 034-04
titre: Prompts, empreintes, documentation, version, suite
prd: docs/prd/034-rapports-lisibles-par-machine.md
besoin: F-53
statut: À faire
depend_de: [034-02, 034-03, 026-03]
criteres: [CA-18, CA-19, CA-20, CS-04]
branche: feat/034-04-prompts-empreintes-documentation-version
commits: []
revue:
---

## Objectif
Les agents savent terminer leur rapport par le bloc : `report-format.md`, les prompts et briefs des cinq rôles, les empreintes, la documentation, le skill `deliver` (renvoi unique), la version, le CHANGELOG et l'UPGRADE suivent ; la suite prouve tous les critères du PRD.

## Périmètre
- Dans : RG-19 à RG-21 : `factory/prompts/report-format.md`, prompts `developer`, `code-reviewer` et des trois relecteurs, briefs, tests d'empreinte ; `AGENTS.md` et son modèle, `factory/README.md`, skill `deliver` ; `factory/VERSION` (incrément mineur), `CHANGELOG.md`, `UPGRADE.md` ; CA-20 (suite) et périmètre des fichiers modifiés (CS-04).
- Hors : le validateur (034-01, 034-02) ; `consigner.sh` (034-03) ; le prompt `spec-writer`, qui ne change pas.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 034. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca18_…`, `cs04_…`).

## Preuve attendue
Tests d'empreinte et de documentation verts avec les nouvelles empreintes, `run.sh` listant CA-01 à CA-20 et CS-01 à CS-06, liste des fichiers modifiés conforme à CS-04 ; `scripts/criteres-sans-test.sh 034-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
