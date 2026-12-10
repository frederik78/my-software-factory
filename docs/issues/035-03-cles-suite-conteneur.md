---
id: 035-03
titre: Clés CONTAINER_SUITE et réglages , lecture, priorité, validation, choix du moteur, config-factory.sh, .factory.conf, modèle
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: Fait
depend_de: []
criteres: [CA-09, CA-10, CA-11, CA-12, CA-32, CS-03]
branche: feat/035-03-cles-suite-conteneur
commits: [d198848, d2bdb06, 800f53d, 175b8ef, e3bb7a6, f12f0fd, 20c3582, e96f9af, 7113706, fd0529c, 0dc6dca, 1834a9b, 15a2809]
revue: docs/reviews/035-03.md
---

## Objectif
Clés CONTAINER_SUITE et réglages , lecture, priorité, validation, choix du moteur, config-factory.sh, .factory.conf, modèle.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-10 : FIN-ISSUE OK 035-03 15a2809 : 6985 tests, 0 échec, 0 ignoré
- 2026-12-10 : --suite-conteneur et --moteur-conteneur valident les cinq clés ; fin-issue.sh et lancer refusent une valeur invalide même avec CONTAINER_SUITE=no ; .factory.conf est à yes avant que le lanceur existe (sans effet jusqu'à 035-06).
- 2026-12-10 : docker/podman info n'a pas de délai maximal (mineur, à traiter dans 035-05 avant que fin-issue.sh appelle le choix du moteur).
- 2026-12-10 : écarts au PRD à trancher : dans un fichier, les espaces de bord d'une valeur sont retirés (RG-07 les dit invalides) ; config-factory.sh sans option affiche une valeur invalide avec le code 0 (CS-03 dit 64).
