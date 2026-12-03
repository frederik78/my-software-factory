   **Règle 2 (worktrees centralisés)** : un worktree par issue, créé par `scripts/worktree-issue.sh creer`, en dossiers frères dans un conteneur unique (structure bare, créée par `scripts/worktree-issue.sh initialiser <source> <conteneur>`),
   jamais en sous-dossier du dépôt ni en dossiers dispersés ; un dépôt non converti garde son dossier frère `../<dépôt>-<id>` et l'avertissement du script. La conversion d'un dépôt existant se fait sur demande explicite de l'utilisateur,
   jamais pendant une livraison. Le chemin du conteneur est propre à un poste : ne l'écris dans aucun fichier de la factory.
   **Correctif urgent sur une release** (bug en production que l'utilisateur demande de corriger sans attendre la prochaine release) : branche `hotfix/<slug>` créée depuis `main` à jour
   (en dossier isolé : `git worktree add -b hotfix/<slug> <conteneur>/hotfix-<slug> main` en structure bare, `../<dépôt>-hotfix-<slug>` sinon), PR vers `main` ; après sa fusion dans `main`, l'utilisateur fusionne aussi `main` (ou la branche
   `hotfix/<slug>`) dans `develop`. L'agent travaille sur la branche `hotfix/<slug>`, jamais sur `main` ni sur `develop`, et ne fusionne rien.
