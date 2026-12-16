# PRD 042 : `worktree-issue.sh creer` part toujours de la base exacte
besoin: F-60

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** `scripts/worktree-issue.sh creer` crée la branche d'une issue à partir d'une « base » (par défaut `develop`, sinon `origin/develop`, `origin/HEAD`, `main`, `master` ; ou la valeur de `--base`). Il avertit aussi quand `develop` a du retard sur `origin/develop`. Mais Git lit un nom court (`develop`) en cherchant d'abord une étiquette de ce nom, avant la branche. Et sur macOS (disque insensible à la casse), un `git fetch` qui apporte une branche distante `DEVELOP` écrit le même fichier de référence que `origin/develop` : l'ancienne valeur est écrasée par celle de `DEVELOP`. Dans les deux cas, la nouvelle branche d'issue part d'un autre commit que celui de la vraie base, et l'avertissement de retard compare avec le mauvais commit, le tout sans message. Le contrôle de fusion de `nettoyer` a déjà été corrigé pour cela (PRD 027, issue 027-03) ; `creer` ne l'est pas.

**Ce que ce besoin change** (F-60)
1. La base de `creer` est toujours la **branche exacte** de ce nom (locale ou `origin/…`), jamais une étiquette homonyme ni une branche qui ne diffère que par la casse.
2. Une base `origin/…` n'est lue qu'après avoir reçu, du distant, **la branche de ce nom exact** ; `origin/<nom>` est alors remise à la valeur du distant.
3. L'avertissement de retard lit la même base exacte, jamais une valeur écrasée ou une étiquette.
4. Sans étiquette ni variante de casse, le comportement et la sortie sont identiques à aujourd'hui.

**Hors de ce besoin** : `nettoyer` (déjà corrigé par F-20) ; le nom de la branche de l'issue (PRD 027) ; un fetch complet qui rapporte une étiquette (aucune étiquette n'est supprimée ni interdite) ; les autres scripts qui lisent `origin/…` ; un distant dont le nom n'est pas `origin`.

Besoin : F-60 (`backlog.md`, P2, dépend de F-20). Constaté aux revues de 027-03 (2026-12-10) : l'écrasement de `origin/develop` sous macOS est **mesuré** (tests de 027-03, `develop` et `DEVELOP`) ; son effet sur `creer` et le cas des étiquettes sont **déduits de la lecture du code**, non reproduits : la première issue les reproduit (test RED) ; si l'un est réfuté, son critère reste en test de non-régression et aucun code ne change pour lui. Modèle : PRD 027 (RG-13, CA-09) et PRD 039 pour la forme. Le « produit » est la factory (scripts bash) ; les noms de scripts et les textes de messages sont des contrats. Contraintes : bash 3.2 à 5, macOS, Linux, Windows (Git Bash, WSL), aucune dépendance ajoutée ; aucun réseau dans les tests (distants locaux). Pas d'ADR.

## 1. Contexte et besoin

### Existant (observé par lecture de `creer` dans `develop`)
- **Choix de la base** : valeur de `--base`, sinon la première qui existe parmi `develop`, `origin/develop`, la branche visée par `origin/HEAD`, `main`, `master`. La base est ensuite validée et utilisée par son nom court. Sans base : « Aucune base trouvée … » (64) ; base inconnue : « Base inconnue : <base> » (64).
- **Mise à jour** : `creer` lance un `git fetch origin` complet avant de choisir la base ; un échec n'est qu'un avertissement.
- **Avertissement de retard** : si la base est une branche locale qui a un `origin/<base>`, nombre de commits de `origin/<base>` absents de la base, sur la sortie d'erreur : `Avertissement : <base> a <n> commit(s) de retard sur origin/<base> ; mettez-la à jour (git pull dans son worktree).` Rien si la base est déjà `origin/…`.
- **Sortie** : lignes `dossier :`, `branche :`, `base :` (commit et nom de la base).

### Observé (027-03, sous macOS, git 2.54)
- Un `git fetch` d'une branche distante `DEVELOP` à côté de `develop` écrit `origin/DEVELOP` dans le même fichier que `origin/develop` : `origin/develop` vaut alors le commit de `DEVELOP`.

### Supposé (à reproduire par les tests de l'issue 042-01 et 042-02)
- **S-1** : Git lit un nom court en essayant d'abord les étiquettes, puis les branches ; une étiquette `develop` (apportée par un fetch, ou posée) masque donc la branche `develop` pour la base, pour la création de la branche et pour la comparaison de retard.
- **S-2** : sous macOS, une branche locale `DEVELOP` seule est lue par Git comme `develop`.
- **S-3** : quand le distant porte `develop` et `DEVELOP`, `creer` sans `develop` locale part de `origin/develop` écrasée (commit de `DEVELOP`) ; avec `develop` locale, l'avertissement de retard compte contre l'écrasée.

## 2. Exigences et règles de gestion

### 2.1 Base exacte (branches locales et étiquettes)
- **RG-01 (nom complet)** La base d'une branche de la chaîne par défaut (`develop`, puis `origin/develop`, `origin/HEAD`, `main`, `master`) est lue par le nom complet de la branche (locale ou suivi distant), jamais par un nom court : une étiquette homonyme ne la masque jamais. La branche créée part du commit de la **branche** ; la ligne `base :` affiche ce commit et le nom court de la base, comme aujourd'hui.
- **RG-02 (existence exacte)** Une branche locale « existe » si son nom apparaît **exactement** dans la liste des branches locales (texte littéral, jamais motif), qu'elle soit en fichier ou compactée. Une branche qui ne diffère que par la casse (`DEVELOP` pour `develop`) n'est jamais prise pour elle, sous macOS comme sous Linux (où les deux peuvent coexister). La chaîne par défaut passe alors à son candidat suivant.
- **RG-03 (`--base`)** (Q-01 tranchée le 2026-12-15 par l'utilisateur : (a)) `--base <valeur>` : si la valeur est le nom exact d'une branche locale ou d'un suivi distant, la base est cette branche, même si une étiquette porte le même nom. Sinon la valeur est acceptée comme aujourd'hui (étiquette seule, commit, expression de révision). Si seule une variante de casse d'une branche existe, la valeur est « Base inconnue » (64), rien n'est créé. Il en va de même d'une expression de révision dont le nom en tête n'existe qu'en une variante de casse d'une branche (`develop^` avec seule `DEVELOP`) ; une expression dont le nom de départ est exact reste acceptée (décision de l'utilisateur du 2026-12-15).
- **RG-04 (rien d'écrit)** La résolution de la base n'écrit, ne déplace ni ne supprime aucune branche ni étiquette.

### 2.2 Base distante exacte
- **RG-05 (branche exacte reçue)** Quand la base est `origin/<n>` (par défaut ou par `--base`), `creer` reçoit du distant la seule branche `<n>`, **de ce nom exact**, et part de ce commit ; `origin/<n>` est réécrite avec ce commit (comme le contrôle de fusion de `nettoyer`, PRD 027 RG-13). Aucune étiquette n'est écrite par cette réception.
- **RG-06 (absente du distant)** Si le distant répond et ne porte pas la branche `<n>` exacte (seule une variante de casse, ou rien), `origin/<n>` n'est pas une base : la chaîne par défaut passe au candidat suivant ; avec `--base origin/<n>`, c'est « Base inconnue » (64). Une valeur de `origin/HEAD` qui vise un nom dans ce cas est traitée de même.
- **RG-07 (distant injoignable)** (Q-02 tranchée le 2026-12-15 par l'utilisateur : (a)) Si le distant ne répond pas, `origin/<n>` est lue telle quelle, comme aujourd'hui, après l'avertissement existant « fetch impossible, références distantes peut-être anciennes ». Aucune conclusion n'est tirée du distant ; la limite est notée dans l'en-tête du script.
- **RG-08 (pas de réception pour une base locale)** Une base qui est une branche locale n'entraîne aucune réception de branche du distant en dehors de l'avertissement de retard (RG-09).

### 2.3 Avertissement de retard
- **RG-09 (même base)** L'avertissement compare la branche **locale exacte** de la base à la branche **exacte** du distant, reçue comme en RG-05 : jamais une étiquette, jamais une référence `origin/…` écrasée par une variante de casse. Texte, sortie d'erreur et décompte inchangés ; rien n'est affiché si les deux branches existent et n'ont pas de retard, ou si le distant ne porte pas la branche exacte, ou s'il est injoignable (avertissement de fetch existant seul).
- **RG-10 (non-régression)** Sans étiquette ni variante de casse homonymes d'une base : codes, sorties standard et d'erreur, dossier, branche, base et références du dépôt identiques à ceux de `develop` avant la livraison, en structure bare comme en dépôt classique. `nettoyer`, `lister` et `initialiser` ne changent pas.

### 2.4 Entrées et messages
- **RG-11 (`--base` littérale)** La valeur de `--base` est un texte : jamais évaluée ni utilisée comme motif ou comme option Git. Une valeur qui commence par `-` est refusée (64, « Base inconnue »).
- **RG-12 (messages)** Les messages de refus disent la cause sans recopier de nom de branche voisine, d'étiquette ni de chemin interne ; « Base inconnue : <base> » cite la valeur donnée par l'utilisateur, comme aujourd'hui.

### 2.5 Documentation et version
- **RG-13** L'en-tête de `worktree-issue.sh` décrit la base exacte, le refus des étiquettes et variantes de casse, la réception de la branche du distant, la limite du distant injoignable (RG-07) ; `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` suivent la règle de versionnement (`factory/README.md`) ; aucun prompt n'est modifié.

## 3. Modèle de données
Aucune donnée persistante, aucune clé de configuration. Un seul état écrit par la livraison : `origin/<n>` remise à la valeur du distant (RG-05).

## 4. Messages (contrats)
| Cas | Message (stderr) | Code |
|---|---|---|
| Base inconnue (`--base`, variante de casse seule, `origin/<n>` absente du distant, valeur commençant par `-`) | `Base inconnue : <base>` (texte actuel) | 64 |
| Aucune base dans la chaîne | `Aucune base trouvée (develop, origin/develop, origin/HEAD, main, master) : passez --base.` (texte actuel) | 64 |
| Retard | `Avertissement : <base> a <n> commit(s) de retard sur origin/<base> ; mettez-la à jour (git pull dans son worktree).` (texte actuel) | 0 |
| Fetch impossible | `Avertissement : fetch impossible, références distantes peut-être anciennes.` (texte actuel) | 0 |
Aucun message nouveau : la livraison corrige le choix de la base, non son affichage.

## 5. Cas limites
- Étiquette `develop` et branche `develop` à des commits différents : la branche.
- Étiquette seule, sans branche de ce nom, avec `--base <étiquette>` : acceptée comme aujourd'hui (RG-03).
- Branches locales `develop` et `DEVELOP` (Linux) : `develop`. `DEVELOP` seule : jamais prise pour `develop` (RG-02).
- Distant avec `develop` et `DEVELOP` à des commits différents, clone sans `develop` locale : base = `develop` du distant, `origin/develop` corrigée (macOS) ou déjà exacte (Linux).
- Distant avec `DEVELOP` seule : `origin/develop` n'est pas une base (macOS : valeur écrasée ou résiduelle ; Linux : absente).
- Distant avec étiquette `develop` : écrite par le fetch complet comme aujourd'hui ; sans effet sur la base ni sur le retard.
- Base `origin/HEAD` visant `origin/main` : même traitement que `origin/develop`.
- Base `main` ou `master` locale seule : sans réception distante (RG-08).
- Sans `origin` : comportement actuel, aucun fetch ; distant supprimé ou refusant : RG-07.
- `--base feat/001-01-…` (branches empilées) avec étiquette homonyme : la branche.
- `--base` valant `develop^`, `HEAD~1`, une somme de contrôle de commit : acceptées comme aujourd'hui.

## 6. Critères d'acceptation
Tests dans `factory/scripts/tests/worktree-issue.sh` (dépôts et distants jetables, locaux ; aucun réseau), nommés `ca01_…`, `cs01_…`, aucun ignoré quel que soit le système de fichiers. Sous un système insensible à la casse (détecté par le test), la mesure complète ; sous un système sensible (Linux de la CI), le cas équivalent (les deux branches coexistent, `creer` lit la bonne). **Preuve avant / après** : sur `develop`, CA-01, CA-02, CA-05, CA-06 et CA-08 échouent (S-1 à S-3, sous macOS pour ceux qui touchent la casse), avec la commande et les valeurs mesurées consignées dans le rapport du développeur ; un critère dont le défaut est réfuté reste un test de non-régression et est dit.

- **CA-01** Given une étiquette `develop` posée sur un commit ancien et la branche `develop` locale plus avancée, When `scripts/worktree-issue.sh creer <issue>` s'exécute (sans `--base`), Then la branche créée pointe sur le commit de la **branche** `develop`, la ligne `base :` affiche ce commit, l'étiquette est inchangée.
- **CA-02** Given une étiquette `feat/001-01-x` sur un autre commit que la branche du même nom, When `creer <issue> --base feat/001-01-x` s'exécute, Then la base est la branche ; Given `--base` visant une étiquette sans branche homonyme, un commit (somme de contrôle) ou `develop^`, Then la base est acceptée comme avant.
- **CA-03** Given une branche locale `DEVELOP` et pas de `develop` locale, When `creer` s'exécute sans `--base`, Then `DEVELOP` n'est pas choisie : la base est le candidat suivant de la chaîne (aucune branche créée si aucun) ; When `creer <issue> --base develop` s'exécute, Then le code est 64 « Base inconnue : develop », aucune branche ni dossier créé. Sous un système sensible à la casse, avec `develop` et `DEVELOP` à des commits différents, la base est `develop`.
- **CA-04** Given `DEVELOP` seule sous un système insensible à la casse, When la liste des branches locales est lue, Then `develop` n'est pas jugée existante ; la création échoue ou passe au candidat suivant sans lire le commit de `DEVELOP` (mesure consignée avec la commande).
- **CA-05** Given un distant qui porte `develop` et `DEVELOP` à des commits différents, un clone sans `develop` locale, When `creer <issue>` s'exécute, Then la base est le commit de `develop` du distant, `origin/develop` vaut ce commit après la commande, la branche créée y pointe.
- **CA-06** Given un clone avec `develop` locale en retard de 2 commits sur `develop` du distant, qui porte aussi `DEVELOP` en retard de 5, When `creer` s'exécute, Then l'avertissement annonce 2 commits ; Given `develop` locale à jour sur `develop` du distant et `DEVELOP` en avance, Then aucun avertissement.
- **CA-07** Given un distant qui ne porte que `DEVELOP` (sans `develop`), un clone sans `develop` locale, When `creer` s'exécute sans `--base`, Then `origin/develop` n'est pas la base (la chaîne passe à `origin/HEAD` puis à `main`, selon le cas) ; When `creer --base origin/develop` s'exécute, Then le code est 64 « Base inconnue : origin/develop », rien n'est créé.
- **CA-08** Given un distant qui porte une étiquette `develop` sur un commit sans rapport avec la branche `develop`, When `creer` s'exécute avec `develop` locale en retard de 1 commit, Then l'avertissement annonce 1 commit et la base est la branche ; aucune étiquette n'est supprimée ni ajoutée par la réception ciblée.
- **CA-09** Given un distant injoignable (supprimé après le clone) et un clone dont `origin/develop` existe, When `creer` s'exécute sans `develop` locale, Then l'avertissement « fetch impossible » est affiché, `origin/develop` est lue telle quelle et la création réussit (code 0).
- **CA-10** Given un dépôt sans étiquette ni variante de casse (classique, puis structure bare), When `creer` s'exécute avec et sans `--base`, avec et sans retard, puis `nettoyer`, `lister` s'exécutent, Then sorties (standard et d'erreur), codes, arborescence et références sont identiques à ceux de `develop` avant la livraison (fichiers de référence).
- **CA-11** Given l'en-tête de `worktree-issue.sh`, When on le lit, Then il décrit RG-01 à RG-07 ; Given `factory/VERSION`, `CHANGELOG.md` et `UPGRADE.md`, Then ils décrivent le changement ; Given `run.sh`, Then CA-01 à CA-11 et CS-01 à CS-03 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour les issues de ce PRD, aucun test n'est ignoré et la suite ne modifie aucun fichier du dépôt de travail.

## 7. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : l'exactitude de la base d'une branche de travail (une branche créée sur un autre commit passe inaperçue jusqu'à la revue), les branches et étiquettes locales (aucune ne doit être déplacée).
- **Acteurs** : un distant ou un contributeur qui pousse une branche ou une étiquette aux noms trompeurs (`DEVELOP`, `develop`) ; un rédacteur d'issue ou un utilisateur qui passe `--base` ; un mainteneur sur un système insensible à la casse.
- **Points d'entrée** : `--base`, les noms de branches et d'étiquettes locaux et distants, les références du distant reçues par le fetch.

### Entrées externes
| Entrée | Format et borne | Refus | Valeur hostile testée |
|---|---|---|---|
| `--base <valeur>` | texte littéral : nom de branche exact, ou référence acceptée aujourd'hui ; ne commence pas par `-` | 64 | `-x`, `$(touch pwned)`, `develop*`, `de{1}`, `develop;touch pwned` (CS-01) |
| Noms de branches et d'étiquettes locaux et distants | lus par liste, comparés en texte, jamais en motif ni évalués | sans objet | `DEVELOP`, étiquette `develop`, `develop*` (CA-01, CA-03, CS-01) |
| Références reçues du distant | commit valide, branche de nom exact ; aucune étiquette écrite par la réception ciblée | base écartée (RG-06) | distant avec `DEVELOP` seule, avec `develop` et `DEVELOP` (CA-05, CA-07) |

### Catégories
- **A01** : sans objet (pas d'utilisateurs applicatifs ni de propriété de ressource).
- **A03 Injection** : la valeur de `--base` et les noms de références sont des données littérales, jamais des options, motifs ni commandes (RG-11, CS-01).
- **A04 Conception** : refus par défaut d'une base ambiguë (variante de casse, étiquette) ; la base distante est mesurée (RG-05, RG-06), non supposée.
- **A05 Configuration** : messages sans nom voisin ni chemin interne (RG-12).
- **A08 Intégrité** : la branche d'une issue part du commit de la vraie base ; aucune dépendance ajoutée ; aucune étiquette ni branche locale réécrite (RG-04, CS-02, CS-03).
- **A02, A06, A07, A09, A10** : non applicables (aucun secret, dépendance, identité, journal ; la réception ne vise que le distant déjà configuré, jamais une URL fournie).

### Critères d'acceptation de sécurité
- **CS-01** Given `--base` valant `-x`, `$(touch pwned)`, `develop*`, `de{1}`, `develop;touch pwned`, When `creer` s'exécute, Then aucune commande n'est lancée, aucun fichier `pwned` n'est créé, aucune branche n'est confondue par motif avec `develop`, chaque valeur invalide donne « Base inconnue » (64) et rien n'est créé.
- **CS-02** Given un dépôt avec étiquettes et branches locales, When `creer` s'exécute (avec et sans retard, base locale et base `origin/…`), Then la liste des références avant et après ne diffère que par `origin/<n>` de la base reçue (RG-05), la branche d'issue créée et son dossier ; la référence temporaire de réception n'existe plus ; aucune étiquette ni branche locale existante n'a changé de commit.
- **CS-03** Given la branche livrée, When on liste les fichiers modifiés par rapport à `develop`, Then tous sont `factory/scripts/worktree-issue.sh`, sous `factory/scripts/tests/`, `docs/`, `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md`, `factory/README.md` (si elle décrit `creer`) ou `backlog.md` (statuts) ; aucun prompt, aucune règle de refus d'outil, aucun autre script.

## 8. Seams de test
Le script lancé comme commande dans des dépôts jetables (classique et bare) avec un distant local : sortie, code, liste des références avant et après, commit pointé par la branche créée. Détection de la sensibilité à la casse comme dans le test de 027-03. Aucun test d'une fonction interne ; aucun test ne touche le dépôt courant.

## 9. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| Utilisateur, 2026-12-10/11 (D-170) | `creer` qui lit une base peut-être écrasée : besoin séparé F-60 | ce document |
| PRD 027, RG-13, CA-09 | Une référence `origin/…` est celle du distant ou ne conclut pas ; réécrite par réception ciblée | RG-05, RG-06 |
| Revue 027-03, constat 1 | Lecture par nom complet, étiquettes homonymes écartées | RG-01, RG-03 |
| `backlog.md` F-60 | Texte du besoin, repris sans reformulation | sections 1 et 2 |

## 10. Découpage proposé (issues)
| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 042-01 | Base locale exacte : étiquettes, variantes de casse locales, `--base`, valeurs hostiles | CA-01 à CA-04, CS-01 (5) | aucune |
| 042-02 | Base distante exacte, réception ciblée, avertissement de retard, distant injoignable | CA-05 à CA-09, CS-02 (6) | 042-01 |
| 042-03 | Non-régression, documentation, version, périmètre des fichiers | CA-10, CA-11, CS-03 (3) | 042-02 |

Chaque critère (CA-01 à CA-11, CS-01 à CS-03, soit 14) figure dans exactement une issue ; 5, 6 et 3 critères, sous la limite de 10 (`MAX_CRITERES_ISSUE`).

## 11. Questions
- **Q-01** [RÉSOLUE 2026-12-15, (a)] : valeur de `--base` quand une branche et une étiquette portent le même nom. Lecture retenue : RG-03 (a).
- **Q-02** [RÉSOLUE 2026-12-15, (a)] : base `origin/…` quand le distant ne répond pas. Lecture retenue : RG-07 (a).

## QUESTIONS
- **Q-01** [RÉSOLUE 2026-12-15, (a)] (F-60) `--base <nom>` avec une branche et une étiquette de même nom : (a) la branche l'emporte, une étiquette seule reste acceptée (recommandé : cohérent avec `nettoyer` et sans blocage) ; (b) refus (64) tant que les deux existent ; (c) les étiquettes ne sont plus jamais acceptées comme base (casse l'usage actuel).
- **Q-02** [RÉSOLUE 2026-12-15, (a)] (F-60) Distant injoignable et base `origin/<n>` (aucun moyen de savoir si elle est écrasée) : (a) on la lit telle quelle, avec l'avertissement de fetch existant (recommandé : `creer` ne détruit rien, la branche peut être recréée) ; (b) refus (code 1) sauf `--force`-like, à créer ; (c) on la lit avec un avertissement supplémentaire dédié.
