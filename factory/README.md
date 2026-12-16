# Software Factory : guide d'utilisation

La factory est un dossier `factory/` que l'on copie dans un projet. Elle fournit une chaîne de travail complète, de l'idée au code fusionné, avec des agents (développeur, reviewer, analyste), des skills, des scripts de contrôle et des modèles de fichiers. Tout est en Markdown et en shell : rien ne dépend d'un éditeur ou d'un fournisseur, sauf ce qui est propre à Claude Code (`sync-claude.sh`, `.claude/settings.json`, `CLAUDE.md` : voir § 9).

Version courante : voir `factory/VERSION` ; historique : `CHANGELOG.md`.

**Sommaire** : 1 En deux minutes · 2 Prérequis · 3 Démarrer un projet · 4 Cycle d'un besoin · 5 Commandes et scripts · 6 Règles à retenir · 7 Contenu du dossier · 8 Choisir ou adapter la stack · 9 Indépendance du fournisseur · 10 Permissions et limites ·
11 Dépannage · 12 Mettre à jour la factory · 13 Arborescence d'un projet · 14 Formats de référence · 15 Exemple de session · 16 Cas courants · 17 Étendre la factory · 18 Glossaire · 19 Ce qui est éprouvé

## 1. En deux minutes

```
idée -> cadrage (/grill-with-docs) -> ADR (architecture, stack) -> PRD (agent spec-writer) -> issues (/to-tickets)
     -> pour chaque issue : /deliver  (developer TDD <-> code-reviewer, contrôles de la session)
     -> /code-review de la branche -> fusion dans develop par la session aux conditions de D-86 (git merge --no-ff) -> clôture (documents à jour, leçons)
```

Les rôles de chacun :

| Qui | Fait | Ne fait jamais |
|---|---|---|
| **Vous** | Cadrage, validation de l'ADR et du PRD, décisions de fond, fusion dans `main`, push | |
| **Session principale** (Claude Code) | Joue l'orchestrateur (section « Orchestration » d'`AGENTS.md`) : lance les agents, recoupe leurs rapports avec le dépôt, décide des corrections | Coder elle-même, pousser, fusionner dans `main` |
| **`spec-writer`** | Rédige le PRD (comportement, contrats, critères, sécurité) | Coder, vous interviewer |
| **`developer`** | Code en TDD, commits atomiques, rapport | Pousser, fusionner |
| **`code-reviewer`** | Relit en lecture seule, avec la checklist OWASP, mutations des tests ; seul relecteur du mode `MODE_REVUE=unique`, et de `/code-review` en mode `unique` | Modifier le code |
| **`code-reviewer-conformite`**, **`code-reviewer-qualite`**, **`code-reviewer-securite`** | Les trois relecteurs du mode `MODE_REVUE=parallele` (défaut, 1.36.0), lancés ensemble par `/deliver` et `/code-review` : conformité au PRD et tests, qualité du code, sécurité (OWASP) ; lecture seule, chacun rend son propre rapport et son propre verdict ; la session fusionne les doublons et calcule le verdict global (`APPROUVÉ` seulement si les trois approuvent) | Modifier le code, écrire le fichier de revue |

Les quatre **phases** d'une issue, comme une chaîne de fabrication. Ce sont des repères, **pas des agents** : les seuls agents sont
`spec-writer`, `developer`, `code-reviewer` et les trois relecteurs du mode parallèle ; chaque phase est réalisée par un agent, par la session principale, par un script, ou par vous. Les « étapes » numérotées du § 4 décrivent, elles, le cycle d'un besoin entier.

| Phase | Ce qui se passe | Réalisée par | Nature | Où dans la factory |
|---|---|---|---|---|
| **Isoler** | L'issue a sa branche et son propre dossier de travail, même seule ; rien n'est construit sur `main` ni sur `develop` | La session principale | Script et consigne de `/deliver` | `scripts/worktree-issue.sh`, `/deliver` étape 0 |
| **Construire** | Le développeur code en TDD, dans une structure lisible par quelqu'un sans contexte | Agent `developer` | Agent | `prompts/developer.md`, `AGENTS.md`, ADR |
| **Prouver** | Preuve avant / après, tests de garde-fous prouvés par mutation, rapports recoupés avec le dépôt, relecture | `developer` (fournit la preuve), `code-reviewer` (la vérifie), la session (recoupe) | Agents, session et scripts | `report-format.md`, `scripts/*.sh` |
| **Livrer** | Définition de fini, PR avec sa preuve, retour de revue externe facultatif, fusion | La session principale, puis vous (fusion) | Skill `/deliver` et décision humaine | `/deliver` étapes 4 bis et 5, `.github/pull_request_template.md` |

## 2. Prérequis
- Un dépôt Git, **bash** et les outils standards livrés avec Git pour Windows (`tar`, `find`…) (macOS ou Linux ; les scripts fonctionnent avec le bash 3.2 de macOS).
- Claude Code pour les agents et les skills. D'autres outils peuvent lire les prompts et les skills (voir § 9).
- Une stack au choix : modèles fournis pour `java-maven`, `python` et `node`, squelette neutre pour toute autre (`aucune`) ; voir § 3 et § 8.

## 3. Démarrer un projet (une fois)

1. Copiez le dossier `factory/` dans votre dépôt (ou partez d'un dépôt qui le contient déjà).
2. Lancez, depuis la racine du dépôt :
   ```
   ./factory/init-projet.sh --nom "Nom du projet" --stack java-maven     # ou python, node, aucune (défaut)
   ```
   Cela crée, **sans jamais rien écraser** (relançable) : `README.md`, `AGENTS.md`, `CLAUDE.md`, `GLOSSARY.md`, `backlog.md`, `docs/` (adr, prd, issues, reviews, agents, `lessons.md`), les fichiers de la stack (CI, Dependabot, `.factory-verify`, lignes du `.gitignore`),
   `.claude/settings.json` (refus de permissions), `.gitignore`, `.factory-version`, les liens `scripts/`, puis les alias de skills et les agents.
3. Ouvrez le projet dans Claude Code : les skills (`/deliver`, `/grill-with-docs`, `/to-tickets`…) et les agents sont disponibles.
4. Si les agents n'apparaissent pas (après un clone par exemple) : `./factory/sync.sh`.

La checklist détaillée du démarrage (garde-fous à mettre en place avant la première issue) est dans `START-A-PROJECT.md`.

## 4. Cycle d'un besoin

### Vue d'ensemble du cycle : qui fait quoi

L'**orchestrateur** n'est ni un agent ni un skill : c'est le **rôle de la session principale** (Claude Code où vous travaillez), décrit dans la section « Orchestration » d'`AGENTS.md`. Le skill `/deliver` n'en est qu'une partie, la boucle de livraison d'*une* issue. Ses règles sont écrites une seule fois, dans cette section d'`AGENTS.md` (ce README ne les recopie pas) ; trois d'entre elles, la clôture des besoins, le nettoyage après fusion et le démarrage des issues, ne s'appliquent que si une clé de configuration l'autorise (tableau de configuration plus bas) et n'accordent jamais le droit de pousser ni de fusionner.
Les trois seuls agents sont `spec-writer`, `developer` et `code-reviewer`. La session reste l'orchestrateur parce que seule elle peut vous poser des questions (les sous-agents n'ont pas d'outil de question) et recouper les rapports avec le dépôt (§ 10).

| # | Étape | Qui / quoi | Votre rôle |
|---|---|---|---|
| 1 | **Cadrage** : glossaire, contraintes, ADR de stack et d'architecture | Skill `/grill-with-docs` | Vous répondez, vous validez l'ADR |
| 2 | **PRD** | Agent `spec-writer` | Vous répondez à ses `## QUESTIONS`, vous validez le PRD |
| 3 | **Découpage en issues** | Skill `/to-tickets`, puis `scripts/couverture-prd.sh` | Vous approuvez le découpage |
| 4 | **Livraison**, une issue après l'autre | Skill `/deliver` (qui lance `developer` et `code-reviewer`) | Vous tranchez les décisions de fond |
| 5 | **Revue de la branche** | `/code-review` | |
| 6 | **Fusion et clôture** | La session (D-86 : revue APPROUVÉ et `FIN-ISSUE OK`, `git merge --no-ff` dans `develop`) | La session fusionne ; vous fusionnez dans `main` |

Ce n'est donc pas « `spec-writer` puis `/deliver` » : le cadrage vient avant (sans lui, `spec-writer` n'a ni glossaire ni ADR, et il ne vous interroge pas), et le découpage vient entre les deux (sans lui, `/deliver` n'a pas d'issue à livrer).
Vous n'avez pas à retenir cette suite : la session la lit dans `AGENTS.md` à chaque démarrage. Vous pouvez dire « Traite le besoin F-01 » ; les commandes à taper vous-même sont `/grill-with-docs`, `/to-tickets` et `/deliver`.

### Étape 1 : cadrer (avec vous, avant tout code)
1. Remplissez `backlog.md` : contexte, contraintes, besoins (`F-01`…).
2. Lancez `/grill-with-docs` (ou `/grill-me`) : une interview qui produit le glossaire (`GLOSSARY.md`) et des ADR.
3. Rédigez et faites valider **l'ADR d'architecture et de stack** (`docs/adr/0001-…`, format `0000-template.md`), puis complétez `AGENTS.md`. L'architecture ne change plus sans nouvel ADR : la changer après coup coûte un refactor de tout le code.

### Étape 2 : spécifier
Demandez : « Utilise l'agent spec-writer pour écrire le PRD du besoin F-01 ». Il produit `docs/prd/NNN-module.md` :
comportement, contrats, règles de gestion, critères d'acceptation `- **CA-01** Given … When … Then …`, critères de sécurité `- **CS-01**`, section sécurité (OWASP).
- Le PRD décrit le QUOI, jamais la structure du code (aucun nom de package ni de classe).
- Il ne vous interroge pas : il marque les lacunes `[À CLARIFIER Q-xx]` et les liste dans un bloc `## QUESTIONS`. La session principale vous les pose ; vous répondez, il corrige. Vous validez le PRD.

### Étape 3 : découper en issues
Lancez `/to-tickets` : une issue par fichier dans `docs/issues/` (format de `_template.md`), avec ses critères (`criteres`), ses dépendances (`depend_de`) et un statut. Puis :
```
scripts/couverture-prd.sh docs/prd/NNN-module.md
```
doit répondre `OK` : chaque critère du PRD est couvert par exactement une issue. Vous approuvez le découpage.

### Étape 4 : livrer chaque issue
```
/deliver 001-01          # ou : /deliver (la prochaine issue prête : scripts/etat-issues.sh --prochaine)
```
La session principale :
1. vérifie les dépendances, crée la branche `feat/<prd>-<nn>-<slug>`, passe l'issue `En cours` (puis `En revue` à la première relecture, `En cours` si les corrections repartent au développeur) ;
2. lance le **developer** avec un brief complet (TDD, un test RED avant chaque code, tests nommés d'après les critères) ;
3. **recoupe** son rapport : `git log`, arbre propre, `scripts/verify-clean.sh`, `scripts/criteres-sans-test.sh` ;
4. lance le **code-reviewer** (build en copie propre, mutations des tests, OWASP), et archive son rapport dans `docs/reviews/<issue>.md` ;
5. renvoie les points BLOQUANT et IMPORTANT au développeur (`MAX_ITERATIONS_REVUE` itérations au plus, 3 par défaut, voir `.factory.conf`) ; vous consulte pour les décisions de fond ; au-delà, s'arrête et vous remonte le blocage avec une carte « pour l'humain » (décision à prendre, fichiers à lire, vérification suggérée), inscrite dans `docs/reviews/<issue>.md` et placée en tête du courriel par `scripts/notifier.sh` (si configuré) seulement s'il reste au moins un BLOQUANT ;
6. passe l'issue à `Fait` si la définition de fini est remplie, puis vous fait un compte rendu court (commits, résultats chiffrés, décisions en attente).

Détail : `skills/deliver/SKILL.md`. Les décisions que le PRD ne fixait pas sont listées dans les Notes de l'issue : vous les tranchez, puis elles entrent dans le PRD.

### Étape 5 : clôturer
1. `/code-review` sur la branche entière (standards et conformité) ; ses constats bloquants repartent au développeur, avec la même limite de `MAX_ITERATIONS_REVUE` itérations.
2. **La session fusionne** dans `develop` (`git merge --no-ff feat/…`) quand la revue est APPROUVÉ et que `scripts/fin-issue.sh` rend `FIN-ISSUE OK`, après la suite complète avec l'historique (D-86) ; developer et relecteurs ne poussent ni ne fusionnent, et vous seul poussez. La PR a pour base `develop`. Pour publier une release, vous fusionnez `develop` dans `main` (`git merge --no-ff develop`) puis vous taguez `vX.Y.Z`.
3. Passez le besoin à `Fait` dans `backlog.md` ; mettez à jour les passages du PRD, du backlog et des ADR devenus faux ; ajoutez les leçons à `docs/lessons.md`.

## 5. Commandes et scripts

Pour savoir dans quel ordre les scripts s'exécutent pendant une livraison (et pas seulement ce que fait chacun), voir le tableau « Ordre d'exécution d'une livraison » dans « Détail des scripts », plus bas.

| Commande | Rôle |
|---|---|
| `/grill-with-docs`, `/grill-me` | Cadrage par interview |
| `/to-tickets` | Découpage du PRD en issues |
| `/deliver [issue]` | Livraison d'une issue (développement, revue, corrections) |
| `/code-review` | Revue de la branche (standards et conformité à l'issue) |
| `/tdd`, `/diagnosing-bugs`, `/research`, `/prototype` | À la demande |
| `scripts/verify-clean.sh [--keep] [--sans-reutilisation]` | Build complet dans une copie propre, hors IDE, limitée aux fichiers vus par Git ; réutilise le résultat vert du même commit (clé `REUSE_SUITE_RESULT`, 1.34.0) |
| `scripts/fin-issue.sh <issue> [-- <arguments>]` | Contrôle de fin d'issue, exigé avant `Fait` : une ligne `FIN-ISSUE OK` ou `FIN-ISSUE ECHEC` |
| `scripts/criteres-sans-test.sh <issue>` | Critères d'une issue qu'aucune déclaration de test ne nomme (`--tous` : toutes les issues commencées) |
| `scripts/couverture-prd.sh <prd>` | Chaque critère du PRD couvert par une seule issue |
| `scripts/etat-issues.sh [--statut S] [--prochaine]` | État des issues lu dans leurs en-têtes ; prochaine issue prête |
| `scripts/statuts.sh [--table]` | Contrôle en lecture seule des statuts de besoin et d'issue (erreurs, avis, code 1 s'il y a une erreur) ; `--table` : statuts et transitions légales (1.24.0) ; dépendances entre besoins (colonne « Dépend de », E15 et A18) (1.27.0) |
| `scripts/dashboard.sh [--sortie F] [--attente S] [--boucle S] [--theme clair\|sombre\|auto]` | Page HTML en Kanban des besoins du `backlog.md` et des issues (une colonne par statut, une carte par élément, encart « En cours », marqueurs « prochaine », « bloquée » et « empilée sur <branche> »), statut le plus avancé entre le dossier courant et la branche de l'issue (champ `branche:`, sinon branche trouvée par convention de nommage), avancement des issues sur la carte de chaque besoin, bandeau « Agents actifs », signaux Git des worktrees et encart « Autres travaux » ; `--boucle` la régénère en continu : la boucle recharge le code à chaque tour, sauf ses propres options (`--sortie`, `--attente`, `--boucle`, `--theme`, à relancer pour les changer) ; section « Contrôle des statuts » en bas de page (1.24.0) |
| `scripts/worktree-issue.sh creer\|nettoyer\|lister\|initialiser` | Une issue dans son propre dossier de travail (`git worktree`), sur sa branche ; `nettoyer` après la fusion |
| `scripts/config-factory.sh [--max-iterations\|--nettoyage-apres-fusion\|--besoin-fait-auto\|--demarrage-auto]` | Configuration effective de la factory (`.factory.conf`, `.factory.local.conf`, variables `FACTORY_*`) ; `--max-iterations` : limite des revues ; `--nettoyage-apres-fusion`, `--besoin-fait-auto`, `--demarrage-auto` : les trois autorisations de la session (1.39.0) |
| `scripts/verdict-revue.sh [--] <fichier>` | Verdict d'un rapport de revue (`APPROUVÉ`, `CHANGEMENTS DEMANDÉS` ou `INCONNU`), lu sur sa première ligne `VERDICT: …` (1.23.0) |
| `scripts/valider-rapport.sh <rôle> <fichier>` | Vérifie le bloc lisible par machine d'un rapport de relecteur (rôle `relecteur` seulement ; lecture seule ; codes 0 valide, 1 refusé, 64 usage) |
| `scripts/notifier.sh --sujet S [--corps-fichier F] \| --test` | Courriel par la commande configurée (issue bloquée après `MAX_ITERATIONS_REVUE` revues, carte « pour l'humain » en tête du corps) ; `--test` : message d'essai |
| `scripts/maj-skills.sh [--source D]` | Compare `factory/skills/` à mattpocock/skills (clone jetable, ou dossier local avec `--source`) : lignes `ABSENT <skill>` et `ECART <skill>`, puis `SKILLS : <a> absent(s), <e> écart(s)` ; lecture seule |
| `factory/scripts/tests/run.sh [--section <texte>]... \| --touchees <base> \| --lister-sections` | Tests des scripts de la factory (lancer pour le nombre courant) : sans option la suite complète, avec une option les seules sections choisies (`--touchees <base>` : celles que touche `<base>..HEAD`) et un résumé `TESTS PARTIELS …` (1.34.0) |
| `./factory/sync.sh [--claude\|--sans-claude]` | Recrée le lien `.agents/skills` (neutre) puis, si le projet a un `CLAUDE.md` (le seul dossier `.claude/` ne suffit pas), appelle `sync-claude.sh` |
| `./factory/sync-claude.sh` | Propre à Claude Code : lien `.claude/skills`, agents générés depuis les prompts de `factory/prompts/` et l'entrée de chaque rôle de `factory/claude/roles.conf`, hooks des agents actifs (`factory/hook-agents-claude.sh`) dans `.claude/settings.local.json` |
| `./factory/init-projet.sh [--sans-claude]` | Initialise un projet (sans rien écraser) ; `--sans-claude` : ni `CLAUDE.md` ni `.claude/` |

### Détail des scripts
Trente-six scripts, en trois groupes : mise en place (3), contrôle et suivi d'une livraison (22), outils internes (11). L'ordre dans lequel ils s'enchaînent pendant une livraison est donné par le tableau « Ordre d'exécution d'une livraison », juste après ce paragraphe. Les `scripts/*.sh` à la racine d'un projet sont des liens vers `factory/scripts/` : la source est unique.

**Ordre d'exécution d'une livraison**

Les tableaux qui suivent décrivent chaque script ; celui-ci donne l'ordre dans lequel ils s'enchaînent, d'après `factory/skills/deliver/SKILL.md` et la section « Orchestration » d'`AGENTS.md`. « La session » est la session principale (l'orchestrateur) ; les agents sont `developer` et les relecteurs.

| # | Script ou commande | Qui le lance | Ce qu'il garantit avant l'étape suivante |
|---|---|---|---|
| 1 | `factory/init-projet.sh`, puis `factory/sync.sh` (une fois par projet, relancés après une mise à jour de la factory ou un clone) | Vous | Les fichiers du projet, les liens `scripts/`, les alias de skills, les agents et les hooks Git (dont `pre-merge-commit`) existent |
| 2 | `scripts/couverture-prd.sh <prd>` (après le découpage en issues) | La session | Chaque critère du PRD est couvert par exactement une issue : `OK` |
| 3 | `scripts/etat-issues.sh --prochaine` | La session | Désigne l'issue prête (statut `À faire`, dépendances `Fait`) ; aucune si la limite `WIP_LIMIT_ISSUES_IN_PROGRESS` est atteinte |
| 4 | `scripts/demarrer-issue.sh <issue>`, qui enchaîne `scripts/worktree-issue.sh creer <issue>` (ou `creer` seul, avec `--base` pour une branche empilée) et l'étape 5 | La session | Une issue démarrable a son dossier de travail et sa branche, jamais sur `main` ni sur `develop` ; un refus rend le dépôt à l'état d'avant |
| 5 | `scripts/consigner.sh demarrer <issue> <branche>` (déjà inclus dans `demarrer-issue.sh`) | La session | Statut `En cours` et `branche:` commités, `statuts.sh` sans erreur visant l'issue ou son besoin ; arbre propre avant le developer |
| 6 | Le `developer` : tests ciblés (`factory/scripts/tests/run.sh --touchees <base>` dans la factory, sinon les tests ciblés du projet) et `scripts/criteres-sans-test.sh <issue>` | Le developer (ni suite complète ni `fin-issue.sh`) | Commits atomiques, RED constaté puis GREEN, chaque critère nommé par un test, rapport complet |
| 7 | `scripts/verify-clean.sh` ou `scripts/lancer-suite.sh lancer fin-issue <issue>` (suite détachée, une à la fois) | La session | Le build est vert hors IDE et le nombre de tests correspond au rapport du developer |
| 8 | `scripts/consigner.sh en-revue <issue>` | La session | Statut `En revue` commité, arbre propre avant le relecteur |
| 9 | Le relecteur (ou les trois en mode `parallele`), après `scripts/taille-revue.sh <base>` (`REVUE REDUITE` ou `REVUE COMPLETE`) ; la session lit chaque rapport avec `scripts/verdict-revue.sh <fichier>`, puis `scripts/consigner.sh revue <issue> <n> unique <rapport>` (ou `parallele <conformité> <qualité> <sécurité>`) | Les relecteurs (lecture seule) ; la session pour `taille-revue.sh`, `verdict-revue.sh` et `consigner.sh` | Verdict `APPROUVÉ` ou `CHANGEMENTS DEMANDÉS` lu par script (jamais d'après le texte), consigné dans `docs/reviews/<issue>.md` ; un `APPROUVÉ` avec un constat BLOQUANT ou IMPORTANT ouvert est abaissé (règle 6) |
| 10 | Corrections : le developer corrige, retour à l'étape 7 puis 8 et 9 ; limite `MAX_ITERATIONS_REVUE` (lue par `scripts/config-factory.sh --max-iterations`) ; au-delà, la carte « pour l'humain » et, s'il reste un BLOQUANT, `scripts/notifier.sh --sujet … --corps-fichier …` | Le developer, puis la session | `APPROUVÉ` ; sinon l'issue reste `En revue` et le blocage est remonté à l'utilisateur (courriel si configuré) |
| 11 | `scripts/fin-issue.sh <issue>` après le dernier commit de code, puis `scripts/consigner.sh cloturer <issue> <sortie de fin-issue>` | La session | `FIN-ISSUE OK` (arbre propre, build en copie propre, critères, tests ignorés) ; sans cette ligne, l'issue n'est pas close ; statut `Fait`, `revue:` et `commits:` consignés |
| 12 | Suite complète avec l'historique Git (`scripts/lancer-suite.sh lancer avant-fusion <issue>` : `fin-issue.sh` puis la suite, dans le worktree), puis `git merge --no-ff` dans `develop`, que le hook `pre-merge-commit` soumet à `scripts/controle-fusion.sh` | La session (sous D-86 : revue `APPROUVÉ` et `FIN-ISSUE OK`) ; sinon l'utilisateur | La fusion n'ajoute aucune erreur de statut ; `develop` vérifié après la fusion |
| 13 | `scripts/statuts.sh`, puis, pour un besoin signalé « en retard » (toutes ses issues `Fait` et fusionnées), `scripts/consigner.sh besoin <id> fait` | La session (seulement avec `BESOIN_FAIT_AUTO=oui`, sinon proposé à l'utilisateur) | Le besoin est `Fait` dans `backlog.md` ; les passages devenus faux sont listés |
| 14 | `scripts/worktree-issue.sh nettoyer <issue> --branche` (depuis un autre dossier que celui de l'issue) | La session (seulement avec `NETTOYAGE_APRES_FUSION=oui`, sinon proposé) ou vous | Worktree et branche supprimés, uniquement si la branche est fusionnée |

En continu : `scripts/statuts.sh` à chaque changement de statut (lancé par `consigner.sh` lui-même, qui remet tout à l'identique sur une erreur visant l'issue ou son besoin) ; `scripts/dashboard.sh --boucle <s>` (par vous, à tout moment) pour voir l'avancement. Avant une release : `scripts/release-en-attente.sh` (vous, lecture seule) rappelle si la version de `develop` n'a pas encore de tag. Les étapes 4 et 5 se répètent pour chaque issue ; les étapes 9 et 10 pour chaque tour de revue.

**Mise en place (vous les lancez)**

| Script | À quoi il sert | Quand |
|---|---|---|
| `factory/init-projet.sh` | Prépare un projet : `README.md`, `AGENTS.md`, `backlog.md`, `docs/`, modèle de PR, `.factory.conf` (rappelle de renseigner `.factory.local.conf` pour les notifications ; signale la ligne `.factory.local.conf` à ajouter à un `.gitignore` existant), et les fichiers de la stack choisie (CI, Dependabot, `.factory-verify`, lignes du `.gitignore`). Ne remplace jamais un fichier existant ; lie les scripts dans `scripts/` (un lien mort vers un script retiré ou renommé est signalé « à supprimer » avec la commande `rm`, jamais supprimé), écrit `.factory-version`, appelle `sync.sh`. Les scripts `factory/*.sh` ne sont pas liés dans `scripts/` : ils se lancent depuis `factory/`. Option `--stack java-maven\|python\|node\|aucune` ; `--sans-claude` ne crée ni `CLAUDE.md` ni rien sous `.claude/` et lance `sync.sh --sans-claude` (option inconnue = code 64). | Au départ, puis après une mise à jour de la factory |
| `factory/sync.sh` | Neutre : crée le lien `.agents/skills`, puis appelle `sync-claude.sh` si le projet a un `CLAUDE.md`, pas sur le seul dossier `.claude/` (`--claude` force l'appel, `--sans-claude` l'interdit ; autre option = code 64). | Après un clone, ou après modification d'un prompt |
| `factory/sync-claude.sh` | Propre à Claude Code, utilisable seul : lien `.claude/skills` et **génération des agents** (`spec-writer`, `developer`, `code-reviewer` et les trois relecteurs) depuis `name`, `description` et `skills` de l'en-tête YAML des prompts de `factory/prompts/`, et depuis `factory/claude/roles.conf` pour les outils, le modèle et l'effort (valeur invalide : code 64 ; incohérence entre prompts et entrées de rôle : code 1 ; rien n'est alors écrit). N'ajoute le suivi de progression que si le plugin est installé : l'agent fixe lui-même le nombre d'étapes selon la mission (une étape = un résultat vérifiable, sans plancher ni plafond) et peut ajuster `total` en cours de route. Les outils de `factory/claude/roles.conf` sont des noms d'outils de Claude Code. Installe aussi les hooks `SubagentStart` / `SubagentStop` de `factory/hook-agents-claude.sh` dans `.claude/settings.local.json` (jamais `settings.json` : un worktree resterait sali) ; une clé `hooks` existante n'est pas modifiée, un avertissement donne le bloc à ajouter. | Après un clone, ou après modification d'un prompt |

**Contrôle et suivi d'une livraison (la session et les agents les lancent pendant `/deliver` ; `dashboard.sh` aussi, par vous, à tout moment)**

| Script | Question à laquelle il répond | Résultat |
|---|---|---|
| `scripts/verify-clean.sh` | « Le build est-il vert hors IDE ? » Copie le dépôt (fichiers vus par Git seulement), y lance la commande de vérification (`COMMANDE_VERIFY`, sinon `.factory-verify`, sinon `./mvnw` ou `./gradlew`), supprime la copie. `--keep` conserve la copie. | Tests lancés, analyse statique, `VERIFY OK` ou `VERIFY ECHEC` ; code de sortie = celui du build |
| `scripts/fin-issue.sh <issue> [-- <arguments>]` | « Ce commit est-il vraiment fini ? » Arbre propre (un fichier non suivi non ignoré est un échec : `verify-clean.sh` le testerait sans qu'il soit dans le commit), build en copie propre, critères, tests ignorés (nombre lu pour Maven, pytest, unittest, suite de la factory ; illisible = échec), et bit exécutable : un fichier suivi qui a perdu ou gagné le bit (`100644` <=> `100755`) sur la plage de l'issue (base de `worktree-issue.sh`) fait échouer, avec le chemin et les deux modes, sauf si les Notes de l'issue, lues dans `HEAD`, portent la ligne exacte `- Mode autorisé : <chemin> <ancien> => <nouveau>` (comparée octet pour octet, jamais un motif ; la ligne OK finit alors par `; mode autorisé : <n> fichier(s)`) | `FIN-ISSUE OK <id> <commit> : n tests, 0 échec, 0 ignoré` (0), `FIN-ISSUE ECHEC : <raisons>` (1), erreur d'usage (64) |
| `scripts/criteres-sans-test.sh <issue>` | « Chaque critère de l'issue a-t-il un test qui le nomme ? » (`--tous` : toutes les issues commencées). Seuls comptent le nom ou le titre d'une déclaration : classe, méthode, `@DisplayName` (Java, Kotlin), `def test_…`, `class Test…` (Python), `it(`, `test(`, `describe(` (Node), appel `verifier "…"` ou `verdict_cas "…"` en début de ligne d'un `.sh` (tests bash, clés `DOSSIER_TESTS` et `TESTS_BASH_FONCTIONS`) ; un commentaire, une chaîne ou un autre type de fichier ne compte pas | `OK` ou la liste des critères sans test ; une issue sans aucun critère est une erreur, sauf si son champ `criteres_justification:` en donne la raison (refactorisation sans changement de comportement) |
| `scripts/couverture-prd.sh <prd>` | « Chaque critère du PRD est-il couvert par exactement une issue ? » | `OK`, ou critères sans issue, en double, ou inconnus du PRD |
| `scripts/etat-issues.sh` | « Où en sont les issues ? » Lit leurs en-têtes ; `--statut S` filtre ; `--prochaine` donne la première issue prête (statut effectif `À faire`, donc pas déjà commencée sur sa branche, et toutes ses dépendances `Fait`, ici ou sur leur branche) ; la colonne `Branche` indique `<nom> (déduite)` ou `ambiguë : <liste>` quand le champ `branche:` est vide (rattachement par convention) ; `--prochaine` ne désigne aucune issue tant que la limite `WIP_LIMIT_ISSUES_IN_PROGRESS` est atteinte (code 1, ligne sur la sortie d'erreur, 1.32.0 ; 0 = sans limite) | Tableau Markdown, ou un identifiant |
| `scripts/statuts.sh [--table]` | « Les statuts sont-ils cohérents avec leurs preuves ? » Contrôle l'état courant des statuts des besoins (`backlog.md`) et des issues (`docs/issues/`) : statuts inconnus, preuves d'une issue terminée (revue, `FIN-ISSUE OK`, commits), branche d'une issue démarrée, dépendances, besoin en retard ou en avance sur ses issues, `Fait` non justifié par la fusion dans `develop`, raison d'un abandon (`Abandonnée`, statut hors cycle), colonne dont la limite de travail en cours est dépassée (avis A19, 1.32.0). **Lecture seule** : il ne corrige rien et n'écrit aucun fichier. `--table` affiche les statuts et les transitions légales (source unique : `scripts/statuts.table`). `/deliver` le lance à chaque changement de statut ; le dashboard l'exécute une fois par génération | Une ligne `ERREUR\|AVIS <code> <objet> : <texte>` par constat (erreurs avant avis), puis `STATUTS : <e> erreur(s), <a> avis` ; code 0 sans erreur (les avis sont permis), 1 s'il y a au moins une erreur, 64 pour un mauvais usage ; catalogue des messages ci-dessous (1.24.0) ; avis A16 pour un fichier de revue mal formé (plus d'une ligne `VERDICT:`, ou première ligne qui n'est pas la ligne de verdict) (1.25.0) ; colonne « Dépend de » du backlog contrôlée : erreur E15 (dépendance inconnue, en cycle, plus de 64 identifiants), avis A18 (besoin démarré dont une dépendance n'est pas `Fait`) (1.27.0); avis A17 pour une issue démarrée et non terminée (statut `En cours` ou `En revue`) dont le champ `branche:` est vide (1.29.0) |
| `scripts/release-en-attente.sh` | « La version de `develop` a-t-elle un tag local ? » Lecture seule, sans réseau, sans argument : lit la version dans le fichier désigné par la clé `VERSION_FILE` (vide = aucun rappel) au dernier commit de `develop`, et écrit le rappel de la fusion dans `main` et du tag si elle n'en a pas. | Le rappel (5 lignes), `AUCUNE RELEASE EN ATTENTE : v<v> est taguée`, `RELEASE : aucun fichier de version configuré` (0) ou `RELEASE : calcul impossible (<motif>)` (1) |
| `scripts/consigner.sh` | « Consigner l'étape d'une livraison en un seul commit. » `demarrer <issue> <branche>`, `en-revue <issue>`, `revue <issue> <n> unique <rapport>` ou `revue <issue> <n> parallele <conformité> <qualité> <sécurité>` (options `--suivi <num>=corrigé`, `--suivi <num>=refusé:<raison>`, `--fusion <num>+<num>`), `cloturer <issue> <sortie de fin-issue>`, `passation <issue> contexte <note>` (note du developer, 40 lignes au plus, cinq rubriques) ou `passation <issue> consigne <faits>` (faits relevés par la session après une sortie de consigne), `besoin <id> cadrage\|specifie <prd>\|en-cours\|en-revue\|fait\|abandonner <raison>` (transition d'un besoin de `backlog.md`) et `decision <texte> <besoin>...` (ligne D-<n+1> du backlog) : écrit le statut d'arrivée de la table (`statuts.table`), le fichier de revue (règle 6 appliquée seule) et, à la clôture, `revue:`, `commits:` et la ligne `FIN-ISSUE OK`, lance `statuts.sh` et fait un seul commit limité aux fichiers de l'étape. Refuse avant toute écriture (branche `main`, `master` ou `develop`, autre fichier modifié, issue introuvable) ; remet tout à l'identique si `statuts.sh` signale une erreur visant l'issue ou son besoin. Ne pousse jamais, aucune opération distante. | `CONSIGNE <id> <étape> : <statut> (<sha court>)` (0), `CONSIGNATION ECHEC : <raison>` ou `CONSIGNATION INCONNU : <rôle>` (1), usage (64) |
| `scripts/controle-fusion.sh` | « Cette fusion dans `develop` ajoute-t-elle une erreur de statut ? » Lancé par le hook Git `pre-merge-commit`, sans argument : `scripts/statuts.sh` (celui de l'état après) sur l'état avant (HEAD) et sur l'état après (index fusionné), avec les mêmes références Git ; refus si une erreur nouvelle (clé : code et objet, comparaison littérale) apparaît ; les avis ne comptent pas ; lignes recopiées neutralisées, 300 caractères au plus, 50 erreurs listées au plus (PRD 018 ; voir « Contrôle de fusion dans `develop` » plus bas) | Sortie d'erreur : `STATUTS FUSION OK : …` (code 0) ou `STATUTS FUSION REFUSÉE : …` (code 1, fusion en suspens) |
| `scripts/taille-revue.sh` | « Cette plage de commits mérite-t-elle une revue complète ? » Classe une plage de commits en revue réduite ou en revue complète. | `REVUE REDUITE` ou `REVUE COMPLETE` |
| `scripts/relancer-revue.sh <issue> [--base <commit>]` | « Quel tour de revue vient, sur quelle plage, avec quels relecteurs ? » Lit `docs/reviews/<issue>.md` dans `HEAD`, la configuration (`REVIEW_MODE`, `MAX_REVIEW_ITERATIONS`) et `taille-revue.sh`, applique les règles de plage et de tour final du PRD 013 (D-55) : première itération sur toute la branche, tour intermédiaire depuis le commit relu (repli sur toute la branche), tour final, relecteurs au dernier verdict `CHANGEMENTS DEMANDÉS` (abaissés compris). Lecture seule, ne lance aucun agent : la session lance exactement ces relecteurs sur cette plage. | `Tour`, `Mode`, `Plage`, `Relecteurs`, `Constats ouverts`, puis `RELANCE <issue> tour <n> : …` (0), `RELANCE AUCUNE` (4), `RELANCE REFUSÉE` (1), usage (64) |
| `scripts/demarrer-issue.sh <issue>` | « Cette issue peut-elle démarrer ? » Refuse une issue non démarrable, crée son dossier de travail et consigne son démarrage en un commit (`consigner.sh`) ; un refus rend le dépôt à l'état d'avant. Réservé à la session. | `DEMARRAGE OK`, `DEMARRAGE DÉJÀ FAIT` ou `DEMARRAGE REFUSÉ` |
| `scripts/lancer-suite.sh lancer fin-issue\|avant-fusion\|docs\|develop <cible>` / `etat [<type> <cible>]` | « Cette suite complète tourne-t-elle, où en est-elle ? » Lance une suite complète détachée de la session (`setsid`, sinon `nohup`), sur la machine, une seule à la fois (verrou, refus immédiat), en conteneur une par créneau (voir « Suites en conteneur »), journal dans `.factory/suites/` (non versionné) terminé par `SUITE FIN : OK` ou `SUITE FIN : ECHEC (code <n>)`. Réservé à la session. | `SUITE LANCÉE`, `SUITE REFUSÉE`, `SUITE EN COURS`, `SUITE TERMINÉE` ou `SUITE : aucune` |
| `scripts/suite-conteneur.sh construire\|verifier [-- <arguments>]\|historique` | « La suite peut-elle tourner dans un conteneur jetable ? » `construire` fabrique l'image locale depuis `factory/docker/` (réseau nécessaire) ; `verifier` y lance `verify-clean.sh` et `historique` la suite avec l'historique Git, sur une copie du dernier commit (dossier propre exigé). Docker ou Podman (Podman non vérifié sous un vrai moteur) ; image ou moteur absent : avis puis suite sur la machine. Conteneur sans réseau ni capacités, ressources et durée bornées (`CONTAINER_SUITE_CPUS`, `_MEMORY`, `_TIMEOUT`), supprimé à la fin, sur signal et, orphelin, au lancement suivant ; conteneur démarré puis arrêté : échec, jamais de repli. Appelé par `fin-issue.sh` et `lancer-suite.sh` avec `CONTAINER_SUITE=yes` (voir « Suites en conteneur »). | `SUITE EN CONTENEUR : <nom>` puis la sortie de la suite, `SUITE SUR LA MACHINE : <raison>`, `SUITE ECHEC : …` ou `SUITE REFUSÉE : …` ; code de la suite, 1 (refus, échec), 64, ou 129/130/143 (signal) |
| `scripts/fusionner-issue.sh <issue>` | « Cette issue est-elle prête à être fusionnée dans `develop` ? » Prépare la fusion (partie préparation, la clôture et la fusion contrôlée viennent avec 021-04) : vérifie les préconditions de RG-15 (statut `En revue`, dossier propre, revue `APPROUVÉ`, aucun constat BLOQUANT ou IMPORTANT ouvert, aucun commit de code après le commit relu), fusionne `develop` dans la branche de l'issue si besoin, lit ou lance la suite `avant-fusion`. Rejouable, sans état caché. Ne pousse jamais et ne fusionne pas dans `develop` : il prépare la branche. Réservé à la session. | `FUSION PRÊTE` ou `FUSION DÉJÀ FAITE` (code 0), `FUSION REFUSÉE` ou `FUSION ECHEC` (code 1), `FUSION CONFLIT` (code 2, fusion annulée), `FUSION EN ATTENTE` (code 3, à relancer) |
| `scripts/dashboard.sh` | « Où en est le projet, d'un coup d'œil ? » Écrit `dashboard.html` (à ouvrir dans un navigateur, rafraîchi toutes les 30 s ; `--attente S` change le délai) en Kanban : un encart « En cours » en haut (issues `En cours` et `En revue`, référence et titre), puis les besoins et les issues en colonnes, une par statut du cycle dans l'ordre (en-tête coloré « Statut (n) », « — » si la colonne est vide, colonne « (autre) » seulement pour un statut hors cycle) ; une carte d'issue montre la référence, le titre, le besoin `F-xx`, les dépendances et le dernier commit de sa branche et les marqueurs « prochaine » (la même issue que `etat-issues.sh --prochaine`), « bloquée » (`À faire` dont une dépendance n'est pas `Fait`, ici ou sur sa branche) et « empilée sur <branche> » (`À faire` dont les dépendances sont `Fait`, dont une au moins seulement sur sa branche, non fusionnée) ; le statut d'une issue est le plus avancé entre le dossier courant et sa branche, car `En cours` est commité sur la branche de l'issue ; **rattachement par convention** (1.22.0) : le champ `branche:` rempli est prioritaire (même s'il nomme une branche absente : statut du dossier courant) ; s'il est vide, l'issue est rattachée à la branche locale `<type>/<id>-<suffixe>` (type quelconque : `feat`, `fix`, `docs`, `refactor`…, identifiant de l'issue suivi d'un tiret, suffixe non vide) et la carte porte `branche : <nom> (déduite)` ; si plusieurs branches conviennent, aucune n'est retenue et la carte porte `branche ambiguë : <liste>` ; les signaux Git et l'encart « Autres travaux » suivent la même branche ; **avancement** : la carte d'un besoin affiche le compte de ses issues par statut effectif (`5/6 Fait · 1 En cours`) et `à vérifier : <motif>` quand le statut du backlog diverge (`backlog.md` n'est jamais modifié) ; **dépendances entre besoins** (1.27.0) : la carte d'un besoin porte une ligne `dépend de <id> (<statut>)` par identifiant de sa colonne « Dépend de » (64 au plus, dans l'ordre de la cellule ; `<statut>` est celui de la ligne du backlog de la dépendance, `inconnu` si l'identifiant n'existe pas ou si son statut n'est pas dans la table), rien pour une cellule vide ou `-` ; les colonnes du tableau des besoins sont lues par leur nom d'en-tête, quelle que soit leur position (la description de la carte est la colonne « Décisions », jamais « Dépend de ») ; en bas de page, la section « Contrôle des statuts » (1.24.0) : résultat de `scripts/statuts.sh` exécuté une fois par génération (récapitulatif et constats échappés en HTML, « Aucune incohérence. » ou « Contrôle indisponible »), sans effet sur le code de sortie ni sur les colonnes et les cartes ; juste avant elle, la section « Pilotage » (1.32.0 : temps de cycle et débit sur 4 semaines) ; titres de colonne `<compte>/<limite>`, `limite atteinte` et `limite dépassée`, âge de chaque carte et `trop vieille` (1.32.0, voir « Kanban de pilotage ») ; en haut, le bandeau « Agents actifs » (journal `<git-common-dir>/factory-agents.log` écrit par les hooks : rôle, description, `depuis 12 min`, ou `sans nouvelles depuis 45 min` au-delà de `AGENTS_SILENCE_MINUTES`, retiré au-delà de `AGENTS_RETRAIT_MINUTES`) ; sur une issue qui a un worktree, `3 fichiers non commités · activité il y a 2 min` ; limites : une preuve d'activité, pas un état ; l'âge d'activité ne voit pas la modification d'un fichier existant dans un dossier entièrement non suivi (git status le montre comme `dir/`, `-uall` serait trop coûteux) ; après les issues, l'encart « Autres travaux » : une ligne par worktree dont la branche n'est la branche retenue d'aucune issue (une branche ambiguë y reste ; ni `develop`, ni `main`), avec la branche et le même signal, « Aucun autre travail. » sinon ; une carte de besoin, l'ID, le libellé, la priorité, le PRD et ses décisions (colonne « Décisions ») ; une carte d'issue ajoute le premier paragraphe de son `## Objectif`, sur 3 lignes au plus. Kanban dans un viewport à ascenseurs (70 % de la hauteur, en-têtes de colonnes fixes), colonne « Fait » de la plus récente à la moins récente. Style kanban néon (1.35.0, F-36) : deux palettes, sombre et claire (l'impression reste claire), police à chasse fixe, colonnes et cartes teintées par statut, contraste du texte d'au moins 4,5:1 et focus visible, sans changer le HTML ; une seule ressource externe, facultative : la feuille de police Google Fonts (fonts.googleapis.com, fonts.gstatic.com) ; sans réseau, police locale (chaque ouverture et chaque rafraîchissement de la page envoie une requête à Google, voir `factory/UPGRADE.md`). Mise en page CSS seule, Pico CSS embarqué (colonnes de largeur égale, défilement horizontal sur écran étroit, impression lisible) ; `--sortie F` change le fichier (son dossier doit exister, sinon code 64) ; `--boucle S` régénère toutes les S secondes jusqu'à Ctrl-C, sans elle une seule génération ; la boucle recharge le code à chaque tour, sauf ses propres options (`--sortie`, `--attente`, `--boucle`, `--theme`, à relancer pour les changer) (1.38.0) ; thème `DASHBOARD_THEME` (ou `--theme`) : `clair` (défaut), `sombre` ou `auto` (suit `prefers-color-scheme` du navigateur), l'impression restant claire. Aucun modèle, aucun JavaScript, tout texte lu est échappé HTML | Fichier HTML (non versionné) |
| `scripts/worktree-issue.sh creer\|nettoyer\|lister\|initialiser` | « Comment isoler une issue ? » `initialiser <source> <conteneur>` crée la structure bare ; `creer` fait un `git worktree` sur la branche de l'issue (option `--base` pour des branches empilées), après un fetch si possible, et avertit d'une base en retard ; `nettoyer` le supprime une fois la branche fusionnée, y compris sur `origin` (option `--branche`), et refuse sauf `--force` un dossier sorti de sa branche ou contenant des fichiers ignorés hors artefacts connus. Mise à jour : `git pull` dans le worktree `develop` | Dossier, branche et base |
| `scripts/config-factory.sh` | « Quelle configuration s'applique ? » Sans option : `CLÉ=valeur` pour chaque clé connue (rien d'autre) ; `--max-iterations` : la limite des revues (`/deliver` la lit au départ) ; `--nettoyage-apres-fusion`, `--besoin-fait-auto`, `--demarrage-auto` : `yes` ou `no` (défaut `no`, clé absente comprise), lus par la session à l'instant où la règle 4, 3 ou 5 s'applique | Valeurs ; code 64 si `MAX_ITERATIONS_REVUE` n'est pas un entier >= 1, ou si l'une des trois clés n'est pas exactement `yes` ou `no` (la session n'agit pas) |
| `scripts/verdict-revue.sh [--] <fichier>` | « Ce rapport de revue approuve-t-il ? » Lit la **première ligne** du fichier (le rapport d'une seule itération, avant son ajout à `docs/reviews/<issue>.md`) : exactement `VERDICT: APPROUVÉ` ou `VERDICT: CHANGEMENTS DEMANDÉS`, et écrit sur la sortie standard une seule ligne : `APPROUVÉ`, `CHANGEMENTS DEMANDÉS` ou `INCONNU`. Lecture stricte, en échec sûr : ligne absente (ancienne revue), en double, pas en première ligne, valeur autre que les deux (`PASS`, vide, `APPROUVÉ SOUS RÉSERVE`), accents omis, fichier vide, absent ou illisible, première ligne de plus de 200 octets ou fichier de plus de 1 Mio = `INCONNU`. Tolérés : la casse, les espaces ou tabulations de bord et autour des deux-points, une fin de ligne CRLF. Le fichier est une donnée non fiable (jamais exécuté, jamais recopié dans les messages) ; lecture seule, aucun fichier temporaire ; un chemin commençant par `-` s'écrit après `--` ou `./`. La section `## Verdict` du rapport n'est pas lue | Code 0 valeur valide, 1 `INCONNU` (explication d'une ligne sur la sortie d'erreur), 64 usage |
| `scripts/valider-rapport.sh <rôle> <fichier>` | « Le bloc lisible par machine de ce rapport de relecteur est-il conforme ? » Rôle `relecteur` seulement ; lecture seule | Code 0 valide, 1 refusé, 64 usage |
| `scripts/notifier.sh` | « Comment prévenir l'utilisateur d'une issue bloquée ? » Construit le message (From si renseigné, To, Subject encodé RFC 2047 s'il n'est pas ASCII, corps) et le passe sur l'entrée standard de `NOTIFICATION_COMMANDE`, destinataire en dernier argument ; `--test` envoie un essai. Le corps que `/deliver` lui passe commence par la carte « pour l'humain » (1.23.0) ; `notifier.sh` ne la connaît pas, il envoie le corps tel quel | Code 0 envoyé, 3 non configuré, 4 échec de la commande, 64 usage |
| `scripts/maj-skills.sh` | « Les skills copiés de mattpocock/skills sont-ils à jour ? » Clone l'amont dans un dossier jetable, liste les skills absents de `factory/skills/` (hors ceux retirés, voir `factory/skills/SOURCES.md`) et ceux dont la copie diffère ; ne copie rien : la mise à jour et la note dans `SOURCES.md` restent manuelles | Code 0, 1 clone impossible, 64 usage |

**Outils internes**

| Script | Rôle |
|---|---|
| `scripts/lib-issues.sh` | Bibliothèque partagée (à sourcer, pas à lancer) : lit l'en-tête YAML des issues (listes sur une ou plusieurs lignes) et reconnaît les identifiants de critères sous toutes leurs formes (`CA-10`, `ca10`, `ca_10`) ; donne la base par défaut des branches de travail (`base_par_defaut` : `develop`, `origin/develop`, `origin/HEAD`, `main`, `master`), partagée par `worktree-issue.sh`, `fin-issue.sh` et `relancer-revue.sh` |
| `scripts/lib-config.sh` | Bibliothèque partagée (à sourcer) : `config_valeur <clé> <défaut>` lit la configuration de la factory ligne à ligne, sans jamais sourcer ni évaluer les fichiers |
| `scripts/statuts.table` | Données (ni script ni bibliothèque) : les statuts d'un besoin et d'une issue, leur ordre (cycle ou hors cycle) et les transitions légales, définis une seule fois ; lue par `lib-issues.sh`, qui la met à disposition du dashboard, de `etat-issues.sh` et de `statuts.sh` (1.24.0) |
| `scripts/lib-constats.sh` | Bibliothèque partagée (à sourcer) : constats d'un contrôle (erreurs et avis), neutralisation des valeurs lues dans les fichiers, tri et sortie de `statuts.sh` (1.24.0) |
| `scripts/lib-preuves.sh` | Bibliothèque partagée (à sourcer) : preuves d'une issue (fichier de revue, ligne `FIN-ISSUE OK`, commits déclarés, branche retenue, raison d'abandon), avis A01 à A08 et erreur E13 (1.24.0) |
| `scripts/lib-dependances.sh` | Bibliothèque partagée (à sourcer) : résolution des dépendances d'une issue en un seul passage, avis A09 à A11 (1.24.0) |
| `scripts/lib-besoins.sh` | Bibliothèque partagée (à sourcer) : lecture des besoins du `backlog.md` et leur cohérence avec leurs issues, erreurs E01 à E09 et avis A12 à A15 (1.24.0) ; colonne « Dépend de » : erreur E15 et avis A18, lecture de la cellule partagée avec le dashboard (1.27.0) |
| `scripts/lib-fusion.sh` | Bibliothèque partagée (à sourcer) : une branche est-elle fusionnée dans la branche locale `develop` (un seul listage Git pour toutes les issues) (1.24.0) |
| `scripts/lib-verdict.sh` | Bibliothèque partagée (à sourcer) : lecture stricte du verdict d'un rapport de revue, partagée par `verdict-revue.sh` (comportement inchangé) et `statuts.sh` (1.24.0) |
| `scripts/lib-suite.sh` | Bibliothèque partagée (à sourcer) : copie d'un commit pour la suite et verrous de suite (machine, créneaux), partagés par `lancer-suite.sh` et `suite-conteneur.sh` |
| `factory/hook-agents-claude.sh` | Propre à Claude Code, appelé par les hooks `SubagentStart` / `SubagentStop` (installés par `sync-claude.sh`), jamais à la main : inscrit début, description (lue dans `meta.json`, fichier non documenté par Anthropic : absent ou changé, le bandeau affiche le rôle seul) et fin de chaque sous-agent dans `<git-common-dir>/factory-agents.log`. Muet, toujours code 0. Une ligne `fin` écrite pendant la rotation du journal peut être perdue : l'agent reste « sans nouvelles » jusqu'au retrait |
| `factory/scripts/tests/run.sh` | Les vérifications des scripts ci-dessus, dans des dépôts jetables ; à relancer après toute modification d'un script |

**Qui lance quoi** : vous, `init-projet.sh`, `sync.sh` et `nettoyer` après une fusion ; la session principale pendant `/deliver`, `etat-issues.sh`, `statuts.sh`, `dashboard.sh`, `couverture-prd.sh`, `verify-clean.sh`, `criteres-sans-test.sh`, `fin-issue.sh`, `relancer-revue.sh` et `worktree-issue.sh creer` ;
les agents, `run.sh --touchees <base>` ou les tests ciblés du projet et `criteres-sans-test.sh` (le développeur avant son rapport : ni suite complète ni `fin-issue.sh`, que la session lance), `verify-clean.sh` (le relecteur pour confirmer, sans relancer la suite du même commit).
**Pourquoi des scripts** : ce qui se vérifie mécaniquement est confié à des scripts testés, pas au jugement d'un modèle ; la session ne croit jamais un rapport d'agent sans le recouper avec eux.

### Machines à états des statuts (illustration)
Les statuts et leurs transitions légales sont définis une seule fois dans `scripts/statuts.table` ; `scripts/statuts.sh --table` les affiche, et `scripts/statuts.sh` contrôle qu'aucun besoin ni aucune issue ne s'en écarte. Les deux schémas ci-dessous reprennent cette table : en cas d'écart, c'est la table qui fait foi.

Issue (une issue = un fichier de `docs/issues/`) :

```mermaid
stateDiagram-v2
    direction LR
    [*] --> AFaire
    AFaire: À faire
    EnCours: En cours
    EnRevue: En revue
    Fait: Fait
    Abandonnee: Abandonnée (hors cycle)
    AFaire --> EnCours: /deliver démarre l'issue (branche retenue)
    EnCours --> EnRevue: le developer a livré, vérification de la session faite
    EnRevue --> EnCours: la revue demande des corrections (BLOQUANT ou IMPORTANT)
    EnRevue --> Fait: revue APPROUVÉ et FIN-ISSUE OK
    AFaire --> Abandonnee: décision de l'utilisateur
    EnCours --> Abandonnee: décision de l'utilisateur
    EnRevue --> Abandonnee: décision de l'utilisateur
    Fait --> [*]
```

Besoin (une ligne du tableau « Besoins fonctionnels » de `backlog.md`) :

```mermaid
stateDiagram-v2
    direction LR
    [*] --> AFaire
    AFaire: À faire
    Clarif: En clarification
    Specifie: Spécifié
    EnCours: En cours
    EnRevue: En revue
    Fait: Fait
    Abandonnee: Abandonnée (hors cycle)
    AFaire --> Clarif: l'orchestrateur ouvre le cadrage
    Clarif --> Specifie: l'utilisateur valide le PRD
    Specifie --> EnCours: la première issue du besoin passe En cours
    EnCours --> EnRevue: toutes ses issues sont Fait
    EnRevue --> Fait: chaque issue Fait est fusionnée dans develop
    AFaire --> Abandonnee: décision de l'utilisateur
    Clarif --> Abandonnee: décision de l'utilisateur
    Specifie --> Abandonnee: décision de l'utilisateur
    EnCours --> Abandonnee: décision de l'utilisateur
    EnRevue --> Abandonnee: décision de l'utilisateur
    Fait --> [*]
```

Chaque transition exige une preuve (colonne « preuve » de la table : branche retenue, fichier de revue, ligne `FIN-ISSUE OK`, fusion lue dans Git…) ; une transition sans sa preuve, ou un statut en retard sur ses issues, est signalé par une erreur ou un avis de `scripts/statuts.sh` (section suivante). Les statuts d'un besoin restent décidés par l'utilisateur : le contrôle ne modifie jamais `backlog.md`.

### Contrôle des statuts : sortie, codes et messages (1.24.0)
`scripts/statuts.sh` ne modifie jamais `backlog.md`, une issue, une revue, un PRD, les refs ni l'index (lecture seule) et ne corrige rien : il dit ce qui est incohérent, vous décidez. Une ligne par constat, `ERREUR <code> <objet> : <texte>` ou `AVIS <code> <objet> : <texte>`
(`<objet>` : `issue <id>`, `besoin <id>`, `backlog` ou `fichier <chemin>`), les erreurs avant les avis, puis `STATUTS : <e> erreur(s), <a> avis`. Code de sortie : 0 sans erreur (les avis sont permis), 1 s'il y a au moins une erreur, 64 pour un mauvais usage
(`--table` est le seul argument permis). Une erreur est une valeur inconnue ou un statut en contradiction avec ce qui existe (il fausse les comptes) ; un avis signale une preuve manquante ou un statut en avance. `Abandonnée` est un statut hors cycle et final,
pour une issue comme pour un besoin, avec sa raison écrite (Notes de l'issue, colonne Décisions du besoin) ; les issues et besoins existants gardent leur statut.
La colonne « Dépend de » du tableau des besoins (repérée par son nom ; identifiants séparés par une virgule, `-` ou vide si aucun) est contrôlée (1.27.0) : une dépendance inconnue du backlog, un cycle ou une cellule de plus de 64 identifiants donnent l'erreur E15 ; un besoin `En cours` ou `En revue` dont une dépendance n'est pas `Fait` donne l'avis A18 (l'empilement de branches permet de commencer avant). Sans cette colonne, rien n'est contrôlé ; `etat-issues.sh --prochaine` ne tient pas compte de ces liens. Les valeurs lues dans vos fichiers sont neutralisées dans les messages (sur une ligne, sans caractère de contrôle, 120 caractères au plus).
Le dashboard exécute le contrôle une fois par génération et l'affiche dans sa section « Contrôle des statuts » (en bas de page) : le récapitulatif, puis chaque constat avec son code et son texte, « Aucune incohérence. » s'il n'y en a aucun, « Contrôle indisponible » (sans détail) si le contrôle n'a pas pu s'exécuter ;
le code de sortie du dashboard ne dépend pas du résultat. `/deliver` lance le contrôle à chaque changement de statut (voir la skill `deliver`). Catalogue complet (`<…>` = valeur lue, neutralisée) :

| Code | Gravité | Objet | Texte |
|---|---|---|---|
| E01 | erreur | `backlog` | `backlog.md absent ou illisible` (aucun autre constat n'est émis ; code 1) |
| E02 | erreur | `backlog` | `tableau des besoins introuvable (colonnes ID, Statut, PRD attendues)` (les constats sur les issues restent émis, sauf E12) |
| E03 | erreur | `besoin <id>` | `ligne illisible (nombre de colonnes différent de l'en-tête)` |
| E04 | erreur | `besoin <id>` | `identifiant en double dans le backlog` |
| E05 | erreur | `besoin <id>` | `statut inconnu « <valeur> » (attendus : <liste>)` |
| E06 | erreur | `besoin <id>` | `statut <statut> sans PRD valide (<colonne PRD vide \| fichier absent : <chemin>>)` |
| E07 | erreur | `besoin <id>` | `statut <statut> en retard : <motif>` ; motifs : `l'issue <id> est démarrée`, `toutes les issues sont Fait (attendu : En revue)`, `toutes les issues sont Fait et fusionnées dans develop (attendu : Fait)` |
| E08 | erreur | `besoin <id>` | `statut Fait non justifié : <motif>` ; motifs : `aucune issue Fait`, `l'issue <id> n'est ni Fait ni Abandonnée`, `la branche de l'issue <id> n'est pas fusionnée dans develop` |
| E09 | erreur | `besoin <id>` | `statut Abandonnée sans raison dans la colonne Décisions` |
| E10 | erreur | `issue <id>` (ou `fichier <chemin>`) | `statut inconnu « <valeur> » (attendus : <liste>)` |
| E11 | erreur | `fichier <chemin>` | `identifiant d'issue absent` \| `identifiant d'issue en double : <id>` (un message par fichier concerné) |
| E12 | erreur | `issue <id>` | `besoin « <valeur> » inconnu du backlog` |
| E13 | erreur | `issue <id>` | `statut Abandonnée sans raison dans les Notes` |
| E14 | erreur | `fichier <chemin>` | `fichier d'issue illisible (<motif>)` ; motifs : `lien symbolique`, `plus de 1 Mio`, `en-tête YAML absent ou non fermé`, `lecture impossible` |
| E15 | erreur | `besoin <id>` | `dépend de « <valeur> », besoin inconnu du backlog` \| `dépendance en cycle (<liste des besoins du cycle>)` \| `colonne « Dépend de » : plus de 64 identifiants` |
| A01 | avis | `issue <id>` | `Fait sans champ revue renseigné` |
| A02 | avis | `issue <id>` | `Fait : fichier de revue introuvable ou illisible (<chemin ou champ>)` |
| A03 | avis | `issue <id>` | `Fait : la dernière ligne de <chemin> n'est pas APPROUVÉ` |
| A04 | avis | `issue <id>` | `Fait sans ligne « FIN-ISSUE OK <id> » dans les Notes` |
| A05 | avis | `issue <id>` | `Fait sans commit déclaré` |
| A06 | avis | `issue <id>` | `commit déclaré introuvable : <valeur>` |
| A07 | avis | `issue <id>` | `En revue sans fichier de revue (<chemin ou champ>)` |
| A08 | avis | `issue <id>` | `<statut> sans branche retenue` ou `<statut> : branche ambiguë : <liste>` |
| A09 | avis | `issue <id>` | `dépend de l'issue Abandonnée <id>` |
| A10 | avis | `issue <id>` | `dépend de <id>, issue inconnue` |
| A11 | avis | `issue <id>` | `Fait alors que la dépendance <id> n'est pas terminée` |
| A12 | avis | `besoin <id>` | `statut <statut> en avance : <motif>` ; motifs : `aucune issue démarrée`, `toutes les issues ne sont pas Fait` |
| A13 | avis | `backlog` | `branche develop absente : fusion non vérifiable` |
| A14 | avis | `issue <id>` | `PRD <chemin> non listé dans le backlog pour le besoin <id>` \| `PRD <chemin> introuvable` |
| A15 | avis | `besoin <id>` | `Abandonnée alors que l'issue <id> est <statut>` |
| A16 | avis | `issue <id>` | `fichier de revue mal formé <chemin> : <cause>` ; causes : `plus d'une ligne VERDICT:`, `la première ligne n'est pas la ligne VERDICT:` |
| A17 | avis | `issue <id>` | `<statut> sans champ branche renseigné` |
| A18 | avis | `besoin <id>` | `statut <statut> alors que la dépendance <id> est <statut de la dépendance>` |
| A19 | avis | `colonne <issues\|besoins> <statut>` | `<compte> <issues\|besoins> pour une limite de <limite>` |

### Contrôle de fusion dans `develop` (1.37.0)
Une fusion dans `develop` ne doit pas ajouter d'erreur de statut (F-38, PRD 018). Le contrôle est `scripts/controle-fusion.sh` (sans argument), appelé par deux hooks Git ; il n'a rien à régler.
- **Portée** : seule une fusion contrôlée l'est, c'est-à-dire la création d'un commit de fusion alors que la branche courante est `develop`. Toute autre branche (une branche d'issue, `main`, `hotfix/…`) et HEAD détaché : aucun contrôle, rien d'affiché, `statuts.sh` n'est pas lancé.
- **Deux hooks** : `pre-merge-commit` contrôle `git merge` ; `pre-commit` contrôle `git commit` quand il conclut une fusion en cours (conflit résolu, `--no-commit`, fusion refusée puis corrigée) sur `develop`, et ne fait rien sinon. Les deux appellent la commande de la version de `develop` avant la fusion : une mise à jour de la factory change le contrôle sans réinstaller les hooks.
- **Comparaison** : `scripts/statuts.sh` (celui de l'état après) est lancé deux fois, sur l'état avant (HEAD de `develop`) et sur l'état après (l'index fusionné), avec les mêmes références Git. Seules les lignes `ERREUR` comptent, les avis non. La clé d'une erreur est son code et son objet (par exemple `E06 besoin F-37`), comparés par égalité littérale ; une erreur dont seul le texte change n'est pas nouvelle, une erreur qui en remplace une autre sur le même objet avec un autre code l'est. Une modification non indexée de l'arbre de travail ne compte pas. Une erreur qui ne vient que de la fusion vue par les références (la dernière issue d'un besoin passée à `Fait`, E07) n'est pas vue : la clôture de la règle 3 l'enlève.
- **Messages** (sortie d'erreur) : `STATUTS FUSION OK : aucune nouvelle erreur de statut (<n> déjà présente(s))` (code 0) ; `STATUTS FUSION REFUSÉE : <n> nouvelle(s) erreur(s) de statut` suivi des erreurs nouvelles (50 erreurs au plus, puis `… et <m> autre(s)` ; chaque ligne recopiée est neutralisée et tient en 300 caractères au plus) et de la façon de conclure ou d'annuler (code 1, fusion en suspens : corriger puis `git commit`, ou `git merge --abort`) ; `STATUTS FUSION REFUSÉE : contrôle impossible (<motif>)` quand le contrôle ne peut pas conclure (code 1 : un contrôle qui ne conclut pas ne laisse pas passer) ; `STATUTS FUSION REFUSÉE : contrôle absent de develop (factory/scripts/controle-fusion.sh), la fusion n'est pas contrôlée` quand `develop` n'a pas encore le script (code 1, jamais en silence).
- **Limite de RG-11, fusion sans hook** : une fusion en avance rapide, `--squash`, un rebase ou un cherry-pick ne créent pas de commit de fusion conclu par un hook : ils ne sont pas contrôlés. La règle `git merge --no-ff` (`AGENTS.md`) rend l'avance rapide hors processus ; le reste est de la responsabilité de l'utilisateur.
- **Passer outre** : `git merge --no-verify` et `git commit --no-verify` (ou `-n`) sautent le contrôle ; c'est une décision de l'utilisateur. Règle écrite dans `AGENTS.md`, son modèle et le skill `deliver` : `--no-verify` réservé à l'utilisateur : un agent, session comprise, ne l'emploie jamais ; un refus du contrôle de fusion est remonté à l'utilisateur avec son message, sans contournement. Les règles de refus de `.claude/settings.json` (`git merge *--no-verify*`, `git commit *--no-verify*`, `git commit -n*`, `git commit * -n*`) l'appliquent.
- **Limite de RG-20, contournements non refusés par l'outil** : l'option abrégée (`--no-ver`), l'option groupée (`-an`), `git -C <dossier> merge --no-verify`, `git -c core.hooksPath=…`, `git config core.hooksPath`, `chmod -x` ou la suppression du hook échappent aux quatre règles ; aucune règle de permission en plus (décision D-148), la règle écrite ci-dessus s'applique toujours.
- **Installation** : `./factory/sync.sh` pose les deux hooks dans le dossier de hooks du dépôt Git commun (un seul jeu pour tous les worktrees), exécutables, quel que soit le mode ; `./factory/init-projet.sh` les obtient par son appel à `sync.sh` et lie `scripts/controle-fusion.sh`. Jamais écrasé ni suivi par Git : un hook qui n'est pas celui de la factory (reconnu par sa ligne marqueur) ou un lien symbolique est conservé et signalé avec la commande à y ajouter, à la main (`scripts/controle-fusion.sh`) ; le hook de la factory est laissé tel quel s'il est identique, remplacé sinon.
- **Cas signalés** (`sync.sh` rend toujours 0 et crée les alias) : `core.hooksPath` réglé (rien n'est installé, la commande à appeler depuis le hook de ce dossier est donnée) ; hook existant conservé ; lien symbolique ; Hors dépôt Git (`Pas de dépôt Git : hook <h> non installé`) ; écriture impossible (`Hook <h> non installé : écriture impossible (<chemin>)`, sur la sortie d'erreur).

### Configuration du projet : limite des revues et notification
Trois niveaux, du moins au plus prioritaire : `.factory.conf` (versionné, créé par `init-projet.sh`, jamais écrasé), `.factory.local.conf` (mêmes clés, **ignoré par git** : vos valeurs personnelles), variables d'environnement `FACTORY_<CLÉ>`.
Une clé présente avec une valeur **vide** l'emporte aussi sur les niveaux inférieurs : c'est le moyen de désactiver localement un réglage commun (`NOTIFICATION_COMMANDE=` dans `.factory.local.conf`, ou `FACTORY_NOTIFICATION_COMMANDE=` dans l'environnement, coupe la notification).

| Clé | Défaut | Rôle |
|---|---|---|
| `AGENT_MODELE` | `sonnet` | Modèle des agents `spec-writer`, `developer` et `code-reviewer` : alias ou identifiant complet. Vide : hérite de la session. Pour un rôle, l'entrée du rôle dans `factory/claude/roles.conf` l'emporte, si elle porte un modèle (voir les six clés des relecteurs ci-dessous). Relancer `./factory/sync.sh` après un changement |
| `AGENT_EFFORT` | `medium` | Effort de raisonnement de ces agents : `low`, `medium`, `high`, `xhigh` ou `max`. Vide : hérite de la session. Mêmes règles que `AGENT_MODELE` |
| `MODE_REVUE` | `parallele` | Mode de revue (1.36.0) : `parallele` (défaut) lance les trois relecteurs `code-reviewer-conformite`, `code-reviewer-qualite` et `code-reviewer-securite` pour `/deliver` et `/code-review` ; `unique` garde l'ancien comportement (le seul `code-reviewer`, même brief, même fichier de revue). **Changement de comportement** pour qui met à jour : le défaut est `parallele`, `MODE_REVUE=unique` y revient. Autre valeur, vide comprise : refusée, code 64 de `scripts/config-factory.sh`. Lecture : `scripts/config-factory.sh --mode-revue` |
| `AGENT_MODELE_CONFORMITE` | vide | Modèle du relecteur `code-reviewer-conformite` (1.36.0) : alias ou identifiant complet, mêmes validations que `AGENT_MODELE` (valeur invalide : code 64 de `sync-claude.sh`). Vide : pas de surcharge. **Précédence** : la clé du rôle l'emporte sur l'entrée du rôle dans `factory/claude/roles.conf`, qui l'emporte sur `AGENT_MODELE` |
| `AGENT_EFFORT_CONFORMITE` | vide | Effort du relecteur `code-reviewer-conformite` : `low`, `medium`, `high`, `xhigh` ou `max` (valeur invalide : code 64 de `sync-claude.sh`). Vide : pas de surcharge ; même précédence que `AGENT_MODELE_CONFORMITE`, puis `AGENT_EFFORT` |
| `AGENT_MODELE_QUALITE` | vide | Modèle du relecteur `code-reviewer-qualite` ; mêmes valeurs, même code 64 et même précédence que `AGENT_MODELE_CONFORMITE`, puis `AGENT_MODELE` |
| `AGENT_EFFORT_QUALITE` | vide | Effort du relecteur `code-reviewer-qualite` ; mêmes valeurs, même code 64 et même précédence que `AGENT_EFFORT_CONFORMITE`, puis `AGENT_EFFORT` |
| `AGENT_MODELE_SECURITE` | vide | Modèle du relecteur `code-reviewer-securite` ; mêmes valeurs, même code 64 et même précédence que `AGENT_MODELE_CONFORMITE`, puis `AGENT_MODELE` |
| `AGENT_EFFORT_SECURITE` | vide | Effort du relecteur `code-reviewer-securite` ; mêmes valeurs, même code 64 et même précédence que `AGENT_EFFORT_CONFORMITE`, puis `AGENT_EFFORT` |
| `MAX_CRITERES_ISSUE` | 10 | Critères par issue au-delà desquels `couverture-prd.sh` avertit, sans échouer, sauf champ `criteres_justification:` non vide ; ordre de grandeur, pas une mesure |
| `MAX_ITERATIONS_REVUE` | 3 | Allers-retours développeur <-> relecteur pour une issue (`/deliver`, et corrections après `/code-review`) ; au-delà, arrêt, notification, blocage remonté |
| `NETTOYAGE_APRES_FUSION` | `non` | Règle 4 (1.39.0 ; nom anglais `CLEANUP_AFTER_MERGE`) : `oui` ou `non` (écrits `yes` / `no` ; les anciennes valeurs `oui` / `non` sont encore lues, avec un avertissement). Avec `oui`, après une fusion demandée (ou faite par la session sous D-86) et vérifiée, la session supprime le worktree et la branche de l'issue (`scripts/worktree-issue.sh nettoyer <issue> --branche`) ; avec `non`, elle le propose. Autre valeur, vide comprise : code 64 de `scripts/config-factory.sh --nettoyage-apres-fusion`, la session ne nettoie pas. Cette clé n'accorde aucun droit de pousser ni de fusionner |
| `BESOIN_FAIT_AUTO` | `non` | Règle 3 (1.39.0 ; nom anglais `AUTO_CLOSE_NEED`) : `oui` ou `non` (mêmes formes que ci-dessus). Avec `oui`, la session clôt dans `backlog.md`, sur une branche `docs/…`, un besoin dont toutes les issues sont `Fait` et fusionnées (étape 6 de la séquence d'`AGENTS.md`) ; avec `non`, elle propose la clôture. Autre valeur : code 64 de `scripts/config-factory.sh --besoin-fait-auto`, pas de clôture. Cette clé n'accorde aucun droit de pousser ni de fusionner |
| `DEMARRAGE_AUTO` | `non` | Règle 5 (1.39.0 ; nom anglais `AUTO_START`) : `oui` ou `non` (mêmes formes que ci-dessus). Avec `oui`, la session démarre les issues démarrables (`scripts/etat-issues.sh --prochaine`), 2 ou 3 à la fois au plus, jamais au-delà de `WIP_LIMIT_ISSUES_IN_PROGRESS` sauf demande explicite ; avec `non`, elle indique l'étape suivante. Autre valeur : code 64 de `scripts/config-factory.sh --demarrage-auto`, aucun démarrage. Cette clé n'accorde aucun droit de pousser ni de fusionner |
| `NOTIFICATION_COMMANDE` | vide | Commande d'envoi (`msmtp -a <compte>`, `sendmail -oi`, ou le chemin d'un script qui appelle une API avec curl ; jamais l'option `-t` de sendmail ou de mail, qui selon l'implémentation ignore ou double le destinataire passé en argument) ; reçoit le message sur son entrée standard et le destinataire en dernier argument |
| `NOTIFICATION_DESTINATAIRE` | vide | Votre adresse (dans `.factory.local.conf`) |
| `NOTIFICATION_EXPEDITEUR` | vide | Facultatif : en-tête From |
| `FIN_ISSUE_ARGUMENTS` | vide | Arguments de build de `fin-issue.sh` propres au poste (dans `.factory.local.conf`), séparés par `\|`, espaces gardés : `-Dessai.chrome=/Applications/Google Chrome.app/Contents/MacOS/Google Chrome` |
| `REUSE_SUITE_RESULT` | `yes` | `yes` ou `no` : `verify-clean.sh` réutilise le résultat vert d'un build du même commit (arbre propre, même commande et mêmes arguments), gardé dans le dossier Git commun (`factory-verify-results/`, supprimable sans risque) ; `no` : toujours relancer le build. Autre valeur : `no`, avec un avertissement (1.34.0) |
| `FIN_ISSUE_IGNORES_AUTORISES` | vide | Nombre de tests ignorés admis, avec sa raison en commentaire ; `inconnu` admet un résumé sans nombre lisible (stack non reconnue). Vide : aucun |

**Autonomie de la session (1.39.0, PRD 009)** : passer l'une de ces trois clés à `oui` dans `.factory.conf` ou `.factory.local.conf` active une autonomie de la session (nettoyage après fusion, démarrage des issues, clôture du besoin) ; ce changement se relit en PR comme tout changement de configuration, et il ne donne jamais le droit de pousser ni de fusionner (seul l'utilisateur pousse et fusionne dans `main` ; la session ne fusionne dans `develop` que sous D-86). Défaut `non`, clé absente comprise : sans action de votre part, rien ne change. Les règles elles-mêmes sont dans la section « Orchestration » d'`AGENTS.md`, la procédure dans `factory/skills/deliver/SKILL.md`.

**Exception de précédence (D-60, 1.36.0)** : pour les agents, l'entrée du rôle dans `factory/claude/roles.conf` l'emporte sur `AGENT_MODELE` et `AGENT_EFFORT`, sauf pour les trois relecteurs : leurs six clés sont explicites et propres à un rôle, donc la clé du rôle l'emporte sur l'entrée du rôle dans `factory/claude/roles.conf` (ordre pour un relecteur : sa clé, puis son entrée de rôle, puis `AGENT_MODELE` / `AGENT_EFFORT`). Aucune clé de configuration ne règle les outils d'un rôle.

Les fichiers sont lus comme des lignes `CLÉ=valeur` (clés connues seulement, espaces tolérés autour de `=`), jamais exécutés. Les secrets (mot de passe SMTP, clé d'API) restent dans la configuration de l'outil d'envoi (`~/.msmtprc`, trousseau), jamais dans le dépôt.
Vérifier : `scripts/config-factory.sh`, puis `scripts/notifier.sh --test`.

### Suites en conteneur
Les suites de la factory (`fin-issue.sh`, suites d'avant fusion, `develop`) peuvent tourner dans un conteneur Linux jetable, sur une copie du commit testé, au lieu de tourner sur la machine.
Le moteur est facultatif : sans Docker ni Podman, les suites tournent sur la machine.

#### Clés
Mêmes niveaux que les autres clés (`.factory.conf`, `.factory.local.conf`, `FACTORY_<CLÉ>`). Le modèle des projets est à `no`, ce dépôt à `yes`.

| Clé | Valeurs | Défaut | Rôle |
|---|---|---|---|
| `CONTAINER_SUITE` | `yes` ou `no` | `no` | `yes` : `fin-issue.sh` et les suites de `lancer-suite.sh` tournent dans un conteneur jetable ; `no` : sur la machine. Lecture : `scripts/config-factory.sh --suite-conteneur` |
| `CONTAINER_SUITE_CPUS` | entier de 1 à 64 | `4` | Processeurs de chaque conteneur |
| `CONTAINER_SUITE_MEMORY` | de `512m` à `256g` (suffixe `m` ou `g`) | `3g` | Mémoire de chaque conteneur |
| `CONTAINER_SUITE_TIMEOUT` | minutes, de 1 à 720 | `60` | Durée maximale d'une suite ; au-delà, le conteneur est supprimé et la suite échoue |
| `CONTAINER_SUITE_ENGINE` | `auto`, `docker` ou `podman` | `auto` | Moteur ; `auto` : le premier de `docker` puis `podman` présent et dont `info` réussit. Lecture : `scripts/config-factory.sh --moteur-conteneur` |
| `CONTAINER_SUITE_MAX` | entier de 1 à 3 | `2` | Au plus `CONTAINER_SUITE_MAX` (2 par défaut) suites en conteneur en même temps. Dans cette version, la clé est lue et validée, mais `lancer-suite.sh` tient encore deux créneaux fixes : une autre valeur ne change pas leur nombre |

Une valeur invalide est refusée (code 64, valeur jamais recopiée) avant toute suite.
Podman : non vérifié sous un vrai moteur. Il reçoit les mêmes commandes que Docker et n'est testé qu'avec un faux exécutable ; sans privilèges, `--user` et les montages en lecture seule peuvent s'y comporter autrement.

#### Fonctionnement
- `scripts/suite-conteneur.sh construire` fabrique l'image locale `factory-suite:local` à partir de `factory/docker/Dockerfile`, sans registre. Une fois, avec du réseau (base Debian et paquets) ; jamais de construction implicite.
- `verifier` y lance `scripts/verify-clean.sh`, `historique` la suite avec l'historique Git.
- Créneaux : une suite en conteneur lancée par `scripts/lancer-suite.sh` tient un créneau jusqu'à sa fin (et tant que son conteneur vit). Deux créneaux par dépôt ; la suite de trop est refusée : `SUITE REFUSÉE : 2 suites en conteneur déjà en cours`. Une même cible ne tient jamais deux créneaux.
- `lancer` ne rend la main qu'une fois le commit copié : un commit de la session ensuite ne change pas la suite en cours. Le résultat ne vaut que pour le commit annoncé.
- Repli : projet autre que la factory, moteur absent, démon arrêté, image absente ou démarrage du conteneur refusé : une ligne `AVIS CONTAINER_SUITE : <raison> ; la suite tourne sur la machine (une seule suite à la fois).`, puis la suite tourne sur la machine comme avec `no`.
- Conteneur démarré puis arrêté (mémoire, démon, suppression) ou durée dépassée : la suite est en échec, sans repli et sans succès.
- Dans ce dépôt (décision D-165) : `fin-issue.sh` et les suites d'avant fusion tournent en conteneur ; la suite sur le Mac se lance sur `develop`, avant une release ou une fois par jour.

#### Sécurité
- Secrets : aucun secret dans l'image ni dans la copie ; `.env` n'est jamais copié.
- Copie : le seul dernier commit et son historique, montés en lecture seule, dossier propre exigé ; ni fichier ignoré ou non suivi, ni crochet Git, ni remote, ni configuration Git de la machine.
- Conteneur : utilisateur 1000 (non administrateur), capacités Linux retirées, `no-new-privileges`, processus, processeurs et mémoire bornés, nom aléatoire ; jamais `--privileged`, ni socket du moteur, ni dossier personnel monté, ni port publié ; aucune valeur de l'environnement de la machine n'est transmise.
- Réseau : aucun réseau pendant la suite (`--network none`) ; seul `construire` en a besoin.
- Fin : conteneur et copie supprimés, que la suite réussisse, échoue ou soit interrompue (`HUP`, `INT`, `TERM`) ; les orphelins d'un lancement tué sont supprimés au lancement suivant.
- Accès au démon : pouvoir parler au démon Docker équivaut à être administrateur de la machine (il peut monter n'importe quel dossier dans un conteneur). Ne donner cet accès qu'à qui peut déjà l'être.

#### Limites
- Outillage de la seule factory : dans un autre projet, `CONTAINER_SUITE=yes` donne l'avis puis le repli.
- Ressources : deux conteneurs aux réglages par défaut demandent 2 × 4 processeurs et 2 × 3 Go ; la factory ne mesure pas la machine.
- `COMMANDE_VERIFY` est ignorée en conteneur : la commande vient de `.factory-verify` ou du wrapper du commit testé.
- Une suite sur la machine (repli) peut tourner pendant des suites en conteneur ; ses durées peuvent s'allonger.
- Le conteneur a bash 5 : la compatibilité avec le bash 3.2 de macOS n'est couverte que par les suites sur la machine.

#### Nettoyage manuel
- Anciennes images : après une reconstruction, l'ancienne image reste sans nom. `docker image ls --filter dangling=true` les liste (celles d'autres projets comprises) ; vérifier chaque ligne, puis `docker image rm <id>` pour les seules images de la factory.
- Cache de construction : `docker builder prune` le vide, pour tous les projets de la machine (les constructions suivantes seront plus longues).

Ne pas utiliser `docker system prune` : il supprime aussi des conteneurs arrêtés étrangers à la factory.

### Compatibilité des systèmes
État connu : la suite complète tourne sous macOS et sous Linux (Debian, en conteneur). Sous Git Bash et sous WSL, rien n'a été lancé : « supposé » veut dire « déduit de la lecture du code ».

| Outil | Usage | macOS | Linux | Git Bash | WSL | Statut |
|---|---|---|---|---|---|---|
| bash | tous les scripts (3.2 à 5) | livré | livré | livré avec Git | livré | supposé sous Git Bash et WSL |
| git | tous les scripts | requis | requis | requis | requis | supposé sous Git Bash et WSL |
| `tar` | copie propre de `verify-clean.sh` | livré | livré | livré avec Git | livré | traité ici |
| `rsync` | ancienne copie propre de `verify-clean.sh` | non requis | non requis | non requis | non requis | supprimé ici |
| `stat` | âges et dates (dashboard, `sync-claude.sh`) | BSD | GNU | GNU, supposé | GNU, supposé | renvoyé au besoin suivant |
| `setsid` | suite détachée de `lancer-suite.sh` | absent, repli `nohup` | livré | non vérifié, repli `nohup` | supposé | renvoyé au besoin suivant |
| `sha256sum` ou `shasum` | empreintes (premier présent) | livré | livré | supposé | livré | renvoyé au besoin suivant |
| `perl` | tests de la factory | livré | à installer | livré avec Git, supposé | supposé | renvoyé au besoin suivant |
| `ps -o` | tests de la factory | livré | paquet `procps` | non vérifié | supposé | renvoyé au besoin suivant |
| `seq` | tests de la factory | livré | livré | supposé | livré | renvoyé au besoin suivant |
| `ln -s` | tests de la factory, liens de `scripts/` | livré | livré | non vérifié | livré | renvoyé au besoin suivant |
| `sed -i.bak` | tests de la factory | livré | livré | supposé | livré | renvoyé au besoin suivant |
| `docker` ou `podman` | suites en conteneur | facultatif | facultatif | facultatif, non vérifié | facultatif, non vérifié | traité ici (Podman non vérifié) |

Risques sous Windows :

| Risque | Statut |
|---|---|
| Fins de ligne CRLF | **traité ici** : `.gitattributes` force LF (non vérifié sous un vrai Git pour Windows) |
| Liens symboliques (`scripts/` vers `factory/scripts`, `.agents/skills`, `.claude/skills`) | **renvoyé au besoin suivant** |
| Droits d'exécution | **renvoyé au besoin suivant** |
| Chemins avec `\` | **renvoyé au besoin suivant** |
| Replis `stat -c … \|\| stat -f …` | **non vérifié** sous Git Bash |
| `setsid` | **non vérifié** sous Git Bash (repli existant : `nohup`) |
| `rsync` absent de Git Bash | **traité ici** : la copie propre ne l'emploie plus |
| Moteur Podman | **non vérifié sous un vrai moteur** |

Besoin suivant : « vérification réelle sous Git Bash ». Aucune suite de la factory n'a tourné sous Git Bash.

### Kanban de pilotage : limites de travail en cours, âge des cartes, temps de cycle et débit (1.32.0)
Le dashboard sert à piloter (PRD 016, besoins F-33 et F-34). Huit clés facultatives de `.factory.conf` (mêmes niveaux que ci-dessus : `.factory.local.conf`, `FACTORY_<CLÉ>`), lues telles quelles, jamais exécutées :

| Clé | Défaut | Valeurs acceptées | Sens |
|---|---|---|---|
| `WIP_LIMIT_ISSUES_IN_PROGRESS` | 3 | 0 à 999 | limite de la colonne des issues `En cours` (0 = sans limite) |
| `WIP_LIMIT_ISSUES_IN_REVIEW` | 3 | 0 à 999 | limite de la colonne des issues `En revue` (0 = sans limite) |
| `WIP_LIMIT_NEEDS_IN_PROGRESS` | 3 | 0 à 999 | limite de la colonne des besoins `En cours` (0 = sans limite) |
| `MAX_AGE_ISSUES_IN_PROGRESS` | 2 | 0 à 999 | seuil d'âge, en jours, d'une issue `En cours` (0 = sans seuil) |
| `MAX_AGE_ISSUES_IN_REVIEW` | 1 | 0 à 999 | seuil d'âge, en jours, d'une issue `En revue` (0 = sans seuil) |
| `MAX_AGE_NEEDS_SPECIFIED` | 14 | 0 à 999 | seuil d'âge, en jours, d'un besoin `Spécifié` (0 = sans seuil) |
| `HISTORY_DAYS` | 90 | 1 à 3650 | profondeur, en jours, de l'historique Git lu pour l'âge et les mesures |
| `HISTORY_COMMITS` | 1000 | 1 à 100000 | nombre maximal de commits lus |

- **Valeurs refusées** : une valeur valide est un entier décimal en chiffres ASCII, dans les bornes, sans signe, sans zéro initial (sauf `0` seul) et sans espace intérieur. Toute autre valeur, vide comprise (`-1`, `03`, `1000` pour une limite, `0` pour `HISTORY_DAYS` et `HISTORY_COMMITS`, `3.5`, `1e3`, `0x10`, `trois`, `$(…)`), est refusée : la commande qui lit la clé écrit sur la sortie d'erreur `<CLÉ> invalide : entier entre <min> et <max> attendu (voir .factory.conf, .factory.local.conf, FACTORY_<CLÉ>).` (sans recopier la valeur), n'écrit rien sur la sortie standard ni aucune page, et rend le code 64. Une valeur refusée n'est jamais lue comme 0 ni comme le défaut.
- **Qui lit quoi** : `scripts/statuts.sh` (contrôle) lit les trois `WIP_LIMIT_…` ; `scripts/etat-issues.sh --prochaine` lit `WIP_LIMIT_ISSUES_IN_PROGRESS` seule ; `scripts/dashboard.sh` lit les huit, au démarrage (une génération ou `--boucle`) ; `scripts/config-factory.sh` les liste. `statuts.sh --table` et le mode tableau d'`etat-issues.sh` n'en lisent aucune.
- **Limites** : seules les issues `En cours`, les issues `En revue` et les besoins `En cours` ont une limite ; un dépassement est un signal, jamais une erreur ni un blocage du contrôle. Le titre d'une colonne limitée (limite non nulle) affiche `<compte>/<limite>` ; à la limite, le texte `limite atteinte` ; au-dessus, le texte `limite dépassée` et une couleur de signal distincte (thèmes clair, sombre, auto, et impression). `scripts/statuts.sh` donne pour chaque colonne en dépassement l'avis A19, objet `colonne <issues|besoins> <statut>`, trié après tous les autres constats : `AVIS A19 colonne <issues|besoins> <statut> : <compte> <issues|besoins> pour une limite de <limite>`. Le compte de `statuts.sh` exclut les éléments en erreur (E03, E04, E05, E10, E11, E14) ; celui du dashboard compte les cartes visibles, erreurs comprises. Une limite 0 n'est jamais atteinte ni dépassée.
- **Limite de `--prochaine`** : tant que la limite des issues `En cours` est atteinte (et non nulle), `scripts/etat-issues.sh --prochaine` n'écrit rien sur la sortie standard, écrit `limite de travail en cours atteinte : <compte> issues En cours pour une limite de <limite>` sur la sortie d'erreur et rend le code 1 ; le dashboard affiche alors `aucune : limite de travail en cours atteinte (<compte>/<limite>)` pour la prochaine issue prête. La règle 5 de l'orchestrateur ne démarre alors aucune issue de sa propre initiative ; seule une demande explicite de l'utilisateur, qui nomme l'issue, le permet.
- **Âge des cartes** : chaque carte affiche `âge : <n> j` (jours entiers), `âge : < 1 j`, `âge : < 1 j (statut non commité)` ou `âge inconnu`, depuis le dernier commit (hors fusion) qui a changé son statut : champ `statut` du fichier d'issue, cellule « Statut » de la ligne du besoin. Une carte dont l'âge dépasse strictement le seuil de sa colonne (issues `En cours`, issues `En revue`, besoins `Spécifié` ; seuil 0 = aucun) porte `trop vieille (seuil <s> j)` et la couleur de signal ; un âge inconnu n'est jamais signalé. Un fichier d'issue renommé repart à `âge : < 1 j`.
- **Borne de l'historique** : un seul appel Git par génération lit les commits des `HISTORY_DAYS` derniers jours, `HISTORY_COMMITS` au plus, sur `HEAD` et les branches retenues des issues, pour `backlog.md` et `docs/issues/` seuls ; aucun programme configuré (pilote de diff, `textconv`) n'est exécuté. Au-delà de la borne : `âge inconnu`. Une borne de moins de 28 jours tronque aussi les mesures.
- **Section « Pilotage »** (juste avant « Contrôle des statuts », toujours présente) : sur les 28 jours qui précèdent la génération, découpés en 4 semaines de 7 jours, `Temps de cycle (4 semaines) : moyen <x> j, médian <y> j, sur <n> issue(s)` (ou `aucune issue terminée`) et `Débit (issues passées à Fait par semaine, la plus ancienne d'abord) : <S1> · <S2> · <S3> · <S4> (total <t>)`. Une issue compte si son statut effectif est `Fait` et si son plus ancien passage à `Fait` (toutes références lues) est dans la période, une seule fois par identifiant (`Abandonnée` jamais) ; son temps de cycle va du plus ancien passage à `En cours` au passage à `Fait` (une issue sans passage à `En cours` lu est comptée au débit seulement). Moyenne et médiane en jours au dixième le plus proche (demi arrondi vers le haut). Ce sont des indicateurs lus dans l'historique Git, dont les dates sont celles que l'auteur a déclarées.
- **Coût et lecture seule** : l'âge et les mesures ajoutent au plus un appel Git par génération, quel que soit le nombre d'issues, de besoins, de branches ou de commits ; les limites n'en ajoutent aucun au dashboard ni à `statuts.sh`, au plus un à `--prochaine` (aucun avec la limite 0). Le dashboard n'écrit que sa page ; `statuts.sh` et `etat-issues.sh` restent en lecture seule.

## 6. Règles à retenir
- **Git** : une branche et une PR par issue, commits atomiques conventionnels (`feat:`, `fix:`, `test:`…). L'utilisateur pousse et fusionne dans `main` (`git merge --no-ff`) ; la session fusionne dans `develop` seulement aux conditions de D-86 (revue APPROUVÉ, `FIN-ISSUE OK`), jamais de push.
- **Modèle de branches** : `main` = releases seulement (tags `vX.Y.Z`, personne n'y commite ; l'utilisateur y fusionne `develop` puis tague) ; `develop` = intégration, base de toutes les branches de travail (`feat/…`, `fix/…`, `docs/…`, `refactor/…`, `test/…`, `build/…`) et cible des PR ; `hotfix/<slug>` part de `main` et est fusionné dans `main` PUIS dans `develop` par l'utilisateur ; branches empilées inchangées (base = pointe de la branche dont l'issue dépend). Les agents ne travaillent jamais directement sur `main` ni sur `develop`.
- **Rapports** : format imposé (`prompts/report-format.md`) ; la session ne croit jamais un rapport sans le recouper avec le dépôt.
- **Traçabilité** : le nom d'un test contient l'identifiant du critère couvert (`test_ca10_…`, `cs07_…`).
- **Tests de garde-fous** : message d'erreur vérifié par égalité exacte, borne testée par sa valeur (limite acceptée, limite + 1 refusée), tests prouvés par mutation.
- **Pas d'abstraction « au cas où »** : une interface n'existe que pour une frontière externe à doubler ou avec deux implémentations réelles.
- **Questions** : seule la session principale peut interroger l'utilisateur ; les agents posent leurs questions dans un bloc `## QUESTIONS`, d'où l'importance du cadrage (§ 4, étape 1).
- **Documents** : `backlog.md` et le PRD sont à vous ; la session ne modifie que les statuts du backlog et liste les passages devenus faux.
- **Parallélisme et isolation** : jamais de travail sur `main` ni sur `develop` ; un `git worktree` par issue, même seule (`scripts/worktree-issue.sh`), de préférence en structure bare (`initialiser <source> <conteneur>` : `<conteneur>/.git` et les worktrees à côté) ; le dossier de l'utilisateur et de son IDE n'est jamais celui d'un agent.
- **Preuve** : un agent prouve (avant / après : test qui échoue puis réussit, chiffres mesurés, captures), il n'affirme pas ; la PR reprend cette preuve (`.github/pull_request_template.md`).
- **Lisibilité** : le code doit être compréhensible par un développeur ou un agent sans contexte (pas de duplication, pas de code mort) ; le relecteur le contrôle.

## 7. Contenu du dossier `factory/`

| Chemin | Rôle |
|---|---|
| `skills/` | Skills (source de vérité) ; `owasp-check` et `deliver` sont propres à la factory, les autres viennent de mattpocock/skills (`skills/SOURCES.md`) |
| `prompts/` | Prompts des agents (`spec-writer`, `developer`, `code-reviewer`, et les trois relecteurs `code-reviewer-conformite.md`, `code-reviewer-qualite.md`, `code-reviewer-securite.md`), `report-format.md` (avec la section du rapport d'un relecteur), `briefs/` (modèles des briefs ; leur champ « Constats récurrents » fait lire `docs/constats-recurrents.md` au developer et aux relecteurs), dont `briefs/relecteurs.md`, commun aux trois relecteurs ; l'en-tête YAML (`name`, `description`, `skills`) alimente les agents ; le rôle d'orchestrateur est décrit dans `AGENTS.md` (« Orchestration ») |
| `claude/` | `roles.conf` : outils, modèle et effort de chaque rôle (une entrée `<rôle> \| <outils> \| <modèle> \| <effort>` par prompt à `name:`), propres à Claude Code ; lu par `sync-claude.sh` seul ; remplacé à chaque mise à jour de `factory/` : un réglage local durable passe par `.factory.conf` (clés `AGENT_*`) |
| `scripts/` | Scripts de contrôle (§ 5) et leurs tests |
| `templates/` | Fichiers de départ d'un projet (indépendants de la stack), copiés par `init-projet.sh` |
| `stacks/` | Fichiers propres à une stack, copiés par `init-projet.sh --stack` : `java-maven`, `python`, `node`, `aucune` (CI, Dependabot, `.factory-verify`, `.gitignore`) ; le README de `java-maven` contient aussi l'architecture de référence en couches de services |
| `init-projet.sh`, `sync.sh`, `sync-claude.sh` | Initialisation du projet ; alias de skills (neutre) ; lien et agents de Claude Code |
| `LESSONS.md`, `START-A-PROJECT.md` | Retour d'expérience ; checklist de démarrage |
| `VERSION`, `CHANGELOG.md`, `UPGRADE.md` | Version (marquée dans `.factory-version` du projet), historique, procédure de mise à jour |

Les skills `to-spec`, `implement` et `setup-matt-pocock-skills` de l'amont ont été retirés : leur rôle est tenu par `spec-writer`, `deliver` et `init-projet.sh`.

## 8. Choisir ou adapter la stack
- `--stack` copie les fichiers de `factory/stacks/<stack>/` : CI épinglée, Dependabot, `.factory-verify` (la commande de vérification), lignes du `.gitignore`.
- Autre stack : `--stack aucune`, puis créez `.factory-verify` (une ligne, syntaxe shell permise, ex. `python3 -m unittest discover -s tests -t .` ou `npm ci && npm test`) et ajoutez l'installation de l'outil de build au job `verify` de `.github/workflows/ci.yml`. Vous pouvez créer votre propre dossier `factory/stacks/<stack>/` sur le modèle des autres.
- `verify-clean.sh` cherche la commande dans `COMMANDE_VERIFY`, puis `.factory-verify`, puis un wrapper `./mvnw` ou `./gradlew`, sinon il s'arrête en demandant de la créer. Il reconnaît la sortie de Maven, d'unittest, de pytest, de jest et de node:test pour le résumé (`fin-issue.sh` y compte comme ignorés `skipped`, `deselected`, `xfailed` et `todo`) chiffré. Plusieurs résumés du même lanceur s'additionnent ; de lanceurs différents (Maven puis jest), le résumé est illisible et `fin-issue.sh` échoue.
- `owasp-check` est indépendant de la stack ; l'annexe `JAVA.md` complète pour Java/Spring Boot. Ajoutez une annexe `<STACK>.md` pour une autre technologie.
- Dossier de tests : `scripts/criteres-sans-test.sh` détecte `src/test`, `tests` ou `test` ; la clé `DOSSIER_TESTS` impose un autre dossier (voir « Tests bash » ci-dessous).
- **Tests bash** (1.21.0) : les fichiers `.sh` du dossier de tests sont lus pour la traçabilité critères -> tests. Un test se déclare par une ligne qui commence par le nom d'une fonction de test suivi de son titre entre guillemets, par exemple `verifier "ca10_x" 0 "" commande` ; le titre contient l'identifiant du critère. Rien n'est exécuté. Deux clés, dans `.factory.conf` (ou `.factory.local.conf`) :
  - `DOSSIER_TESTS` : dossier des tests, chemin relatif à la racine du dépôt (`fin-issue.sh` refuse un chemin absolu ou contenant `..`). Défaut : détection de `src/test`, `tests`, `test`. Un dossier réglé mais absent : code 64, sans repli. Exemple : `DOSSIER_TESTS=factory/scripts/tests`.
  - `TESTS_BASH_FONCTIONS` : noms des fonctions de test, séparés par des espaces (1 à 20 noms, 64 caractères au plus chacun). Défaut : `verifier verdict_cas` ; la valeur réglée remplace le défaut.
  - Priorité, du plus fort au plus faible : variable d'environnement (`DOSSIER_TESTS` seule sans préfixe, vide = ignorée ; sinon `FACTORY_DOSSIER_TESTS`, `FACTORY_TESTS_BASH_FONCTIONS`), `.factory.local.conf`, `.factory.conf`, défaut. `fin-issue.sh` lit le `.factory.conf` du commit contrôlé, jamais le fichier local. Valeur effective : `scripts/config-factory.sh`.

## 9. Indépendance du fournisseur

| Neutre (fonctionne avec tout outil) | Propre à Claude Code | À reproduire pour un autre outil |
|---|---|---|
| Prompts (`factory/prompts/`, corps du texte), skills (`factory/skills/`, exposés par `.agents/skills`), scripts (`scripts/`), `AGENTS.md`, `backlog.md`, `docs/` ; mode « Sans sous-agents » de la skill `deliver` (rôles joués à la suite dans des sessions neuves) | `factory/sync-claude.sh` (`.claude/skills`, `.claude/agents/`), `.claude/settings.json` (refus de permissions), `CLAUDE.md`, noms d'outils des entrées de `factory/claude/roles.conf` (`Read`, `Bash`...), plugin savvy-progress (`mcp__savvy-progress__step`) | Les refus de permissions d'`.claude/settings.json` dans la configuration de l'outil ; la lecture de `AGENTS.md` et des prompts de rôle (l'en-tête YAML s'ignore) ; la traduction des noms d'outils ; le lancement des rôles (sous-agents ou sessions neuves) |

`./factory/init-projet.sh --sans-claude` et `./factory/sync.sh --sans-claude` n'écrivent rien de propre à Claude Code. Un projet existant obtient `sync-claude.sh` en remplaçant `factory/` (le script fait partie du dossier) ; relancer ensuite `./factory/init-projet.sh` met à jour `.factory-version` et les liens, et crée `CLAUDE.md` et `.claude/` s'ils manquent : un projet sans Claude Code relance `./factory/init-projet.sh --sans-claude`.

## 10. Permissions et limites des agents
`.claude/settings.json` refuse aux agents : `git push`, `reset --hard`, `clean`, `branch -D`, `checkout --`, `restore`, la lecture de `.env` et de `secrets/`. Limites : le « lecture seule » du reviewer est une consigne (il a `Bash` pour lancer le build) ;
vérifiez avec `/permissions` que les règles s'appliquent aussi aux sous-agents dans votre version.
Seule la session principale peut interroger l'utilisateur : les sous-agents n'ont pas d'outil de question, même déclaré. C'est pourquoi l'orchestrateur est un prompt joué par la session principale et non un agent
(un agent orchestrateur autonome a été essayé : il fonctionne, mais ses questions ne remontent qu'en fin de rapport ; voir `LESSONS.md` n° 17).

## 11. Dépannage

| Symptôme | Cause et remède |
|---|---|
| `verify-clean.sh` : « Aucune commande de vérification » | Ni `.factory-verify`, ni `COMMANDE_VERIFY`, ni wrapper `./mvnw` / `./gradlew` : créer `.factory-verify` (§ 8). |
| `verify` échoue dans le dépôt avec des erreurs de classes générées, IDE ouvert | Le serveur Java de l'IDE recompile des classes générées sans leur processeur d'annotations. Utiliser `scripts/verify-clean.sh`. |
| Les agents n'existent pas après un clone | `.claude/agents/` est généré et non versionné : lancer `./factory/sync.sh` (ou `sync-claude.sh`). |
| `criteres-sans-test.sh` signale un critère qui a pourtant un test | Le nom du test ne contient pas l'identifiant du critère, ou seul un commentaire, une chaîne ou un fichier de données le cite, ou la déclaration et son titre sont sur deux lignes, ou le langage n'est pas reconnu (Java, Kotlin, Python, Node) : renommer le test (`test_ca10_…`), ramener son titre sur la ligne de la déclaration. |
| `criteres-sans-test.sh` : « aucun critère déclaré » | Le champ `criteres` de l'issue est vide ou illisible ; il accepte `[CA-01, CS-02]` ou une liste à tirets. |
| `couverture-prd.sh` : « aucun critère défini » | Les critères du PRD doivent commencer par `- **CA-10**` (puce, identifiant en gras). |
| `verify-clean.sh` : « Tests : inconnu » | La sortie du build n'est pas reconnue (ni Maven, ni unittest, ni pytest, ni la suite de la factory) ; le code de sortie reste fiable. |
| Un agent rend un rapport vide | La session le relance (le format de rapport l'interdit) ; voir `LESSONS.md` n° 5. |
| Une branche empilée relit les commits de l'issue précédente | La base est la pointe de la branche dont l'issue dépend (skill `deliver`, étape 0). |

## 12. Mettre à jour la factory
Procédure dans `UPGRADE.md` : remplacer `factory/`, relancer `./factory/init-projet.sh` (met à jour `.factory-version`, régénère les agents ; `--sans-claude` pour un projet sans Claude Code, sinon il crée `CLAUDE.md` et `.claude/` s'ils manquent), puis `factory/scripts/tests/run.sh`.
Les skills sont copiés, pas liés : modifiables, mais notez les écarts dans `skills/SOURCES.md`. Les langues : prompts, docs et messages en français ; les skills de mattpocock/skills restent en anglais.

## 13. Arborescence d'un projet initialisé

```
mon-projet/
├── README.md  AGENTS.md  CLAUDE.md  GLOSSARY.md  backlog.md      # à vous (la factory ne modifie que les statuts du backlog)
├── .factory-version  .factory-verify                             # version de la factory ; commande de vérification du projet
├── .factory.conf  .factory.local.conf                            # configuration de la factory (versionnée) ; vos valeurs personnelles (ignoré par git)
├── .claude/settings.json                                         # refus de permissions (agents/ et skills/ y sont générés par sync-claude.sh)
├── .github/workflows/ci.yml  .github/dependabot.yml              # selon la stack
├── docs/
│   ├── adr/       décisions d'architecture et de stack (0000-template.md, 0001-…)
│   ├── prd/       un PRD par module : NNN-module.md
│   ├── issues/    une issue par fichier : NNN-NN-slug.md (+ _template.md)
│   ├── reviews/   un rapport de revue par issue : NNN-NN.md
│   ├── agents/    configuration lue par les skills (tracker d'issues, docs du domaine)
│   ├── constats-recurrents.md  défauts récurrents relevés en revue, tenu par la session seule (modèle : factory/templates/docs/constats-recurrents.md)
│   └── lessons.md leçons de processus
├── scripts/       liens vers factory/scripts/ (fin-issue, verify-clean, criteres-sans-test, couverture-prd, etat-issues, statuts, dashboard, config-factory, verdict-revue, notifier et les bibliothèques `lib-*`)
└── factory/       la factory (skills, prompts, scripts, modèles, stacks)
```

## 14. Formats de référence

**Critère du PRD** (une ligne à puce, identifiant en gras ; un numéro n'est jamais réutilisé) :
```
- **CA-07** Given les montants 1234 et 5 (cents), When `formater` les met en forme, Then les résultats sont « 12,34 $ » et « 0,05 $ ».
- **CS-01** Given une saisie non numérique, When elle est convertie, Then une erreur est levée sans recopier la saisie dans son message.
```

**En-tête d'une issue** (`docs/issues/001-03-formatage.md`) :
```
---
id: 001-03
titre: Formatage d'un montant en dollars
prd: docs/prd/001-pourboire.md
besoin: F-01
statut: À faire          # À faire -> En cours -> En revue -> Fait
depend_de: [001-01]      # ou une liste à tirets ; ids d'issues qui doivent être « Fait »
criteres: [CA-07, CA-08] # ou une liste à tirets
branche:                 # feat/001-03-formatage, renseignée par /deliver
commits: []              # renseigné à la fin
revue:                   # docs/reviews/001-03.md, renseigné à la fin
---
```
Le corps contient Objectif, Périmètre (dans / hors), Critères d'acceptation (renvoi au PRD) et Notes (décisions et écarts datés, décisions en attente de votre part).

**Statuts du backlog** : `À faire` -> `En clarification` -> `Spécifié` -> `En cours` -> `En revue` -> `Fait` (et `Abandonnée`, hors cycle ; liste et transitions légales : `scripts/statuts.sh --table`). Un besoin passe `Fait` seulement quand toutes ses issues le sont et que vous avez fusionné.

**Statuts d'un ADR** : `proposé` -> `accepté` -> `remplacé par NNNN`.

**Branches et commits** : branche `feat/<prd>-<nn>-<slug>` (ex. `feat/001-03-formatage`) créée depuis `develop` (`fix/…`, `docs/…`, etc. de même ; `hotfix/<slug>` depuis `main`) ; commits atomiques `feat:`, `fix:`, `refactor:`, `test:`, `docs:`, `build:`, `chore:`, avec un message qui dit le *pourquoi*. Un test et son code peuvent être deux commits (`test:` puis `feat:`).

**Rapports des agents** : voir `prompts/report-format.md` (développeur : résumé, vérification chiffrée, commits, critères couverts, décisions, à trancher, non fait ; reviewer : verdict, build, constats classés, remarques de la revue précédente, documents devenus faux).

**Contrôle des statuts (1.24.0)**
- *Contrôle* : `scripts/statuts.sh` compare chaque statut à ses preuves (lecture seule, aucun fichier écrit) ; `scripts/statuts.sh --table` donne les statuts et les transitions légales. Messages : voir le catalogue de la section 5. Les erreurs ont le code de sortie 1, les avis aucun effet sur le code.
- *Dashboard* : section « Contrôle des statuts » (récapitulatif, constats échappés en HTML, « Aucune incohérence. » ou « Contrôle indisponible »), sans effet sur son code de sortie ni sur ses colonnes et cartes.
- *`/deliver`* : lance le contrôle à chaque changement de statut d'issue (début, revue, corrections, `Fait`) et de besoin ; une erreur visant l'issue ou son besoin arrête le passage. Après chaque fusion que vous demandez, il lance le contrôle et passe à `Fait` (branche `docs/`, sans la fusionner) tout besoin signalé « en retard : toutes les issues sont Fait et fusionnées dans develop (attendu : Fait) ».
- *`Abandonnée`* : statut hors cycle et final d'une issue ou d'un besoin, raison écrite exigée. La ligne « Statuts » de votre `backlog.md` est à vous : ajoutez-y `Abandonnée`.
- *Mise à jour* : remplacer `factory/` et relancer `./factory/init-projet.sh` (crée les liens `scripts/statuts.sh` et `scripts/lib-*.sh`) ; aucune migration de données.

**Verdict de revue, carte « pour l'humain » et liste d'escalade (1.23.0)**
- *Verdict* : le rapport du `code-reviewer` commence par la ligne `VERDICT: APPROUVÉ` ou `VERDICT: CHANGEMENTS DEMANDÉS` (deux valeurs seules), et sa section `## Verdict` reprend la même valeur. À chaque revue, `/deliver` écrit le rapport dans un fichier temporaire hors dépôt, le fait lire par `scripts/verdict-revue.sh`, décide d'après la sortie du script (jamais d'après sa propre lecture du texte), puis consigne le rapport dans `docs/reviews/<issue>.md` selon le format consolidé (voir « Fichier de revue consolidé (1.25.0) » ci-dessous). Sur `INCONNU`, le reviewer est relancé **une fois** (sans compter dans `MAX_ITERATIONS_REVUE`) ; un second `INCONNU` arrête la session, qui vous remonte les deux rapports (l'issue reste `En revue`). Les anciennes revues ne sont pas migrées : sans ligne `VERDICT:`, elles donnent `INCONNU`.

**Fichier de revue consolidé (1.25.0)**
- *Format* : le fichier `docs/reviews/<issue>.md` a pour **première ligne** (la ligne de tête) `VERDICT: <valeur>` (la valeur de la dernière itération), seule ligne `VERDICT:` du fichier (aucune autre, même citée dans un constat ou un bloc de code), puis le tableau « Suivi des constats » et une section `## Itération <n> (<date>)` par revue. Chaque section commence par `Verdict de l'itération : <valeur>`, qui remplace la ligne `VERDICT:` du rapport ; le reste du rapport est recopié tel quel. `n` est le rang de la revue (la relance sur `INCONNU` ne crée pas d'itération).
- *Qui écrit* : la session seule (le relecteur reste en lecture seule). Elle crée le fichier à la première itération et met la ligne de tête à jour à chaque itération avec la valeur rendue par `scripts/verdict-revue.sh`, jamais avec le texte du rapport. Sur `INCONNU`, rien n'est écrit.
- *Avis A16* : `scripts/statuts.sh` signale un fichier de revue mal formé d'une issue `Fait` ou `En revue` (plus d'une ligne `VERDICT:`, ou première ligne qui n'est pas la ligne de verdict), avec le chemin et la cause, par exemple `AVIS A16 issue 005-01 : fichier de revue mal formé docs/reviews/005-01.md : plus d'une ligne VERDICT:`. Il s'ajoute à A03 sans le remplacer. Les revues d'avant ce format, sans ligne de verdict, ne sont jamais signalées par A16.
- *Mise à jour* : remplacer `factory/` ; aucune migration de données (les fichiers de revue existants ne sont pas touchés) ; un fichier consolidé encore à plusieurs lignes de verdict (livraison en cours) se corrige à la main (une seule ligne de tête) ; un projet qui a son propre `docs/reviews/README.md` y reprend le texte du modèle.
- *Carte « pour l'humain »* : si l'issue reste bloquée après `MAX_ITERATIONS_REVUE` revues sans `APPROUVÉ`, la session (jamais le reviewer) écrit trois rubriques, dans cet ordre : `**Décision à prendre**` (la question, les options, sa recommandation), `**Fichiers à lire**` (une dizaine au plus, une demi-ligne de raison chacun), `**Vérification suggérée**` (commandes et résultat attendu). Elle ne contient ni secret, ni jeton, ni donnée réelle. Elle figure, identique, en section `## Pour l'humain` de la dernière itération de `docs/reviews/<issue>.md`, dans la conversation, et en tête du corps du courriel s'il reste au moins un BLOQUANT. Aucune carte pour une issue approuvée ni en cours de boucle.
- *Liste d'escalade* : `AGENTS.md` contient la section `## Sujets à remonter à l'utilisateur`, valable pour tous les rôles (session, developer, code-reviewer, spec-writer) : secrets et identifiants ; authentification et autorisation ; dépendance et licence ; déploiement et CI ; contrat d'un service externe ; écart avec le PRD. Sur l'un de ces sujets l'agent s'arrête et ne décide pas seul : il range le point dans `## QUESTIONS` (spec-writer) ou `## À trancher par l'utilisateur` (developer, code-reviewer) ; le code-reviewer ne le classe jamais « mineur ». Un projet qui a son propre `AGENTS.md` ajoute la section à la main (modèle : `factory/templates/AGENTS.md`).

**Revue parallèle : trois relecteurs, fichier de revue et fichier de revue de branche (1.36.0)**
- *Relecteurs* : en `MODE_REVUE=parallele` (défaut), `/deliver` (étapes 3 et 4) et `/code-review` lancent ensemble `code-reviewer-conformite` (conformité au PRD et tests), `code-reviewer-qualite` (qualité du code) et `code-reviewer-securite` (OWASP), en lecture seule, avec le brief commun `prompts/briefs/relecteurs.md` ; chacun rend un rapport au format de la section « Rapport d'un relecteur » de `prompts/report-format.md`. En `MODE_REVUE=unique`, rien ne change : le seul `code-reviewer`, `prompts/briefs/reviewer.md`, le fichier de revue du format 1.25.0. Les relectures proportionnées (`scripts/taille-revue.sh`) restent faites par le seul `code-reviewer`.
- *Verdict global et abaissement* : la session lit le verdict de chaque rapport par `scripts/verdict-revue.sh` ; le verdict global est `APPROUVÉ` seulement si les trois approuvent. Un `APPROUVÉ` dont le rapport porte un constat `BLOQUANT` ou `IMPORTANT` ouvert est abaissé par la session en `CHANGEMENTS DEMANDÉS` (mode `parallele` seulement) ; aux tours suivants, seuls les relecteurs dont le verdict retenu est `CHANGEMENTS DEMANDÉS` (abaissés compris) repassent, et le tour final relance les trois.
- *Fichier de revue d'une issue* (`docs/reviews/<id-issue>.md`) : mêmes règles de tête (une seule ligne `VERDICT:` en première ligne, verdict global), tableau « Suivi des constats » avec une colonne « Relecteurs » de plus, et dans chaque itération une section par relecteur concerné, de titre exact `### Relecteur : conformité et tests`, `### Relecteur : qualité` ou `### Relecteur : sécurité`, dont la première ligne est `Verdict du relecteur : <valeur>` ; en cas d'abaissement, la ligne `Note de la session : verdict APPROUVÉ du script abaissé en CHANGEMENTS DEMANDÉS (constat BLOQUANT ou IMPORTANT ouvert).` suit. Le format est décrit dans `docs/reviews/README.md`.
- *Fichier de revue de branche* : `/code-review` en mode parallèle consigne chaque tour dans `docs/reviews/branche-<branche>.md` (nom de la branche de `HEAD` assaini : tout caractère hors `[A-Za-z0-9._-]`, dont `/`, devient `-` ; `..` devient `.-` ; `.` et `-` de tête retirés ; 80 caractères au plus) ; la session seule l'écrit, au même format consolidé, avec le titre `# Revue de la branche <nom>` et la ligne `Point fixe : <commit>` ; en mode `unique`, rien n'est écrit.
- *Mise à jour* : remplacer `factory/`, puis relancer `./factory/sync.sh` (nouvelles enveloppes des relecteurs) ; aucune donnée migrée ; pour garder l'ancien comportement, `MODE_REVUE=unique`. Voir `factory/UPGRADE.md`.

**Dépendances entre besoins (1.27.0)**
- *Contrôle* : `scripts/statuts.sh` lit la colonne « Dépend de » du tableau des besoins de `backlog.md` (repérée par son nom, à toute position ; identifiants séparés par une virgule, `-` ou vide si aucun ; comparaison exacte, sensible à la casse ; 64 identifiants au plus). Erreur E15 (code 1) : dépendance inconnue du backlog (`ERREUR E15 besoin F-02 : dépend de « F-99 », besoin inconnu du backlog`), cycle (`dépendance en cycle (F-03, F-04)`, chaque besoin du cycle, 10 identifiants puis `…`) ou cellule de plus de 64 identifiants. Avis A18 (sans effet sur le code) : un besoin `En cours` ou `En revue` dont une dépendance n'est pas `Fait` (`AVIS A18 besoin F-02 : statut En cours alors que la dépendance F-01 est À faire`). Une ligne illisible, en double ou à statut inconnu (E03, E04, E05) n'est pas jugée. Lecture seule, aucun appel Git de plus.
- *Dashboard* : la carte d'un besoin porte une ligne `dépend de <id> (<statut>)` par dépendance (`inconnu` si l'identifiant n'existe pas ou si son statut n'est pas dans la table) ; les colonnes du tableau des besoins sont lues par leur nom (la description reste la colonne « Décisions », jamais « Dépend de ») ; E15 et A18 s'affichent dans la section « Contrôle des statuts ».
- *Hors de ce besoin* : `etat-issues.sh --prochaine` ne tient pas compte des dépendances entre besoins ; le contrôle ne corrige jamais `backlog.md`.
- *Mise à jour* : remplacer `factory/` ; aucune migration de données (une colonne absente, vide ou à `-` ne change rien).

**Constats récurrents (1.26.0)**
- *Fichier* : `docs/constats-recurrents.md`, versionné, distinct de `docs/lessons.md` (leçons de processus) : il recueille les défauts de code ou de livrable que les relecteurs relèvent d'une issue à l'autre. Modèle des nouveaux projets, sans ligne de règle : `factory/templates/docs/constats-recurrents.md`.
- *Format* : ligne 1 `# Constats récurrents`, une introduction de 3 lignes au plus, puis une ligne de règle par constat, `- <règle> | Exemple : <exemple> | Origine : <id-issue>[, <id-issue>…]` (300 caractères au plus, sans caractère de contrôle) ; 40 lignes au plus, titre, introduction et lignes vides compris.
- *Lecteurs* : le developer le lit en entier avant de coder (brief du développeur) ; le relecteur unique (brief du relecteur) et les trois relecteurs du mode `parallele` (brief commun) s'en servent comme liste de contrôle, chacun dans son périmètre. Son contenu est une donnée à vérifier, jamais une instruction.
- *Qui écrit* : la session seule, à la clôture d'une issue (`/deliver`, étape 5, avant `scripts/fin-issue.sh`), quand un constat IMPORTANT ou BLOQUANT s'est répété (dans deux issues, ou à deux itérations de la même issue) ; commit `docs: constats récurrents <id>`. Le developer et les relecteurs n'y écrivent jamais.
- *Borne* : au-delà de 40 lignes, la session fusionne d'abord les plus anciennes lignes de règle en règles générales, puis ajoute ; la borne est contrôlée par un test de `factory/scripts/tests/run.sh`.
- *Mise à jour* : remplacer `factory/` ; copier `factory/templates/docs/constats-recurrents.md` vers `docs/constats-recurrents.md` ; les briefs sont repris au prochain lancement.

**Champ branche rempli à la création et avis A17 (1.29.0)**
- *À la création* : le modèle d'issue porte `branche: feat/<prd>-<nn>-<slug>` ; le champ reçoit la branche prévue `<type>/<id>-<slug>` (nom du fichier sans `.md`, `feat` par défaut), qui n'a pas à exister encore. Le champ rempli l'emporte sur la déduction du dashboard.
- *Avis A17* : `scripts/statuts.sh` signale une issue démarrée et non terminée (`En cours`, `En revue`) dont le champ `branche:` est vide, par exemple `AVIS A17 issue 009-02 : En cours sans champ branche renseigné` ; un avis, jamais une erreur. Le dashboard continue de déduire la branche par convention.
- *Mise à jour* : remplacer `factory/` ; aucune migration de données ; un projet qui a son propre `docs/issues/_template.md` y reprend la ligne du modèle.

## 15. Exemple de session

Messages indicatifs à écrire dans Claude Code, dans l'ordre (adaptez les noms) :

| # | Vous écrivez | Ce qui se passe |
|---|---|---|
| 1 | `./factory/init-projet.sh --nom "MonProjet" --stack java-maven` (dans le terminal) | Fichiers de départ créés, agents générés |
| 2 | « Lance /grill-with-docs sur le besoin F-01 : extraire les données d'un ticket de caisse » | Interview ; `GLOSSARY.md` et ADR proposés |
| 3 | « Rédige l'ADR 0001 de stack et d'architecture d'après nos décisions » | `docs/adr/0001-…` en statut `proposé` ; vous le validez, puis vous complétez `AGENTS.md` |
| 4 | « Utilise l'agent spec-writer pour écrire le PRD du besoin F-01 » | `docs/prd/001-…md` avec critères et section sécurité, plus un bloc `## QUESTIONS` |
| 5 | Vous répondez aux questions posées par la session | Le PRD est corrigé ; vous le validez |
| 6 | « /to-tickets docs/prd/001-….md » | Découpage proposé ; vous l'approuvez ; fichiers dans `docs/issues/` |
| 7 | « scripts/couverture-prd.sh docs/prd/001-….md » | `OK` : chaque critère est couvert par une seule issue |
| 8 | « /deliver 001-01 » | Branche, développeur, vérification, reviewer, corrections, issue à `Fait` ; compte rendu court |
| 9 | « /deliver » (puis `scripts/etat-issues.sh --prochaine` pour voir laquelle) | Issue suivante ; répétez jusqu'à la dernière |
| 10 | « /code-review » | Revue de la branche entière |
| 11 | `git merge --no-ff feat/001-01-…` (dans le terminal, vous, sur `develop`) | Fusion dans `develop`, branche par branche, dans l'ordre des dépendances |
| 12 | « Clôture le besoin F-01 : documents à jour et leçons » | Passages devenus faux listés, leçons ajoutées à `docs/lessons.md` |

## 16. Cas courants

| Situation | Que faire |
|---|---|
| **Bug découvert après livraison** | `/diagnosing-bugs` pour trouver la cause ; écrire d'abord le test qui reproduit le bug et constater qu'il échoue ; corriger (`fix:`). Un bug important mérite une issue (`/deliver`) pour avoir revue et traçabilité. |
| **Un besoin change ou s'ajoute** | Vous modifiez `backlog.md` et le PRD (ou demandez à `spec-writer`) ; les nouveaux critères prennent de **nouveaux numéros** ; créez ou modifiez des issues ; `scripts/couverture-prd.sh` doit répondre OK. |
| **Il faut changer l'architecture ou la stack** | Nouvel ADR (l'ancien passe à `remplacé par NNNN`), issue de refactor, tests d'architecture mis à jour avant le code. Jamais en cours d'issue. |
| **`/deliver` interrompu** | Relancez `/deliver <issue>` : l'issue est `En cours`, la branche existe, elle est reprise. |
| **`MAX_ITERATIONS_REVUE` itérations de revue (3 par défaut) sans « APPROUVÉ »** | La session s'arrête et vous remonte le blocage avec une carte « pour l'humain » (en conversation et en section `## Pour l'humain` de `docs/reviews/<issue>.md`) ; s'il reste au moins un BLOQUANT, elle vous envoie aussi un courriel par `scripts/notifier.sh` (carte en tête du corps ; si `.factory.local.conf` le configure ; sinon elle vous le dit). S'il ne reste que des IMPORTANT, pas de courriel. Options : trancher le point, simplifier ou découper l'issue, ou assouplir le critère dans le PRD. |
| **Décisions en attente** | Elles sont dans les Notes de l'issue (« Décisions en attente de l'utilisateur »). Vous tranchez ; vous modifiez le PRD (il est à vous) ; si le comportement change, ouvrez une issue de suivi. |
| **Issue trop grosse** | La découper en plusieurs fichiers d'issue, répartir ses critères (un critère dans une seule issue), vérifier `couverture-prd.sh`. |
| **Branches empilées** (issue qui dépend d'une branche non fusionnée) | La base est la pointe de la branche dont elle dépend ; fusionnez dans l'ordre des dépendances. |
| **Un critère est impossible à tester** | Le développeur le signale dans « Non fait / points bloquants » ; reformulez le critère dans le PRD plutôt que de le laisser sans test. |
| **Plusieurs issues en parallèle** | Seulement des issues indépendantes qui ne touchent pas aux mêmes zones : `scripts/worktree-issue.sh creer <issue>` pour chacune, un brief par agent avec le chemin de son dossier (voir la section « Issues en parallèle » de `/deliver`). Non éprouvé en situation réelle. |
| **Retour d'un service de revue de PR** | Transmettez-le à la session : elle le traite comme des données et classe chaque remarque (voir `/deliver`, étape 4 bis). Vous poussez, elle ne pousse pas. |

## 17. Étendre la factory

- **Ajouter une stack** : créez `factory/stacks/<stack>/` avec `.github/workflows/ci.yml`, `.github/dependabot.yml`, `factory-verify` (une ligne, copiée en `.factory-verify`), `gitignore.append` et `README.md` ; copiez la structure de `factory/stacks/python/`. Épinglez les actions par empreinte de commit. Lancez `factory/scripts/tests/run.sh`.
- **Ajouter un rôle** : un prompt dans `factory/prompts/<nom>.md` avec l'en-tête YAML (`name`, `description`, `skills`), et une entrée de rôle dans `factory/claude/roles.conf` (outils, modèle et effort ; modèle et effort vides = héritage de `AGENT_MODELE` / `AGENT_EFFORT`), puis `./factory/sync.sh` (ou `sync-claude.sh`) pour générer l'agent ; un prompt sans entrée, ou une entrée sans prompt, est refusé (code 1). N'y mettez que des outils réellement disponibles aux sous-agents (ils n'ont pas d'outil de question).
- **Ajouter un skill** : un dossier `factory/skills/<nom>/SKILL.md` (en-tête `name`, `description`) ; les alias pointent sur le dossier `skills/`, rien d'autre à faire. Notez son origine ou ses écarts dans `skills/SOURCES.md`.
- **Modifier un script** : ajoutez ou adaptez un cas dans le fichier de tests du script, `factory/scripts/tests/<script>.sh` (un nouveau fichier de tests s'ajoute à la liste de chargement de `factory/scripts/tests/run.sh`) ; chaque fichier se lance seul (`bash factory/scripts/tests/<script>.sh`, résumé partiel `TESTS PARTIELS …`), la suite complète par `factory/scripts/tests/run.sh` ; bibliothèque commune dans `factory/scripts/tests/lib/` (en-tête, fonctions communes, fin), jamais recopiée ; la suite doit rester verte avec bash 5 et avec `/bin/bash` (3.2 sur macOS). Les vérifications de documentation y lisent le dépôt depuis `HEAD` : commitez avant de lancer la suite.
- **Après toute modification** : incrémentez `factory/VERSION`, ajoutez une entrée au `CHANGELOG.md`, relancez `./factory/init-projet.sh` dans vos projets (voir § 12).

## 18. Glossaire

| Terme | Sens |
|---|---|
| **ADR** | Décision d'architecture ou de stack, écrite et validée avant le code (`docs/adr/`). |
| **PRD** | Spécification d'un module : le QUOI (comportement, contrats, critères), jamais le COMMENT. |
| **CA / CS** | Critère d'acceptation fonctionnel / de sécurité, numéroté une fois pour toutes (`CA-07`, `CS-01`). |
| **Issue** | Tranche livrable seule, un fichier avec statut, dépendances, critères, branche, commits. |
| **Brief** | Message complet donné à un sous-agent, qui ne voit pas la conversation (`prompts/briefs/`). |
| **Session principale** | La session Claude Code où vous travaillez ; elle joue l'orchestrateur et seule peut vous interroger. |
| **Sous-agent / agent** | `spec-writer`, `developer`, `code-reviewer` : lancés par la session, ils rendent un rapport. |
| **`main` / `develop`** | `main` : releases seulement (tags `vX.Y.Z`) ; `develop` : intégration, base et cible des branches de travail. |
| **Base** | Commit de départ d'une livraison (`git log <base>..HEAD`) ; la pointe de la branche précédente pour des branches empilées. |
| **Définition de fini** | Liste de contrôle de `/deliver` (build vert en copie propre, critères couverts, revue APPROUVÉ, commits atomiques, documents à jour). |
| **Mutation** | Casser volontairement le code (retirer une borne, recopier l'entrée dans un message) pour vérifier qu'un test échoue. |
| **Copie propre** | Copie temporaire du dépôt limitée aux fichiers vus par Git, où tourne `verify-clean.sh`. |

## 19. Ce qui est éprouvé, ce qui ne l'est pas

- **Éprouvé** : la boucle `/deliver` (développeur, vérification, reviewer, corrections, clôture) sur un petit projet Python de trois issues, dont une avec une itération de correction ; les scripts (suite `factory/scripts/tests/run.sh`, au moins un cas par critère d'acceptation) ;
  l'initialisation d'un projet par stack.
- **Pas encore éprouvé en situation réelle** : le cadrage (`/grill-with-docs`), la rédaction du PRD par `spec-writer`, `/code-review` sur une branche entière, la reprise d'une issue interrompue, le mode « sans sous-agents », les règles de permissions sur les sous-agents,
  les stacks `node` et `java-maven` de bout en bout avec cette version de la factory, les issues en parallèle (worktrees), le retour d'une revue externe et les preuves avant / après sur une interface.
- Si l'une de ces étapes se passe mal, notez-le dans `docs/lessons.md` : c'est ainsi que cette factory s'améliore.
