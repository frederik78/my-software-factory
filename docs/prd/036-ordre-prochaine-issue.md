# PRD 036 : `--prochaine` suit un ordre explicite des PRD, puis la priorité du besoin

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** `scripts/etat-issues.sh --prochaine` rend la première issue prête dans l'ordre des numéros. Le 2026-11-29 il a proposé `008-03` (premier numéro démarrable) alors que l'utilisateur avait fixé, par la décision D-120, que les issues du PRD 013 passent avant `015-01`, et plus généralement avant le reste. Aucun moyen n'existe pour dire à la factory dans quel ordre livrer, ni pour que la priorité des besoins (P1, P2, P3 du backlog) pèse sur le choix.

**Ce que ce besoin change**
1. **Une clé de configuration `ISSUE_ORDER`** : une liste de numéros de PRD séparés par des virgules (par exemple `ISSUE_ORDER=013,015,006,016`), réglée comme les autres clés (`.factory.conf`, `.factory.local.conf`, variable `FACTORY_ISSUE_ORDER`) et lue par `scripts/config-factory.sh` (nouvelle option `--issue-order`). Absente ou vide : pas d'ordre explicite.
2. **Un nouvel ordre de choix** pour `scripts/etat-issues.sh --prochaine` parmi les issues prêtes (la définition d'une issue prête ne change pas) :
   1. les issues des PRD de la liste, dans l'ordre de la liste, puis, dans un PRD, par numéro d'issue ;
   2. puis toutes les autres issues, par priorité du besoin (P1 avant P2 avant P3), puis par numéro d'issue.
3. **Le dashboard suit la même règle** : la « prochaine issue prête » et la carte marquée `prochaine` sont celles de `--prochaine`.
4. **Une valeur hostile ou fausse est refusée, jamais devinée** : la valeur de `ISSUE_ORDER` est une donnée non fiable (chiffres et virgules seulement, longueur bornée, sans doublon, chaque PRD doit exister) ; sinon code 64 et message sans la valeur.

**Changement visible (décidé, Q-01)** : sans `ISSUE_ORDER`, l'ordre n'est plus « le premier numéro » mais « la meilleure priorité, puis le premier numéro ». Un projet dont les besoins ont des priorités différentes voit donc une autre issue proposée sans avoir touché sa configuration. C'est ce que dit le besoin F-44 ; le PRD le documente (version mineure, CHANGELOG, UPGRADE).

**Hors de ce besoin** : l'ordre d'affichage des cartes et du tableau (restent dans l'ordre des fichiers) ; les critères d'une issue prête, la limite de travail en cours (PRD 016) et les statuts effectifs (PRD 003) ; un ordre par issue (la liste porte des PRD) ; une clé d'ordre par besoin ; `scripts/statuts.sh` ; le démarrage automatique (règle 5) lui-même, qui continue d'appeler `--prochaine`.

**Points à ne pas manquer**
- Une issue à l'ordre favorable mais non prête (dépendance non levée, déjà `En cours`, limite atteinte) n'est jamais rendue : l'ordre ne choisit que parmi les issues prêtes.
- Une priorité illisible ou inconnue n'est pas une erreur : elle range l'issue après P3.
- Aucun appel Git de plus qu'avant (PRD 016, RG-15) : la clé et le backlog sont des fichiers.
- La règle est écrite à deux endroits (`etat-issues.sh` et `dashboard.sh`) ; une garde de test les compare.

Besoin : F-44 (`backlog.md`, P3, demandé par l'utilisateur le 2026-11-29). Décisions : D-120 (ordre de livraison du PRD 013 avant 015-01), D-129 (`--prochaine` : ordre explicite, puis priorité, puis numéro) et les réponses Q-01 à Q-07 (section 8). Le « produit » est la factory (scripts bash 3.2 et 5, aucune dépendance). Pas d'ADR : aucune décision structurante. Conventions des clés : PRD 020 (nom anglais, ordre de priorité `variable FACTORY_<CLÉ>` > `.factory.local.conf` > `.factory.conf` > défaut, code 64 sur valeur invalide, message sans la valeur).

## 1. Contexte et besoin

### Acteurs
- **Utilisateur** : règle `ISSUE_ORDER` (commun ou personnel) et relit l'issue proposée.
- **Session** : lit `--prochaine` pour démarrer la suite (règle 5, `DEMARRAGE_AUTO`) ou proposer l'étape suivante.
- **Dashboard** : affiche la prochaine issue prête.

### Existant observé (2026-12-09)
- `--prochaine` parcourt les issues dans l'ordre des fichiers de `docs/issues/` (trié par nom, donc par numéro) et rend la première dont le statut effectif est `À faire` et dont toutes les dépendances sont `Fait` (statut effectif). Avant, il refuse de rien désigner si la limite de travail en cours est atteinte (`WIP_LIMIT_ISSUES_IN_PROGRESS`, PRD 016, RG-12), code 1.
- Le dashboard recalcule la même règle sur les statuts déjà lus (PRD 003, RG-14 ; PRD 016, RG-13) ; un test compare les deux (PRD 003, CA-14).
- Le backlog porte une colonne `Priorité` (`P1`, `P2`, `P3`) par besoin ; chaque issue porte un champ `besoin:` (un identifiant, ou une liste dont le premier élément est le besoin principal, PRD 023).
- Les clés connues sont définies une seule fois ; `scripts/config-factory.sh` sans option les affiche toutes, dans un ordre fixe.
- Aucune clé d'ordre n'existe.

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **prête** : issue que `--prochaine` accepte aujourd'hui (statut effectif `À faire`, dépendances `Fait`, limite non atteinte) ; **numéro d'issue** : l'identifiant `<PRD>-<nn>` (par exemple `013-02`) ; **liste d'ordre** : valeur de `ISSUE_ORDER`.

### 2.1 La clé (F-44)
- **RG-01 (clé)** `ISSUE_ORDER` : liste de numéros de PRD à trois chiffres ASCII (Q-04), séparés par une virgule, sans espace ni autre caractère. Défaut : vide (aucun ordre explicite). Une valeur vide présente l'emporte sur un niveau moins prioritaire et désactive l'ordre (règle commune des clés).
- **RG-02 (priorité de lecture)** Du plus fort au plus faible : variable `FACTORY_ISSUE_ORDER`, `.factory.local.conf`, `.factory.conf`, défaut. Les fichiers ne sont jamais exécutés ni sourcés.
- **RG-03 (validité)** Une valeur est valide si et seulement si : elle est vide, ou elle a de 1 à 50 éléments, chacun exactement trois chiffres ASCII `0` à `9`, aucun élément vide (pas de virgule en tête, en queue ni doublée), aucun doublon, aucun autre caractère (espace, tabulation, saut de ligne, retour chariot, signe, lettre, chiffre non ASCII), et chaque numéro désigne un PRD existant : un fichier ordinaire `docs/prd/<numéro>-<nom>.md` (ni lien symbolique, ni dans un dossier `docs/prd` lien symbolique). Toute autre valeur est refusée en entier (aucune lecture partielle, Q-03).
- **RG-04 (refus)** Une valeur refusée : code 64, rien sur la sortie standard, et sur la sortie d'erreur exactement la ligne `ISSUE_ORDER invalide : 1 à 50 numéros de PRD à trois chiffres, existants, sans doublon, séparés par des virgules (voir .factory.conf, .factory.local.conf, FACTORY_ISSUE_ORDER).` La valeur n'est jamais recopiée dans un message, quelle que soit la raison du refus.
- **RG-05 (lecteurs)** La clé est lue (et validée) par `--prochaine` et par le dashboard, avant toute lecture des issues ; le mode tableau de `etat-issues.sh` et `statuts.sh` ne la lisent pas. Au dashboard, une valeur refusée arrête la génération (code 64, aucune page ; sous `--boucle`, la page précédente est gardée et la boucle réessaie), comme les clés du PRD 016 (RG-11).
- **RG-06 (`config-factory.sh`)** `scripts/config-factory.sh` sans option affiche `ISSUE_ORDER=<valeur telle que lue>` après les clés existantes, sans validation (comme les autres clés). `scripts/config-factory.sh --issue-order` (Q-02) affiche la valeur validée sur une ligne (ligne vide si aucun ordre) et rend 0 ; valeur refusée : RG-04. Les autres options et leur sortie ne changent pas ; `--issue-order` suivi d'un autre argument : usage, code 64.
- **RG-07 (modèle et dépôt, Q-05)** `factory/templates/.factory.conf` et `.factory.conf` de ce dépôt contiennent un commentaire (rôle, format, effet, exemple `ISSUE_ORDER=013,015,006,016`, refus) puis la ligne `ISSUE_ORDER=` (vide), placés près des clés de limites. Dans ce dépôt, la valeur personnelle se règle dans `.factory.local.conf` (non versionné), jamais dans le fichier commun.

### 2.2 L'ordre de `--prochaine` (F-44, D-129)
- **RG-08 (ordre)** Parmi les issues prêtes, `--prochaine` rend la première dans cet ordre :
  1. **groupe A** : issues dont le numéro de PRD figure dans la liste d'ordre, rangées par position du PRD dans la liste, puis par numéro d'issue croissant ;
  2. **groupe B** : toutes les autres issues, rangées par priorité du besoin (`P1`, puis `P2`, puis `P3`, puis priorité inconnue, RG-10), puis par numéro d'issue croissant.
  Sans liste d'ordre, toutes les issues sont dans le groupe B.
- **RG-09 (numéro d'issue)** Le numéro d'issue est comparé en deux parties : numéro de PRD puis rang `<nn>`, chacune comme un nombre entier (`013-9` avant `013-10`) ; un identifiant qui ne suit pas la forme `<chiffres>-<chiffres>` est rangé après les autres de son groupe et priorité, par ordre des octets de l'identifiant. Le résultat ne dépend ni de la langue (`LC_ALL`) ni de l'ordre des fichiers.
- **RG-10 (priorité d'une issue, Q-07)** La priorité d'une issue est celle du besoin principal de son champ `besoin:` (le seul identifiant, ou le premier d'une liste), lue dans la colonne `Priorité` (repérée par son nom, comme les autres colonnes) du premier tableau du backlog qui a les colonnes `ID`, `Statut` et `PRD`. Seules les valeurs exactes `P1`, `P2`, `P3` (majuscule, sans espace) ont un rang. Tout le reste est **priorité inconnue**, rangée après `P3`, sans erreur ni avertissement : cellule vide, `P4`, `p1`, texte, besoin absent du backlog, champ `besoin:` vide, colonne `Priorité` absente, `backlog.md` absent ou illisible. L'ordre d'égalité est RG-09.
- **RG-11 (issues prêtes inchangées)** La définition d'une issue prête, la limite de travail en cours, les codes de sortie (0, 1, 64), la sortie (un identifiant sur une ligne) et les messages d'avant sont inchangés ; l'ordre ne fait que choisir entre issues prêtes. Aucune issue prête : code 1, rien sur la sortie standard.
- **RG-12 (coût)** Aucun appel Git de plus qu'avant : le nombre d'appels Git de `--prochaine` et d'une génération du dashboard est celui d'avant, avec ou sans `ISSUE_ORDER`, pour 3, 12 et 50 issues (PRD 016, RG-15 ; PRD 003, RG-21). Le tri est borné : 500 issues et 500 besoins se trient sans attente perceptible (moins d'une seconde de plus sur la machine de test).
- **RG-13 (dashboard)** L'identifiant de « Prochaine issue prête » et la carte marquée `prochaine` sont ceux de `--prochaine` pour tout état (ordre, priorités, clé absente) ; la mention de limite atteinte (PRD 016, RG-13) et « Aucune issue prête. » sont inchangées. L'ordre des cartes, des colonnes et du tableau ne change pas.

### 2.3 Compatibilité, documentation et version
- **RG-14 (compatibilité, Q-01)** Clé absente ou vide : l'ordre est le groupe B seul (priorité, puis numéro). C'est un changement de comportement visible par rapport à la version précédente : il est écrit dans `factory/CHANGELOG.md` et `factory/UPGRADE.md` avec le moyen de retrouver exactement l'ordre par numéro seul (lister tous les PRD par ordre croissant dans `ISSUE_ORDER`). Aucune donnée à migrer ; aucune clé existante ne change.
- **RG-15 (documents)** `factory/README.md` (table de configuration, ligne de `config-factory.sh`, description de `--prochaine` et du dashboard), `AGENTS.md` et `factory/templates/AGENTS.md` (ligne de `scripts/etat-issues.sh` et de `scripts/config-factory.sh`, mêmes lignes dans les deux), la skill `deliver` (règle 5, là où elle décrit `--prochaine`), l'en-tête commenté de `scripts/etat-issues.sh`, `scripts/config-factory.sh` et `scripts/dashboard.sh` décrivent la clé, l'ordre et le refus. Les gardes de texte à l'identique (D-85) sont mises à jour par la même issue.
- **RG-16 (version, Q-06)** La version est la version mineure suivante libre au moment de la livraison de l'issue 036-03 (le numéro n'est pas fixé ici : d'autres besoins livrent des versions), avec entrée de `factory/CHANGELOG.md` et de `factory/UPGRADE.md` écrites à la main, et `factory/VERSION`. Si le mécanisme de fragments du PRD 029 est livré avant 036-03, la règle des fragments de ce PRD s'applique à la place : la note se dépose en fragment et aucun fichier de version n'est modifié par l'issue.

## 3. Modèle de données (point de vue métier)
- **Liste d'ordre** : suite de 0 à 50 numéros de PRD distincts, ordonnée.
- **Rang d'une issue prête** : (groupe, position du PRD ou rang de priorité, numéro de PRD, rang d'issue). Plus petit = proposé d'abord.
- Aucune donnée persistante nouvelle ; aucune écriture : la clé et le backlog sont lus seulement.

## 4. Contrats externes et messages
| Texte exact | Quand | Sortie | Code |
|---|---|---|---|
| `ISSUE_ORDER invalide : 1 à 50 numéros de PRD à trois chiffres, existants, sans doublon, séparés par des virgules (voir .factory.conf, .factory.local.conf, FACTORY_ISSUE_ORDER).` | valeur refusée (RG-04) | erreur | 64 |
| une ligne : la valeur validée (vide si aucun ordre) | `config-factory.sh --issue-order` | standard | 0 |
| `ISSUE_ORDER=<valeur>` (dernière ligne de la liste) | `config-factory.sh` sans option | standard | 0 |
| un identifiant d'issue, ou rien | `etat-issues.sh --prochaine` | standard | 0 ou 1 |
Usage d'`etat-issues.sh` (options) inchangé.

## 5. Cas limites
- Liste d'un seul PRD sans issue prête : le groupe B répond.
- PRD listé dont toutes les issues sont `Fait` ou bloquées : ignoré sans bruit.
- Issue d'un PRD listé mais dont le besoin est P3, face à une issue hors liste P1 : la liste l'emporte (D-129).
- Deux besoins de même priorité : numéro d'issue.
- Issue dont `besoin:` est une liste : premier élément (RG-10).
- Backlog avec plusieurs tableaux : le premier qui a les colonnes `ID`, `Statut`, `PRD` (comme les autres lecteurs) ; une ligne de besoin en double : la première.
- Priorité `P1` écrite avec des espaces de bord dans la cellule : les espaces de bord sont retirés (comme les autres cellules) ; `P 1` est inconnue.
- `ISSUE_ORDER` pointant un PRD dont toutes les issues sont absentes (PRD écrit, issues à venir) : valide.
- Sous `--boucle` : valeur devenue invalide en cours de route : génération en erreur, page précédente gardée.

## 6. Critères d'acceptation

Pour tous les critères : dépôts de test minimaux jetables (issues, backlog, PRD factices, `.factory.conf` écrits par le test), environnement nettoyé des `FACTORY_*`, sorties standard et d'erreur capturées séparément, aucun service externe, bash 3.2 et bash 5. Dans les exemples, les identifiants sont fictifs.

### La clé et sa lecture
- **CA-01** Given un projet sans réglage When on lance `scripts/config-factory.sh` sans option et `scripts/config-factory.sh --issue-order` Then la liste se termine par la ligne `ISSUE_ORDER=` (clé en dernière position, après `VERSION_FILE`), les lignes des autres clés sont celles d'avant, `--issue-order` écrit une ligne vide, le code est 0 et la sortie d'erreur est vide.
- **CA-02** Given `ISSUE_ORDER=013,015` dans `.factory.conf`, `ISSUE_ORDER=015` dans `.factory.local.conf` et `FACTORY_ISSUE_ORDER=016` dans l'environnement (les PRD 013, 015, 016 existent), puis la variable retirée, puis `.factory.local.conf` à `ISSUE_ORDER=` (vide), puis `FACTORY_ISSUE_ORDER=` (vide) avec la valeur du fichier commun When on lance `--issue-order` Then il rend `016`, `015`, vide, vide (une valeur vide présente l'emporte et désactive l'ordre), code 0.
- **CA-03** Given les valeurs `013`, `013,015,006,016` et une liste de 50 PRD existants distincts When on lance `--issue-order` Then la valeur est rendue telle quelle (une ligne), code 0, sortie d'erreur vide.
- **CA-04** Given, une par une, les valeurs `,013`, `013,`, `013,,015`, `013, 015`, ` 013`, `013 ` (variable d'environnement), `013` suivi d'un saut de ligne, d'un retour chariot, d'une tabulation, `13`, `0130`, `01a`, `+13`, `-13`, `０１３` (chiffres pleine chasse), `013,013`, 51 numéros distincts, un numéro sans fichier `docs/prd/<numéro>-*.md`, un numéro dont le seul fichier est un lien symbolique, un numéro dont le seul fichier est un dossier, et une valeur de 100 000 caractères When on lance `--issue-order` Then chaque cas rend 64, rien sur la sortie standard et exactement la ligne de refus de RG-04 sur la sortie d'erreur (la même pour tous les motifs, sans la valeur) ; la valeur de 100 000 caractères est refusée sans que le contrôle des PRD n'ait lieu (aucun accès au dossier `docs/prd`, vérifié par un dossier absent qui ne change pas le résultat : même ligne).
- **CA-05** Given `ISSUE_ORDER` invalide (ex. `013,013`) et des issues prêtes When on lance `scripts/etat-issues.sh --prochaine` Then code 64, rien sur la sortie standard, la ligne de RG-04 sur la sortie d'erreur, et aucune issue n'est proposée par repli sur un autre ordre ; And When on lance `scripts/etat-issues.sh` (tableau) et `scripts/statuts.sh` Then ils rendent ce qu'ils rendraient sans la clé (elle n'y est pas lue).

### L'ordre de `--prochaine`
- **CA-06** Given le dépôt livré When on lit `factory/templates/.factory.conf` et `.factory.conf` et on lance `scripts/config-factory.sh` dans ce dépôt Then chacun contient le commentaire de RG-07 et la ligne `ISSUE_ORDER=` (vide) près des clés de limites, `scripts/config-factory.sh` n'écrit aucun avertissement, et `--issue-order` y rend une ligne vide (la valeur personnelle se règle dans `.factory.local.conf`).
- **CA-07** Given des issues prêtes `008-03`, `013-02`, `015-01`, `006-04`, `016-01` (PRD 006, 008, 013, 015, 016 existants) et `ISSUE_ORDER=013,015,006,016` When on lance `--prochaine` à répétition, chaque fois après avoir passé l'issue rendue à `Fait` Then les rendus successifs sont `013-02`, `015-01`, `006-04`, `016-01`, puis `008-03` (hors liste en dernier) ; et Given la même liste, `013-02` non prête (dépendance non levée) Then c'est `015-01` qui est rendu (l'ordre ne choisit que parmi les prêtes).
- **CA-08** Given les issues prêtes `013-10`, `013-9` et `013-2` d'un PRD listé When on lance `--prochaine` Then il rend `013-2` ; et Given `013-2` passée à `Fait` Then `013-9`, puis `013-10` (comparaison numérique de chaque partie) ; et Given un identifiant hors forme (`013-x`) prêt avec `013-9` Then `013-9` passe avant.
- **CA-09** Given sans `ISSUE_ORDER` les issues prêtes `008-03` (besoin P3), `013-01` (besoin P1), `011-02` (besoin P2), `012-04` (besoin P1) When on lance `--prochaine` à répétition (issue rendue passée à `Fait`) Then les rendus sont `012-04`, `013-01` (P1 : numéro d'issue croissant, `012-04` avant `013-01`), `011-02`, `008-03` ; **preuve avant / après** : sur `develop` avant la livraison, la première réponse de ce dépôt est `008-03` ; après, `012-04`.
- **CA-10** Given des issues prêtes dont le besoin a la priorité `P4`, `p1`, `P 1`, vide ou est absent du backlog, un champ `besoin:` vide, et une issue avec `besoin: [F-02, F-01]` (F-02 est P3, F-01 est P1) When on lance `--prochaine` Then les issues à priorité inconnue passent après toute issue `P3`, entre elles par numéro d'issue, l'issue à liste suit la priorité de `F-02` (premier élément), sans erreur ni avertissement ; et Given `backlog.md` absent, puis sans colonne `Priorité`, puis illisible (contenu binaire) Then toutes les priorités sont inconnues, le résultat est l'ordre par numéro d'issue et le code est 0 ou 1 comme avant.
- **CA-11** Given les cas existants de `--prochaine` (issue prête, dépendances levées sur branche, limite atteinte, aucune issue prête) et leurs dépôts When ils sont rejoués avec et sans `ISSUE_ORDER` Then les critères de prête, les codes (0, 1, 64), la sortie, le message de limite atteinte et le nombre d'appels Git (mesuré avec un `git` de comptage pour 3, 12 et 50 issues) sont ceux d'avant ; les cas existants passent sans modification.
- **CA-12** Given les dépôts de CA-07 à CA-10 When on génère le dashboard après chaque état Then l'identifiant de « Prochaine issue prête » et l'unique carte marquée `prochaine` sont ceux de `--prochaine` (et « Aucune issue prête. » quand il rend le code 1, la mention de limite atteinte quand elle l'est), l'ordre des cartes est celui d'avant ; And Given `ISSUE_ORDER` invalide When on génère le dashboard Then code 64, aucune page n'est écrite, la ligne de RG-04 est sur la sortie d'erreur ; And Given `--boucle` et une valeur devenue invalide entre deux tours Then la page précédente est gardée, l'erreur est écrite et le tour suivant réessaie.

### Portabilité, documentation et version
- **CA-13** Given les dépôts de CA-07 à CA-10 When on les lance sous bash 3.2 et bash 5, avec `LC_ALL=C` puis une autre langue, et avec les outils de macOS et de Linux Then les résultats sont identiques octet pour octet, et aucun cas n'utilise une option réservée à un outil GNU (la suite des tests de la factory passe sur les deux plateformes de la CI).
- **CA-14** Given le dépôt livré When on lit `factory/README.md`, `AGENTS.md`, `factory/templates/AGENTS.md`, la skill `deliver` et les en-têtes commentés de `etat-issues.sh`, `config-factory.sh` et `dashboard.sh` Then ils décrivent la clé `ISSUE_ORDER`, l'ordre de RG-08, l'option `--issue-order`, le refus et le changement de comportement sans réglage ; les lignes d'`AGENTS.md` qui citent `etat-issues.sh` et `config-factory.sh` sont identiques dans le modèle ; les gardes de texte à l'identique sont à jour et la suite passe.
- **CA-15** Given le dépôt livré When on lit `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` Then la version est la version mineure suivante libre au moment de 036-03 (supérieure à toute version déjà livrée) avec entrée de CHANGELOG et d'UPGRADE écrites à la main (ou, si le PRD 029 est livré avant 036-03, un fragment et aucun fichier de version modifié), le CHANGELOG décrit la clé, l'ordre et le changement visible sans réglage, UPGRADE dit d'ajouter la clé au `.factory.conf` du projet (modèle : `factory/templates/.factory.conf`), de relancer `./factory/init-projet.sh` si besoin, comment retrouver l'ordre par numéro seul, qu'aucune donnée n'est à migrer.

## 7. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : le choix de l'issue démarrée par la session (un mauvais choix lance un travail hors ordre voulu) ; l'intégrité du poste qui lance les scripts ; les messages (aucune valeur de configuration recopiée).
- **Acteurs** : un fichier de configuration hostile (dépôt récupéré, branche fusionnée) ; une variable d'environnement hostile ; un backlog ou une issue aux cellules hostiles.
- **Points d'entrée** : `ISSUE_ORDER` (fichiers et variable `FACTORY_ISSUE_ORDER`), cellule `Priorité` et identifiants du backlog, champ `besoin:` des issues, noms des fichiers de `docs/prd/`.

### Catégories
- **A01 Contrôle d'accès** : la clé ne donne aucun droit ; elle ne permet ni de pousser, ni de fusionner, ni de démarrer une issue non prête (CS-06). Un lien symbolique n'est jamais suivi pour reconnaître un PRD (CA-04, CS-04).
- **A03 Injection** : la valeur est lue comme du texte, jamais sourcée, évaluée ni développée ; elle est validée en liste blanche de caractères AVANT toute autre utilisation, notamment avant de former un chemin `docs/prd/<numéro>-*` (CS-01, CS-04). Les cellules du backlog et les identifiants d'issue ne servent que de clés de comparaison, jamais de motif, d'option, de chemin ni de commande (CS-03).
- **A04 Conception** : échec fermé : une valeur invalide arrête la commande (code 64) au lieu de retomber sur un autre ordre (CA-05) ; une priorité inconnue est une valeur sûre (après P3) et non une erreur (CA-10) ; l'ordre ne choisit que parmi les issues prêtes et ne contourne pas la limite de travail en cours (CA-07, CA-11).
- **A05 Configuration** : message d'une ligne, sans valeur ni trace ; valeur par défaut sûre (vide) ; aucun chemin exposé.
- **A09 Journalisation** : aucune valeur de `ISSUE_ORDER` n'est écrite dans un message (CS-02).
- **A02, A06, A07, A08, A10** : non applicables (aucun secret, aucune dépendance, aucune identité ni désérialisation, aucun réseau).
- **Disponibilité** : longueur de la valeur refusée avant tout traitement (CA-04) ; tri borné (RG-12, CS-05).

### Validation des entrées
| Entrée | Règle | Refus |
|---|---|---|
| `ISSUE_ORDER` | RG-03 : liste blanche `0-9` et `,`, 1 à 50 éléments de 3 chiffres, sans doublon, PRD existants | code 64, ligne de RG-04 |
| Cellule `Priorité` | exactement `P1`, `P2`, `P3`, sinon inconnue | aucun refus, rang « inconnu » |
| Champ `besoin:` | premier identifiant, texte seul | aucun refus, rang « inconnu » |
| Identifiant d'issue | `<chiffres>-<chiffres>`, sinon rangé en dernier de son groupe | aucun refus |
| Arguments de `config-factory.sh --issue-order` | aucun autre argument | usage, code 64 |

### Critères d'acceptation de sécurité
- **CS-01** Given `ISSUE_ORDER=$(touch marque)`, `` `touch marque` ``, `013;touch marque`, `013 && touch marque`, `*`, `../013`, `$HOME`, `--help` et `013,${IFS}015`, en fichier et en variable `FACTORY_ISSUE_ORDER` When on lance `--issue-order`, `--prochaine` et le dashboard Then chaque cas rend 64, le fichier `marque` n'existe pas et rien n'est évalué ni développé.
- **CS-02** Given les valeurs refusées de CA-04 et de CS-01, dont une valeur reconnaissable (`jeton-factice-789`) When on lance `--issue-order`, `--prochaine` et le dashboard Then la sortie standard et la sortie d'erreur ne contiennent ni la valeur ni aucun de ses fragments, et la sortie d'erreur est exactement la ligne de RG-04.
- **CS-03** Given un backlog dont la cellule `Priorité` vaut `$(touch marque)`, `` `id` ``, `.*`, `P1\|P3`, `*`, `-`, une valeur de 100 000 caractères, ou contient un saut de ligne ou un octet de contrôle, et des issues dont `besoin:` vaut `.*`, `F-0[1-9]`, `$(touch marque)`, un identifiant de 100 000 caractères, et des identifiants d'issue hostiles (`013-$(touch marque)`) When on lance `--prochaine` et le dashboard Then ces valeurs sont des priorités inconnues ou des identifiants hors forme, rangés comme tels (CA-10), aucun fichier `marque` n'existe, aucune erreur n'est écrite, et un besoin dont l'identifiant est un motif (`F-.`) n'est pas confondu avec un autre (comparaison par égalité de texte).
- **CS-04** Given `ISSUE_ORDER=013` avec `docs/prd` lui-même lien symbolique vers un dossier hors du dépôt qui contient `013-x.md`, puis `docs/prd/013-x.md` lien symbolique vers un fichier hors du dépôt, puis un dossier nommé `013-x.md` Then chaque cas est refusé (code 64) comme un PRD inconnu, rien n'est lu hors du dépôt ; et Given `ISSUE_ORDER=013` et un fichier nommé `docs/prd/013-$(touch marque).md` ou contenant des caractères de contrôle Then le PRD est reconnu seulement par son préfixe de trois chiffres suivi de `-`, le nom n'est ni évalué ni recopié dans un message.
- **CS-05** Given 500 issues prêtes et un backlog de 500 besoins, avec puis sans `ISSUE_ORDER` de 50 PRD, et un backlog de plus de 1 Mio When on lance `--prochaine` et le dashboard Then le résultat est celui de la règle (ou toutes priorités inconnues pour le backlog trop gros, sans erreur), le temps ajouté par le tri est de moins d'une seconde, et aucun appel Git n'est ajouté (RG-12).
- **CS-06** Given `DEMARRAGE_AUTO=no` puis `yes` et un ordre valide qui désigne une issue non prête (dépendance non levée, déjà `En cours`, limite atteinte) When on lance `--prochaine` Then cette issue n'est jamais rendue et, limite atteinte, rien n'est rendu (code 1) ; And Given les textes modifiés par CA-14 When on les compare à ceux d'avant Then seules les lignes qui décrivent `--prochaine`, `ISSUE_ORDER` et la version changent : les règles « INTERDIT », les conditions de D-86 et les autres clés sont mot pour mot celles d'avant.

## 8. Décisions reflétées et questions tranchées
| Décision | Contenu | Reflété dans |
|---|---|---|
| D-120 | Les issues du PRD 013 passent avant 015-01 : ordre de livraison explicite | RG-01, RG-08, CA-07 |
| D-129 | Ordre explicite (`ISSUE_ORDER`), puis priorité du besoin, puis numéro d'issue | RG-08, RG-10, CA-09 |
| PRD 003 (RG-14, CA-14) | Règle de la prochaine issue prête, dashboard et script identiques | RG-11, RG-13, CA-12 |
| PRD 016 (RG-11, RG-12, RG-13, RG-15) | Refus code 64, limite atteinte, dashboard, coût Git | RG-05, RG-11, RG-12, CA-11, CA-12 |
| PRD 020 | Nom anglais, valeurs sûres, refus sans la valeur, ordre de lecture | RG-01, RG-02, RG-04 |
| PRD 023 (RG-10) | Besoin principal d'une issue = premier élément de sa liste | RG-10 |
| D-85 | Gardes de texte à l'identique | RG-15, CA-14 |

Réponses du 2026-12-09 : Q-01, Q-03 et Q-05 tranchées par l'utilisateur ; Q-02, Q-04, Q-06 et Q-07 : recommandation adoptée.
| Q | Question | Réponse retenue |
|---|---|---|
| Q-01 | Comportement sans `ISSUE_ORDER` | (a), utilisateur : priorité puis numéro (RG-08, RG-14) |
| Q-02 | Nom de l'option de `config-factory.sh` | (a) `--issue-order` (RG-06) |
| Q-03 | Valeur ou PRD inconnu | (a), utilisateur : refus total, code 64, dashboard compris (RG-03 à RG-05) |
| Q-04 | Forme d'un numéro de PRD | (a) exactement trois chiffres (RG-01, RG-03) |
| Q-05 | Valeur dans le `.factory.conf` du dépôt | (a), utilisateur : vide ; réglage personnel dans `.factory.local.conf` (RG-07, CA-06) |
| Q-06 | Version et note de version | (a) version mineure suivante libre au moment de 036-03, notes écrites à la main ; règle des fragments du PRD 029 si livré avant (RG-16, CA-15) |
| Q-07 | Priorité d'une issue de plusieurs besoins | (a) premier besoin de la liste (RG-10) |

## 9. Découpage en issues (indicatif, à valider par l'utilisateur)
Chaque critère CA/CS (CA-01 à CA-15, CS-01 à CS-06) figure dans exactement une issue ; aucune ne dépasse 8 critères.

| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 036-01 | Clé `ISSUE_ORDER` : lecture, ordre de priorité des niveaux, validation en liste blanche, refus sans la valeur, option `--issue-order`, refus de `--prochaine`, valeurs hostiles | CA-01, CA-02, CA-03, CA-04, CA-05, CS-01, CS-02, CS-04 | aucune |
| 036-02 | Ordre de `--prochaine` et du dashboard : groupes A et B, priorité, numéro, priorités inconnues, non-régression et coût, cellules hostiles, tri borné | CA-07, CA-08, CA-09, CA-10, CA-11, CA-12, CS-03, CS-05 | 036-01 |
| 036-03 | Modèle et `.factory.conf` du dépôt, portabilité, documents, version, CHANGELOG, UPGRADE, aucun droit nouveau | CA-06, CA-13, CA-14, CA-15, CS-06 | 036-02 |

Décompte : 036-01 = 8 (CA-01 à CA-05, CS-01, CS-02, CS-04) ; 036-02 = 8 (CA-07 à CA-12, CS-03, CS-05) ; 036-03 = 5 (CA-06, CA-13, CA-14, CA-15, CS-06) ; total 21 = 15 CA + 6 CS, aucun doublon ni oubli.

Seams de test : `factory/scripts/tests/config-factory.sh`, `etat-issues.sh` et `dashboard.sh` (dépôts jetables, `git` de comptage existant pour le coût, comparaison script / dashboard existante) ; tests de documents dans les fichiers `doc-*.sh`. Zones partagées : bibliothèque de configuration, `AGENTS.md`, skill `deliver`, `factory/README.md` : 036-01 et 036-03 ne partent pas en même temps que les besoins qui les modifient.

## QUESTIONS : aucune
