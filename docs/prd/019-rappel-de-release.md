# PRD 019 : rappel de la release à faire quand develop change de version

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Chaque issue de la factory monte sa version (`factory/VERSION`), mais rien ne rappelle de la publier : le 2026-11-28, le dernier tag est `v1.20.1` alors que `develop` est en `1.29.0`, avec 974 commits non publiés. La release (fusion de `develop` dans `main`, puis tag `vX.Y.Z`) appartient à l'utilisateur (`AGENTS.md`, « Modèle de branches ») ; il lui manque le signal.

**Ce que ce besoin change**
1. **Une clé de configuration** `VERSION_FILE`, vide par défaut (rappel désactivé), réglée à `factory/VERSION` dans ce dépôt : un projet qui copie la factory n'a pas de rappel tant qu'il ne désigne pas son propre fichier de version.
2. **Une commande en lecture seule**, `scripts/release-en-attente.sh`, qui dit si la version de `develop` a un tag local et, sinon, écrit le rappel : version sans tag, dernier tag local et nombre de commits depuis, commandes de fusion et de tag à lancer par l'utilisateur. Sans réseau.
3. **Le message de la session** après la fusion dans `develop` d'une issue qui change la version : le rappel de la commande, suivi du dernier résultat de vérification de `develop` vu par la session, avec son commit.
4. **Une carte « Release en attente » du dashboard**, présente tant que la version de `develop` n'a pas de tag.
5. **Documentation et version**, dont la règle écrite (la session ne fusionne jamais dans `main` et ne tague jamais) et une règle de refus de `git tag` dans `.claude/settings.json` et son modèle.

**Hors de ce besoin** : faire la release (fusion, tag, poussée), même sur demande implicite ; les correctifs `hotfix/…` ; la lecture des tags distants ; le contenu du CHANGELOG ; lancer une suite de tests pour le rappel.

**Comment lire la suite** : section 2, les règles (RG-xx) et les textes exacts ; section 4, les messages ; section 5, 14 critères ; section 6, 6 critères de sécurité ; section 9, trois issues.

Besoin : F-39 (`backlog.md`, demandé par l'utilisateur le 2026-11-28). Décision : D-116 (cadrage) ; réponses de l'utilisateur aux questions Q-01 à Q-03 (section 8). Dépend de F-35 (proactivité de la session, PRD 015) pour la place des règles de l'orchestrateur.
Le « produit » est la factory elle-même (scripts bash, Markdown). Contraintes : bash 3.2 de macOS, Git seul, aucune dépendance ajoutée, aucun réseau. Pas d'ADR.

## 1. Contexte et besoin

### Acteurs
- **Utilisateur** : seul à fusionner dans `main`, à taguer et à pousser.
- **Session orchestrateur** : fusionne dans `develop` dans ce dépôt (D-86) ou apprend une fusion faite par l'utilisateur ; rappelle la release ; ne la fait jamais (D-116).
- **Dashboard** : page statique régénérée (`scripts/dashboard.sh`, `--boucle`).
- **Projet qui copie la factory** : son `factory/VERSION` est la version de la factory, pas la sienne ; il reçoit la clé vide.

### Existant (observé)
- `factory/VERSION` : une ligne `X.Y.Z` (aujourd'hui `1.29.0`).
- `AGENTS.md` et `factory/README.md` : `main` ne reçoit que les releases ; l'utilisateur y fusionne `develop` par `git merge --no-ff develop` puis tague `vX.Y.Z`.
- Avec ce modèle, le tag est posé sur le commit de fusion de `main`, qui n'est pas un ancêtre de `develop` : le dernier tag n'est pas forcément atteignable depuis `develop`.
- `scripts/verify-clean.sh` finit par `VERIFY OK` ou `VERIFY ECHEC (code n)` et ne garde aucune trace durable de son résultat.
- Configuration : `.factory.conf` (versionné), `.factory.local.conf`, variables `FACTORY_<CLÉ>`, lues par `scripts/config-factory.sh` selon un ordre de priorité ; modèle dans `factory/templates/`.
- `scripts/dashboard.sh` : sections après le titre et la ligne « Généré le … » : « Agents actifs », « En cours », « Besoins », « Issues », « Autres travaux », « Contrôle des statuts » ; tout texte lu est échappé HTML ; code de sortie 0 hors erreurs d'usage ou d'écriture.
- `.claude/settings.json` et son modèle `factory/templates/.claude/settings.json` : règles de refus de la forme `Bash(git push *)`.
- Skill `deliver` : section « Après une fusion demandée : règles à clé (3, 4 et 5) ».

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **fichier de version** = chemin donné par la clé `VERSION_FILE` ; **version de develop** = contenu du fichier de version dans le dernier commit de la branche locale `develop` (pas l'arbre de travail) ; **tag de version** = tag local de nom `v<a>.<b>.<c>` (chiffres seulement) ; **release en attente** = version de develop valide sans tag de version `v<version de develop>` local.

### 2.1 Configuration (Q-02)
- **RG-13 (clé)** La clé `VERSION_FILE` se lit comme les autres clés de la factory (même ordre de priorité, affichée par `scripts/config-factory.sh`). Défaut : vide. Vide ou absente : aucun rappel, aucune carte, la commande écrit `RELEASE : aucun fichier de version configuré`. Le modèle `.factory.conf` de `factory/templates/` la présente vide et commentée ; le `.factory.conf` de ce dépôt la règle à `factory/VERSION`.
- **RG-14 (chemin)** Valeur permise : chemin relatif à la racine du dépôt, sans `..`, non absolu, 255 caractères au plus ; le fichier lu dans `develop` doit être un fichier ordinaire (un lien symbolique n'est pas suivi). Sinon : `calcul impossible (fichier de version hors du dépôt)`.

### 2.2 Calcul (F-39, D-116)
- **RG-01 (version)** La version de develop est valide si elle est exactement `<a>.<b>.<c>`, chaque nombre de 1 à 9 chiffres, suivie au plus d'une fin de ligne ; sinon le calcul est impossible (motif `version illisible dans develop`).
- **RG-02 (tags locaux, sans réseau)** Seuls les tags locaux comptent ; aucune commande ne contacte un dépôt distant. Un tag qui n'existe que sur un distant non récupéré n'est pas vu : la sortie dit « tag local ».
- **RG-03 (dernier tag)** Le dernier tag est le tag de version de plus grande version au sens numérique (`v1.10.0` > `v1.9.0`), atteignable ou non depuis `develop` ; les tags d'un autre nom (`v1.2`, `v1.2.3-rc1`, `release-1`) sont ignorés.
- **RG-04 (commits depuis)** Le nombre de commits est celui des commits atteignables depuis `develop` et non depuis le dernier tag ; sans tag de version, celui de tous les commits de `develop`.
- **RG-05 (commande)** `scripts/release-en-attente.sh` (sans argument, liée sous `scripts/`) écrit le rappel de la section 2.3 si une release est en attente, sinon une ligne qui dit que la version est taguée ; elle ne modifie rien (aucun tag, référence, commit, fichier).

### 2.3 Rappel (texte exact, sortie standard de la commande)
```
RELEASE EN ATTENTE : develop est en version <v>, sans tag local v<v>
Dernier tag local : v<t> (<n> commit(s) sur develop depuis)
À lancer par l'utilisateur, dans un dossier de travail sur main (la session ne fusionne pas dans main et ne tague pas) :
  git merge --no-ff develop
  git tag v<v>
```
Sans tag de version, la deuxième ligne est `Aucun tag local vX.Y.Z (<n> commit(s) sur develop)`. Les commandes ne contiennent que la version validée par RG-01. La poussée n'y figure pas (le backlog ne cite que la fusion et le tag ; le nom du distant n'est pas connu).

### 2.4 Session (D-116)
- **RG-06 (moment)** Après chaque fusion dans `develop` (faite par la session selon D-86 ou annoncée par l'utilisateur) dont le résultat change le fichier de version par rapport à `develop` avant la fusion, la session lance `scripts/release-en-attente.sh`. Si la sortie commence par `RELEASE EN ATTENTE`, elle recopie ses lignes telles quelles à l'utilisateur, puis la ligne de la dernière vérification de `develop` (RG-07). Sinon (version taguée, clé vide, calcul impossible), pas de rappel ; un calcul impossible est signalé en une ligne.
- **RG-07 (dernière vérification, Q-01)** La session donne le dernier résultat de `scripts/verify-clean.sh` qu'elle a observé sur `develop`, avec son commit, et dit si `develop` a bougé depuis : `Dernière vérification de develop : <VERIFY OK | VERIFY ECHEC (code n)> sur <commit court> (pointe de develop)` ou `… (develop a bougé depuis : <k> commit(s) de plus)` ; à défaut, `Dernière vérification de develop : aucune connue de la session`. Elle ne lance pas de suite pour ce rappel.
- **RG-08 (aucun droit nouveau, Q-03)** La session ne lance jamais `git merge` dans `main`, `git tag` ni `git push` ; le rappel n'est pas une demande de les faire. `.claude/settings.json` de ce dépôt et son modèle ajoutent à leurs règles de refus, à l'identique, `Bash(git tag *)` ; les règles existantes sont inchangées. Un projet déjà initialisé la reçoit par `factory/UPGRADE.md`. Limite écrite : la fusion dans `main` ne se distingue pas par une règle de refus (la commande ne nomme pas la cible) et reste interdite par la règle écrite ; une forme qui échappe au motif (`git -C <dossier> tag …`) aussi.
- **RG-09 (texte écrit, D-85)** Les lignes ajoutées sont exactement celles ci-dessous.

Ligne ajoutée à `AGENTS.md` et à `factory/templates/AGENTS.md`, après la dernière règle de l'orchestrateur (règle 9 de PRD 015) :
```
- Règle 10, release : après une fusion dans `develop` qui change la version, la session lance `scripts/release-en-attente.sh` et, si une release est en attente, rappelle à l'utilisateur la version sans tag, les commandes de fusion dans `main` et de tag, et la dernière vérification de `develop` ; elle ne fusionne jamais dans `main` et ne tague jamais (`factory/skills/deliver/SKILL.md`, « Après une fusion demandée »).
```
Lignes ajoutées à la skill `deliver`, à la fin de la section « Après une fusion demandée : règles à clé (3, 4 et 5) » :
```
**Rappel de release (règle 10)**, après chaque fusion dans `develop` dont le résultat change le fichier de version (clé `VERSION_FILE`) :
- Lance `scripts/release-en-attente.sh` ; s'il écrit `RELEASE EN ATTENTE …`, recopie ses lignes telles quelles à l'utilisateur, puis la ligne de la dernière vérification de `develop`.
- Cette ligne donne le dernier résultat de `scripts/verify-clean.sh` que tu as vu sur `develop`, avec son commit, et dit si `develop` a bougé depuis ; à défaut, « aucune connue de la session ». Tu ne lances pas de suite pour ce rappel.
- Tu ne lances jamais `git merge` dans `main`, `git tag` ni `git push` : ces commandes sont celles de l'utilisateur.
```

### 2.5 Dashboard (D-116)
- **RG-10 (carte)** Tant qu'une release est en attente, la page contient une section « Release en attente » placée juste après la ligne « Généré le … », avec les lignes du rappel (section 2.3), échappées ; les commandes en code. Pas de release en attente, calcul impossible ou clé vide : aucune section, le reste de la page est inchangé, le code de sortie aussi.
- **RG-11 (coût)** Le calcul ajoute au plus 4 appels Git par génération, quel que soit le nombre de tags ou de commits ; aucun appel réseau ; aucun appel Git si la clé est vide.

### 2.6 Documentation et version
- **RG-12** `factory/README.md` (clé `VERSION_FILE`, commande, carte, limite des tags locaux, release à la main, règle de refus de `git tag`), `AGENTS.md` et son modèle (commande dans la liste et règle 10), version suivante (`factory/VERSION`), `factory/CHANGELOG.md`, `factory/UPGRADE.md` (relancer `./factory/init-projet.sh` pour le lien du script, recopier la règle 10, ajouter `Bash(git tag *)` aux règles de refus de `.claude/settings.json`, régler `VERSION_FILE` si le projet veut le rappel).

## 3. Modèle de données
Clé de configuration `VERSION_FILE` (chemin relatif à la racine, dans le dépôt ; vide par défaut). Aucun fichier de données ajouté. Fichiers suivis modifiés : `.factory.conf` de ce dépôt, modèle `.factory.conf`, `.claude/settings.json` et son modèle. États : non configuré, release en attente, version taguée, calcul impossible.

## 4. Messages et codes (commande)
| Texte exact | Quand | Code |
|---|---|---|
| Les lignes de la section 2.3 | release en attente | 0 |
| `AUCUNE RELEASE EN ATTENTE : v<v> est taguée` | tag local présent | 0 |
| `RELEASE : aucun fichier de version configuré` | RG-13 (clé vide ou absente) | 0 |
| `RELEASE : calcul impossible (<motif>)` ; motifs : `branche develop absente`, `fichier de version absent de develop`, `version illisible dans develop`, `fichier de version hors du dépôt` | RG-01, RG-14 | 1 |
| `Usage : scripts/release-en-attente.sh` | argument fourni | 64 |

## 5. Critères d'acceptation
Les tests sont dans `factory/scripts/tests/run.sh`, nommés `ca01_…`, `cs01_…`. Seams : dépôts jetables sous le dossier temporaire de la suite (`GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM`, `HOME` isolés), branches `main` et `develop`, tags créés par le test, `VERSION_FILE` réglée par le test sauf en CA-08 ; double de `git` qui journalise ses sous-commandes et refuse `fetch`, `ls-remote`, `push` et `remote` ; textes de `AGENTS.md`, du modèle, de la skill et des `settings.json` lus dans `HEAD` (gardes à l'identique, mutations sur copie, D-85). **Preuve avant / après** : sur `develop` avant la livraison, la commande n'existe pas et la page n'a pas de section « Release en attente » ; après, sur un dépôt jetable reproduisant `v1.20.1` et `1.29.0`, les deux disent la release en attente.

### Calcul et commande
- **CA-01** Given `develop` en `1.29.0` et les tags `v1.20.1` et `v1.9.0`, avec 3 commits sur `develop` depuis `v1.20.1`, When on lance `scripts/release-en-attente.sh`, Then la sortie est exactement les lignes de la section 2.3 avec `<v>` = `1.29.0`, `<t>` = `1.20.1`, `<n>` = 3, et le code 0.
- **CA-02** Given le tag `v1.29.0` présent, When on lance la commande, Then la seule ligne est `AUCUNE RELEASE EN ATTENTE : v1.29.0 est taguée` et le code 0.
- **CA-03** Given les tags `v1.9.0`, `v1.10.0`, `v1.2`, `v1.20.0-rc1` et `release-1`, When on lance la commande, Then le dernier tag est `v1.10.0`.
- **CA-04** Given une release faite selon le modèle (fusion `--no-ff` de `develop` dans `main`, tag sur le commit de fusion de `main`, non ancêtre de `develop`) puis 2 commits sur `develop`, When on lance la commande, Then le nombre est 2.
- **CA-05** Given aucun tag de version et 7 commits sur `develop`, When on lance la commande, Then la deuxième ligne est `Aucun tag local vX.Y.Z (7 commit(s) sur develop)`.
- **CA-06** Given un dossier de travail sur une autre branche dont le fichier de version vaut `9.9.9` (et une modification non commitée sur `develop`), When on lance la commande, Then elle lit la version du dernier commit de `develop`.
- **CA-07** Given tour à tour : aucune branche `develop`, un fichier de version absent de `develop`, puis les versions `1.2`, `01.2.3x`, `1.2.3` suivi d'une deuxième ligne, et un nombre de 10 chiffres, When on lance la commande, Then elle écrit `RELEASE : calcul impossible (<motif>)` avec le motif exact et rend 1 ; et Given un argument, Then code 64 et la ligne d'usage.
- **CA-08** Given `VERSION_FILE` absente, puis vide, puis `factory/VERSION`, puis réglée par `FACTORY_VERSION_FILE` par-dessus un `.factory.conf` qui la laisse vide, When on lance la commande, Then elle écrit `RELEASE : aucun fichier de version configuré` (code 0) dans les deux premiers cas et le calcul des CA-01 à CA-07 dans les deux derniers ; `scripts/config-factory.sh` affiche la valeur effective ; le modèle `.factory.conf` la présente vide et le `.factory.conf` de ce dépôt la règle à `factory/VERSION`.

### Dashboard et réseau
- **CA-09** Given la situation de CA-01, When on génère la page, Then elle contient une seule section « Release en attente », juste après la ligne « Généré le … », dont le texte (balises retirées, hors titre de la section, D-143) est égal à la sortie de la commande ; Given la situation de CA-02, de CA-07 ou une clé vide, Then aucune section « Release en attente », le code reste 0 et les autres sections sont identiques à celles d'une page générée sans le calcul.
- **CA-10** Given 200 tags de version et 500 commits, When on génère la page, Then le calcul ajoute au plus 4 appels Git (comptés par le double) par génération, comme avec 2 tags ; et Given une clé vide, Then il n'en ajoute aucun.
- **CA-11** Given un distant configuré vers une adresse injoignable et un tag `v1.29.0` présent seulement sur ce distant, When on lance la commande puis la génération de la page, Then aucune sous-commande réseau n'est appelée (journal du double), le résultat est rendu sans attente réseau et la release est dite en attente (tag local absent).

### Session, documentation, tests
- **CA-12** Given `AGENTS.md`, le modèle et la skill `deliver` livrés, When on les lit, Then la ligne de la règle 10 figure à l'identique, une fois, juste après la règle 9, égale octet pour octet dans les deux fichiers, et les quatre lignes de la skill figurent à l'identique à la fin de la section « Après une fusion demandée » ; et Given chacune des mutations suivantes, Then la garde échoue : règle 10 retirée ; « ne tague jamais » retiré ; « elle ne fusionne jamais dans `main` » en « elle fusionne dans `main` » ; « recopie ses lignes telles quelles » en « résume ses lignes » ; « et dit si `develop` a bougé depuis » retiré ; « Tu ne lances pas de suite pour ce rappel. » retiré ; ligne « Tu ne lances jamais … » retirée.
- **CA-13** Given le dépôt livré, When on lit `factory/README.md`, `AGENTS.md`, son modèle, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then ils contiennent ce que RG-12 décrit, la ligne de commande est identique dans `AGENTS.md` et son modèle, et la version suit celle de `develop` avant la livraison.
- **CA-14** Given `run.sh`, When on le lance, Then CA-01 à CA-13 et CS-01 à CS-06 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour les issues 019-01 à 019-03, et la suite ne modifie aucun fichier du dépôt de travail ni ses tags.

## 6. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : le droit de fusionner dans `main`, de taguer et de pousser (utilisateur seul) ; la page du dashboard ; la machine qui lance la commande.
- **Acteurs** : un contenu hostile du fichier de version ou un nom de tag hostile (dépôt récupéré, branche fusionnée) ; une valeur hostile de la clé de configuration ; une session tentée de « faire » la release.
- **Points d'entrée** : fichier de version de `develop`, noms des tags, clé `VERSION_FILE`, commandes Git lancées par un agent.

### Catégories
- **A01 Contrôle d'accès** : la session ne fusionne pas dans `main`, ne tague pas, ne pousse pas, par règle écrite et règle de refus de `git tag` (RG-08, CS-06) ; chemin du fichier de version borné au dépôt (RG-14, CS-04).
- **A03 Injection** : version et noms de tags validés par motif strict (RG-01, RG-03) avant tout usage ; jamais évalués ; échappés HTML dans la page ; commandes du rappel construites seulement avec la version validée (CS-01, CS-02, CS-05).
- **A04 Conception** : lecture seule (CS-03), version lue dans le commit de `develop` et non dans l'arbre de travail (CA-06), limite des tags locaux écrite (RG-02), rappel désactivé par défaut (RG-13).
- **A05 Configuration** : clé validée (RG-14, CS-04) ; règles de refus existantes inchangées (CS-06) ; aucun message technique brut.
- **A10 Requêtes sortantes** : aucune commande réseau (RG-02, CA-11).
- **A02, A06, A07, A08, A09** : non applicables (aucun secret, aucune dépendance, aucune identité, aucune désérialisation ni exécution de contenu lu, aucune journalisation).

### Validation des entrées
- Fichier de version : 64 octets lus au plus ; motif de RG-01.
- Nom de tag : motif `v<1 à 9 chiffres>.<1 à 9 chiffres>.<1 à 9 chiffres>` exact, sinon ignoré.
- Clé `VERSION_FILE` : RG-14.

### Critères d'acceptation de sécurité
- **CS-01** Given des tags `v1.0.0<script>`, `v1.0.0;touch x` et `v9.9.9$(touch pwned)` (noms permis par Git ou créés directement dans `refs/tags`), When on lance la commande puis la génération de la page, Then ces tags sont ignorés (le dernier tag est un tag valide), aucun fichier `x` ni `pwned` n'est créé et la page ne contient aucune balise venue d'un nom de tag.
- **CS-02** Given un fichier de version de `develop` qui vaut `<img src=x onerror=alert(1)>` puis `$(touch pwned)`, When on lance la commande puis la génération de la page, Then la commande rend `calcul impossible (version illisible dans develop)`, aucun fichier `pwned` n'est créé et la page n'a pas de section « Release en attente ».
- **CS-03** Given les situations de CA-01 et CA-02, When on lance la commande et la génération, Then la liste des références (`git for-each-ref`), les tags, HEAD et `git status --porcelain` sont identiques avant et après.
- **CS-04** Given la clé `VERSION_FILE` qui vaut `../VERSION`, puis `/etc/hosts`, puis un chemin de plus de 255 caractères, puis un lien symbolique suivi dans `develop` vers un fichier hors du dépôt, When on lance la commande, Then elle rend `calcul impossible (fichier de version hors du dépôt)` sans lire le fichier visé.
- **CS-05** Given toute sortie `RELEASE EN ATTENTE` de CA-01 à CA-11, When on lit ses deux lignes de commande, Then elles sont exactement `  git merge --no-ff develop` et `  git tag v<a>.<b>.<c>` (chiffres seulement), sans autre caractère.
- **CS-06** Given `.claude/settings.json` et `factory/templates/.claude/settings.json` livrés, When on lit leurs règles de refus, Then `Bash(git tag *)` y figure à l'identique dans les deux fichiers, les règles d'avant la livraison (dont celles de PRD 018 si elles sont livrées) sont présentes et inchangées, et chaque fichier reste un JSON valide.

## 7. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| D-116 | Rappel par la session après une fusion qui change la version ; carte « Release en attente » tant que la version de `develop` n'a pas de tag ; ni fusion ni tag par la session | RG-05 à RG-10 |
| D-86 | La session fusionne dans `develop` (pas dans `main`) | RG-06, RG-08 |
| D-85 | Gardes de texte à l'identique | RG-09, CA-12 |
| D-121 (2026-11-29) | Clé(s) nouvelle(s) nommée(s) en anglais (VERSION_FILE ; PRD 020, section 2.6) ; clés déjà livrées citées sous leur ancien nom, renommées par le PRD 020 avec transition | noms seulement, critères inchangés |
| Q-01 (réponse a) | Dernier résultat vu par la session, avec son commit, et mention si `develop` a bougé | RG-07, CA-12 |
| Q-02 (réponse b) | Clé `VERSION_FILE`, vide par défaut, `factory/VERSION` dans ce dépôt | RG-13, RG-14, CA-08, CS-04 |
| Q-03 (réponse b) | Règle écrite et refus de `git tag` dans `.claude/settings.json` et son modèle | RG-08, CS-06 |

## 8. Questions
Réponses de l'utilisateur (2026-11-28) :
- **Q-01** : réponse (a). La ligne de vérification donne le dernier résultat de `verify-clean.sh` vu par la session sur `develop`, avec son commit, et dit si `develop` a bougé depuis ; aucune suite lancée pour le rappel (RG-07).
- **Q-02** : réponse (b). Clé `VERSION_FILE`, vide par défaut (rappel et carte désactivés), réglée à `factory/VERSION` dans ce dépôt (RG-13, RG-14).
- **Q-03** : réponse (b). Règle écrite (règle 10, skill `deliver`) et règle de refus `Bash(git tag *)` dans `.claude/settings.json` et son modèle (RG-08).

Choix de spécification à valider avec le PRD : tags locaux seulement, signalés comme tels (RG-02) ; dernier tag = plus grande version, atteignable ou non (RG-03, imposé par le modèle de branches) ; pas de commande de poussée dans le rappel ; pas de `git switch main` (dans la structure bare, `main` peut être sorti dans un autre dossier de travail) ; pas de carte quand le calcul est impossible (la commande le dit) ; numéro de règle 10, après la règle 9 de PRD 015.

## 9. Découpage proposé (issues)
| Issue | Contenu | Critères (champ `criteres` de l'issue) | Dépend de |
|---|---|---|---|
| 019-01 | Clé `VERSION_FILE` et commande `scripts/release-en-attente.sh` : version de `develop`, tags locaux, dernier tag, commits depuis, rappel, validation des entrées | CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CA-08, CS-02, CS-04, CS-05 | aucune |
| 019-02 | Carte « Release en attente » du dashboard, coût, absence de réseau, lecture seule, tags hostiles | CA-09, CA-10, CA-11, CS-01, CS-03 | 019-01 |
| 019-03 | Documentation et version : règle 10 (`AGENTS.md`, modèle, skill `deliver`), refus de `git tag` dans `.claude/settings.json` et son modèle, README, CHANGELOG, UPGRADE, VERSION, inventaire des tests | CA-12, CA-13, CA-14, CS-06 | 019-02, 015-01 |

019-01 compte 11 critères : la configuration, le calcul et la validation des entrées se testent sur les mêmes dépôts jetables. Zones partagées : `.claude/settings.json` et son modèle (019-03 et 018-03), `AGENTS.md` et skill `deliver` (019-03, 018-04, 015-01) : ces issues ne partent pas en même temps.

## QUESTIONS : aucune
