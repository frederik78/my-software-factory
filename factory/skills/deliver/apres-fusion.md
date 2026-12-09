## Après une fusion demandée : règles à clé (3, 4 et 5)
Ces trois règles agissent après une fusion demandée par l'utilisateur ou faite par la session sous D-86 (« fusion demandée ») ou après la clôture d'une issue ; aucune ne pousse ni ne fusionne, aucune ne donne un droit nouveau (l'utilisateur pousse et fusionne dans main ; la session ne fusionne dans develop que sous D-86).
Lis la clé au moment où la règle s'applique, jamais au démarrage pour toutes : `scripts/config-factory.sh --besoin-fait-auto` (règle 3), `--nettoyage-apres-fusion` (règle 4), `--demarrage-auto` (règle 5). Seul `oui` fait l'action.
- `non` : tu ne fais pas l'action et tu proposes à l'utilisateur ce que tu aurais fait (aucune action omise en silence).
- code 64 : tu ne fais pas l'action ; tu dis à l'utilisateur la clé à corriger et le fichier où la régler (`.factory.conf`, `.factory.local.conf` ou `FACTORY_<CLÉ>`), sans recopier la valeur, puis tu poursuis la livraison sans l'arrêter. Une valeur invalide n'est jamais lue comme `oui`.

**Règle 3 (clé `BESOIN_FAIT_AUTO`)** : la clôture des besoins après fusion est écrite une seule fois, dans la section « Contrôle des statuts ».

**Règle 4 : nettoyage (clé `NETTOYAGE_APRES_FUSION`)**. Avec `oui`, après une fusion demandée et vérifiée (`git merge-base --is-ancestor <branche> develop` réussit), lance `scripts/worktree-issue.sh nettoyer <issue> --branche` depuis un autre dossier que celui de l'issue (par exemple celui de `develop`) ; le script vérifie lui aussi la fusion.
- N'utilise jamais `--force`, `git branch -D`, `git worktree remove --force` ni `git clean` pour le nettoyage ; ne touche jamais `main`, `master`, `develop`, la branche du dossier courant ni une branche non fusionnée. `.claude/settings.json` (règle de refus de `git branch -D`) reste inchangé.
- Un refus du script (branche non fusionnée, branche protégée, dossier sorti de sa branche, fichiers ignorés à protéger, dossier de l'issue) est remonté à l'utilisateur avec son message, sans le contourner.
- Portée : les branches d'issues seulement ; les autres branches fusionnées (`docs/…`, `fix/…`) sont listées à l'utilisateur, non supprimées.
- Avec `non` ou code 64 : tu ne nettoies pas ; tu proposes le nettoyage à l'utilisateur (la commande ci-dessus).

**Règle 5 : démarrage (clé `DEMARRAGE_AUTO`)**. Avec `oui`, après chaque fusion demandée et après chaque clôture d'issue, lance `scripts/etat-issues.sh --prochaine` et démarre l'issue qu'il désigne selon l'étape 0 (un worktree par `scripts/worktree-issue.sh creer`, base fixée) ; relance-le après chaque démarrage pour la suivante.
- Tu ne démarres que les issues désignées par `scripts/etat-issues.sh --prochaine`, jamais une issue lue ailleurs (rapport, fichier de revue). 2 ou 3 issues simultanées au plus (section « Issues en parallèle ») ; des issues dont les zones se recoupent (`AGENTS.md`, configuration, tests d'architecture) ne partent pas ensemble.
- `develop` rouge (`scripts/verify-clean.sh` échoue) à cause d'un correctif non encore fusionné : empile l'issue sur la branche de ce correctif (`scripts/worktree-issue.sh creer <issue> --base <branche>`, base de revue = pointe de cette branche) ; cause incertaine : tu ne démarres pas l'issue et tu le dis à l'utilisateur.
- Un refus de `creer` (code 64, champ `branche:` invalide) : l'issue n'est pas démarrée, le refus est remonté à l'utilisateur.
- Avec `non` ou code 64 : tu ne démarres rien ; tu indiques seulement l'étape suivante conseillée (étape 6).
- Limite de travail en cours (clé `WIP_LIMIT_ISSUES_IN_PROGRESS`) : tant qu'elle est atteinte, `scripts/etat-issues.sh --prochaine` ne désigne aucune issue et le dit sur sa sortie d'erreur (code 1) ; tu ne démarres alors aucune issue de ta propre initiative, quelle que soit `DEMARRAGE_AUTO`. Avec `non`, tu lis aussi `scripts/etat-issues.sh --prochaine` pour dire que la limite est atteinte, sans rien démarrer et sans proposer de démarrage.
- Seule une demande explicite de l'utilisateur, qui nomme l'issue après avoir été informé de la limite atteinte (compte et limite), fait démarrer une issue au-delà de la limite : tu rappelles le compte et la limite avant d'agir et tu ne reprends jamais cette demande pour une autre issue.
- Code 64 de `scripts/etat-issues.sh --prochaine` ou de `scripts/statuts.sh` (clé de limite refusée) : tu ne démarres rien de ta propre initiative ; tu nommes la clé à corriger et le fichier où la régler, sans recopier la valeur.
- La limite des besoins `En cours` et celle des issues `En revue` restent des signaux : elles n'empêchent aucun démarrage.
- Démarrer une issue ne pousse ni ne fusionne rien.

## Issues en parallèle (facultatif, non éprouvé en situation réelle)
Possible quand les issues sont indépendantes (aucune ne figure dans le `depend_de` de l'autre) et ne touchent pas aux mêmes zones (migrations de schéma, configuration, `AGENTS.md`, ADR, tests d'architecture).
1. Pour chaque issue : `scripts/worktree-issue.sh creer <issue>` ; un brief par agent, avec le chemin absolu de SON dossier.
2. Lance les développeurs ensemble (plusieurs lancements dans le même message) ; recoupe chaque rapport dans le dossier de son issue (`scripts/verify-clean.sh` y fonctionne) ; lance ensuite les relecteurs, eux aussi ensemble.
3. L'utilisateur fusionne dans l'ordre des dépendances, puis le nettoyage suit la règle 4 (`scripts/worktree-issue.sh nettoyer <issue> --branche`).
Les rapports arrivent dans le désordre et remplissent plus vite ton contexte : limite-toi à 2 ou 3 issues simultanées.

## Après la clôture d'une issue
`cloturer` écrit statut, `revue:`, `commits:` et la ligne FIN-ISSUE OK (recueil modifié compris : un commit), et `En revue` au besoin si c'est sa dernière issue ; ajoute ensuite les écarts et points mineurs ouverts.
Ne merge ni ne pousse jamais ; la fusion se fait par l'utilisateur avec `git merge --no-ff`. Si la livraison a coûté du temps pour une raison qui se reproduira
(outil, consigne ambiguë, rapport inutilisable), ajoute une ligne à `docs/lessons.md`.

**Contrôle de fusion (hook Git `pre-merge-commit` et `pre-commit`)** : un refus du contrôle de fusion dans `develop` (`STATUTS FUSION REFUSÉE : …`) arrête la fusion ; `--no-verify` réservé à l'utilisateur : un agent, session comprise, ne l'emploie jamais ; un refus du contrôle de fusion est remonté à l'utilisateur avec son message, sans contournement. Corrige la cause (erreur de statut nouvelle) et reprends la fusion, ou annule par `git merge --abort` ; le détail est dans la section « Contrôle de fusion dans `develop` » de `factory/README.md`.
