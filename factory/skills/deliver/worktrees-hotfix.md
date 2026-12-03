   **Worktree d'une issue** (point 3 de l'étape 0) : le dossier de l'utilisateur et de son IDE n'est jamais celui d'un agent ; `scripts/worktree-issue.sh creer <issue> [--base <branche>]`
   crée le dossier (structure bare : `<conteneur>/<branche avec / remplacé par ->` ; dépôt classique : `../<dépôt>-<id>`) sur la branche de l'issue (jamais deux agents dans le même dossier). Après la fusion par l'utilisateur, le nettoyage suit la règle 4
   (`scripts/worktree-issue.sh nettoyer <issue> --branche`, section « Après une fusion demandée : règles à clé (3, 4 et 5) »).
   **Base de repli** (point 4 de l'étape 0) : à défaut de `develop`, essaie `origin/develop`, `origin/HEAD`, `main`, `master` pour `git merge-base`.
   **Règle 2 (worktrees centralisés)** : un worktree par issue, créé par `scripts/worktree-issue.sh creer`, en dossiers frères dans un conteneur unique (structure bare, créée par `scripts/worktree-issue.sh initialiser <source> <conteneur>`),
   jamais en sous-dossier du dépôt ni en dossiers dispersés ; un dépôt non converti garde son dossier frère `../<dépôt>-<id>` et l'avertissement du script. La conversion d'un dépôt existant se fait sur demande explicite de l'utilisateur,
   jamais pendant une livraison. Le chemin du conteneur est propre à un poste : ne l'écris dans aucun fichier de la factory.
   **Correctif urgent sur une release** (bug en production que l'utilisateur demande de corriger sans attendre la prochaine release) : branche `hotfix/<slug>` créée depuis `main` à jour
   (en dossier isolé : `git worktree add -b hotfix/<slug> <conteneur>/hotfix-<slug> main` en structure bare, `../<dépôt>-hotfix-<slug>` sinon), PR vers `main` ; après sa fusion dans `main`, l'utilisateur fusionne aussi `main` (ou la branche
   `hotfix/<slug>`) dans `develop`. L'agent travaille sur la branche `hotfix/<slug>`, jamais sur `main` ni sur `develop`, et ne fusionne rien.
