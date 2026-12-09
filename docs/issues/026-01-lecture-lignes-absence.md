---
id: 026-01
titre: consigner.sh : lignes de gravité qui disent une absence
prd: docs/prd/026-consigner-lignes-absence.md
besoin: F-52
statut: En cours
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CS-02]
branche: feat/026-01-lecture-lignes-absence
commits: []
revue:
---

## Objectif
Une ligne « BLOQUANT : aucun. » ou « MINEUR (aucune action requise) : » n'est plus lue comme un constat : un rapport APPROUVÉ sans constat réel n'est plus abaissé à tort (règle 6) ; les vrais constats ne sont jamais perdus.

## Périmètre
- Dans : lecture des lignes d'absence (liste fermée aucun, aucune, néant), vrais constats conservés, effet sur le tableau, numérotation, limite, règle 6, modes unique et parallele (PRD 026).
- Hors : note sur la sortie d'erreur (026-02) ; report-format.md, empreintes, version (026-03).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs02_…`). Texte exact : PRD 026, sections des règles et des critères.

## Preuve attendue
Un test par critère, RED puis GREEN ; cas de la revue 1 de 023-01 (trois constats fantômes) avant / après ; scripts/criteres-sans-test.sh 026-01 à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Zone partagée : consigner.sh (aucune autre issue en cours le touche à la création).
