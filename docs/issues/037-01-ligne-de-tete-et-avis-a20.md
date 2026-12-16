---
id: 037-01
titre: Lecture de la ligne de tête besoin des PRD et avis A20
prd: docs/prd/037-lien-prd-vers-besoin.md
besoin: F-16
statut: À faire
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CS-01]
branche: feat/037-01-ligne-de-tete-et-avis-a20
commits: []
revue:
---

## Objectif
`scripts/statuts.sh` lit la ligne `besoin:` de tête de chaque PRD et signale par un avis A20 une ligne absente, vide, trop longue ou un fichier illisible.

## Périmètre
- Dans : RG-01 à RG-06 du PRD 037 : forme et place de la ligne, valeur scalaire ou liste, bornes, fichiers examinés, lecture sans suivre de lien symbolique, avis A20, valeurs hostiles jamais évaluées. CS-01 exige que les valeurs hostiles soient signalées A21 : le minimum d'A21 nécessaire à ce critère est dans cette issue.
- Hors : les autres règles d'A21 et A22 (037-02) ; rattrapage des PRD (037-03) ; gravité, tri, documentation et version (037-04).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 037. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN (avant : aucun avis pour un PRD sans ligne ; après : A20) ; `scripts/criteres-sans-test.sh 037-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-11 : PRD 037 et découpage validés par l'utilisateur. Les cas existants dont les fixtures contiennent un PRD numéroté voient apparaître des A20 : en tenir la liste (CA-19, 037-04).
