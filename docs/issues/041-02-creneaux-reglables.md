---
id: 041-02
titre: Nombre de créneaux réglable dans lancer-suite.sh
prd: docs/prd/041-nombre-de-suites-en-conteneur.md
besoin: F-59
statut: Fait
depend_de: [041-01]
criteres: [CA-05, CA-06, CA-07, CA-08, CA-09, CA-10, CS-02]
branche: feat/041-02-creneaux-reglables
commits: [c678e99]
revue: docs/reviews/041-02.md
---

## Objectif
`lancer-suite.sh lancer` accepte au plus `CONTAINER_SUITE_MAX` suites en conteneur et refuse la suivante avec le nombre réglé ; avec 2 le refus reste identique octet pour octet.

## Périmètre
- Dans : refus avec le nombre réglé, changement de valeur en cours de route (aucune suite en cours arrêtée), verrou de la machine inchangé, créneaux hostiles, non-régression des cas de sécurité du PRD 035 avec le maximum à 1, 2 et 3.
- Hors : la clé elle-même (041-01) ; la preuve réelle sous Docker et la documentation (041-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 041. Chaque critère doit être couvert par au moins un test
dont le nom ou le `@DisplayName` contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Test qui échoue puis réussit par critère ; sortie du refus comparée à l'octet avec 2 ; CS-02 rejoué avec 1, 2 et 3 ; `scripts/criteres-sans-test.sh 041-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-16 : décision de l'utilisateur (revue 1, constat 1) : le créneau 3 n'est attribué qu'à un commit dont les scripts le connaissent ; une branche antérieure part sous le verrou machine.
- 2026-12-16 : écart à la lettre de CS-02 (« sans modification ») : deux tests du PRD 035 adaptés (cs06 en créneaux 4 et 5, lc_rien_tenu surveille le créneau 3) ; jugé justifié en revue, signalé à l'utilisateur.
- 2026-12-16 : à documenter en 041-03 : fusionner develop dans les branches ouvertes pour profiter du 3e créneau (mineur, revue 2) ; un lancer aux anciens scripts ne compte pas le créneau 3 ; le maximum est lu par worktree.

- 2026-12-16 : close par lot (décision de l'utilisateur du 2026-12-16) : pas de contrôle de fin d'issue séparé. Les six issues 035-08, 039-01, 041-02, 042-02, 043-01 et 043-02, assemblées en e0f2d8c, ont passé ensemble un contrôle de fin d'issue en conteneur (lancé pour 035-08 : 9004 tests, 0 échec) et la suite complète avec historique (9033 vérifications, 0 échec).
