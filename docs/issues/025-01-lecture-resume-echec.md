---
id: 025-01
titre: fin-issue.sh : lecture du résumé d'échec « TESTS EN ECHEC x sur n »
prd: docs/prd/025-fin-issue-resume-suite.md
besoin: F-18
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CS-01, CS-02]
branche: feat/025-01-lecture-resume-echec
commits: [4a739fc, 0826117, f871e4e, 955c69f, 5ef222d, cb540b4]
revue: docs/reviews/025-01.md
---

## Objectif
La dernière ligne de fin-issue.sh dit « x test(s) en échec » pour un résumé « TESTS EN ECHEC : x sur n », jamais « nombre de tests ignorés illisible », quel que soit le build et l'autorisation.

## Périmètre
- Dans : raison d'échec lue du résumé, refus indépendant du build et de l'autorisation, résumé illisible refusé, entrées hostiles (PRD 025, RG-01 à RG-06).
- Hors : suite partielle, non-régression des autres résumés, documentation, version (025-02).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs02_…`). Texte exact : PRD 025, sections des règles et des critères.

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; dernière ligne de fin-issue.sh avant / après sur le cas du résumé d'échec ; scripts/criteres-sans-test.sh 025-01 à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Zone partagée avec 020-02 (fin-issue.sh, noms de clés) : ne démarre qu'après la fusion de 020-02 ; la clé s'écrit alors END_ISSUE_ALLOWED_SKIPPED_TESTS et la valeur « unknown ».
- 2026-12-09 : FIN-ISSUE OK 025-01 cb540b4 : 6346 tests, 0 échec, 0 ignoré
- 2026-12-09 : revue 1 APPROUVÉ ; MINEUR 1 : « TESTS EN ECHECXYZ » est refusé illisible (voulu) ; MINEUR 2 : le « ; true » de v25_sans_ok neutralise grep -c à 0 mais masque une erreur de grep (non corrigé).
- 2026-12-09 : les formes illisibles de CA-04 et CS-01 sont atteintes par la doublure de verify-clean.sh, comme le PRD le prévoit ; le vrai verify-clean.sh n'émet que la forme stricte (écart au PRD non avéré).
- 2026-12-09 : la clé d'autorisation lue est END_ISSUE_ALLOWED_SKIPPED_TESTS (nom après 020-02) ; cs02 teste aussi l'ancien nom FIN_ISSUE_IGNORES_AUTORISES.
