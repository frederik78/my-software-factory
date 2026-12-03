   **Jamais de travail sur `main` ni sur `develop`** (la PR a pour base `develop`). Chaque issue se réalise dans son propre worktree, même seule ; le dossier de l'utilisateur et de son IDE n'est jamais celui d'un agent : `scripts/worktree-issue.sh creer <issue> [--base <branche>]`
   crée le dossier (structure bare : `<conteneur>/<branche avec / remplacé par ->` ; dépôt classique : `../<dépôt>-<id>`) sur la branche de l'issue (jamais deux agents dans le même dossier) ; donne le chemin absolu de ce dossier dans le brief.
   **Règle 2 (worktrees centralisés)** : un worktree par issue, créé par `scripts/worktree-issue.sh creer`, en dossiers frères dans un conteneur unique (structure bare, créée par `scripts/worktree-issue.sh initialiser <source> <conteneur>`),
   jamais en sous-dossier du dépôt ni en dossiers dispersés ; un dépôt non converti garde son dossier frère `../<dépôt>-<id>` et l'avertissement du script. La conversion d'un dépôt existant se fait sur demande explicite de l'utilisateur,
   jamais pendant une livraison. Le chemin du conteneur est propre à un poste : ne l'écris dans aucun fichier de la factory.
   **Correctif urgent sur une release** (bug en production que l'utilisateur demande de corriger sans attendre la prochaine release) : branche `hotfix/<slug>` créée depuis `main` à jour
   (en dossier isolé : `git worktree add -b hotfix/<slug> <conteneur>/hotfix-<slug> main` en structure bare, `../<dépôt>-hotfix-<slug>` sinon), PR vers `main` ; après sa fusion dans `main`, l'utilisateur fusionne aussi `main` (ou la branche
   `hotfix/<slug>`) dans `develop`. L'agent travaille sur la branche `hotfix/<slug>`, jamais sur `main` ni sur `develop`, et ne fusionne rien.
4. Fixe la **base** (borne de `git log <base>..HEAD` pour toute la livraison). Si la branche est créée depuis `develop` : `<base>` = `git merge-base HEAD develop`
   (à défaut de `develop` : `origin/develop`, `origin/HEAD`, `main`, `master`). Si elle est créée depuis la branche d'une issue dont elle dépend et qui n'est pas fusionnée (branches empilées) : `<base>` = la pointe de cette
   branche (`git rev-parse HEAD` au démarrage), sinon la revue relirait les commits de l'issue précédente.
   Correctif urgent (`hotfix/<slug>`) : `<base>` = `git merge-base HEAD main`.
