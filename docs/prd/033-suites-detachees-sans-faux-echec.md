# PRD 033 : une suite lancée en détaché passe ou échoue comme la même suite lancée directement

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** `scripts/lancer-suite.sh` lance une suite (fin d'issue, suite avec l'historique, `develop`) en détaché, pour qu'elle survive à la fermeture du terminal (D-126). Le processus détaché (commande interne `executer`) transmet à la suite deux choses qui ne lui appartiennent pas, de sorte que la même suite donne un autre résultat qu'en lancement direct. Constaté le 2026-12-08 sur `lancer-suite.sh lancer avant-fusion 023-02` : 7 échecs sur 5991, alors que `fin-issue.sh` lancé directement en donne 0.
1. **Un signal `HUP` ignoré.** L'instance détachée ignore `HUP` pour survivre ; un signal ignoré est hérité par tous les processus fils. Les tests de signaux de la suite (`ca09_HUP` de `dashboard.sh`, `ca39_signal HUP` et `ca18_signal HUP` de `consigner.sh`) envoient `HUP` à un script qui ne peut plus l'intercepter : ils voient le code 137 ou 0 au lieu de 129 ou 1.
2. **Une variable d'environnement interne.** `LANCER_SUITE_EXECUTEUR=1`, posée pour autoriser `executer`, reste dans l'environnement de la suite. Le test `cs01_« executer fin-issue 001-01 »` (refus attendu, code 64) obtient 1 : la commande interne se croit autorisée.
3. **Une langue forcée (constaté en lisant le code, non cité par le backlog).** Le script force `LC_ALL=C` pour lui-même ; la suite le reçoit aussi, alors que lancée directement elle garde la langue de l'utilisateur.

**Ce que ce besoin change**
1. La suite (et tous ses fils) démarre avec les signaux `HUP`, `INT`, `QUIT` et `TERM` à leur comportement par défaut, comme en lancement direct ; la variable interne n'est plus dans son environnement ; sa langue est celle du lanceur.
2. Le détachement (D-126) reste garanti : un signal envoyé au groupe de processus du lanceur, ou la fermeture de son terminal, n'atteint ni l'instance détachée ni la suite. La protection vient de la séparation du lanceur (session ou groupe de processus propre), non d'un signal ignoré.
3. Un test lance `lancer-suite.sh` sur une suite réduite qui relève ce qu'elle reçoit (signaux, variables) et le prouve : échec avant la correction, vert après ; les quatre tests cités passent par `lancer-suite.sh` comme en lancement direct.
4. La règle « suite avec l'historique directement dans le worktree » est levée (décision de l'utilisateur du 2026-12-08), mais seulement une fois la correction livrée et prouvée par une suite détachée réelle verte : `AGENTS.md`, son modèle et la skill `deliver` redisent alors que `lancer-suite.sh lancer avant-fusion` est la voie avant une fusion.

**Hors de ce besoin** : toute autre fonction de `lancer-suite.sh` (verrou, journal, état, types de suites, codes de sortie, messages) ; le contenu des tests de signaux eux-mêmes ; les autres règles de D-86 (conditions de fusion : revue APPROUVÉ et `FIN-ISSUE OK`).

**Points à ne pas manquer**
- Le correctif ne doit pas retirer le détachement : le cas CA-02 du PRD 021 (HUP puis TERM au groupe du lanceur, avec et sans `setsid`) reste vert.
- Un signal envoyé directement au groupe de l'instance détachée atteindra désormais la suite (c'est le comportement d'un lancement direct) ; la protection de D-126 est que le lanceur et son terminal ne sont jamais dans ce groupe.
- `executer` reste refusé sans la variable : seule sa fuite vers la suite disparaît.
- La levée de la règle est la dernière étape et dépend de la preuve réelle : tant qu'elle n'est pas faite, la règle actuelle s'applique.

Besoin : F-54 (`backlog.md`, P2, demandé par l'utilisateur le 2026-12-08). Décisions : D-124 à D-126 (PRD 021), D-86 (fusion, règle de la suite avec l'historique), réponses du 2026-12-08 (section 8). Le « produit » est la factory (scripts bash 3.2 et 5, aucune dépendance) : les codes de sortie, messages, journal et verrou de `lancer-suite.sh` sont ici des contrats ; aucune autre structure de code n'est décrite. Pas d'ADR : aucune décision structurante.

## 1. Contexte et besoin

### Acteurs
- **Session** : lance `scripts/lancer-suite.sh lancer …` (types `fin-issue`, `avant-fusion`, `docs`, `develop`) et lit le journal.
- **Suite** : `fin-issue.sh`, `verify-clean.sh` ou la suite avec l'historique, y compris `factory/scripts/tests/run.sh` et tous les tests qu'elle lance.
- **Developer** : corrige le script et écrit les tests.
- **Utilisateur** : a décidé la levée de la règle de fusion (Q-01) et relit la preuve.

### Existant observé dans le dépôt (2026-12-08, version 1.36.0, `factory/scripts/lancer-suite.sh`)
- `lancer` pose `LANCER_SUITE_EXECUTEUR=1` devant la commande qui démarre `executer`, avec `setsid` s'il existe (ligne 146), sinon avec `nohup` sous `set -m` puis `disown` (ligne 149). `executer` est refusé (usage, code 64) sans cette variable à `1` (ligne 254). Elle n'est jamais retirée : `executer` la transmet à la suite.
- `executer` pose `trap '' HUP` (ligne 259) : le signal est ignoré dès lors, et l'état « ignoré » est hérité par les processus fils. En outre, avec la branche `nohup`, `HUP` est déjà ignoré à l'entrée. Un script bash dont un signal est ignoré à l'entrée ne peut plus l'intercepter.
- La suite est lancée par `etape` en processus d'arrière-plan (`"$@" </dev/null &`) : dans un script non interactif, bash y ignore aussi `INT` et `QUIT` (lecture de la sémantique de bash, **supposé, à confirmer par le test**, voir Q-04).
- Le script exécute `export LC_ALL=C` (ligne 30) : la suite hérite de cette valeur. En lancement direct elle garde la langue du lanceur. Aucune autre variable n'est exportée par le script.
- La sortie standard et d'erreur de la suite vont au journal (pas à un terminal) ; son entrée standard est `/dev/null` ; le descripteur 3 du journal est fermé pour elle. Ces différences ne changent aucun signal ni aucune variable : elles ne sont pas l'objet de ce besoin (cas limites).
- Journal de la preuve : `.factory/suites/023-02-9ff04f9-avant-fusion.log`, 7 `ECHEC` sur 5991 :
  - `ca09_HUP pendant l'attente` et `ca09_HUP pendant une génération` (`factory/scripts/tests/dashboard.sh`, vers la ligne 1498) : code 137 au lieu de 129 ;
  - `ca39_signal HUP …` (2 cas) et `ca18_signal HUP …` (2 cas) (`factory/scripts/tests/consigner.sh`, lignes 544 à 550) : code 0 au lieu de 1 (le script n'intercepte pas `HUP`, l'étape va à son terme) ;
  - `cs01_« executer fin-issue 001-01 » : usage, code 64` (`factory/scripts/tests/lancer-suite.sh`, ligne 115) : code 1 au lieu de 64.
- Les cas de signaux `TERM` et `INT` des mêmes tests passent dans ce journal ; seuls les cas `HUP` et `cs01_executer` échouent.
- Recherche d'autres tests concernés : les seuls autres tests de la suite qui envoient `HUP` à un script de la factory sont `controle-fusion.sh` (lignes 368 à 371) et `notifier.sh`, dont le lancement remet explicitement la disposition par défaut (`perl … $SIG{…} = "DEFAULT"`) : ils ne sont pas touchés par le défaut, mais le contrôle de CA-06 les inclut. Aucun autre test ne lit `LANCER_SUITE_EXECUTEUR`.
- La règle d'`AGENTS.md` : avant une fusion, la suite avec l'historique tourne « directement dans le worktree » (D-86). Elle a été posée parce que la suite détachée donnait ces faux échecs. Elle figure dans `AGENTS.md`, son modèle, `factory/README.md` et la skill `deliver`.

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **lancement direct** = la suite lancée à la main dans une session de processus propre (signaux par défaut, aucune variable interne) ; **sonde** = suite réduite de test qui relève ce qu'elle reçoit.

- **RG-01 (signaux par défaut)** Pour tout type de suite (`fin-issue`, `avant-fusion`, `docs`, `develop`) et quelle que soit la branche de détachement (avec `setsid`, ou sans : `nohup`, `set -m`, `disown`), la suite et ses fils démarrent avec `HUP`, `INT`, `QUIT` et `TERM` à leur comportement par défaut : aucun n'est ignoré. Un script de la suite peut donc les intercepter.
- **RG-02 (variable interne)** `LANCER_SUITE_EXECUTEUR` n'existe pas dans l'environnement de la suite ni de ses fils, quel que soit le type et la branche de détachement.
- **RG-03 (le reste de l'environnement)** Toutes les autres variables de l'environnement du lanceur (chemin, `HOME`, variables de configuration de la factory, variables d'un test) arrivent à la suite avec leur valeur ; aucune n'est ajoutée ni retirée, hors RG-02 et RG-04. Retirer une variable ne passe pas par un environnement vidé puis reconstruit.
- **RG-04 (langue, Q-02)** La suite reçoit la langue (`LC_ALL`) qu'avait le lanceur (valeur ou absence), non la valeur `C` que le script se donne pour lui-même. Le script lui-même garde ses réglages.
- **RG-05 (commande interne, inchangée)** `executer` reste refusé (usage, code 64, rien lancé ni écrit) sans `LANCER_SUITE_EXECUTEUR=1`, ou avec une autre valeur, ou avec un nombre d'arguments ou une cible invalides. Lancée à la main, elle ne démarre jamais une suite.
- **RG-06 (détachement, D-126, non-régression)** La suite et l'instance détachée vont à leur terme, et le journal finit par `SUITE FIN : …`, même si le processus lanceur, son groupe de processus et son terminal reçoivent `HUP` puis `TERM`, avec et sans `setsid`. La protection est la séparation (session propre, ou groupe de processus propre avec `disown`) : aucun signal envoyé au groupe du lanceur n'atteint l'instance ni la suite. `lancer` rend la main sans attendre la fin de la suite, comme avant.
- **RG-07 (arrêt de l'instance, inchangé)** `TERM` ou `INT` reçu par l'instance détachée arrête la suite en cours, libère le verrou et écrit la fin (comportement existant) ; l'instance continue d'ignorer `HUP` elle-même (elle ne meurt pas sur `HUP`). Seule la transmission de l'état « ignoré » à la suite disparaît.
- **RG-08 (tests de signaux)** Lancés dans une suite détachée, `ca09_HUP` (2 cas), `ca39_signal HUP` (2 cas), `ca18_signal HUP` (2 cas) et `cs01_« executer fin-issue 001-01 »` passent, comme en lancement direct. Aucun test de signaux n'est modifié, assoupli ni ignoré pour y parvenir.
- **RG-09 (aucun autre changement)** Types de suites, ordre des étapes, verrou, journal (nom, droits, contenu hors la sortie de la suite), codes de sortie (`lancer`, `etat`), messages, ligne `SUITE FIN : …` et sécurités de la 021 (liste blanche des arguments, liens symboliques refusés, dossier propre exigé) sont ceux d'avant.
- **RG-10 (documentation)** Le commentaire d'en-tête du script et `factory/README.md` (section de `lancer-suite.sh`) disent que la suite reçoit le même environnement et les mêmes signaux qu'en lancement direct. `factory/CHANGELOG.md` décrit la correction ; `factory/UPGRADE.md` dit que le comportement des suites détachées change (plus de faux échecs, aucune migration de données) ; la version est une version correctif propre à ce besoin (Q-03), la prochaine version libre à la livraison (la dernière livrée est 1.36.0), fixée par l'issue qui livre la correction.
- **RG-11 (levée de la règle de fusion, Q-01)** La règle « la suite avec l'historique tourne directement dans le worktree avant une fusion » est levée : `AGENTS.md`, son modèle (modèle de projet livré), `factory/README.md` et la skill `deliver` disent que la suite avec l'historique se lance par `scripts/lancer-suite.sh lancer avant-fusion <issue>` (détachée), les autres conditions de D-86 restant telles quelles. **Précaution** : la levée ne s'applique qu'une fois la correction livrée (fusionnée dans `develop`) ET prouvée par une suite détachée réelle (`lancer-suite.sh lancer avant-fusion` ou `develop` sur un commit contenant la correction) dont le journal finit par `SUITE FIN : OK` ; sans cette preuve, les textes gardent la règle actuelle. La preuve (commit, journal, nombre de tests) est consignée dans l'issue.

## 3. Modèle de données (point de vue métier)
- **État reçu par la suite** : (disposition de `HUP`, `INT`, `QUIT`, `TERM` ∈ {défaut, ignoré}, variables d'environnement). Attendu : toutes les dispositions « défaut », variables = celles du lanceur, moins `LANCER_SUITE_EXECUTEUR`.
- Aucune donnée persistante nouvelle : verrou et journal inchangés.

## 4. Contrats externes et messages
- `scripts/lancer-suite.sh lancer|etat|executer …` : arguments, sorties, codes (0, 1, 3, 4, 64) et messages inchangés (RG-09) ; `executer` reste réservé à `lancer`.
- Aucune nouvelle clé de configuration, aucun nouveau message.

## 5. Cas limites
- Lanceur dont `HUP` est déjà ignoré (processus lancé sous `nohup` par l'utilisateur ou en arrière-plan d'un script) : la suite reçoit alors `HUP` ignoré, comme en lancement direct dans le même état ; seul l'état imposé par `executer` est retiré (le lanceur transmet l'état qu'il a reçu, ni plus ni moins).
- Sans `setsid` : `nohup` ignore `HUP` pour l'instance ; la suite doit pourtant le recevoir par défaut (RG-01).
- Suite qui lance elle-même des fils en arrière-plan (tests) : un fils lancé en arrière-plan par un script non interactif ignore `INT` et `QUIT` par construction de bash, comme en lancement direct ; ce n'est pas un défaut du besoin.
- Variable `LANCER_SUITE_EXECUTEUR` déjà présente dans l'environnement du lanceur (valeur quelconque) : elle ne passe pas à la suite (RG-02), `lancer` la pose pour `executer` seul.
- Langue : lanceur sans `LC_ALL` (variable absente) : la suite n'en reçoit pas non plus ; `LC_ALL` vide : reçu vide.
- Variables dont la valeur contient des espaces, des retours à la ligne, `$(…)` ou des guillemets : transmises telles quelles, rien n'est évalué.
- Sortie vers un journal et non vers un terminal, entrée sur `/dev/null` : inchangé (un test qui exige un terminal est hors du besoin).
- Suite très courte (finit avant que `lancer` rende la main) : mêmes résultats.
- Preuve réelle impossible (la suite détachée réelle échoue pour une autre raison) : la levée n'est pas faite, l'issue reste ouverte et le blocage est remonté (RG-11).

## 6. Critères d'acceptation

Pour tous les critères : dépôts de test minimaux jetables (structure bare, comme les cas de `factory/scripts/tests/lancer-suite.sh`), suites factices de durée bornée, aucun service externe, bash 3.2 et bash 5. La **sonde** est une suite factice (fin-issue, verify-clean ou suite avec l'historique selon le type) qui écrit dans le journal l'état de `HUP`, `INT`, `QUIT`, `TERM` (ignoré ou par défaut, vu par la suite et par un fils d'un fils) et sa variable `LANCER_SUITE_EXECUTEUR` (présente ou absente), puis finit par la ligne de succès du type.

### Signaux et environnement reçus par la suite
- **CA-01** Given `setsid` disponible et la sonde de chacun des types `fin-issue`, `avant-fusion`, `docs`, `develop` When `lancer-suite.sh lancer <type> …` la démarre Then le journal montre `HUP`, `INT`, `QUIT` et `TERM` à leur comportement par défaut pour la suite et pour un fils, et la ligne `SUITE FIN : OK`.
- **CA-02** Given un `PATH` sans `setsid` (branche `nohup`, `set -m`, `disown`) et les mêmes sondes When `lancer-suite.sh lancer <type> …` les démarre Then le journal montre les mêmes dispositions par défaut (y compris `HUP`, que `nohup` ignorait à l'entrée de l'instance) et `SUITE FIN : OK`.
- **CA-03** Given les sondes des deux branches de détachement When elles lisent leur environnement Then `LANCER_SUITE_EXECUTEUR` est absente de la suite et de ses fils, y compris quand le lanceur l'avait déjà dans son environnement (valeur `1`, `0` ou vide), et toute autre variable du lanceur (`PATH`, `HOME`, `COMMANDE_VERIFY`, une variable `FAKE_…`, une variable à valeur hostile : espaces, retour à la ligne, `$(touch marque)`) arrive inchangée, sans qu'aucune ne soit ajoutée (hors la langue, CA-04).
- **CA-04** Given un lanceur avec `LC_ALL=fr_FR.UTF-8`, puis avec `LC_ALL` absent, puis avec `LC_ALL` vide When la sonde lit sa langue Then elle reçoit respectivement `fr_FR.UTF-8`, aucune, vide ; et les messages du script lui-même (`SUITE LANCÉE`, `SUITE FIN`, journal) sont ceux d'avant (octet pour octet sur les cas de `lancer-suite.sh` existants).
- **CA-05** Given les sondes de CA-01 à CA-04 When on les lance sur le script d'avant la correction Then elles échouent (RED : `HUP` ignoré, variable présente, langue `C`), passent après (GREEN), et rendent le même résultat sur 20 répétitions (aucune dépendance au timing, aucune attente fixe sans borne).

### Tests réels et détachement
- **CA-06** Given un dépôt jetable dont la suite avec l'historique lance, dans un projet de la factory réduit, les sections qui contiennent `ca09_HUP`, `ca39_signal HUP`, `ca18_signal HUP` et `cs01_« executer fin-issue 001-01 »` (sélection par `factory/scripts/tests/run.sh --section …`) When elle est lancée par `lancer-suite.sh lancer docs …` (ou `avant-fusion`) puis directement Then les deux exécutions donnent le même nombre de vérifications, de réussites et d'échecs (zéro échec), et les 7 cas du journal du 2026-12-08 ne sont plus en échec ; ce contrôle n'est pas lancé par une suite en cours (jamais deux suites en même temps) : il fait partie d'une section séparée, ou est vérifié par la session sur un journal réel (preuve de fin d'issue).
- **CA-07** Given `lancer-suite.sh lancer fin-issue 001-01` avec une suite factice qui attend un feu vert, avec puis sans `setsid` When on envoie `HUP`, puis `TERM`, au groupe de processus du lanceur et qu'on ferme son terminal Then dans les deux cas la suite va à son terme une fois le feu vert donné, le journal finit par `SUITE FIN : …`, `lancer` a rendu la main sans attendre la fin de la suite (limite de sécurité d'au moins 120 s), et le cas CA-02 du PRD 021 passe ; And Given `TERM` puis `INT` envoyés à l'instance détachée seule When une suite est en cours Then la suite est arrêtée, le verrou est rendu et la fin est écrite comme avant.
- **CA-08** Given le dépôt livré When on lit l'en-tête de `factory/scripts/lancer-suite.sh`, `factory/README.md` (section de `lancer-suite.sh`), `factory/CHANGELOG.md`, `factory/UPGRADE.md` et `factory/VERSION` Then ils décrivent l'environnement et les signaux reçus par la suite (RG-10), la correction est décrite comme un changement de comportement des suites détachées (aucune migration de données), et la version est supérieure à toute version déjà livrée (donc à 1.36.0), propre à ce besoin (correctif).

### Levée de la règle de fusion
- **CA-09** Given la correction livrée dans `develop` When la session lance `scripts/lancer-suite.sh lancer avant-fusion <issue>` (ou `lancer develop`) sur un commit qui la contient, sans autre suite en cours Then le journal réel finit par `SUITE FIN : OK`, sans les 7 échecs du 2026-12-08, et la preuve (commit, journal, nombre de tests, zéro échec) est consignée dans l'issue de levée ; sans cette preuve, aucun texte de règle n'est modifié (RG-11).
- **CA-10** Given la preuve de CA-09 consignée When on lit `AGENTS.md`, son modèle de projet livré, `factory/README.md` et `factory/skills/deliver/SKILL.md` Then ils disent que la suite avec l'historique avant une fusion se lance par `scripts/lancer-suite.sh lancer avant-fusion <issue>`, la formule « directement dans le worktree » n'y figure plus comme obligation, les autres conditions de D-86 (revue APPROUVÉ, `FIN-ISSUE OK`, vérification de `develop` après la fusion) sont inchangées, et les contrôles de texte des documents sont mis à jour par la même issue.

## 7. Sécurité

### Modèle de menaces
- **Actifs** : l'intégrité de la commande interne (`executer` ne doit pas devenir un moyen de lancer une suite arbitraire) ; l'intégrité du verdict d'une suite (un faux échec ou un faux vert décide d'une fusion) ; le journal et le verrou de la 021 ; l'intégrité de la règle de fusion (D-86) : sa levée ne doit pas supprimer une condition.
- **Acteurs** : un utilisateur ou un processus qui lance `executer` à la main ou avec une variable forgée ; une suite ou un test qui reçoit un environnement hostile ; une valeur d'environnement hostile du lanceur.
- **Points d'entrée** : l'environnement du lanceur (donnée non fiable), les arguments de `lancer` et `executer` (liste blanche inchangée), les signaux reçus.

### OWASP
- **A01, A02, A06, A07, A10** : non applicables (aucun accès à une ressource d'utilisateur, aucun secret ni authentification, aucune dépendance, aucune requête sortante). Aucune valeur d'environnement n'est écrite dans le journal par le script.
- **A03 Injection** : les variables d'environnement du lanceur sont transmises sans être évaluées, découpées ni recomposées en commande ; aucun `eval` ; le retrait de la variable interne n'utilise aucune valeur du lanceur comme motif ou nom.
- **A04 Conception** : **échec fermé** : `executer` reste refusé sans la variable à `1` (RG-05) ; sa fuite vers la suite est supprimée, ce qui retire un chemin par lequel une suite pouvait relancer `executer` ; ne sont retirées que `LANCER_SUITE_EXECUTEUR` et la langue forcée : aucun autre réglage hérité n'est modifié ; la levée de la règle est conditionnée à une preuve réelle (RG-11) et ne touche qu'une des conditions de D-86.
- **A05 Configuration** : aucun réglage ni message nouveau ; aucun chemin exposé ; droits du journal (600) et des dossiers (700) inchangés.
- **A08 Intégrité** : le détachement protège l'exécution par séparation du lanceur (RG-06), pas par un état de signal que les fils héritent et qui change leur comportement ; un test de la suite voit désormais le comportement réel des signaux (moins de faux verts et de faux échecs) ; la preuve réelle avant la levée empêche de s'appuyer sur une suite non fiable.
- **A09 Journalisation** : le journal garde la forme et les droits d'avant ; aucune donnée d'environnement n'y est ajoutée (seule la sonde de test en écrit, dans un dépôt jetable) ; la preuve de la levée est consignée dans l'issue.
- **Disponibilité** : la suite détachée garde son délai de reprise du verrou et son plafond d'attente (100 pas de 50 ms) ; aucun coût nouveau.

### Validation des entrées
| Entrée | Règle | Refus |
|---|---|---|
| Arguments de `lancer`, `etat`, `executer` | liste blanche de la 021, inchangée | usage, code 64 |
| `LANCER_SUITE_EXECUTEUR` reçue par `executer` | exactement `1` et 2 arguments valides, sinon refus | usage, code 64, rien écrit |
| Variables d'environnement du lanceur | transmises telles quelles, jamais évaluées | sans objet |
| Signaux reçus | `HUP` seul : ignoré par l'instance ; `TERM`, `INT` : arrêt contrôlé | sans objet |

### Critères d'acceptation de sécurité
- **CS-01** Given `executer fin-issue 001-01` lancé à la main avec la variable absente, vide, `0`, `1x`, ` 1`, puis `1` mais sans argument, avec un argument de plus ou avec une cible invalide (`../x`, `001-01;touch marque`) When il s'exécute Then il rend l'usage (code 64), n'écrit ni verrou ni journal, et le fichier `marque` n'existe pas ; et Given une suite factice qui appelle `lancer-suite.sh executer fin-issue 001-01` Then elle reçoit l'usage (code 64) : la variable ne lui a pas été transmise.
- **CS-02** Given un environnement de référence relevé par le lanceur (toutes variables) When la sonde relève celui de la suite Then la différence est exactement `LANCER_SUITE_EXECUTEUR` (et la langue forcée, RG-04) : aucune variable perdue (dont une variable de nom hostile ou à valeur vide), aucune ajoutée, aucune modifiée.
- **CS-03** Given des variables d'environnement dont la valeur est `$(touch marque)`, `` `touch marque` ``, `*`, `--help`, une valeur sur plusieurs lignes et une valeur de 100 000 caractères When la suite est lancée Then la suite les reçoit octet pour octet, le fichier `marque` n'existe pas, rien n'est évalué ni découpé.
- **CS-04** Given les cas de sécurité existants de `lancer-suite.sh` (liste blanche des arguments, `.factory` ou journal remplacés par un lien symbolique, dossier non propre, verrou périmé, journal hostile) When la suite de tests s'exécute Then ils passent sans modification, les droits du journal (600) et des dossiers (700) sont ceux d'avant, et un journal existant du même nom est remplacé comme avant.
- **CS-05** Given les textes modifiés par la levée de la règle (CA-10) When on compare à ceux d'avant Then la seule condition de D-86 modifiée est le lieu de la suite avec l'historique : l'interdiction de pousser, de réécrire l'historique, de fusionner dans `main`, de lire les secrets, et les conditions (revue APPROUVÉ, `FIN-ISSUE OK`, vérification de `develop` après fusion, nettoyage) sont mot pour mot celles d'avant.

## 8. Questions du cadrage
Réponses du 2026-12-08 : Q-01 et Q-03 tranchées par l'utilisateur ; Q-02 et Q-04 : la recommandation est retenue, l'utilisateur les revoit à la validation du PRD.

| Q | Besoin | Question | Réponse retenue |
|---|---|---|---|
| Q-01 | F-54 | La règle « suite avec l'historique directement dans le worktree » (D-86) est-elle levée par ce besoin ? | (a), tranchée par l'utilisateur : ce besoin la lève ; la mise à jour d'`AGENTS.md`, de son modèle, de `factory/README.md` et de la skill `deliver` est une issue qui dépend de la correction ; précaution : la levée ne s'applique qu'une fois la correction livrée ET prouvée par une suite détachée réelle verte (RG-11, CA-09, CA-10) |
| Q-02 | F-54 | La suite reçoit-elle la langue (`LC_ALL`) du lanceur plutôt que `C` ? | (a) oui (recommandation retenue ; revue par l'utilisateur à la validation) : RG-04, CA-04 |
| Q-03 | F-54 | Version et CHANGELOG. | (a), tranchée par l'utilisateur : une version correctif propre à ce besoin, avec CHANGELOG et UPGRADE (RG-10, CA-08) |
| Q-04 | F-54 | Périmètre des signaux : `HUP` seul ou aussi `INT`, `QUIT`, `TERM` ? | (a) `HUP`, `INT`, `QUIT`, `TERM` par défaut (recommandation retenue ; revue par l'utilisateur à la validation) : RG-01 ; si le test de CA-01 montre que `INT` et `QUIT` sont déjà par défaut, rien à changer pour eux |

## 9. Découpage prévisible (indicatif, à valider par l'utilisateur)
Chaque critère CA/CS (CA-01 à CA-10, CS-01 à CS-05) figure dans exactement une issue ; aucune ne dépasse 10 critères.

| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 033-01 | Sondes de `lancer-suite.sh` (RED), signaux par défaut et environnement de la suite (sans la variable interne, langue du lanceur), non-évaluation, commande interne toujours refusée | CA-01, CA-02, CA-03, CA-04, CA-05, CS-01, CS-02, CS-03 | aucune |
| 033-02 | Preuve sur les quatre tests réels, non-régression du détachement et des sécurités de la 021, documentation et version correctif | CA-06, CA-07, CA-08, CS-04 | 033-01 |
| 033-03 | Preuve par une suite détachée réelle verte puis levée de la règle (`AGENTS.md`, modèle, `factory/README.md`, skill `deliver`) | CA-09, CA-10, CS-05 | 033-02 livrée (fusionnée dans `develop`) |

Seams de test : `factory/scripts/tests/lancer-suite.sh` (dépôts jetables en structure bare, suites factices comme les cas existants, doublure de `setsid` par `PATH`) ; pour CA-06 et CA-09, section séparée de `factory/scripts/tests/run.sh --section` ou suite détachée réelle lancée par la session, jamais en parallèle d'une autre suite ; tests de documentation dans les fichiers `doc-*.sh` existants.

## QUESTIONS : aucune
