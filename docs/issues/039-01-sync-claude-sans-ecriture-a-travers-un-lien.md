---
id: 039-01
titre: sync-claude.sh , aucune écriture à travers un lien symbolique
prd: docs/prd/039-synchronisation-sans-ecriture-a-travers-un-lien.md
besoin: F-58
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CS-02]
branche: feat/039-01-sync-claude-sans-ecriture-a-travers-un-lien
commits: [da5bd99]
revue: docs/reviews/039-01.md
---

## Objectif
`factory/sync-claude.sh` n'écrit plus à travers un lien symbolique : chaque refus est affiché sans citer la cible, le reste est fait et la commande sort en code 1 avec le nombre de refus.

## Périmètre
- Dans : RG-01, RG-02, RG-05 à RG-08, RG-10 (réglages locaux) et RG-12 à RG-14 du PRD 039 pour `sync-claude.sh` : `.claude`, `.claude/agents`, les enveloppes, tout `*.md` en lien sous `.claude/agents`, `settings.local.json`, messages, code, noms de fichiers hostiles ; le lien `.claude/skills` continue de fonctionner (RG-09).
- Hors : `sync.sh`, `.agents`, dossier de hooks, total des deux scripts (039-02) ; `worktree-issue.sh`, `init-projet.sh`, documentation et version (039-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 039. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs02_…`), aucun ignoré.

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; avant / après sur `develop` : CA-01 à CA-03 échouent (fichier externe écrit), puis réussissent ; `scripts/criteres-sans-test.sh 039-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-11 : PRD 039 et découpage validés par l'utilisateur.

- 2026-12-16 : close par lot (décision de l'utilisateur du 2026-12-16) : pas de contrôle de fin d'issue séparé. Les six issues 035-08, 039-01, 041-02, 042-02, 043-01 et 043-02, assemblées en e0f2d8c, ont passé ensemble un contrôle de fin d'issue en conteneur (lancé pour 035-08 : 9004 tests, 0 échec) et la suite complète avec historique (9033 vérifications, 0 échec).
