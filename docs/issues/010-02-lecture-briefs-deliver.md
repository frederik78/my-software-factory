---
id: 010-02
titre: Constats récurrents : lecture par les briefs et la skill deliver
prd: docs/prd/010-constats-recurrents.md
besoin: F-13
statut: Fait
depend_de: [010-01]
criteres: [CA-06, CA-07, CA-08, CA-09, CA-10, CA-15, CS-01]
branche: feat/010-02-lecture-briefs-deliver
commits: [b59e6bd, c384985, 944f7fa, 2d08860, c3f2602, f1b3476, efeaa5a, 5e5cdca, 5f62010, b31434c, affcdf5, 0d7600d, 7d994e6, 5481d9f, e7dd7cb, a0a0a85, d487387, 9e56b8d]
revue: APPROUVÉ (itération 2, docs/reviews/010-02.md)
---

## Objectif
Lecture : champs « Constats récurrents » des trois briefs, skill `deliver` étapes 1 et 3, jamais écrit par le développeur ni les relecteurs, donnée non fiable.

## Périmètre
- Dans : Lecture : champs « Constats récurrents » des trois briefs, skill `deliver` étapes 1 et 3, jamais écrit par le développeur ni les relecteurs, donnée non fiable.
- Hors : les autres issues du PRD 010 (voir le découpage de sa section 9).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, `scripts/criteres-sans-test.sh 010-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-25 : cas de texte réécrits (CA-19) : `ca10_brief_reviewer_est_inchange_octet_pour_octet` et `ca12_brief_reviewer_est_inchange_octet_pour_octet` (006-02, 006-03) figeaient `briefs/reviewer.md` ; RG-09 y ajoute le champ « Constats récurrents ». Ils deviennent `…_hors_le_champ_constats_recurrents_de_010_02` : même empreinte (d19b2056…), calculée sans la seule ligne ajoutée et déclarée.
- 2026-11-25 : « liste Interdits du développeur » (RG-12) lue comme la liste « Interdits » de la skill `deliver` (il n'y en a pas d'autre) : « Laisser le developer ou un relecteur écrire dans `docs/constats-recurrents.md` : la session seule le tient. »
- 2026-11-25 : étapes 3 et 3 bis de `deliver` non modifiées (le golden `ca12-deliver-etapes-3-4-unique.txt` reste valable) : elles renvoyaient déjà aux briefs `reviewer.md` et `relecteurs.md`, qui portent désormais le champ ; le cas CA-10 vérifie le renvoi ET la présence du champ dans le brief nommé.
- 2026-11-25 : revue 1, constat 1 : le champ des trois briefs est figé à l'identique (`lb_ligne_dev`, `lb_ligne_rev`, `lb_ligne_rel`, cas `cs01_…_champ_identique_a_la_ligne_figee`) ; ca10/ca12 de 006 ne retirent plus que cette ligne exacte (`grep -vxF`).
- 2026-11-25 : revue 2 APPROUVÉ ; FIN-ISSUE OK 010-02 8e2bc80 : 2884 tests, 0 échec, 0 ignoré (session).
