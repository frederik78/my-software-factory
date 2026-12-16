---
id: 035-07
titre: Preuve réelle sous Docker, une et deux suites en parallèle, moteur arrêté ; consignée dans l'issue (aucun code)
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: Fait
depend_de: [035-06, 035-02, 040-04]
criteres: [CA-25, CA-26, CA-27]
branche: feat/035-07-preuve-reelle-docker
commits: [a7aed49, e310026, 66b4a77, 7b5ee4e, 922a7e5, 12b48b2, f75be8f, deef0c7, ea5b726]
revue: docs/reviews/035-07.md
---

## Objectif
Preuve réelle sous Docker, une et deux suites en parallèle, moteur arrêté ; consignée dans l'issue (aucun code).

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-07` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-11, CA-25 (Docker réel, image factory-suite:local, 4 CPU, 3 Go, sans réseau, develop 53acd40) : `lancer-suite.sh lancer develop` finit par `SUITE FIN : OK`, 7881 vérifications (durée faussée par des mises en veille du Mac) ; `suite-conteneur.sh historique` : TESTS OK, 7910 vérifications en 1054 s (référence 969 s, 6409), aucun conteneur ni copie restant.
- 2026-12-11, CA-26, premier essai, NON ATTEINT : deux suites ensemble, docs (avec historique) OK, 7910 en 1112 s ; develop en échec, 1 sur 7881 en 1022 s : `cs04_liste` (durée 5 s pour 3 s au plus, mesure à la seconde, statuts.sh du fichier de tests), faux échec dû à l'autre suite. Puis `fin-issue.sh 035-06` réel en conteneur : FIN-ISSUE OK, 7881 tests, 987 s ; aucun conteneur ni copie restant.
- 2026-12-11, pour 035-08 (demande de l'utilisateur) : documenter aussi le nettoyage manuel des anciennes images et du cache de construction, sans `docker system prune` (il supprimerait des conteneurs étrangers à la factory).
- 2026-12-11, CA-27, démon arrêté (Docker Desktop quitté par la session, develop 32802c5) : `lancer-suite.sh lancer develop` écrit `AVIS CONTAINER_SUITE : démon arrêté ; la suite tourne sur la machine (une seule suite à la fois).` puis `SUITE SUR LA MACHINE : démon arrêté`, `Tests : TESTS OK : 7882 vérifications`, `VERIFY OK`, `SUITE FIN : OK` (46 min sur le Mac).
- 2026-12-11, CA-27, image absente (`factory-suite:local` supprimée, démon redémarré, même commit) : `AVIS CONTAINER_SUITE : image absente (scripts/suite-conteneur.sh construire) ; …` ; le premier essai a réutilisé le résultat du même commit, il a donc été relancé avec `FACTORY_REUSE_SUITE_RESULT=no` : `TESTS OK : 7882 vérifications`, `VERIFY OK`, `SUITE FIN : OK` (49 min). Image reconstruite ensuite ; les deux images d'essai `factory-essai` supprimées avec l'accord de l'utilisateur. CA-27 atteint ; reste CA-26 (après F-61).
- 2026-12-15, CA-26 ATTEINT (preuve commune avec CA-13 de 040-04, commit 7085911, après F-61) : deux suites en conteneur de cibles différentes ensemble, `fin-issue 040-04` : FIN-ISSUE OK, 8327 tests, 0 échec, 1154 s, et `docs docs/preuve-040-04` (avec l'historique) : TESTS OK, 8356 vérifications, 1230 s (référence CA-25 : 1054 s pour 7910 vérifications, seule) ; puis `fin-issue.sh 040-04` réel en conteneur : FIN-ISSUE OK, 8327 tests, 4779 s (durée anormale, cause non établie). Aucun conteneur ni copie restant (`docker ps -a`, dossier temporaire).
- 2026-12-15 : FIN-ISSUE OK 035-07 ea5b726 : 8327 tests, 0 échec, 0 ignoré ; suite en conteneur
