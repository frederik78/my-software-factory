---
id: 018-03
titre: Installation des hooks par sync.sh et init-projet.sh, refus de --no-verify dans settings.json
prd: docs/prd/018-fusion-sans-nouvelle-erreur.md
besoin: F-38
statut: Fait
depend_de: [018-02]
criteres: [CA-15, CA-16, CA-17, CA-18, CA-19, CA-20, CS-04, CS-07]
branche: feat/018-03-installation-hooks-et-refus
commits: [a04b779, bcde200, 91a17ea, bbee4b8, 1251ac9, 2124b68, 96a3d57, a4cf6c5, 8ce25d6, c1b6af2, 454ef14, 1ac0635, 258ed9e, 1ef3b20, 3fad12e, 7e5e176, f6fd514, b9d3462, 017d349]
revue: docs/reviews/018-03.md
---

## Objectif
`factory/sync.sh` (donc `factory/init-projet.sh`, avec ou sans `--sans-claude`) installe les hooks `pre-merge-commit` et `pre-commit` dans le dossier de hooks commun, sans jamais écraser ni suivre un hook existant ; `.claude/settings.json` et son modèle refusent `git merge --no-verify` et `git commit --no-verify` / `-n` (PRD 018, RG-14 à RG-17, RG-20).

## Périmètre
- Dans : installation des deux hooks (marqueur, mise à jour, hook étranger ou lien conservé et signalé, `core.hooksPath` et hors dépôt signalés, code 0) ; lien `scripts/controle-fusion.sh` par `init-projet.sh` ; un seul jeu de hooks pour tous les worktrees ; les quatre règles de refus de RG-20 dans `.claude/settings.json` et `factory/templates/.claude/settings.json`, règles existantes inchangées.
- Hors : comportement du contrôle (018-01, 018-02) ; documentation, CHANGELOG, UPGRADE, VERSION (018-04).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca15_…`, `cs04_…`). Texte du PRD :
- **CA-15** Given un dépôt sans hook, When on lance `./factory/sync.sh`, Then les hooks `pre-merge-commit` et `pre-commit` sont créés dans le dossier de hooks du dossier Git commun, exécutables, avec une ligne `Hook installé : …` chacun ; When on le relance, Then `Hook à jour : …` pour chacun et les fichiers sont identiques octet pour octet.
- **CA-16** Given un hook `pre-commit` étranger et un lien symbolique `pre-merge-commit`, puis l'inverse, When on lance `./factory/sync.sh`, Then chacun est identique avant et après (contenu, cible, droits), la ligne `Hook <hook> existant conservé, …` le signale, l'autre hook est installé, les alias sont créés et le code est 0.
- **CA-17** Given les hooks de la factory d'une version précédente (marqueur présent, contenu différent), When on lance `./factory/sync.sh`, Then ils sont remplacés par les hooks courants et `Hook installé : …` est écrit pour chacun.
- **CA-18** Given un dépôt avec `CLAUDE.md`, When on lance `./factory/sync.sh --sans-claude`, Then les deux hooks sont installés et `factory/sync-claude.sh` n'est pas appelé ; et When on lance `./factory/init-projet.sh` puis, dans un autre dépôt jetable, `./factory/init-projet.sh --sans-claude`, Then les deux hooks sont installés dans les deux dépôts et `scripts/controle-fusion.sh` est un lien vers la factory.
- **CA-19** Given `core.hooksPath` réglé, puis un dossier hors dépôt Git, When on lance `./factory/sync.sh`, Then rien n'est écrit dans le dossier de `core.hooksPath` ni ailleurs, la ligne correspondante de la section 4 est écrite pour chaque hook et le code est 0 ; la configuration Git est identique avant et après (RG-17).
- **CA-20** Given une structure bare avec deux worktrees, When on lance `./factory/sync.sh` dans le premier puis une fusion qui ajoute une erreur dans `develop` depuis le second, Then la fusion est refusée (un seul jeu de hooks, dossier Git commun).
- **CS-04** Given un hook `pre-merge-commit` puis un hook `pre-commit` qui sont des liens symboliques vers un fichier hors du dépôt, When on lance `./factory/sync.sh`, Then ni les liens ni leurs cibles ne sont modifiés (empreintes identiques).
- **CS-07** Given `.claude/settings.json` et `factory/templates/.claude/settings.json` livrés, When on lit leurs règles de refus, Then les quatre règles de RG-20 y figurent à l'identique dans les deux fichiers, les règles d'avant la livraison sont toutes présentes et inchangées, et chaque fichier reste un JSON valide ; et Given `./factory/init-projet.sh --sans-claude` dans un dépôt jetable, Then rien n'est créé sous `.claude/`.

## Preuve attendue
Un test par critère, RED avant (aucun hook installé par `sync.sh`, règles absentes de `settings.json`) puis GREEN ; empreintes des hooks étrangers et liens avant / après dans la PR ; le dossier de hooks de ce dépôt n'est pas touché par la suite ; `scripts/criteres-sans-test.sh 018-03` répond OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : Q-02 réponse (b) : règles de refus `Bash(git merge *--no-verify*)`, `Bash(git commit *--no-verify*)`, `Bash(git commit -n*)`, `Bash(git commit * -n*)` ; formes `-n` gardées par l'utilisateur.
- Ordre imposé (zone `.claude/settings.json` et son modèle) : 018-03 avant 019-03 ; elles ne partent jamais en même temps.

- 2026-11-29 : D-134 (décision de l'utilisateur) : le hook installé exécute `controle-fusion.sh` et `lib-constats.sh` de `develop` (état avant fusion), pas ceux de la branche ; à livrer ici, avec un test où la branche modifie `controle-fusion.sh` sans effet sur le contrôle. D-133 : échecs de `mktemp` et `rev-parse` sous « état avant ou après illisible » (déjà livré en 018-02).
- 2026-12-03 : FIN-ISSUE OK 018-03 017d349 : 5424 tests, 0 échec, 0 ignoré
