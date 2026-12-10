---
id: 035-01
titre: Copie propre de verify-clean.sh sans rsync, échec fermé, noms hostiles, secrets
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: En cours
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CS-01]
branche: feat/035-01-copie-propre-sans-rsync
commits: []
revue:
---

## Objectif
Copie propre de verify-clean.sh sans rsync, échec fermé, noms hostiles, secrets.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
