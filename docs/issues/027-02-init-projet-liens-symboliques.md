---
id: 027-02
titre: init-projet.sh : jamais d'écriture à travers un lien symbolique
prd: docs/prd/027-worktree-issue-branche-exacte.md
besoin: F-20
statut: Fait
depend_de: []
criteres: [CA-06, CA-07, CA-08, CS-03]
branche: feat/027-02-init-projet-liens-symboliques
commits: [0370a54, 92f3f82, 8484c32, 8bb3d8a, 858c4c7, e3a5dd1, 3b284da, 9b25d02, db936ad, c3d5bbf, 16559c1, 0cf758b, e041bb8, 358bcbf, 7bf25a2, add153b, ccf2035, 1a1b5e3, 00d4794, 1981785, 045d4db]
revue: docs/reviews/027-02.md
---

## Objectif
init-projet.sh n'écrit jamais à travers un lien symbolique, même pendant : il traite les autres fichiers puis sort en code 1 avec le nombre de refus.

## Périmètre
- Dans : copie des modèles de init-projet.sh (PRD 027, RG-09 à RG-11).
- Hors : worktree-issue.sh (027-01) ; documentation, version (027-03).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs02_…`). Texte exact : PRD 027, sections des règles et des critères.

## Preuve attendue
Un test par critère, RED puis GREEN ; sortie identique à l'octet sans lien ; scripts/criteres-sans-test.sh 027-02 à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-10, preuve avant / après (revue 1, B1 et I1) : 14 échecs sur 118 avant, 119/119 après ; I2 : 2 échecs sur 122 avant, 122/122 après. RED d'origine (avant 92f3f82) non rejoué.
- 2026-12-10, mutations : dossiers parents, destination pendante, `scripts/`, `.factory-version`, `.claude`, cible dans le message (revue 1) ; `.claude/agents`, ligne « refusé » `.agents`, `.gitignore` (developer) : toutes tuées.
- 2026-12-10 : un lien `*.md` sous `.claude/agents` bloque toute la configuration Claude (seul moyen sans modifier `sync-claude.sh`) ; avec `--sans-claude`, ces liens ne sont ni refusés ni comptés.
- 2026-12-10 : `.agents` en lien : `sync.sh` n'est pas lancé, le script le dit (ni hooks ni configuration Claude).
- 2026-12-10, décision de l'utilisateur : la même écriture à travers un lien par `sync.sh` et `sync-claude.sh` lancés seuls fait l'objet d'un besoin séparé P1.
- 2026-12-10, entrées externes : destinations des modèles, dossiers parents, `.gitignore`, `.factory-version`, `.agents`, `.claude/agents` et ses `*.md` (tests `ca06_*`, `ca07_*`, `cs03_*`).
- Décision de l'utilisateur : continuer puis code 1 avec le nombre de refus (Q-03).
- 2026-12-10, revue 2 APPROUVÉ, mineurs laissés : M3 (référence `init-projet-avant.sh` sans consigne de mise à jour), M4 (Windows sans vrais liens non vérifié), M5 (`.claude/agents` non lisible, mode 0300 : théorique), M6 (tableau des entrées incomplet).
- 2026-12-10, décision de l'utilisateur : tout `*.md` en lien sous `.claude/agents` est refusé, même un agent personnel ; à écrire dans la documentation (027-03).
- 2026-12-10 : FIN-ISSUE OK 027-02 045d4db : 7633 tests, 0 échec, 0 ignoré
