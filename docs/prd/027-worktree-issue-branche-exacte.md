# PRD 027 : `worktree-issue.sh` et `init-projet.sh` ne touchent que ce que l'issue nomme exactement

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** `scripts/worktree-issue.sh` crée et supprime le dossier de travail et la branche d'une issue, d'après le champ `branche:` de son en-tête (une donnée non fiable). Sur macOS (APFS, insensible à la casse), `branche: FEAT/y` désigne le même fichier de référence que `feat/y` : `creer` déplace alors vers `develop` la branche `feat/y` d'une autre issue (commits non fusionnés perdus au prochain `git gc`), et `nettoyer --branche` pour `FEAT/z` supprime `feat/z`. Le champ accepte aussi `refs/heads/main`, qui trompe le contrôle de fusion. `nettoyer --force` peut supprimer le mauvais dossier si la cible est un lien symbolique ou un worktree détaché (par exemple `develop` pendant un rebase). Enfin `factory/init-projet.sh`, qui copie des modèles dans un projet, écrit à travers un lien symbolique pendant et peut écrire hors du projet.

**Ce que ce besoin change** (F-20)
1. `creer` et `nettoyer` ne touchent que la branche nommée **exactement** : si seule une variante de casse existe (ou, pour `creer`, si une variante existe à côté), ils refusent (rien créé, déplacé ni supprimé).
2. Le champ `branche:` refuse les préfixes `refs/` et `heads/`.
3. Un dossier cible qui est un lien symbolique est refusé (`creer` comme `nettoyer`) ; un worktree détaché dont le chemin enregistré n'est pas le dossier attendu est refusé, même avec `--force`.
4. `init-projet.sh` n'écrit jamais à travers un lien symbolique, même pendant.
5. Un test prouve ou réfute qu'un `git fetch` d'une branche distante `MASTER` ou `maſter` écrase `origin/master`, que lit le contrôle de fusion de `nettoyer` ; le défaut n'est corrigé que si le test le prouve.

**Hors de ce besoin** : les gardes déjà livrées (noms `main`, `master`, `develop` et noms hors ASCII, refus depuis le dossier de l'issue) ; `factory/sync.sh` et `sync-claude.sh` ; les lecteurs du champ `branche:` autres que `worktree-issue.sh` (dashboard, `etat-issues.sh`) ; les branches distantes et les étiquettes comme cibles de `creer` ; le cas d'une branche locale existante au nom hors ASCII que APFS confond avec le champ ASCII (limite notée, RG-15).

Besoin : F-20 (`backlog.md`, P2 ; constats 10 de la revue 4 de 009-03 et 10 de la revue 1 de 010-03 ; `init-projet.sh` ajouté le 2026-11-26 par décision de l'utilisateur). Décisions de l'utilisateur au cadrage (2026-12-08) : section 8. Le « produit » est la factory (scripts bash) ; les noms de scripts et les textes de messages sont des contrats. Contraintes : bash 3.2 de macOS et bash 5, Linux de la CI, aucune dépendance ajoutée, aucun réseau (les « remotes » des tests sont des dépôts locaux). Pas d'ADR.

## 1. Contexte et besoin

### Existant (observé dans `develop`)
- **Champ `branche:`** : s'il est rempli, la branche est celle-là ; sinon `feat/<nom du fichier d'issue>`. Refusé (code 64, « Branche invalide dans l'en-tête de l'issue … ») : valeur commençant par `-`, contenant `..`, ou rejetée par `git check-ref-format`. `refs/heads/main` passe cette validation.
- **`creer`** : refuse `main`, `master`, `develop` quelle que soit la casse et tout nom hors ASCII `[A-Za-z0-9._/-]` (code 1, rien créé ni déplacé) ; refuse si la branche **exacte** existe (« existe déjà », code 1) ; refuse si le dossier existe (test d'existence : un lien symbolique pendant n'existe pas pour ce test).
- **`nettoyer`** : mêmes refus de noms ; refuse un dossier cible où une branche protégée est active ; refuse d'être lancé depuis le dossier de l'issue ; vérifie la fusion (`git merge-base --is-ancestor` sur la branche, la base locale et la base `origin/…` après un `git fetch origin`) ; sans `--force`, refuse un dossier qui n'est pas sur la branche (dont un HEAD détaché) ou qui contient des fichiers ignorés ; avec `--force`, supprime. `--branche` supprime la branche avec `git branch -d`. Sous APFS, la vérification de fusion et `git branch -d FEAT/z` résolvent `feat/z`.
- **Aucun** contrôle sur un lien symbolique en dossier cible ; le contrôle de branche protégée ne reconnaît qu'une branche **active** nommée (un worktree à HEAD détaché, par exemple `develop` en plein rebase, n'est pas reconnu).
- **`git fetch`** : `creer` et `nettoyer` lancent `git fetch -q origin` (suivi `+refs/heads/*:refs/remotes/origin/*`) ; une erreur ne bloque pas.
- **`init-projet.sh`** : copie chaque modèle vers sa destination seulement si `-e` est faux (un lien pendant n'« existe » pas), crée les dossiers parents, écrit avec une redirection ; ajoute des lignes à `.gitignore` créé par lui ; écrit `.factory-version` ; crée des liens `scripts/*.sh`. Aucun test de lien symbolique.

### Supposé (à vérifier par les tests de l'issue)
- Sous APFS, un `git fetch` qui apporte `refs/heads/MASTER` à côté de `refs/heads/master` peut écrire `refs/remotes/origin/MASTER`, c'est-à-dire le même fichier que `origin/master` : c'est l'objet de CA-09 (preuve ou réfutation).

## 2. Exigences et règles de gestion

### 2.1 Branche exacte (décision (a))
- **RG-01 (variante de casse, creer)** Quand le champ `branche:` (ou la branche par défaut) est égal, **sans tenir compte de la casse** (lettres ASCII), à une branche locale existante d'un **autre** nom (`FEAT/y` contre `feat/y`, `feat/Y`, `Feat/y`), `creer` refuse : code 1, aucune branche ni dossier créé, aucune branche existante déplacée. Si la branche exacte existe, le refus actuel (« existe déjà ») est inchangé et passe en premier.
- **RG-02 (variante de casse, nettoyer)** `nettoyer` refuse (code 1, rien supprimé, ni dossier ni branche, même avec `--force` ou `--branche`) quand la branche exacte n'existe pas mais qu'une variante de casse existe. Quand la branche exacte existe, le comportement actuel est inchangé (fusion vérifiée, suppression, refus sinon).
- **RG-03 (comparaison)** Les noms sont comparés en texte littéral (jamais comme motif, jamais comme option), au seul écart de casse ASCII ; les branches locales sont lues dans toutes les références locales, qu'elles soient en fichier ou compactées. L'indépendance du système de fichiers est voulue : le refus est le même sous Linux (où les deux branches pourraient coexister) et sous macOS.
- **RG-04 (préfixes)** Un champ `branche:` dont le premier composant (avant le premier `/`) est `refs` ou `heads`, **casse ignorée**, est un nom invalide : code 64, message « Branche invalide dans l'en-tête de l'issue <id> (champ « branche »). », rien créé ni supprimé, pour `creer` comme pour `nettoyer`. Une branche qui contient ces mots ailleurs (`feat/refs/x`, `refsx/y`, `headsup/z`) reste acceptée.
- **RG-05 (messages)** Les messages de refus ne recopient ni le champ `branche:` ni le nom de la branche voisine ; ils disent la cause (« n'en diffère que par la casse ») et que rien n'est créé, déplacé ou supprimé.

### 2.2 Dossier cible (décision (a))
- **RG-06 (lien symbolique)** (réponse Q-01 : (a)) `creer` **et** `nettoyer` refusent (code 1, rien créé ni supprimé, même avec `--force`) un dossier cible qui est un lien symbolique, qu'il vise un dossier, un fichier, un autre worktree ou rien (pendant). Le lien et sa cible ne sont ni lus, ni suivis, ni modifiés. Pour `creer`, un lien pendant, que le test d'existence actuel laisse passer, est donc refusé.
- **RG-07 (worktree détaché)** (réponse Q-02 : (a)) `nettoyer` refuse (code 1, rien supprimé, même avec `--force`) quand le worktree que Git enregistre pour le même dossier que la cible a un HEAD détaché **et** que son chemin enregistré n'est pas, octet pour octet, le chemin réel attendu (le dossier du conteneur, réel, suivi du nom attendu). Un worktree détaché au chemin attendu garde les règles actuelles (refus sans `--force`, suppression avec) : il n'est refusé que si son chemin enregistré diffère du dossier attendu.
- **RG-08 (develop en rebase)** Conséquence testée : un worktree de `develop` en rebase interrompu (HEAD détaché) enregistré sous un autre chemin qui désigne le dossier cible n'est jamais supprimé par `nettoyer`, même avec `--force`.

### 2.3 `init-projet.sh` (décision (b))
- **RG-09 (destination lien symbolique)** Si la destination d'une copie de modèle est un lien symbolique **pendant**, rien n'est écrit : la ligne `refusé     <chemin> : lien symbolique, rien n'est écrit` remplace `créé`. Si c'est un lien symbolique qui résout vers un fichier ou un dossier existant, rien n'est écrit non plus et la ligne `conservé   <chemin>` est inchangée (comportement actuel).
- **RG-10 (chemin parent)** Si un composant d'une destination (au-dessous de la racine du projet) est un lien symbolique, qu'il résolve ou non, aucun dossier ni fichier n'est créé à travers lui : même ligne `refusé`. Le dossier `scripts/` et les fichiers `.gitignore` et `.factory-version` sont dans ce cas comme les autres : ni `mkdir`, ni redirection, ni ajout (`>>`), ni création de lien `scripts/*.sh` à travers un lien symbolique (les liens `scripts/*.sh` créés par le script lui-même sont, eux, la fonction du script et restent créés dans un `scripts/` réel).
- **RG-11 (sortie)** (réponse Q-03 : (a)) Les autres fichiers sont traités normalement ; la dernière ligne de résumé ajoute `, <n> refusé(s)` si `n > 0` (inchangée sinon, octet pour octet) ; le code de sortie est 1 s'il y a au moins un refus, 0 sinon.
- **RG-12 (non-régression)** Sans lien symbolique à une destination ou sur son chemin : sortie et fichiers créés identiques, octet pour octet, à ceux d'avant (projet neuf, puis relance), aucun refus.

### 2.4 Fetch d'une branche distante en variante de casse (décision (c))
- **RG-13 (invariant)** Quel que soit le système de fichiers, `nettoyer` ne tient jamais pour **fusionnée** une branche qui n'est fusionnée que dans une branche distante dont le nom ne diffère de celui d'une base protégée (`main`, `master`, `develop`) que par la casse ou par des lettres hors ASCII (`MASTER`, `maſter`) ; `origin/master`, tel que le contrôle de fusion le lit après le `git fetch`, est la branche `master` du distant, ou le contrôle ne conclut pas à la fusion.
- **RG-14 (preuve ou réfutation)** Un test construit le cas (distant local avec `master` et `MASTER` à des commits différents, clone, branche d'issue fusionnée seulement dans `MASTER`) et mesure `origin/master` après le `git fetch` de `nettoyer`. Il tourne et réussit sur tous les systèmes : sous un système insensible à la casse (détecté par le test), il fait la mesure complète ; sous un système sensible (Linux de la CI), il vérifie le cas équivalent (les deux références coexistent, `nettoyer` lit la bonne) et ne s'ignore jamais (un test ignoré fait échouer la fin d'issue). Si la mesure sous système insensible à la casse **prouve** l'écrasement (RG-13 violé), l'issue corrige `nettoyer` dans le même lot, de sorte que RG-13 soit vrai, et le dit ; si elle le **réfute**, aucun code de production ne change et le résultat est consigné dans le rapport du développeur et dans une note de `docs/` citant la commande et la valeur mesurée.

### 2.5 Documentation et version
- **RG-15** (réponse Q-04 : (a)) Les en-têtes de `worktree-issue.sh` et de `init-projet.sh` décrivent les refus nouveaux ; l'en-tête de `worktree-issue.sh` note comme **limite** qu'une branche locale existante au nom hors ASCII que le système de fichiers confond avec un nom ASCII (`feat/ſy` et `feat/sy` sous APFS) n'est pas détectée ; `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` suivent la règle de versionnement de la factory (`factory/README.md`) ; aucun prompt n'est modifié.

## 3. Modèle de données
Aucune donnée persistante, aucune clé de configuration. Entrées : voir la section 7 (« Entrées externes »).

## 4. Messages (contrats)
| Cas | Message (stderr) | Code |
|---|---|---|
| `creer`, variante de casse | `Branche de l'en-tête de l'issue <id> : une branche existante n'en diffère que par la casse ; rien n'est créé ni déplacé.` | 1 |
| `nettoyer`, variante de casse seule | `Branche de l'en-tête de l'issue <id> : seule une branche qui n'en diffère que par la casse existe ; rien n'est supprimé, même avec --force.` | 1 |
| Préfixe `refs/` ou `heads/` | `Branche invalide dans l'en-tête de l'issue <id> (champ « branche »).` (texte actuel) | 64 |
| Dossier cible lien symbolique | `Le dossier cible de l'issue <id> est un lien symbolique : rien n'est créé ni supprimé.` | 1 |
| Détaché, chemin inattendu | `Le dossier de l'issue <id> est un worktree détaché dont le chemin réel n'est pas celui attendu : rien n'est supprimé, même avec --force.` | 1 |
| `init-projet.sh` | `refusé     <chemin> : lien symbolique, rien n'est écrit` ; résumé `, <n> refusé(s)` | 1 s'il y a un refus |
`<id>` est l'identifiant d'issue de la ligne de commande après contrôle ; aucun autre texte du champ ni du système de fichiers n'est recopié.

## 5. Cas limites
- `FEAT/y` alors que `feat/y` existe et que `FEAT/y` n'existe pas : refus ; `FEAT/y` alors que `FEAT/y` et `feat/y` existent (Linux) : « existe déjà » pour `creer` (exacte) ; `nettoyer` agit sur `FEAT/y` seulement.
- Variante au milieu du nom (`feat/Y`, `Feat/y`) : refus identique.
- Aucune branche, ni exacte ni variante : comportement actuel inchangé.
- `refs` seul comme nom, `refs/`, `REFS/heads/main`, `Heads/x` : invalides ; `feat/refs/x` : accepté.
- Un lien symbolique pendant en dossier cible : refus (et non « n'existe pas, rien à nettoyer »).
- `init-projet.sh` : lien symbolique circulaire à la destination : refusé, sans boucle ; destination dans un dossier lui-même lien vers `..` ou `/` : refusé.
- Branche locale existante à nom hors ASCII dont la forme repliée par APFS égale le champ ASCII (`feat/ſy` contre `feat/sy`) : hors périmètre, limite notée (RG-15).
- Branche distante seule (`origin/feat/y`) en variante de casse : sans effet (autre dossier de références).

## 6. Critères d'acceptation
Les tests sont dans `factory/scripts/tests/worktree-issue.sh` et `init-projet.sh` (dépôts et distants jetables, locaux), nommés `ca01_…`, `cs01_…` ; aucun n'est ignoré, quel que soit le système de fichiers. **Preuve avant / après** : sur `develop`, CA-01 à CA-08 échouent (sous Linux : la variante est créée ou supprimée ; sous macOS : `feat/y` déplacée) et CA-09 produit sa mesure ; après, ils réussissent.

- **CA-01** Given la branche `feat/y` portant un commit absent de `develop` et une issue dont le champ `branche:` vaut `FEAT/y` (puis `feat/Y`, puis `Feat/y`), When `scripts/worktree-issue.sh creer <issue>` s'exécute, Then le code est 1, aucun dossier ni branche n'est créé, `feat/y` pointe sur le même commit qu'avant ; Given `feat/y` exacte, Then « existe déjà » (code 1, inchangé) ; Given aucune variante, Then la création réussit comme avant.
- **CA-02** Given `feat/z` existante et une issue dont le champ vaut `FEAT/z` (sans branche `FEAT/z`), When `nettoyer <issue>` s'exécute, avec puis sans `--force`, avec puis sans `--branche`, Then le code est 1 pour chacun, `feat/z` existe toujours au même commit, aucun dossier n'est supprimé ; Given la branche exacte fusionnée, Then `nettoyer --branche` la supprime comme avant ; Given la branche exacte non fusionnée, Then le refus actuel est inchangé.
- **CA-03** Given les champs `refs/heads/main`, `refs/x`, `heads/x`, `REFS/heads/x`, `Heads/x`, When `creer` et `nettoyer` s'exécutent, Then le code est 64 avec le message de branche invalide, rien n'est créé ni supprimé ; Given `feat/refs/x`, `refsx/y`, `headsup/z`, Then les champs sont acceptés (création réussie).
- **CA-04** Given un dossier cible qui est un lien symbolique vers un dossier réel, vers un fichier, vers le dossier d'un autre worktree, et un lien pendant, When `nettoyer <issue> --force` (avec et sans `--branche`) puis `creer <issue>` s'exécutent, Then le code est 1 pour chacun avec le message de lien symbolique, le lien et sa cible sont inchangés (contenu, nombre d'entrées), la branche n'est ni créée ni supprimée.
- **CA-05** Given un worktree de la branche de l'issue, détaché, enregistré par Git sous un chemin passant par un lien symbolique du conteneur (même dossier que la cible, chemin enregistré différent du chemin attendu), When `nettoyer <issue> --force` s'exécute, Then le code est 1 avec le message de chemin inattendu et rien n'est supprimé ; Given le même worktree détaché enregistré au chemin attendu, Then sans `--force` le refus actuel (« pas sur la branche ») est inchangé, et avec `--force` il est supprimé comme avant.
- **CA-06** Given un projet vide et, tour à tour, une destination de modèle qui est un lien symbolique pendant vers un fichier hors du projet, vers un fichier inexistant dans un dossier existant hors du projet, circulaire, When `init-projet.sh` s'exécute, Then rien n'est écrit hors du projet (le fichier cible hors projet n'existe pas, ou garde son contenu et sa date), la ligne `refusé     <chemin> : lien symbolique, rien n'est écrit` est affichée ; Given un lien qui résout vers un fichier existant, Then la ligne `conservé   <chemin>` est inchangée.
- **CA-07** Given un composant de chemin qui est un lien symbolique vers un dossier hors du projet (`docs`, `.claude`, `scripts`, `docs/issues` tour à tour), puis `.gitignore` et `.factory-version` liens pendants, When `init-projet.sh` s'exécute, Then aucun fichier ni dossier n'est créé ou modifié hors du projet ; chaque destination concernée est `refusé` ; les autres fichiers du modèle sont créés ; l'ajout au `.gitignore` et la création des liens `scripts/*.sh` ne passent pas par le lien.
- **CA-08** Given un projet sans lien symbolique, When `init-projet.sh` s'exécute puis est relancé, Then les deux sorties et les fichiers créés sont identiques, octet pour octet, à ceux de `develop` avant la livraison (fichiers de référence), sans ligne `refusé` ni suffixe de résumé, code 0 ; Given au moins un refus, Then le résumé se termine par `, <n> refusé(s)` avec `n` exact et le code est 1.
- **CA-09** Given un distant local portant `master` et `MASTER` (et un second cas `maſter`) à des commits différents et une branche d'issue fusionnée seulement dans `MASTER` (`maſter`), un clone du distant, et une base `master`, When `nettoyer <issue>` lance son `git fetch`, Then `origin/master` vaut le commit de `master` du distant (ou n'a pas été modifié) et `nettoyer` ne déclare pas la branche fusionnée (refus de supprimer sans `--force`, code 1) ; **si** la mesure sous système insensible à la casse montre `origin/master` égal au commit de `MASTER`, le critère échoue (défaut prouvé) et l'issue corrige `nettoyer` jusqu'à ce qu'il réussisse ; **sinon** aucun code de production ne change ; sous système sensible à la casse, le test vérifie les mêmes assertions et réussit sans être ignoré.
- **CA-10** Given les en-têtes de `worktree-issue.sh` et `init-projet.sh`, When on les lit, Then ils décrivent les refus de RG-01 à RG-11 et, pour `worktree-issue.sh`, la limite des noms hors ASCII (RG-15) ; Given `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then ils décrivent le changement ; Given `run.sh`, When on le lance, Then CA-01 à CA-10 et CS-01 à CS-04 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour les issues de ce PRD, aucun test n'est ignoré, et la suite ne modifie aucun fichier du dépôt de travail.

## 7. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : les branches et commits non fusionnés (perte de travail), le dossier de `develop` et ses fichiers ignorés, les fichiers hors du projet (écrits par `init-projet.sh` à travers un lien), l'exactitude du contrôle de fusion.
- **Acteurs** : un rédacteur d'issue (champ `branche:` forgé ou maladroit), une contribution dont les dossiers contiennent des liens symboliques, un distant qui porte des branches aux noms trompeurs, un mainteneur sur un système insensible à la casse.
- **Points d'entrée** : voir ci-dessous.

### Entrées externes
| Entrée | Format et borne | Refus | Valeur hostile testée |
|---|---|---|---|
| Champ `branche:` | nom Git valide, ASCII `[A-Za-z0-9._/-]`, ni `-` en tête, ni `..`, premier composant ni `refs` ni `heads` (casse ignorée), pas `main`/`master`/`develop` (casse ignorée), aucune branche locale existante d'un autre nom à la casse près | 64 (invalide, préfixes), 1 (casse, protégée, hors ASCII) | `FEAT/y`, `refs/heads/main`, `Heads/x`, `feat/$(touch pwned)`, `maſter` (CA-01 à CA-03, CS-01) |
| Noms des branches locales existantes | lus comme texte, jamais évalués ni utilisés comme motif | sans objet | nom contenant `$()`, `.`, `{}`, `\` (CS-01) |
| Argument `<issue>`, `--base`, `--branche`, `--force` | inchangés | 64 | inchangé |
| Dossier cible (chemin déduit du conteneur et de la branche) | ni lien symbolique, ni worktree détaché de chemin inattendu | 1 | CA-04, CA-05, CS-02 |
| Entrées de `git worktree list --porcelain`, noms de branches distantes | lues comme texte | sans objet | `MASTER`, `maſter` (CA-09) |
| `init-projet.sh` : `--nom`, `--stack` | inchangés (hors besoin) | 64 pour `--stack` inconnue | inchangé |
| `init-projet.sh` : chemins de destination et composants existants | aucun lien symbolique ni sur la destination pendante, ni sur son chemin | refus affiché, code 1 | CA-06, CA-07, CS-03 |

### Catégories
- **A01 Contrôle d'accès** : `init-projet.sh` ne sort plus du projet (CS-03) ; `worktree-issue.sh` ne touche plus un dossier qui n'est pas celui de l'issue (CS-02). Pas d'utilisateurs applicatifs.
- **A03 Injection** : champ, noms de branches et chemins sont des données littérales, jamais évalués, jamais des motifs, des globs, des options ni des chemins construits sans contrôle ; les noms de branche existants sont lus par liste, pas par motif (CS-01).
- **A04 Conception** : refus par défaut (variante de casse, préfixe, lien, détaché) ; l'invariant de fusion (RG-13) est vérifié par une preuve, pas supposé.
- **A05 Configuration** : messages sans chemin interne ni valeur de champ (RG-05) ; `--force` ne lève aucun de ces refus.
- **A08 Intégrité** : aucune dépendance ajoutée ; seuls les deux scripts, leurs tests, la documentation, la version et (conditionnellement) le contrôle de fusion changent (CS-04).
- **A02, A06, A07, A09, A10** : non applicables (aucun secret, dépendance, identité, journal ; le `git fetch` ne vise que le distant déjà configuré, jamais une URL fournie).

### Critères d'acceptation de sécurité
- **CS-01** Given des branches locales `feat/a.b`, `feat/$(touch pwned)`, `feat/x{1}`, `feat/ÿ` et des champs `feat/axb`, `FEAT/A.B`, `feat/$(touch pwned)`, When `creer` et `nettoyer` s'exécutent, Then aucune commande n'est lancée, aucun fichier `pwned` n'est créé, `feat/axb` n'est pas confondu avec `feat/a.b` (comparaison littérale, pas par expression régulière), `FEAT/A.B` est refusé (variante de casse), et chaque refus a son message et son code.
- **CS-02** Given un worktree de `develop` en rebase interrompu (HEAD détaché, conflit réel) enregistré sous un chemin qui désigne le dossier cible de l'issue, When `nettoyer <issue> --force --branche` s'exécute, Then le code est 1, le dossier de `develop` et ses fichiers (suivis, ignorés, état du rebase) sont intacts, la branche n'est pas supprimée ; Given un lien symbolique cible, Then aucun message ne contient le chemin du lien, de sa cible ni le champ `branche:`.
- **CS-03** Given `init-projet.sh` lancé avec, tour à tour, des destinations ou composants en lien symbolique vers un dossier hors du projet, vers `..`, vers un dossier jetable qui joue le rôle de la racine du système, circulaire, pendant, When il s'exécute, Then l'arborescence et le contenu du dossier hors du projet sont identiques avant et après (comparaison de listes et de sommes de contrôle), et aucun message ne contient la cible du lien.
- **CS-04** Given la branche livrée, When on liste les fichiers modifiés par rapport à `develop`, Then tous sont `factory/scripts/worktree-issue.sh`, `factory/init-projet.sh`, sous `factory/scripts/tests/`, `docs/`, `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` ou `backlog.md` (statuts) ; aucun prompt, aucune règle de refus, aucun autre script ne change, sauf si CA-09 a prouvé le défaut (alors, seul le contrôle de fusion de `nettoyer`, déjà dans `worktree-issue.sh`).

## 8. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| Utilisateur, 2026-12-08 | Trois PRD, un par besoin ; périmètre complet de F-20 en 3 issues | ce document, section 10 |
| Utilisateur, 2026-12-08 (a) | Refus de casse (creer, nettoyer), préfixes `refs/` et `heads/`, dossier cible lien symbolique, worktree détaché au chemin réel inattendu | RG-01 à RG-08, CA-01 à CA-05, CS-01, CS-02 |
| Utilisateur, 2026-12-08 (b) | `init-projet.sh` n'écrit jamais à travers un lien symbolique, même pendant | RG-09 à RG-12, CA-06 à CA-08, CS-03 |
| Utilisateur, 2026-12-08 (c) | Un test prouve ou réfute le fetch de `MASTER` / `maſter` écrasant `origin/master` ; corrigé seulement si le test le prouve ; critère de constat avec comportement attendu dans les deux cas | RG-13, RG-14, CA-09 |
| Utilisateur, 2026-12-08, Q-01 (a) | `creer` ET `nettoyer` refusent un dossier cible lien symbolique | RG-06, CA-04 |
| Utilisateur, 2026-12-08, Q-02 (a) | Détaché refusé seulement si son chemin enregistré diffère du dossier attendu | RG-07, CA-05 |
| Utilisateur, 2026-12-08, Q-03 (a) | `init-projet.sh` continue, puis code 1 avec le nombre de refus dans le résumé | RG-11, CA-08 |
| Utilisateur, 2026-12-08, Q-04 (a) | Cas hors ASCII hors périmètre, noté comme limite | RG-15, CA-10, section 5 |
| `backlog.md` F-20 | Texte du besoin, repris sans reformulation | sections 1 et 2 |

## 9. Questions
- **Q-01** : réponse de l'utilisateur (2026-12-08), option (a) : `creer` et `nettoyer` refusent un dossier cible lien symbolique (RG-06).
- **Q-02** : réponse de l'utilisateur (2026-12-08), option (a) : un worktree détaché n'est refusé que si son chemin enregistré diffère du dossier attendu (RG-07).
- **Q-03** : réponse de l'utilisateur (2026-12-08), option (a) : `init-projet.sh` traite les autres fichiers, puis sort en code 1 avec le nombre de refus dans le résumé (RG-11).
- **Q-04** : réponse de l'utilisateur (2026-12-08), option (a) : une branche locale existante au nom hors ASCII confondue avec le champ par le système de fichiers est hors périmètre, notée comme limite (RG-15).

## 10. Découpage proposé (issues)
| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 027-01 | `worktree-issue.sh` : casse (creer, nettoyer), préfixes, lien symbolique, détaché, entrées hostiles, `develop` en rebase | CA-01 à CA-05, CS-01, CS-02 (7) | aucune |
| 027-02 | `init-projet.sh` : jamais d'écriture à travers un lien symbolique, sortie, code, non-régression | CA-06 à CA-08, CS-03 (4) | aucune |
| 027-03 | Test du fetch `MASTER` / `maſter` (preuve ou réfutation, correction conditionnelle), documentation, version, preuve de la suite | CA-09, CA-10, CS-04 (3) | 027-01 |

Chaque critère (CA-01 à CA-10, CS-01 à CS-04, soit 14) figure dans exactement une issue ; 7, 4 et 3 critères, sous la limite de 10 (`MAX_CRITERES_ISSUE`). 027-03 dépend de 027-01 car la correction éventuelle porte sur le contrôle de fusion de `nettoyer`, déjà modifié par 027-01 ; si CA-09 prouve le défaut, l'issue le corrige en RED puis GREEN.

## QUESTIONS : aucune
