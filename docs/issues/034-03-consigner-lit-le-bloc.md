---
id: 034-03
titre: consigner.sh lit le bloc
prd: docs/prd/034-rapports-lisibles-par-machine.md
besoin: F-53
statut: À faire
depend_de: [034-01, 026-02]
criteres: [CA-13, CA-14, CA-15, CA-16, CA-17]
branche: feat/034-03-consigner-lit-le-bloc
commits: []
revue:
---

## Objectif
`scripts/consigner.sh revue` construit le tableau de suivi des seules lignes CONSTAT du bloc quand il est présent, refuse sans rien écrire (code 65) un bloc mal formé, et lit comme avant un rapport sans bloc avec une note.

## Périmètre
- Dans : RG-16, RG-17, RG-18 : lecture du bloc validé, code 65 et `CONSIGNATION REFUSÉE`, rapport sans bloc lu hors bloc avec note, mode `parallele`, bornes `CONSTATS_PAR_RAPPORT_MAX` et résumé tronqué ; en-tête de `consigner.sh` ; tests dans `factory/scripts/tests/consigner.sh`.
- Hors : le validateur lui-même (034-01 et 034-02) ; prompts, documentation, skill `deliver`, version, CHANGELOG, UPGRADE (034-04) ; règle 6 et format du fichier de revue, inchangés.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 034. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca13_…`, `ca16_…`).

## Preuve attendue
Un test par critère, RED constaté (le tableau suit le texte, pas le bloc) puis GREEN ; les cas existants de `consigner.sh` (dont ceux de F-52) inchangés ; `scripts/criteres-sans-test.sh 034-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
