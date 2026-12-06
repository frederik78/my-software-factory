# My Software Factory

**My Software Factory** est une chaîne de fabrication logicielle pilotée par des agents d'IA. Elle mène un besoin de l'idée jusqu'au code fusionné : cadrage avec vous, spécification, découpage en issues, développement en TDD, revue de code et de sécurité (OWASP), vérification, puis fusion par vous. Chaque étape laisse une preuve et passe des garde-fous automatiques.

Elle tient tout entière dans un dossier, [`factory/`](factory/), que l'on copie dans n'importe quel projet. Tout est écrit en Markdown et en bash, sans dépendance ni service externe.

**La factory est agnostique** :
- **de la stack** : elle pilote un projet dans n'importe quel langage. Des modèles sont fournis pour Java (Maven), Python et Node, et un squelette neutre (`aucune`) sert pour tout le reste : il suffit d'indiquer la commande de vérification dans `.factory-verify` ;
- **de l'outil d'IA et du fournisseur** : les règles (`AGENTS.md`, standard ouvert), les prompts des rôles, les skills, les scripts et les documents sont lisibles par tout agent de code (Claude Code, Codex, Cursor, Copilot…). Seule une fine couche est propre à Claude Code (`CLAUDE.md`, `.claude/`, `factory/sync-claude.sh`), et l'option `--sans-claude` l'omet ;
- **de l'éditeur** : rien ne dépend d'un IDE ; les vérifications tournent dans une copie propre du dépôt (`verify-clean.sh`).

**Ce dépôt développe la factory avec la factory elle-même.** Chaque amélioration (dashboard, contrôle des statuts, revue parallèle, garde-fous des tests…) est un besoin du [`backlog.md`](backlog.md), spécifié dans un PRD et livré issue par issue par les agents. Le projet est à la fois l'outil et son premier terrain d'essai.

- **Pour qui** : un développeur ou un responsable technique qui veut confier le développement à des agents d'IA sans perdre le contrôle. Il décide du quoi, valide les étapes clés et fusionne ; les agents font le reste et prouvent ce qu'ils affirment.
- **Version de la factory** : [`factory/VERSION`](factory/VERSION) (historique : [`factory/CHANGELOG.md`](factory/CHANGELOG.md) ; montée de version : [`factory/UPGRADE.md`](factory/UPGRADE.md)).

## Principes

| Principe | En pratique |
|---|---|
| **Vous gardez la main** | Vous cadrez, validez l'architecture (ADR) et la spécification (PRD), tranchez les questions, fusionnez dans `main`, taguez et poussez. Seule la session principale vous interroge ; les agents ne poussent ni ne fusionnent jamais. |
| **Prouver, pas affirmer** | Chaque livraison montre un avant / après : test qui échoue puis réussit, chiffres mesurés. Les garde-fous sont éprouvés par mutation : on casse le code exprès, un test doit échouer. |
| **Traçabilité** | Chaque critère d'acceptation (`CA-xx`, `CS-xx` pour la sécurité) est couvert par une seule issue et par au moins un test qui porte son identifiant. Des scripts le vérifient. |
| **Ne jamais croire un rapport** | La session recoupe chaque rapport d'agent avec le dépôt (`git log`, `git status`, suite de tests) avant d'avancer. |
| **Isolation** | Une issue = une branche + un dossier de travail (`git worktree`) ; personne ne travaille sur `main` ni sur `develop`. |
| **Sécurité d'abord** | Checklist OWASP Top 10 à chaque rôle ; toute vulnérabilité avérée est bloquante. |
| **Indépendance du fournisseur** | Prompts, skills, scripts et documents sont neutres ; seul ce qui touche à Claude Code (`CLAUDE.md`, `.claude/`, `factory/sync-claude.sh`) lui est propre. |

## Comment ça marche

```
idée -> cadrage (/grill-with-docs) -> ADR -> PRD (agent spec-writer) -> issues (/to-tickets)
     -> pour chaque issue : /deliver  (developer TDD <-> relecteurs, contrôles de la session)
     -> fin-issue.sh (FIN-ISSUE OK) -> fusion dans develop -> clôture (statuts, documents à jour, leçons)
```

| Qui | Fait | Ne fait jamais |
|---|---|---|
| **Vous** | Cadrage, validation de l'ADR et du PRD, décisions de fond, fusion dans `main`, tags de release, push | |
| **Session principale** (l'orchestrateur) | Lance les agents, recoupe leurs rapports, consigne les verdicts et les statuts, lance les vérifications, relaie les questions, fusionne dans `develop` une issue approuvée dont `fin-issue.sh` rend `FIN-ISSUE OK` (décision D-86) | Coder, pousser, fusionner dans `main` |
| **`spec-writer`** | Rédige le PRD : comportement, contrats, critères, sécurité | Coder, vous interroger directement |
| **`developer`** | Code en TDD, commits atomiques, rapport avec preuve | Pousser, fusionner, toucher aux statuts |
| **Relecteurs** | Relisent en lecture seule : un `code-reviewer` unique, ou trois en parallèle (conformité et tests, qualité, sécurité) | Modifier le code |

Une issue suit le cycle **À faire → En cours → En revue → Fait**, avec un nombre limité d’itérations de corrections (`MAX_ITERATIONS_REVUE`, 3 par défaut) ; au-delà, la décision vous revient. Un besoin suit son propre cycle, de la clarification à « Fait ». Les transitions légales sont définies une seule fois, dans [`factory/scripts/statuts.table`](factory/scripts/statuts.table), et illustrées dans [`factory/README.md`](factory/README.md) (« Machines à états des statuts »).

## Démarrage rapide

**Premier besoin, pas à pas** (détail : [`factory/README.md`](factory/README.md), sections 3 à 5 et exemple de session en section 15) :
1. **Projet neuf** : copier `factory/` dans votre dépôt, puis `./factory/init-projet.sh --nom "Mon projet" --stack java-maven` (ou `python`, `node`, `aucune`) ; il crée `backlog.md`, `AGENTS.md`, `GLOSSARY.md` et `docs/` sans rien écraser. **Dépôt déjà initialisé** : `./factory/sync.sh` (une fois par clone). Dans les deux cas, ouvrir ensuite le projet dans Claude Code.
2. Ajouter votre idée dans [`backlog.md`](backlog.md), puis la cadrer : `/grill-with-docs` pose les questions, vous répondez ; une décision structurante donne un ADR à valider avant tout code.
3. Faire écrire le PRD (agent `spec-writer`), le relire et le valider ; les questions éventuelles vous sont relayées par la session.
4. Découper en issues avec `/to-tickets`, puis `scripts/couverture-prd.sh <prd>` doit rendre `OK`.
5. Livrer chaque issue avec `/deliver <issue>` : développeur en TDD, relecteurs, corrections, puis `scripts/fin-issue.sh` ; la session fusionne dans `develop` quand la revue est APPROUVÉ et que `FIN-ISSUE OK` est rendu.
6. Suivre l'avancement avec `scripts/dashboard.sh --boucle 30` ; fusionner `develop` dans `main` et tagger la release reste votre décision (`scripts/release-en-attente.sh` rappelle ce qui attend).

**Commandes utiles**

- **Prérequis** : Git, bash (le bash 3.2 de macOS suffit), rsync ; Claude Code pour les agents et les skills.
- **Après un clone** : `./factory/sync.sh` recrée les alias de skills et les agents de Claude Code (générés, non versionnés).
- **Tests de la factory** : `factory/scripts/tests/run.sh` (plus de 5 500 vérifications, de 15 à 30 minutes selon la machine ; une seule suite à la fois, certains tests sont chronométrés ; en cours de développement, `--touchees <base>` ou `--section <texte>` n'en lancent qu'une partie).
- **Vérification complète** : `scripts/verify-clean.sh` lance la même suite dans une copie propre du dépôt, hors IDE ; c'est ce que lance la CI.
- **Voir l'état du projet** : `scripts/dashboard.sh --boucle 30` produit `dashboard.html` (besoins et issues par statut, contrôle des statuts, agents actifs, signaux Git des worktrees) et le tient à jour.
- **Contrôler les statuts** : `scripts/statuts.sh` (lecture seule ; code 1 s'il trouve une erreur).
- **Démarrer un autre projet avec la factory** : copier `factory/`, puis `./factory/init-projet.sh --nom "Mon projet" --stack python` (ou `node`, `java-maven`, `aucune`) ; voir [`factory/START-A-PROJECT.md`](factory/START-A-PROJECT.md).

## Les outils de la factory

| Script (`scripts/`) | Rôle |
|---|---|
| `worktree-issue.sh` | Crée, liste ou nettoie le dossier de travail d'une issue |
| `fin-issue.sh <issue>` | Contrôle de fin d'issue : arbre propre, suite dans une copie propre, chaque critère testé, aucun test ignoré ; dernière ligne `FIN-ISSUE OK …` ou `FIN-ISSUE ECHEC : …` |
| `verify-clean.sh` | Suite complète dans une copie propre du dépôt |
| `criteres-sans-test.sh <issue>` | Critères d'une issue qu'aucun test ne nomme |
| `couverture-prd.sh <prd>` | Chaque critère du PRD couvert par exactement une issue |
| `consigner.sh <étape> …` | Consigne une étape de livraison (démarrage, revue, clôture, transition d'un besoin, décision) en un seul commit, après contrôle par `statuts.sh` |
| `taille-revue.sh <base>` | Classe la plage `<base>..HEAD` en revue réduite (un relecteur) ou complète (trois) |
| `controle-fusion.sh` | Refuse une fusion dans `develop` qui ajoute une erreur de statut (appelé par les hooks Git) |
| `release-en-attente.sh` | Rappelle la fusion dans `main` et le tag quand la version de `develop` n'a pas de tag local |
| `maj-skills.sh` | Compare `factory/skills/` à la source amont (lecture seule) |
| `statuts.sh [--table]` | Cohérence des statuts des besoins et des issues (erreurs E01 à E15, avis A01 à A19) |
| `etat-issues.sh [--prochaine]` | État des issues et prochaine issue démarrable |
| `dashboard.sh` | Dashboard HTML statique |
| `verdict-revue.sh` | Lecture stricte du verdict d'une revue |
| `config-factory.sh` | Configuration effective (`.factory.conf`, `.factory.local.conf`, variables `FACTORY_*`) |
| `notifier.sh` | Courriel quand une issue reste bloquée en revue |

Les skills (`/deliver`, `/code-review`, `/grill-with-docs`, `/to-tickets`, `owasp-check`…) sont dans [`factory/skills/`](factory/skills/), les prompts des agents dans [`factory/prompts/`](factory/prompts/).

## Où en est le projet

Les besoins, leurs priorités (P1 à P3), leurs statuts et les décisions prises avec l'utilisateur (`D-xx`) sont dans [`backlog.md`](backlog.md). Chaque besoin spécifié a son PRD dans [`docs/prd/`](docs/prd/) :

| PRD | Sujet |
|---|---|
| 001, 005 | Verdict de revue lu strictement, format de revue consolidé |
| 002 | Critères couverts par des tests bash |
| 003, 008, 016, 017 | Dashboard à jour, rafraîchi en boucle, kanban de pilotage, style néon |
| 004, 011 | Machines à états des statuts, dépendances entre besoins |
| 006 | Revue parallèle par trois relecteurs |
| 007 | Champ `branche:` renseigné dans les issues |
| 009 | Règles de l'orchestrateur écrites dans la factory |
| 010 | Recueil des constats récurrents des relecteurs |
| 012 | Échecs de tests identifiables |
| 013 | Coût des livraisons (moins de tokens et de temps) |
| 014 | Garde-fou : un test n'écrit jamais hors de son dossier temporaire |
| 015 | Orchestrateur proactif |
| 018 | Fusion refusée si elle ajoute une erreur de statut |
| 019 | Rappel de release : fusion dans `main` et tag |
| 020 | Paramètres de configuration en anglais, commande de migration |
| 021 | Procédures de `/deliver` en scripts |
| 022 | Suite de tests découpée en un fichier par script |

L'avancement détaillé se lit dans `dashboard.html` ou par `scripts/etat-issues.sh`.

## Où trouver quoi

| Besoin | Fichier |
|---|---|
| Règles du projet, commandes, orchestration (source de vérité pour tout agent) | [`AGENTS.md`](AGENTS.md) |
| Guide complet de la factory : cycle, scripts, configuration, dépannage, formats | [`factory/README.md`](factory/README.md) |
| Besoins, priorités, statuts, décisions | [`backlog.md`](backlog.md) |
| Vocabulaire du métier | [`GLOSSARY.md`](GLOSSARY.md) |
| Décisions d'architecture (ADR) | [`docs/adr/`](docs/adr/) |
| Spécifications (PRD) | [`docs/prd/`](docs/prd/) |
| Issues : statut, dépendances, commits | [`docs/issues/`](docs/issues/) |
| Revues de code archivées | [`docs/reviews/`](docs/reviews/) |
| Constats récurrents des relecteurs (10 règles au plus) | [`docs/constats-recurrents.md`](docs/constats-recurrents.md) |
| Leçons du projet / de la factory | [`docs/lessons.md`](docs/lessons.md), [`factory/LESSONS.md`](factory/LESSONS.md) |
| Configuration (limite des revues, mode de revue, autorisations de l'orchestrateur, modèles des agents) | [`.factory.conf`](.factory.conf) ; réglages locaux non versionnés dans `.factory.local.conf` |

## Contribuer

- **Branches** : `main` ne reçoit que les releases (tags `vX.Y.Z`) ; `develop` est la branche d'intégration. Toute branche de travail (`feat/<prd>-<nn>-<slug>`, `fix/…`, `docs/…`) part de `develop` et y revient, fusionnée avec `git merge --no-ff` par la session sous les conditions de D-86 (revue APPROUVÉ et `FIN-ISSUE OK`), jamais dans `main`.
- **TDD obligatoire** : un test qui échoue avant tout code ; le nom de chaque test contient l'identifiant du critère couvert (`ca10_…`, `cs07_…`).
- **Commits** : atomiques, au format conventionnel (`feat:`, `fix:`, `test:`, `docs:`, `build:`, `refactor:`).
- **Interdit aux agents** : pousser, fusionner dans `main`, réécrire l'historique, lire les secrets (appliqué par `.claude/settings.json`).

Détail dans [`AGENTS.md`](AGENTS.md).
