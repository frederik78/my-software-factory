# My Software Factory

Une chaîne de fabrication logicielle pilotée par des agents d'IA, qui mène un besoin de l'idée au code fusionné, pour un développeur ou un responsable technique qui veut déléguer le développement sans perdre le contrôle. Ce dépôt développe la factory avec la factory elle-même.

Ce fichier (standard ouvert AGENTS.md) est la source de vérité pour tout agent de code (Claude Code, Codex, Cursor, Copilot, etc.).
Il ne contient rien de propre à un outil. `CLAUDE.md` l'importe et n'ajoute que des directives propres à Claude Code.
Périmètre actuel : outillage en ligne de commande (scripts, prompts, skills, modèles de projet) ; ni backend ni frontend applicatif, la seule interface est un dashboard HTML statique.

## Stack
Bash et Markdown, avec git et rsync ; pas de framework, pas d'outil de build, pas de base de données. Les choix structurants sont consignés dans `backlog.md` et `docs/prd/`.
Dossier racine du code : `factory/` (copiable tel quel dans un autre projet).

## Commandes (toujours via le wrapper du build)
- `factory/scripts/tests/run.sh` : tests
- `scripts/verify-clean.sh` : la suite de tests complète dans une copie propre du dépôt ; c'est ce que lance le job `verify` de la CI (un job séparé, `secrets`, passe gitleaks sur l'historique)
- `scripts/verify-clean.sh [--sans-reutilisation]` : la même vérification dans une copie propre du dépôt, hors IDE (à utiliser par les agents et chaque fois qu'un IDE est ouvert) ; réutilise le résultat vert du même commit (clé `REUSE_SUITE_RESULT`, défaut `yes`)
- `scripts/suite-conteneur.sh construire | verifier | historique` : la suite dans un conteneur jetable (Docker ou Podman) ; clé `CONTAINER_SUITE` (`yes` ou `no`, défaut `no`), lue par `scripts/config-factory.sh --suite-conteneur`. Avec `yes`, au plus `CONTAINER_SUITE_MAX` (2 par défaut) suites en conteneur en même temps, une par créneau (deux créneaux : leur nombre n'est pas encore réglable). Une suite en conteneur lancée par `scripts/lancer-suite.sh` teste sa copie du commit : un commit de la session ne la gêne pas, et le résultat ne vaut que pour le commit annoncé (voir `factory/README.md`)
- `scripts/fin-issue.sh <issue> [-- <arguments de build>]` : contrôle de fin d'issue, après le dernier commit de code : arbre propre, build en copie propre, critères, tests ignorés ; dernière ligne `FIN-ISSUE OK …` ou `FIN-ISSUE ECHEC : …`
- `scripts/consigner.sh <étape> …` : consigne une étape de livraison en un seul commit (`demarrer`, `en-revue`, `revue`, `cloturer`, `passation`), la transition d'un besoin (`besoin <id> <transition>`) ou une décision (`decision`) ; lance `scripts/statuts.sh` et refuse sans rien écrire s'il signale une erreur
- `scripts/taille-revue.sh <base>` : classe la plage `<base>..HEAD` en `REVUE REDUITE` ou `REVUE COMPLETE` (un seul relecteur ou les trois), en lecture seule
- `scripts/relancer-revue.sh <issue> [--base <commit>]` : donne le tour de revue qui vient, sa plage et les relecteurs à lancer (règles RG-32 et RG-33 du PRD 013), en lecture seule ; ne lance aucun agent
- `scripts/criteres-sans-test.sh <issue>` : critères CA/CS d'une issue qu'aucune déclaration de test ne nomme (un commentaire ou une chaîne ne compte pas)
  Un test bash se déclare par une ligne qui commence par `verifier "ca10_x" …` (ou `verdict_cas "…"`) : le titre entre guillemets contient l'identifiant du critère. Deux clés (`.factory.conf`) : `DOSSIER_TESTS` (dossier des tests, relatif ; défaut : détection de `src/test`, `tests`, `test`) et `TESTS_BASH_FONCTIONS` (noms des fonctions de test ; défaut : `verifier verdict_cas`, remplacé par la valeur réglée). Ordre de priorité : variable (`DOSSIER_TESTS`), `FACTORY_<CLÉ>` (`FACTORY_DOSSIER_TESTS`, `FACTORY_TESTS_BASH_FONCTIONS`), `.factory.local.conf`, `.factory.conf`, défaut.
- `scripts/couverture-prd.sh <prd>` : chaque critère du PRD est couvert par exactement une issue
- `scripts/etat-issues.sh [--prochaine]` : état des issues (lu dans leurs en-têtes)
- `scripts/statuts.sh [--table]` : contrôle de l'état courant des statuts de besoin (`backlog.md`) et d'issue (`docs/issues/`), en lecture seule (il ne corrige rien, n'écrit aucun fichier) : une ligne par constat `ERREUR|AVIS <code> <objet> : <texte>` (erreurs E01 à E15, avis A01 à A19), puis `STATUTS : <e> erreur(s), <a> avis` ; code 1 s'il y a au moins une erreur, 0 sinon (les avis sont permis), 64 pour un mauvais usage ; `--table` affiche les statuts (dont `Abandonnée`, hors cycle) et les transitions légales, définis une seule fois dans `factory/scripts/statuts.table`
- `scripts/dashboard.sh [--sortie <fichier>] [--attente <s>] [--boucle <s>]` : dashboard HTML statique (`dashboard.html`, non versionné) des besoins et des issues par statut, section « Contrôle des statuts » (résultat de `scripts/statuts.sh`, sans effet sur le code de sortie), agents actifs (hooks de `factory/sync-claude.sh`) et signaux Git des worktrees ; branche de chaque issue retrouvée par convention de nommage (`<type>/<id>-…`), avancement des besoins ; `--boucle` régénère la page en continu : la boucle recharge le code à chaque tour, sauf ses propres options (`--sortie`, `--attente`, `--boucle`, `--theme`, à relancer pour les changer) ; sans modèle ni dépendance
- `scripts/worktree-issue.sh creer|nettoyer|lister|initialiser` : une issue dans son propre dossier de travail (`git worktree`) ; `initialiser <source> <conteneur>` crée la structure bare
- `scripts/controle-fusion.sh` : contrôle de fusion dans `develop`, lancé par les hooks Git `pre-merge-commit` et `pre-commit` (posés par `./factory/sync.sh`), jamais à la main : refuse une fusion qui ajoute une erreur de statut ; détail, messages et limites dans `factory/README.md`
- `scripts/config-factory.sh [--max-iterations|--mode-revue|--nettoyage-apres-fusion|--besoin-fait-auto|--demarrage-auto]` : configuration effective de la factory (`.factory.conf`, `.factory.local.conf` non versionné, variables `FACTORY_*`) ; `MODE_REVUE` (`unique` ou `parallele`) choisit entre le seul `code-reviewer` et les relecteurs `code-reviewer-conformite`, `code-reviewer-qualite` et `code-reviewer-securite` (voir `factory/README.md`)
- `scripts/notifier.sh --sujet <s> [--corps-fichier <f>] | --test` : courriel par la commande configurée (issue bloquée en revue)
- `scripts/maj-skills.sh [--source <dossier>]` : compare `factory/skills/` à mattpocock/skills (clone jetable), liste les skills absents et les écarts (les écarts voulus sont dans `factory/skills/SOURCES.md`) ; en lecture seule
- `factory/scripts/tests/run.sh` : tests des scripts de la factory, un fichier de tests par script (`factory/scripts/tests/<script>.sh`, lancé seul : résumé partiel `TESTS PARTIELS …`), bibliothèque commune dans `factory/scripts/tests/lib/`
  Options : `--section <texte>` (répétable), `--touchees <base>` (les sections que touche `<base>..HEAD` : l'usage pendant le développement) et `--lister-sections` ; sans option, la suite complète tourne (fin d'issue, avant une fusion) ; hors conteneur (suites sur la machine), jamais deux suites en même temps
- `./factory/sync.sh` : recrée les alias de skills (`.agents/skills`) ; avec `CLAUDE.md` (le seul dossier `.claude/` ne suffit pas), appelle `factory/sync-claude.sh` (propre à Claude Code : `.claude/skills` et enveloppes d'agents). Options `--claude`, `--sans-claude`

Ne jamais appeler directement un outil propre à un fournisseur dans le code applicatif.

## Architecture
Ce dépôt n'a pas d'ADR d'architecture : la factory est faite de scripts Bash et de Markdown, sans couches applicatives. L'ADR 0001 et les tests d'architecture sont exigés des projets créés avec elle (voir `factory/templates/AGENTS.md`). Les décisions qui concernent la factory sont consignées dans `backlog.md` (D-xx) et les PRD.
La structure en place :
- `factory/` : le produit distribué (scripts, prompts, skills, modèles de projet, profils de stack). Il ne dépend de rien à la racine et ne contient aucun chemin propre à un poste.
- `scripts/` : points d'entrée de la factory pour ce dépôt.
- `docs/`, `backlog.md` : la matière produite par la factory sur elle-même (PRD, issues, revues, leçons).
- Ce qui est propre à Claude Code reste dans `CLAUDE.md`, `.claude/` et `factory/sync-claude.sh` ; le reste est neutre vis-à-vis de l'outil d'IA.

## Règles
- **INTERDIT** aux agents : pousser, réécrire l'historique (`git push`, `reset --hard`, `clean`, `branch -D`, `checkout --`, `restore`) ; fusionner dans `main` ; lire ou copier les fichiers de secrets. Seul l'utilisateur pousse et fusionne dans `main`.
  Fusion dans `develop` (décision D-86 de l'utilisateur) : seule la session fusionne, en local (`git merge --no-ff`, jamais de push), (1) une branche d'issue dont la revue est APPROUVÉ et dont `scripts/fin-issue.sh` rend `FIN-ISSUE OK`, (2) une branche `docs/…` dès sa relecture, sans attendre une demande par branche ; avant la fusion, la suite complète tourne avec l'historique Git, directement dans le worktree ; après, `develop` est vérifié et le worktree nettoyé (règle 4). Aucun autre agent ne fusionne. Claude Code applique l'interdiction de pousser et de réécrire l'historique par `.claude/settings.json` (règles de refus) ; la fusion repose sur cette règle, pas sur un refus d'outil. Pour un autre outil, reprendre ces règles dans sa propre configuration de permissions.
- `--no-verify` réservé à l'utilisateur : un agent, session comprise, ne l'emploie jamais ; un refus du contrôle de fusion est remonté à l'utilisateur avec son message, sans contournement (`git merge --no-verify` et `git commit --no-verify` ou `-n` sautent ce contrôle : décision de l'utilisateur seulement, voir `factory/README.md`).
- **Modèle de branches** : `main` ne reçoit que les releases (états livrables, tags `vX.Y.Z`) ; personne n'y commite, seul l'utilisateur y fusionne `develop` (`git merge --no-ff develop`) puis tague. `develop` est la branche d'intégration : toute branche de travail (`feat/<prd>-<nn>-<slug>`, `fix/…`, `docs/…`, `refactor/…`, `test/…`, `build/…`) en part et y revient par PR (base = `develop`), fusionnée par la session aux seules conditions de D-86 (règle « INTERDIT » ci-dessus) et jamais dans `main`. Correctif urgent sur une release : `hotfix/<slug>` partant de `main`, fusionné dans `main` PUIS dans `develop` par l'utilisateur. Branches empilées : base = pointe de la branche dont l'issue dépend. Les agents ne travaillent jamais directement sur `main` ni sur `develop`.
- **INTERDIT** : un test qui dépend d'un service externe réel ; toujours doubler la frontière externe.
- Pas d'interface « au cas où » : une abstraction n'existe que pour une frontière externe à doubler ou s'il y a deux implémentations réelles.
- Le framework d'abord : un mécanisme transversal (session, authentification, CSRF, en-têtes, erreurs, validation, configuration) utilise ce que le framework fournit ; un équivalent écrit à la main se justifie par un critère du PRD ou une mesure.
- La référence de code : la structure et la mise en œuvre se calent sur le projet que l'ADR nomme, lu fichier par fichier ; tout écart de nom ou de forme a une raison. Pour ce dépôt : aucune.
- **Langue du code** : les classes techniques sont impérativement en anglais.
- Configuration plutôt que constantes : un réglage de la factory est une clé de `.factory.conf`, surchargeable par `.factory.local.conf` ou une variable `FACTORY_*`.

## Sujets à remonter à l'utilisateur
Valable pour tous les rôles (session, developer, code-reviewer, spec-writer). Sur l'un de ces sujets, l'agent ne tranche pas seul :
1. secrets et identifiants
2. authentification et autorisation
3. dépendance et licence
4. déploiement et CI
5. contrat d'un service externe
6. écart avec le PRD

Sur l'un de ces sujets, l'agent s'arrête et ne décide pas seul : il range le point dans `## QUESTIONS` (spec-writer) ou `## À trancher par l'utilisateur` (developer, code-reviewer) de son rapport ; la session le relaie à l'utilisateur. Le code-reviewer ne le classe jamais « mineur ».
Cette liste complète les règles existantes sans les contredire (interdiction de lire les secrets ; les écarts de contrat externe, de licence, de dépendance ou de PRD se décident avec l'utilisateur).

## Tests (TDD obligatoire)
Pas de code de production sans un test RED préalable qui échoue. Cycle : RED, GREEN (code minimal), REFACTOR.
- Le nom de chaque test (ou son `@DisplayName`) contient l'identifiant du critère d'acceptation qu'il couvre (`ca10_…`, `cs07_…`).
- Correction de bug : écrire d'abord le test qui reproduit le bug, vérifier qu'il échoue, puis corriger.
- Un commit = un changement atomique, message au format conventionnel (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`, `build:`).
- Une branche et une PR par issue (`feat/<prd>-<nn>-<slug>`, base = `develop`) ; la session fusionne avec `git merge --no-ff` aux seules conditions de D-86 (règle « INTERDIT »), l'utilisateur fusionne dans `main`.

## Processus (factory)
Les besoins sont inventoriés dans `backlog.md` (statuts, priorités, décisions) ; le détail est dans `docs/prd/` (le QUOI : comportement, contrats,
critères) ; le suivi dans `docs/issues/` (une issue = un fichier) ; les revues dans `docs/reviews/` ; les leçons de processus dans `docs/lessons.md` ; les constats récurrents des relecteurs (défauts de code ou de livrable, distincts des leçons de processus) dans `docs/constats-recurrents.md`, tenu par la session seule (voir `factory/README.md`).
Voir `factory/README.md`. Idée, puis cadrage (grill-me), ADR, PRD, issues, `/deliver` (TDD, revue, corrections, vérification), PR.
Rôles : `spec-writer`, `developer`, `code-reviewer` (prompts dans `factory/prompts/`), plus, en revue parallèle (`MODE_REVUE=parallele`, défaut), les relecteurs `code-reviewer-conformite`, `code-reviewer-qualite` et `code-reviewer-securite` (détail : `factory/README.md`), coordonnés par la session principale (voir « Orchestration » ci-dessous).
Sécurité : la checklist `owasp-check` (`factory/skills/`) s'applique à chaque rôle ; toute vulnérabilité OWASP avérée est BLOQUANTE.

## Orchestration (rôle de la session principale)
La session principale joue l'orchestrateur : elle coordonne `spec-writer`, `developer` et `code-reviewer`, ne code pas elle-même, et seule peut interroger l'utilisateur (les sous-agents n'ont pas d'outil de question :
ils posent leurs questions dans un bloc `## QUESTIONS` de leur rapport, qu'elle relaie). Elle ne modifie `backlog.md` que pour les statuts et les décisions, et ne reformule jamais un besoin sans accord.

**Principes**
- Ne jamais croire un rapport sans le recouper avec le dépôt (`git log`, `git status`, `scripts/verify-clean.sh`). Format des rapports : `factory/prompts/report-format.md`.
- L'architecture se décide avant le code, dans un ADR validé, et s'applique par des tests d'architecture ; elle ne change pas sans nouvel ADR.
- Le PRD décrit le comportement, jamais la structure du code (aucun nom de package, de classe ni de couche).
- Une branche et une PR par issue (base = `develop`) ; developer et relecteurs ne poussent ni ne fusionnent, la session ne pousse jamais et fusionne avec `git merge --no-ff` aux seules conditions de D-86 (règle « INTERDIT »), l'utilisateur fusionne dans `main`.
- Jamais de travail sur `main` ni sur `develop` (voir « Modèle de branches »). Chaque issue se réalise dans son propre `git worktree`, même seule (`scripts/worktree-issue.sh`) ; le dossier de l'utilisateur et de son IDE n'est jamais celui d'un agent.
- Un agent prouve son travail, il ne l'affirme pas : état avant / après (test qui échoue puis réussit, chiffres mesurés, captures) dans son rapport et dans la PR ; l'utilisateur relit la preuve plus que le code.
- Les écarts de contrat externe, de licence, de dépendance ou de PRD se décident avec l'utilisateur, pas seul.

**Règles de l'orchestrateur** (procédure détaillée de chacune : `factory/skills/deliver/SKILL.md` ; aucune ne donne le droit de pousser, ni de fusionner hors des conditions de D-86)
- Règle 1, constats sérieux : un BLOQUANT ou IMPORTANT sans choix de conception repart au developer sans consulter l'utilisateur ; un choix de conception, un sujet de « Sujets à remonter à l'utilisateur » ou une décision déjà prise par l'utilisateur se décide avec lui (`factory/skills/deliver/SKILL.md`, étape 4).
- Règle 2, worktrees : un worktree par issue (`scripts/worktree-issue.sh creer`), en dossier frère dans un conteneur unique (structure bare) ; la conversion d'un dépôt se fait sur demande explicite, jamais pendant une livraison (`factory/skills/deliver/SKILL.md`, étape 0).
- Règle 3, besoin clos : clé `BESOIN_FAIT_AUTO` (défaut `non`) ; la clôture après fusion est l'étape 6 ci-dessous, appliquée seulement avec `oui`, sinon proposée à l'utilisateur (`factory/skills/deliver/SKILL.md`).
- Règle 4, nettoyage : clé `NETTOYAGE_APRES_FUSION` (défaut `non`) ; avec `oui`, la session supprime le worktree et la branche d'une issue après une fusion (demandée par l'utilisateur ou faite par la session sous D-86) et vérifiée, sinon elle le propose (`factory/skills/deliver/SKILL.md`).
- Règle 5, démarrage : clé `DEMARRAGE_AUTO` (défaut `non`) ; avec `oui`, la session démarre les issues démarrables dès que leurs dépendances le permettent, 2 ou 3 au plus, jamais tant que la limite de travail en cours des issues est atteinte (`WIP_LIMIT_ISSUES_IN_PROGRESS`), sauf demande explicite de l'utilisateur ; sinon elle indique l'étape suivante (`factory/skills/deliver/SKILL.md`).
- Règle 6, verdict : un verdict APPROUVÉ est incompatible avec un constat BLOQUANT ou IMPORTANT ouvert ; la session consigne alors CHANGEMENTS DEMANDÉS, jamais l'inverse (`factory/skills/deliver/SKILL.md`, étape 3).
- Règle 7, consignation : la session seule écrit le verdict et le fichier de revue ; developer et relecteurs n'y écrivent jamais (`factory/skills/deliver/SKILL.md`, étape 3).
- Règle 8, fin d'issue : `scripts/fin-issue.sh` est lancé par la session après le dernier commit de code, avant la clôture de l'issue ; sans `FIN-ISSUE OK` l'issue n'est pas close (`factory/skills/deliver/SKILL.md`, étape 5).
- Règle 9, proactivité : à la fin d'une tâche ou d'un rapport d'agent, et à chaque attente où un travail sans test peut avancer, la session propose la suite à l'utilisateur sans attendre sa demande, par une question à choix ; elle enchaîne seule ce que le cycle prévoit (relecteurs, règle 1, règle 8, règles 3 à 5 selon leur clé, fusion seulement si une décision de l'utilisateur la lui confie) et ne propose que ce qui en sort (cadrage, priorités, choix) (`factory/skills/deliver/SKILL.md`, étape 6).

**Séquence d'un besoin** (traiter les besoins désignés par l'utilisateur, sinon ceux à `À faire` par priorité)
Les statuts d'un besoin et d'une issue, leur ordre et les transitions légales sont dans la table (`scripts/statuts.sh --table`) ; `/deliver` lance `scripts/statuts.sh` à chaque changement de statut d'issue ou de besoin, et une erreur qui vise l'issue traitée ou son besoin arrête le passage.
0. Ouvrir le cadrage du besoin (première transition du besoin dans la table).
1. **Cadrage** : interview (`grill-me` / `grill-with-docs`) pour le glossaire et les contraintes ; si le module apporte une décision structurante (architecture, stockage, fournisseur, dépendance majeure), proposer un ADR `proposé` et le faire valider AVANT tout code.
2. **PRD** : agent `spec-writer`. S'il rend un bloc `## QUESTIONS`, poser les questions à l'utilisateur (groupées, avec options et recommandation), consigner les réponses dans le PRD, relancer le rôle jusqu'à `## QUESTIONS : aucune`. Faire valider le PRD.
3. **Issues** : `/to-tickets` dans `docs/issues/`, découpage approuvé par l'utilisateur, `scripts/couverture-prd.sh <prd>` à `OK` (chaque critère couvert par exactement une issue).
4. **Livraison**, issue par issue dans l'ordre des dépendances : `/deliver` (développeur, vérifications de la session, reviewer, corrections, puis `scripts/fin-issue.sh` à `FIN-ISSUE OK` avant de clore l'issue ; corrections en `MAX_ITERATIONS_REVUE` itérations au plus (3 par défaut, voir `.factory.conf` ; au-delà, le blocage est remonté à l'utilisateur, avec un courriel par `scripts/notifier.sh` s'il reste au moins un BLOQUANT), définition de fini). Le statut du besoin suit l'avancement de ses issues, transition par transition (`scripts/statuts.sh --table`).
5. **Revue indépendante** de la branche (`/code-review`) avant la fusion ; ses constats bloquants repartent au développeur, puis nouvelle revue ; la même limite de `MAX_ITERATIONS_REVUE` itérations (et la même règle d'arrêt au-delà) vaut pour ces corrections. En mode `MODE_REVUE=parallele` (relecteurs `code-reviewer-conformite`, `code-reviewer-qualite` et `code-reviewer-securite` ; procédure dans `factory/README.md`), seuls les relecteurs dont le dernier verdict retenu est `CHANGEMENTS DEMANDÉS` (abaissés compris) repassent, et un tour final relance les trois.
6. **Clôture** : après chaque fusion (demandée par l'utilisateur ou faite par la session sous D-86), lancer `scripts/statuts.sh` : tout besoin qu'il signale « en retard : toutes les issues sont Fait et fusionnées dans develop (attendu : Fait) » est clos dans `backlog.md` selon la table (branche `docs/…` ; la session fusionne cette branche dès sa relecture, D-86), avec `BESOIN_FAIT_AUTO=oui` seulement (défaut `non` : le proposer à l'utilisateur) ; lister les passages du PRD, du backlog et des ADR devenus faux et les proposer à l'utilisateur ; ajouter les leçons du cycle à `docs/lessons.md` ; rapport final court.

## Agent skills
Les skills de la factory lisent leur configuration ici :
- **Issue tracker** : issues et specs en fichiers locaux (`docs/issues/`, `docs/prd/`). Voir `docs/agents/issue-tracker.md`.
- **Domain docs** : un seul contexte ; glossaire `GLOSSARY.md` (racine), ADR dans `docs/adr/`. Voir `docs/agents/domain.md`.

## Contexte métier
Voir `GLOSSARY.md` (racine).
