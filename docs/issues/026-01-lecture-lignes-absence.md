---
id: 026-01
titre: consigner.sh : lignes de gravité qui disent une absence
prd: docs/prd/026-consigner-lignes-absence.md
besoin: F-52
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CS-02]
branche: feat/026-01-lecture-lignes-absence
commits: [136218e, 63b9182, fae0f59, b3d58f9, 1ab6cb3, 56bb587, 5d8e6ed, 22f280f, 399e571]
revue: docs/reviews/026-01.md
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
- 2026-12-09 : FIN-ISSUE OK 026-01 399e571 : 6295 tests, 0 échec, 0 ignoré
- 2026-12-09 : CA-03 et CA-06 : la note RG-12 sur la sortie d'erreur n'est pas testée ici, elle est livrée par 026-02.
- 2026-12-09 : mode parallèle : un relecteur abaissé garde son verdict déclaré.
- 2026-12-09 : « aucunéé » n'est pas un mot d'absence ; « aucun… » en est un. Une parenthèse non fermée vaut un texte vide ; la ligne r4 est ignorée (RG-01).
- 2026-12-09 : MINEUR 3 (non corrigé) : sous bash 3.2, la locale UTF-8 donne une différence pour les lettres hors de la liste fermée.
- 2026-12-09 : fin-issue a d'abord échoué sur ca25_non_regression (référence dépendante de la date du jour, échec aussi sur develop) ; corrigé par fix/ca25-golden-age (8870e4f), fusionné dans develop.
