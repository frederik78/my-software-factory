---
id: 035-02
titre: run.sh refusé en administrateur (échec fermé), libellé de la ligne 778, .gitattributes
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: Fait
depend_de: []
criteres: [CA-06, CA-07, CA-08, CA-33, CS-02]
branche: feat/035-02-refus-administrateur-libelle-gitattributes
commits: [9e3b456, 00b319a, 790eb26, 5a465ba, d2b7bc5, 6064ec8, 4f1041b, c2e3668, eb81bfb, 7f6aca8]
revue: docs/reviews/035-02.md
---

## Objectif
run.sh refusé en administrateur (échec fermé), libellé de la ligne 778, .gitattributes.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-10 : FIN-ISSUE OK 035-02 7f6aca8 : 6690 tests, 0 échec, 0 ignoré
- 2026-12-10 : le refus en administrateur vaut aussi pour --lister-sections et les fichiers de tests lancés seuls (jugé conforme en revue).
- 2026-12-10 : .gitattributes applique text=auto eol=lf à tout nom sans point ; .factory-verify, .factory-version, garde-statuts.awk et golden/* ne sont pas forcés en LF (liste de RG-24 incomplète : décision de l'utilisateur en attente).
