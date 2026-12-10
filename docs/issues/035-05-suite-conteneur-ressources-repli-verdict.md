---
id: 035-05
titre: suite-conteneur.sh, seconde partie , ressources et durée, repli et avis, verdict propagé, nettoyage et interruptions, options de sécurité du conteneur
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: En revue
depend_de: [035-04]
criteres: [CA-14, CA-16, CA-17, CA-18, CS-04]
branche: feat/035-05-suite-conteneur-ressources-repli-verdict
commits: []
revue:
---

## Objectif
suite-conteneur.sh, seconde partie , ressources et durée, repli et avis, verdict propagé, nettoyage et interruptions, options de sécurité du conteneur.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-05` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
