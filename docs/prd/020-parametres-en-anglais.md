# PRD 020 : paramètres de configuration nommés en anglais

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Les clés de configuration de la factory (`.factory.conf`, `.factory.local.conf`, variables `FACTORY_<CLÉ>`) sont nommées en français (`MAX_ITERATIONS_REVUE`, `BESOIN_FAIT_AUTO`, `DOSSIER_TESTS`…), alors que les classes techniques sont en anglais (`AGENTS.md`, « Langue du code ») et que la clé la plus récente, `DUPLICATED_CODE_CHECK` (F-40), l'est déjà. Le mélange gêne un projet qui copie la factory.

**Ce que ce besoin change**
1. **Des noms anglais** pour toutes les clés (table de correspondance de la section 2.1), lus par tous les scripts, affichés par `scripts/config-factory.sh`.
2. **Des valeurs anglaises** pour les clés à valeurs fixes (`oui`/`non` → `yes`/`no`, etc.) [À CLARIFIER Q-02].
3. **Une transition** : un ancien nom reste lu, avec un avertissement qui donne le nouveau, jusqu'à la prochaine version majeure [À CLARIFIER Q-03] ; une commande, `scripts/migrer-config.sh`, renomme les clés dans `.factory.conf` et `.factory.local.conf`.
4. **Le dépôt suit** : `.factory.conf` de ce dépôt et son modèle, `AGENTS.md` et son modèle, `factory/README.md`, skills et prompts, `factory/UPGRADE.md`, `factory/CHANGELOG.md`, version, tests.

**Hors de ce besoin** : les noms des scripts et des rôles (`config-factory.sh`, `code-reviewer-conformite`…), les options en ligne de commande [À CLARIFIER Q-06], les textes des messages et les commentaires (restent en français, [À CLARIFIER Q-08]), les documents historiques (entrées passées du CHANGELOG, PRD livrés, issues, revues, backlog) [À CLARIFIER Q-07], la suppression des anciens noms (besoin ultérieur, version majeure).

**Comment lire la suite** : section 2.1, la table des noms ; section 2.2, la lecture des anciens noms ; section 2.4, la migration ; section 5, 19 critères ; section 6, 6 critères de sécurité ; section 9, quatre issues.

Besoin : F-41 (`backlog.md`, P2, D-119). Pas de cadrage préalable : les choix qui reviennent à l'utilisateur sont les questions Q-01 à Q-08 (bloc final) ; le texte retient provisoirement la recommandation de chacune.
Le « produit » est la factory elle-même (scripts bash, Markdown). Contraintes : bash 3.2 de macOS, aucune dépendance ajoutée, aucun réseau. Pas d'ADR (aucune décision de structure).

## 1. Contexte et besoin

### Acteurs
- **Utilisateur** : écrit `.factory.conf` (commun) et `.factory.local.conf` (personnel), règle des variables `FACTORY_<CLÉ>`.
- **Projet qui copie la factory** : a un `.factory.conf` et parfois un `.factory.local.conf` avec les anciens noms ; met la factory à jour par `factory/UPGRADE.md`.
- **Scripts lecteurs** : `scripts/config-factory.sh`, `notifier.sh`, `fin-issue.sh`, `dashboard.sh`, `criteres-sans-test.sh`, `couverture-prd.sh`, `factory/sync-claude.sh`, `factory/init-projet.sh`.
- **Session et agents** : lisent les clés citées dans `AGENTS.md`, les skills `deliver` et `code-review`, les prompts.

### Existant (observé)
- Clés connues (liste unique de la bibliothèque de configuration, 24 noms) : `AGENT_MODELE`, `AGENT_EFFORT`, `AGENT_MODELE_<RÔLE>` et `AGENT_EFFORT_<RÔLE>` pour `CONFORMITE`, `QUALITE`, `SECURITE`, `MODE_REVUE`, `MAX_ITERATIONS_REVUE`, `MAX_CRITERES_ISSUE`, `NETTOYAGE_APRES_FUSION`, `BESOIN_FAIT_AUTO`, `DEMARRAGE_AUTO`, `NOTIFICATION_COMMANDE`, `NOTIFICATION_DESTINATAIRE`, `NOTIFICATION_EXPEDITEUR`, `FIN_ISSUE_ARGUMENTS`, `FIN_ISSUE_IGNORES_AUTORISES`, `AGENTS_SILENCE_MINUTES`, `AGENTS_RETRAIT_MINUTES`, `DASHBOARD_THEME`, `TESTS_BASH_FONCTIONS`, `DOSSIER_TESTS`.
- Clés prévues par des PRD non livrés (vérifié par recherche, 2026-11-29) : `REUTILISER_RESULTAT_SUITE` (PRD 013) ; `LIMITE_ISSUES_EN_COURS`, `LIMITE_ISSUES_EN_REVUE`, `LIMITE_BESOINS_EN_COURS`, `AGE_MAX_ISSUES_EN_COURS`, `AGE_MAX_ISSUES_EN_REVUE`, `AGE_MAX_BESOINS_SPECIFIE`, `HISTORIQUE_JOURS`, `HISTORIQUE_COMMITS` (PRD 016) ; `FICHIER_VERSION` (PRD 019) ; `DUPLICATED_CODE_CHECK` (F-40, sans PRD, valeur `aucune` en français). Les PRD 013, 016 et 017 citent aussi des clés livrées (`MAX_ITERATIONS_REVUE`, `BESOIN_FAIT_AUTO`, `DOSSIER_TESTS`, `DEMARRAGE_AUTO`, `DASHBOARD_THEME`…).
- Valeurs fixes en français : `oui`/`non` (trois clés de l'orchestrateur, PRD 009) ; `unique`/`parallele` (`MODE_REVUE`) ; `clair`/`sombre`/`auto` (`DASHBOARD_THEME` et option `--theme` du dashboard) ; `inconnu` (`FIN_ISSUE_IGNORES_AUTORISES`). Les valeurs de `AGENT_EFFORT` (`low`, `medium`, `high`…) et de `AGENT_MODELE` sont déjà en anglais.
- Lecture : ordre de priorité `FACTORY_<CLÉ>`, `.factory.local.conf`, `.factory.conf`, défaut ; une clé présente avec une valeur vide l'emporte ; les fichiers ne sont jamais exécutés ; une ligne dont la clé n'est pas connue est **ignorée en silence**. Exception historique : la variable sans préfixe `DOSSIER_TESTS` passe avant `FACTORY_DOSSIER_TESTS` (vide = non définie).
- Sans transition, un ancien nom resterait donc ignoré sans message : un `NOTIFICATION_DESTINATAIRE` de `.factory.local.conf` cesserait d'agir sans que l'utilisateur le sache.
- Environ 490 occurrences des anciens noms dans 64 fichiers, dont 178 dans `factory/scripts/tests/run.sh`, un fichier de référence des tests (`golden/ca12-deliver-etapes-3-4-unique.txt`) et des gardes de texte à l'identique (D-85) sur `AGENTS.md` et la skill `deliver`.
- `COMMANDE_VERIFY` est une variable d'environnement lue directement par `verify-clean.sh`, `fin-issue.sh` et `init-projet.sh`, sans préfixe, absente de `.factory.conf` [À CLARIFIER Q-06].

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **nouveau nom** / **ancien nom** : colonnes de la table 2.1 ; **niveau** : une des sources de l'ordre de priorité (variable d'environnement, `.factory.local.conf`, `.factory.conf`) ; **clé renommée** : ligne de la table dont les deux noms diffèrent.

### 2.1 Table de correspondance (F-41) [À CLARIFIER Q-01]
- **RG-01 (noms)** Les clés livrées prennent les noms suivants (la table est définie une seule fois dans la factory et affichée par RG-05) :

| Ancien nom | Nouveau nom |
|---|---|
| `AGENT_MODELE` | `AGENT_MODEL` |
| `AGENT_EFFORT` | `AGENT_EFFORT` (inchangé) |
| `AGENT_MODELE_CONFORMITE` | `AGENT_MODEL_COMPLIANCE` |
| `AGENT_EFFORT_CONFORMITE` | `AGENT_EFFORT_COMPLIANCE` |
| `AGENT_MODELE_QUALITE` | `AGENT_MODEL_QUALITY` |
| `AGENT_EFFORT_QUALITE` | `AGENT_EFFORT_QUALITY` |
| `AGENT_MODELE_SECURITE` | `AGENT_MODEL_SECURITY` |
| `AGENT_EFFORT_SECURITE` | `AGENT_EFFORT_SECURITY` |
| `MODE_REVUE` | `REVIEW_MODE` |
| `MAX_ITERATIONS_REVUE` | `MAX_REVIEW_ITERATIONS` |
| `MAX_CRITERES_ISSUE` | `MAX_CRITERIA_PER_ISSUE` |
| `NETTOYAGE_APRES_FUSION` | `CLEANUP_AFTER_MERGE` |
| `BESOIN_FAIT_AUTO` | `AUTO_CLOSE_NEED` |
| `DEMARRAGE_AUTO` | `AUTO_START` |
| `NOTIFICATION_COMMANDE` | `NOTIFICATION_COMMAND` |
| `NOTIFICATION_DESTINATAIRE` | `NOTIFICATION_RECIPIENT` |
| `NOTIFICATION_EXPEDITEUR` | `NOTIFICATION_SENDER` |
| `FIN_ISSUE_ARGUMENTS` | `END_ISSUE_BUILD_ARGUMENTS` |
| `FIN_ISSUE_IGNORES_AUTORISES` | `END_ISSUE_ALLOWED_SKIPPED_TESTS` |
| `AGENTS_SILENCE_MINUTES` | `AGENTS_SILENCE_MINUTES` (inchangé) |
| `AGENTS_RETRAIT_MINUTES` | `AGENTS_REMOVAL_MINUTES` |
| `DASHBOARD_THEME` | `DASHBOARD_THEME` (inchangé) |
| `TESTS_BASH_FONCTIONS` | `BASH_TEST_FUNCTIONS` |
| `DOSSIER_TESTS` | `TESTS_DIR` |

  Les suffixes de rôle sont traduits ; les noms des rôles eux-mêmes (`code-reviewer-conformite`…) ne changent pas. La variable sans préfixe `DOSSIER_TESTS` devient `TESTS_DIR`, avec la même exception d'ordre (passe avant `FACTORY_TESTS_DIR`, vide = non définie).
- **RG-02 (clés des PRD non livrés)** Les clés prévues par des PRD non livrés naissent sous leur nom anglais, sans ancien nom ni transition [À CLARIFIER Q-05] : `REUTILISER_RESULTAT_SUITE` → `REUSE_SUITE_RESULT` ; `LIMITE_ISSUES_EN_COURS` → `WIP_LIMIT_ISSUES_IN_PROGRESS` ; `LIMITE_ISSUES_EN_REVUE` → `WIP_LIMIT_ISSUES_IN_REVIEW` ; `LIMITE_BESOINS_EN_COURS` → `WIP_LIMIT_NEEDS_IN_PROGRESS` ; `AGE_MAX_ISSUES_EN_COURS` → `MAX_AGE_ISSUES_IN_PROGRESS` ; `AGE_MAX_ISSUES_EN_REVUE` → `MAX_AGE_ISSUES_IN_REVIEW` ; `AGE_MAX_BESOINS_SPECIFIE` → `MAX_AGE_NEEDS_SPECIFIED` ; `HISTORIQUE_JOURS` → `HISTORY_DAYS` ; `HISTORIQUE_COMMITS` → `HISTORY_COMMITS` ; `FICHIER_VERSION` → `VERSION_FILE` ; `DUPLICATED_CODE_CHECK` inchangé. Leurs PRD sont amendés avant leur livraison (relance du spec-writer, hors des issues de ce PRD). Si l'un d'eux est livré avant F-41 sous son nom français, sa clé entre dans la table de RG-01 et suit RG-03 à RG-08.

### 2.2 Lecture des noms (F-41) [À CLARIFIER Q-03]
- **RG-03 (nouveau nom)** Chaque script lecteur lit le nouveau nom, au même ordre de priorité, avec les mêmes défauts, les mêmes valeurs permises et les mêmes refus qu'avant (code 64 et message d'une ligne sur la sortie d'erreur) ; les messages de refus nomment le nouveau nom et `FACTORY_<nouveau nom>`.
- **RG-04 (ancien nom, transition)** Jusqu'à la prochaine version majeure, un ancien nom est encore lu. À chaque niveau, dans l'ordre de priorité habituel : le nouveau nom s'il est présent, sinon l'ancien nom s'il est présent (une valeur vide présente compte, comme aujourd'hui), sinon le niveau suivant. Un niveau plus prioritaire l'emporte quel que soit le nom employé (`FACTORY_MAX_ITERATIONS_REVUE=7` l'emporte sur `MAX_REVIEW_ITERATIONS=3` de `.factory.conf`).
- **RG-05 (avertissement)** Quand une valeur est prise sous un ancien nom, le script écrit sur la sortie d'erreur, au plus une fois par ancien nom et par source au cours d'une même commande, la ligne exacte :
  `AVERTISSEMENT : clé <ANCIEN> obsolète (<source>) : renommez-la <NOUVEAU> (scripts/migrer-config.sh)`
  avec `<source>` = `.factory.conf`, `.factory.local.conf`, `variable FACTORY_<ANCIEN>` ou `variable DOSSIER_TESTS`. Quand les deux noms sont présents au même niveau, le nouveau est pris et la ligne est :
  `AVERTISSEMENT : clé <ANCIEN> ignorée (<source>) : <NOUVEAU> y est aussi définie, supprimez <ANCIEN>`.
  Un ancien nom d'un niveau moins prioritaire que celui qui fournit la valeur ne produit aucune ligne. La sortie standard et le code de sortie sont exactement ceux qu'aurait donnés le nouveau nom. L'avertissement ne recopie jamais une valeur.
- **RG-06 (affichage)** `scripts/config-factory.sh` sans argument affiche `NOUVEAU=valeur` pour chaque clé, dans l'ordre de la table, et aucun ancien nom ; `scripts/config-factory.sh --correspondance` affiche une ligne `<ANCIEN> <NOUVEAU>` par clé renommée, dans l'ordre de la table, et rien d'autre (code 0). Les autres options de `config-factory.sh` gardent leur nom [À CLARIFIER Q-06].
- **RG-07 (périmètre des lecteurs)** RG-03 à RG-05 valent pour chaque lecture d'une clé, quel que soit le script : options de `config-factory.sh`, `couverture-prd.sh` (seuil de critères), `notifier.sh` et `init-projet.sh` (notification), `fin-issue.sh` (arguments, tests ignorés, dossier des tests), `criteres-sans-test.sh` (fonctions et dossier des tests), `dashboard.sh` (minutes, thème), `factory/sync-claude.sh` (modèles et efforts, par rôle compris).

### 2.3 Valeurs (F-41) [À CLARIFIER Q-02]
- **RG-08 (valeurs anglaises)** Les valeurs fixes deviennent : `oui` → `yes`, `non` → `no` (`CLEANUP_AFTER_MERGE`, `AUTO_CLOSE_NEED`, `AUTO_START`) ; `unique` → `single`, `parallele` → `parallel` (`REVIEW_MODE`) ; `clair` → `light`, `sombre` → `dark`, `auto` inchangé (`DASHBOARD_THEME` et option `--theme` de `dashboard.sh`) ; `inconnu` → `unknown` (`END_ISSUE_ALLOWED_SKIPPED_TESTS`). Les défauts deviennent `no`, `parallel`, `light`. Les options de `config-factory.sh` (`--mode-revue`, `--nettoyage-apres-fusion`…) écrivent la valeur anglaise. Pour une clé non livrée (RG-02), la valeur `aucune` de `DUPLICATED_CODE_CHECK` naît `none`.
- **RG-09 (anciennes valeurs, transition)** Jusqu'à la prochaine version majeure, une ancienne valeur exacte (casse comprise) est acceptée et traitée comme sa traduction, avec sur la sortie d'erreur, une fois par clé et par commande, la ligne exacte `AVERTISSEMENT : valeur <ancienne> obsolète pour <NOUVEAU> : écrivez <nouvelle>` (seules des valeurs de la liste fixe de RG-08 sont recopiées). Toute autre valeur reste refusée comme aujourd'hui (vide, casse, espaces, saut de ligne, valeur multi-mots) ; une valeur refusée n'est jamais `yes`. Les textes que le dashboard écrit dans la page ne changent pas.

### 2.4 Migration (F-41) [À CLARIFIER Q-03]
- **RG-10 (commande)** `scripts/migrer-config.sh` (liée sous `scripts/` par `factory/init-projet.sh`, comme les autres) traite `.factory.conf` puis `.factory.local.conf` à la racine du projet ; un fichier absent est sauté. Aucun argument de chemin n'est accepté.
- **RG-11 (sans option : lecture seule)** Écrit une ligne par changement à faire, `<fichier>:<n° de ligne> : <ANCIEN> -> <NOUVEAU>` (ou `… : valeur <ancienne> -> <nouvelle> (<NOUVEAU>)`), puis une ligne par variable d'environnement `FACTORY_<ANCIEN>` (ou `DOSSIER_TESTS`) définie : `variable FACTORY_<ANCIEN> : à renommer FACTORY_<NOUVEAU> (non modifiée)`, puis `MIGRATION : <n> changement(s) à faire` ; ne modifie rien ; code 0.
- **RG-12 (`--appliquer`)** Fait les changements de RG-11 et finit par `MIGRATION : <n> changement(s) faits`, code 0. Sur une ligne de clé (ligne non vide, non commentaire, de la forme lue par la configuration), seul le nom est remplacé, et la valeur si elle est exactement une ancienne valeur de RG-08 pour cette clé ; tout le reste de chaque fichier est conservé à l'octet près (commentaires, ordre, lignes vides, indentation, espaces autour de `=`, fin de ligne `\r\n`, fin de fichier, droits du fichier). Les variables d'environnement ne sont jamais modifiées. Une deuxième exécution trouve 0 changement.
- **RG-13 (refus)** Si un fichier contient pour une même clé l'ancien et le nouveau nom, la commande écrit `MIGRATION : <fichier> contient <ANCIEN> et <NOUVEAU>, à résoudre à la main` et rend 1 sans rien écrire dans aucun fichier. Si un des deux fichiers est un lien symbolique : `MIGRATION : <fichier> est un lien symbolique, non modifié`, code 1, rien écrit. Un échec d'écriture laisse chaque fichier intact (remplacement atomique). Argument autre que `--appliquer` : `Usage : scripts/migrer-config.sh [--appliquer]`, code 64.

### 2.5 Dépôt, documentation et version
- **RG-14 (fichiers de configuration du dépôt)** `.factory.conf` de ce dépôt et `factory/templates/.factory.conf` n'emploient que les nouveaux noms et les nouvelles valeurs, avec les mêmes valeurs effectives qu'avant (traduites) ; `scripts/config-factory.sh` lancé dans ce dépôt n'écrit aucun avertissement. Les commentaires restent en français et citent les nouveaux noms [À CLARIFIER Q-08].
- **RG-15 (documents actifs)** Les documents actifs citent les nouveaux noms et valeurs : `AGENTS.md`, `factory/templates/AGENTS.md`, `README.md`, `factory/README.md` (dont la table de correspondance, la transition, la migration et la suppression prévue à la version majeure), `factory/START-A-PROJECT.md`, les skills (`deliver`, `code-review`), les prompts (dont `report-format.md`), `factory/templates/docs/reviews/README.md`, les commentaires des scripts. Les documents historiques ne changent pas : entrées antérieures de `factory/CHANGELOG.md` et de `factory/UPGRADE.md`, PRD livrés, `docs/issues/`, `docs/reviews/`, `backlog.md`, `docs/lessons.md` [À CLARIFIER Q-07].
- **RG-16 (version)** Version suivante de `factory/VERSION` en mineure (transition compatible) [À CLARIFIER Q-04] ; entrée de `factory/CHANGELOG.md` ; entrée de `factory/UPGRADE.md` : lancer `scripts/migrer-config.sh`, puis `--appliquer`, renommer les variables `FACTORY_<ANCIEN>` de son environnement, relancer `./factory/init-projet.sh` pour le lien du script, et la date de fin de lecture des anciens noms (prochaine majeure).
- **RG-17 (tests)** Les tests existants suivent (noms, valeurs, textes figés, fichier de référence) sans qu'aucun cas ne soit retiré ; les anciens noms n'y restent que dans les cas de transition et de migration.

## 3. Modèle de données
Clés de configuration (nom, défaut, valeurs permises, ordre de priorité) : inchangées hors noms et valeurs fixes. Table de correspondance : 24 lignes, dont 21 clés renommées ; définie une fois. Fichiers suivis modifiés : `.factory.conf`, modèle `.factory.conf`, documents de RG-15. Aucun fichier de données ajouté. États d'une clé lue : nouveau nom, ancien nom (avertissement), deux noms au même niveau (nouveau pris, avertissement), absente (défaut).

## 4. Messages et codes
| Texte exact | Quand | Sortie | Code |
|---|---|---|---|
| `AVERTISSEMENT : clé <ANCIEN> obsolète (<source>) : renommez-la <NOUVEAU> (scripts/migrer-config.sh)` | RG-05 | erreur | inchangé |
| `AVERTISSEMENT : clé <ANCIEN> ignorée (<source>) : <NOUVEAU> y est aussi définie, supprimez <ANCIEN>` | RG-05 | erreur | inchangé |
| `AVERTISSEMENT : valeur <ancienne> obsolète pour <NOUVEAU> : écrivez <nouvelle>` | RG-09 | erreur | inchangé |
| `<ANCIEN> <NOUVEAU>` (une ligne par clé renommée) | `config-factory.sh --correspondance` | standard | 0 |
| lignes de RG-11, puis `MIGRATION : <n> changement(s) à faire` | `migrer-config.sh` | standard | 0 |
| `MIGRATION : <n> changement(s) faits` | `migrer-config.sh --appliquer` | standard | 0 |
| `MIGRATION : <fichier> contient <ANCIEN> et <NOUVEAU>, à résoudre à la main` ; `MIGRATION : <fichier> est un lien symbolique, non modifié` | RG-13 | erreur | 1 |
| `Usage : scripts/migrer-config.sh [--appliquer]` | argument inconnu | erreur | 64 |

## 5. Critères d'acceptation
Les tests sont dans `factory/scripts/tests/run.sh`, nommés `ca01_…`, `cs01_…`. Seams : dossiers de projet jetables sous le dossier temporaire de la suite, avec `.factory.conf`, `.factory.local.conf` et variables écrits par le test, environnement nettoyé des `FACTORY_*` ; double de la commande d'envoi pour `notifier.sh` ; sorties standard et d'erreur capturées séparément ; textes des documents lus dans `HEAD`. **Preuve avant / après** : sur `develop` avant la livraison, `MAX_REVIEW_ITERATIONS=7` dans `.factory.conf` est ignoré (`--max-iterations` rend 3) ; après, il rend 7, et `MAX_ITERATIONS_REVUE=7` rend 7 avec l'avertissement.

### Noms et lecture
- **CA-01** Given la factory livrée, When on lance `scripts/config-factory.sh --correspondance`, Then la sortie est exactement les 21 lignes `<ANCIEN> <NOUVEAU>` des clés renommées de RG-01, dans l'ordre de la table, et le code 0.
- **CA-02** Given un `.factory.conf` qui donne à chaque clé, sous son nouveau nom, une valeur valide différente du défaut, When on lance `scripts/config-factory.sh` sans argument, Then chaque ligne est `NOUVEAU=valeur` avec cette valeur, dans l'ordre de la table, aucun ancien nom n'apparaît, et la sortie d'erreur est vide.
- **CA-03** Given tour à tour `MAX_REVIEW_ITERATIONS=7`, `MAX_CRITERIA_PER_ISSUE=4`, `REVIEW_MODE=single`, et `yes` pour chacune des clés `CLEANUP_AFTER_MERGE`, `AUTO_CLOSE_NEED`, `AUTO_START`, When on lance l'option correspondante de `config-factory.sh` et `couverture-prd.sh` sur une issue de 5 critères, Then la valeur est celle réglée et `couverture-prd.sh` avertit au-delà de 4.
- **CA-04** Given les clés de notification (`NOTIFICATION_COMMAND` vers le double, `NOTIFICATION_RECIPIENT`, `NOTIFICATION_SENDER`) puis `END_ISSUE_BUILD_ARGUMENTS` et `END_ISSUE_ALLOWED_SKIPPED_TESTS=1` sous leurs nouveaux noms, When on lance `notifier.sh --test` et `fin-issue.sh` sur un build double, Then le double reçoit le destinataire et l'en-tête `From` réglés, le build reçoit les arguments réglés et un test ignoré est admis.
- **CA-05** Given `AGENTS_SILENCE_MINUTES`, `AGENTS_REMOVAL_MINUTES`, `DASHBOARD_THEME=dark`, `BASH_TEST_FUNCTIONS`, `TESTS_DIR`, `AGENT_MODEL`, `AGENT_EFFORT` et les six clés par rôle sous leurs nouveaux noms, When on génère la page, lance `criteres-sans-test.sh` et `factory/sync-claude.sh`, Then la page suit les minutes et le thème réglés, les tests sont cherchés dans le dossier et par les fonctions réglés, et chaque enveloppe d'agent porte le modèle et l'effort réglés (par rôle pour les trois relecteurs).
- **CA-06** Given chaque clé renommée réglée sous son seul ancien nom, tour à tour dans `.factory.conf`, `.factory.local.conf` et `FACTORY_<ANCIEN>` (et la variable `DOSSIER_TESTS`), When on lance `scripts/config-factory.sh`, Then la sortie standard et le code sont identiques à ceux du même réglage sous le nouveau nom, et la sortie d'erreur contient exactement une ligne `AVERTISSEMENT : clé <ANCIEN> obsolète (<source>) …` de RG-05 avec la bonne source.
- **CA-07** Given `MAX_REVIEW_ITERATIONS=3` dans `.factory.conf` et `MAX_ITERATIONS_REVUE=7` dans `.factory.local.conf`, puis `FACTORY_MAX_ITERATIONS_REVUE=9` avec `FACTORY_MAX_REVIEW_ITERATIONS` absente, puis `MAX_ITERATIONS_REVUE=7` et `MAX_REVIEW_ITERATIONS=5` dans le même fichier, puis `MAX_REVIEW_ITERATIONS=5` dans `.factory.local.conf` et `MAX_ITERATIONS_REVUE=7` dans `.factory.conf`, When on lance `--max-iterations`, Then il rend 7, 9, 5 (avec la ligne « ignorée »), puis 5 sans aucun avertissement.
- **CA-08** Given `NOTIFICATION_COMMAND=<double>` dans `.factory.conf` et `NOTIFICATION_COMMANDE=` (vide) dans `.factory.local.conf`, When on lance `notifier.sh --test`, Then la notification est désactivée comme avec `NOTIFICATION_COMMAND=` vide, et l'avertissement de RG-05 est écrit.
- **CA-09** Given `MAX_ITERATIONS_REVUE=0`, `MODE_REVUE=Unique` et `DEMARRAGE_AUTO=peut-être` sous les anciens noms, When on lance les options correspondantes, Then chacune rend 64 avec le message de refus qui nomme le nouveau nom et `FACTORY_<NOUVEAU>`, sans recopier la valeur, et la sortie standard est vide.

### Valeurs
- **CA-10** Given `yes`/`no`, `single`/`parallel`, `unknown`, puis les anciennes valeurs `oui`, `non`, `unique`, `parallele`, `inconnu`, puis `Yes`, `YES`, `oui ` et `yes` suivi d'un saut de ligne, When on lance les options de `config-factory.sh` et `fin-issue.sh`, Then les nouvelles valeurs sont acceptées sans avertissement, les anciennes valent leur traduction avec la ligne `AVERTISSEMENT : valeur …` de RG-09, les autres sont refusées (code 64, jamais `yes`), et sans réglage les options rendent `no` et `parallel`.
- **CA-11** Given `DASHBOARD_THEME` à `light`, `dark`, `auto`, puis `clair`, `sombre`, puis l'option `--theme dark` et `--theme sombre`, When on génère la page, Then la page est celle du thème clair, sombre ou auto d'avant la livraison (balises et palette identiques, horodatage retiré), les anciennes valeurs produisent l'avertissement de RG-09, et sans réglage le thème est `light`.

### Migration
- **CA-12** Given un `.factory.conf` et un `.factory.local.conf` avec des anciens noms, d'anciennes valeurs et des commentaires qui citent des anciens noms, et `FACTORY_BESOIN_FAIT_AUTO` définie, When on lance `scripts/migrer-config.sh`, Then la sortie est exactement les lignes de RG-11 (fichier, ligne, ancien et nouveau nom ou valeur, variable non modifiée) puis `MIGRATION : <n> changement(s) à faire`, le code 0, et les deux fichiers sont identiques à l'octet près avant et après.
- **CA-13** Given les fichiers de CA-12 (dont une ligne indentée, des espaces autour de `=`, des fins de ligne `\r\n`, un fichier sans fin de ligne finale et des droits `600`), When on lance `scripts/migrer-config.sh --appliquer`, Then seuls les noms et les anciennes valeurs des lignes de clé ont changé, tout le reste est identique à l'octet près (commentaires compris), les droits sont conservés, `scripts/config-factory.sh` donne ensuite la même sortie standard qu'avant sans aucun avertissement de fichier, et une deuxième exécution écrit `MIGRATION : 0 changement(s) faits`.
- **CA-14** Given un fichier qui contient `MODE_REVUE` et `REVIEW_MODE`, puis une option inconnue, puis aucun des deux fichiers, When on lance `scripts/migrer-config.sh --appliquer`, Then le premier cas rend 1 avec la ligne de RG-13 et aucun des deux fichiers n'est modifié, le deuxième rend 64 avec la ligne d'usage, le troisième rend 0 avec `MIGRATION : 0 changement(s) faits`.

### Dépôt, documentation, tests
- **CA-15** Given le dépôt livré, When on lit `.factory.conf` et `factory/templates/.factory.conf` et on lance `scripts/config-factory.sh` dans ce dépôt, Then aucune ligne de clé n'emploie un ancien nom ni une ancienne valeur, les valeurs effectives sont les traductions de celles d'avant la livraison (`MAX_REVIEW_ITERATIONS=3`, `CLEANUP_AFTER_MERGE=yes`, `TESTS_DIR=factory/scripts/tests`…), et la sortie d'erreur est vide.
- **CA-16** Given le dépôt livré, When on cherche chaque ancien nom de clé renommée (mot entier) dans les fichiers suivis hors documents historiques de RG-15, Then il n'apparaît que dans la table de correspondance, la section « transition » de `factory/README.md`, l'entrée de cette version de `factory/CHANGELOG.md` et de `factory/UPGRADE.md`, et les cas de test de transition et de migration (CA-06 à CA-10, CA-12 à CA-14, CS) ; et Given un ancien nom ajouté à `AGENTS.md` sur une copie, Then la garde échoue.
- **CA-17** Given le dépôt livré, When on lit `AGENTS.md`, son modèle, `factory/README.md`, `factory/UPGRADE.md`, `factory/CHANGELOG.md` et `factory/VERSION`, Then ils contiennent ce que RG-15 et RG-16 décrivent, les lignes de `AGENTS.md` qui citent une clé sont identiques dans le modèle, et la version suit celle de `develop` avant la livraison selon RG-16.
- **CA-18** Given `run.sh` livré, When on compte ses cas, Then aucun cas d'avant la livraison n'est retiré (le nombre de cas hors critères de ce PRD est au moins celui d'avant), les gardes de texte à l'identique et le fichier de référence citent les nouveaux noms, et la suite passe.
- **CA-19** Given `run.sh`, When on le lance, Then CA-01 à CA-18 et CS-01 à CS-06 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour les issues 020-01 à 020-04, et la suite ne modifie aucun fichier du dépôt de travail.

## 6. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : les autorisations de la session (`CLEANUP_AFTER_MERGE`, `AUTO_CLOSE_NEED`, `AUTO_START`) ; l'adresse du destinataire et la commande d'envoi ; les fichiers de configuration de l'utilisateur ; la machine qui lance les scripts.
- **Acteurs** : un fichier de configuration hostile (dépôt récupéré, branche fusionnée) ; une variable d'environnement hostile ; une transition mal comprise qui fait agir la session sans accord.
- **Points d'entrée** : lignes de `.factory.conf` et `.factory.local.conf`, variables `FACTORY_<ANCIEN>` et `FACTORY_<NOUVEAU>`, commande de migration.

### Catégories
- **A01 Contrôle d'accès** : une autorisation n'est `yes` que pour la valeur exacte `yes` (ou `oui` en transition) ; deux noms au même niveau : le nouveau l'emporte, jamais un « oui » caché (CS-05). La migration ne touche que les deux fichiers de la racine, ne suit pas de lien et n'accepte aucun chemin (CS-03, CS-06).
- **A03 Injection** : les valeurs, sous l'ancien comme sous le nouveau nom, sont lues comme texte, jamais sourcées, évaluées ni développées (CS-01) ; la migration recopie les valeurs sans les interpréter (CS-06) ; les noms sont reconnus par égalité exacte sur une liste fixe (CS-04).
- **A04 Conception** : transition explicite (avertissement, pas d'ignorance silencieuse) ; défauts sûrs inchangés (`no`) ; migration en lecture seule sans option (CA-12).
- **A05 Configuration** : messages d'une ligne, sans valeur ni trace technique ; aucune valeur recopiée dans un avertissement (CS-02).
- **A09 Journalisation** : les avertissements ne contiennent aucune valeur, donc ni adresse ni commande (CS-02).
- **A02, A06, A07, A08, A10** : non applicables (aucun secret ajouté ni lu — les secrets d'envoi restent dans l'outil d'envoi —, aucune dépendance, aucune identité, aucune désérialisation, aucun réseau).

### Validation des entrées
- Nom de clé : égal octet pour octet à un nom de la table (nouveau ou ancien) ; un préfixe, un suffixe ou une autre casse n'est pas reconnu.
- Valeurs : règles existantes de chaque clé, inchangées ; anciennes valeurs reconnues seulement par égalité exacte (RG-09).
- `migrer-config.sh` : seul argument permis `--appliquer` ; fichiers ordinaires à la racine seulement.

### Critères d'acceptation de sécurité
- **CS-01** Given `MAX_ITERATIONS_REVUE=$(touch pwned)`, `NOTIFICATION_COMMANDE=sh -c 'touch pwned2'` sans double installé et `TESTS_BASH_FONCTIONS=a;touch pwned3`, puis les mêmes valeurs sous les nouveaux noms et en variables `FACTORY_*`, When on lance `config-factory.sh`, ses options et `criteres-sans-test.sh`, Then aucun fichier `pwned*` n'est créé, les valeurs numériques et de fonctions sont refusées (code 64) et `config-factory.sh` affiche la valeur telle quelle.
- **CS-02** Given `NOTIFICATION_DESTINATAIRE=jeton-factice-123@example.com` et `NOTIFICATION_COMMANDE=envoi-factice-456` sous les anciens noms, et `MODE_REVUE=valeur-factice-789`, When on lance `config-factory.sh --mode-revue`, `notifier.sh --test` et `migrer-config.sh`, Then aucune de ces trois valeurs n'apparaît sur la sortie d'erreur ni dans les lignes de migration.
- **CS-03** Given `.factory.local.conf` lien symbolique vers un fichier hors du projet, When on lance `migrer-config.sh --appliquer`, Then la commande rend 1 avec la ligne de RG-13, la cible et `.factory.conf` sont inchangés ; et Given un dossier de projet non inscriptible, Then chaque fichier est intact et aucun fichier temporaire ne reste.
- **CS-04** Given les lignes `XMAX_ITERATIONS_REVUE=9`, `MAX_ITERATIONS_REVUE_X=9`, `max_iterations_revue=9`, `MAX_REVIEW_ITERATIONSX=9` et la variable `FACTORY_MAX_ITERATIONS_REVUEX=9`, When on lance `--max-iterations`, Then il rend le défaut 3 sans avertissement.
- **CS-05** Given au même niveau `BESOIN_FAIT_AUTO=oui` et `AUTO_CLOSE_NEED=no`, puis `AUTO_CLOSE_NEED=` (vide) dans `.factory.local.conf` et `BESOIN_FAIT_AUTO=oui` dans `.factory.conf`, When on lance `--besoin-fait-auto`, Then il rend `no` dans le premier cas et 64 dans le second, jamais `yes`.
- **CS-06** Given des lignes de clé dont la valeur vaut `$(touch pwned)`, `` `id` `` et `${HOME}`, et des lignes non reconnues, When on lance `migrer-config.sh --appliquer`, Then ces valeurs et lignes sont recopiées à l'octet près, aucun fichier `pwned` n'est créé, et aucun fichier hors de `.factory.conf` et `.factory.local.conf` n'est écrit (liste des fichiers du dossier identique hors ces deux-là).

## 7. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| D-119 | F-41 ajouté (P2), PRD demandé par l'utilisateur ; `DUPLICATED_CODE_CHECK` nommé par l'utilisateur | RG-01, RG-02 |
| D-85 | Gardes de texte à l'identique | RG-17, CA-16, CA-18 |
| PRD 009 | `oui`/`non` exacts, défaut sûr, aucune clé ne permet de pousser ni de fusionner | RG-08, RG-09, CS-05 |

## 8. Questions
En attente de l'utilisateur : Q-01 à Q-08 (bloc ci-dessous). Le texte retient la recommandation de chacune.

## 9. Découpage proposé (issues)
| Issue | Contenu | Critères (champ `criteres` de l'issue) | Dépend de |
|---|---|---|---|
| 020-01 | Table de correspondance, lecture des nouveaux et anciens noms, avertissements, `config-factory.sh` (affichage, `--correspondance`, options), refus | CA-01, CA-02, CA-03, CA-06, CA-07, CA-09, CS-01, CS-02, CS-04 | aucune |
| 020-02 | Autres lecteurs (notification, fin d'issue, dashboard, critères, enveloppes d'agents), valeurs anglaises et anciennes valeurs, `.factory.conf` du dépôt et modèle | CA-04, CA-05, CA-08, CA-10, CA-11, CA-15, CS-05 | 020-01 |
| 020-03 | Commande `scripts/migrer-config.sh` et son lien | CA-12, CA-13, CA-14, CS-03, CS-06 | 020-02 |
| 020-04 | Documents actifs, gardes et fichier de référence des tests, recherche des anciens noms, README, CHANGELOG, UPGRADE, VERSION, inventaire | CA-16, CA-17, CA-18, CA-19 | 020-03 |

Entre 020-01 et 020-02, le `.factory.conf` de ce dépôt emploie encore les anciens noms : les scripts y écrivent des avertissements (sortie d'erreur seulement, comportement inchangé). Zones partagées : bibliothèque de configuration et `.factory.conf` (013, 016, 019, F-40), `AGENTS.md`, skill `deliver` et `factory/README.md` (013, 015, 018, 019) : ces issues ne partent pas en même temps que 020-01, 020-02 et 020-04 [À CLARIFIER Q-05].

## QUESTIONS
- **Q-01** (F-41) Table des nouveaux noms (RG-01, RG-02). Options : (a) table proposée telle quelle ; (b) table proposée avec retouches de l'utilisateur (points discutables : `AUTO_CLOSE_NEED` — « besoin » traduit par *need* —, `END_ISSUE_BUILD_ARGUMENTS` et `END_ISSUE_ALLOWED_SKIPPED_TESTS` — liés au script `fin-issue.sh` —, suffixes `COMPLIANCE`/`QUALITY`/`SECURITY` alors que les rôles restent `code-reviewer-conformite`…) ; (c) préfixes par domaine (`REVIEW_MODE`, `REVIEW_MAX_ITERATIONS`, `NOTIFY_…`, `ORCHESTRATOR_AUTO_…`). Recommandation : (a), ou (b) sur les points listés.
- **Q-02** (F-41) Valeurs fixes (RG-08, RG-09). Options : (a) valeurs gardées en français ; (b) valeurs anglaises (`yes`/`no`, `single`/`parallel`, `light`/`dark`/`auto`, `unknown`, `none` pour `DUPLICATED_CODE_CHECK`), anciennes valeurs acceptées avec avertissement pendant la transition, option `--theme` comprise ; (c) valeurs anglaises, anciennes refusées. Recommandation : (b).
- **Q-03** (F-41) Anciens noms (RG-04, RG-05, RG-10 à RG-13). Options : (a) lus avec avertissement jusqu'à la prochaine majeure, plus la commande de migration ; (b) refusés dès cette version (code 64, message qui donne le nouveau nom), plus la commande de migration ; (c) lus avec avertissement, sans commande de migration (renommage à la main par `UPGRADE.md`) ; (d) ignorés en silence comme toute clé inconnue (déconseillé : une notification ou une autorisation cesserait d'agir sans message). Recommandation : (a).
- **Q-04** (F-41) Version (RG-16). Options : (a) mineure (avec Q-03 a ou c : rien ne casse) ; (b) majeure 2.0.0 (obligatoire avec Q-03 b). Recommandation : (a), la suppression des anciens noms faisant l'objet d'un besoin ultérieur en majeure.
- **Q-05** (F-41) Ordre avec les PRD 013, 016, 019 et F-40, non livrés, qui ajoutent ou citent des clés. Options : (a) amender dès maintenant leurs PRD (et le futur PRD de F-40) pour nommer leurs clés en anglais (RG-02), sans transition pour ces clés ; F-41 livré à son tour, sans attendre ; (b) livrer F-41 avant eux, puis amender leurs PRD ; (c) livrer F-41 après eux, leurs clés entrant dans la table avec transition. Recommandation : (a) (pas de clé française ajoutée entre-temps ; les amendements sont du texte sur une branche `docs/`).
- **Q-06** (F-41) Périmètre des autres noms français. Options : (a) seulement les clés (avec `FACTORY_<CLÉ>` et la variable sans préfixe `DOSSIER_TESTS`) ; options de `config-factory.sh` (`--nettoyage-apres-fusion`…), `--correspondance`, `COMMANDE_VERIFY`, noms de scripts et de rôles dans un besoin à part ; (b) (a) plus les options de `config-factory.sh` renommées (`--cleanup-after-merge`…), anciennes gardées en alias ; (c) (b) plus `COMMANDE_VERIFY` → `VERIFY_COMMAND` avec la même transition. Recommandation : (a).
- **Q-07** (F-41) Documents historiques (RG-15). Options : (a) inchangés (entrées passées du CHANGELOG et d'UPGRADE, PRD livrés, issues, revues, backlog, leçons) ; (b) tous réécrits aux nouveaux noms. Recommandation : (a) (ils décrivent l'état d'une version passée ; le README donne la correspondance).
- **Q-08** (F-41) Commentaires de `.factory.conf`, du modèle et textes des messages. Options : (a) restent en français, ne changent que les noms cités ; (b) commentaires du modèle aussi en anglais. Recommandation : (a) (le besoin ne vise que les noms ; la langue du projet est le français).
