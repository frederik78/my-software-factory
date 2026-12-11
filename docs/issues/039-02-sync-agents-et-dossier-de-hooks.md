---
id: 039-02
titre: sync.sh , .agents, total des refus, dossier de hooks, liens légitimes
prd: docs/prd/039-synchronisation-sans-ecriture-a-travers-un-lien.md
besoin: F-58
statut: À faire
depend_de: [039-01]
criteres: [CA-06, CA-07, CA-08, CA-09, CA-10, CS-01]
branche: feat/039-02-sync-agents-et-dossier-de-hooks
commits: []
revue:
---

## Objectif
`factory/sync.sh` n'écrit plus à travers un lien symbolique (`.agents`, dossier de hooks), compte les refus des deux scripts, et laisse fonctionner les liens de la factory et les dossiers Git hors du dossier de travail.

## Périmètre
- Dans : RG-03, RG-04, RG-09 à RG-13 et RG-15 du PRD 039 pour `sync.sh` ; CS-01 sur toutes les destinations E-01 à E-10 des deux scripts.
- Hors : règles propres à `sync-claude.sh` (039-01) ; `worktree-issue.sh`, `init-projet.sh`, non-régression globale, documentation et version (039-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 039. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca06_…`, `cs01_…`), aucun ignoré.

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; avant / après sur `develop` : CA-07 échoue (fichier externe écrit), puis réussit ; témoin hors projet identique avant et après (CS-01) ; `scripts/criteres-sans-test.sh 039-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-11 : PRD 039 et découpage validés par l'utilisateur.
