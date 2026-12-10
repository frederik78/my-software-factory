---
id: 035-01
titre: Copie propre de verify-clean.sh sans rsync, échec fermé, noms hostiles, secrets
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CS-01]
branche: feat/035-01-copie-propre-sans-rsync
commits: [64f2b7d, 1d83ab6, 7880e47, 38eba8c, 02c8864, 98856fa, 89bdc99, 0243748, 41774fc]
revue: docs/reviews/035-01.md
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
- 2026-12-10 : FIN-ISSUE OK 035-01 41774fc : 6703 tests, 0 échec, 0 ignoré
- 2026-12-10 : hors dépôt Git, un fichier seulement listé dans .gitignore est copié (liste d'exclusions de RG-01) ; CS-01 sans Git porte sur .env, *.key et le lien. Précision du PRD à décider par l'utilisateur.
- 2026-12-10 : le commentaire de .github/workflows/ci.yml cite encore rsync (CI : à décider par l'utilisateur).
