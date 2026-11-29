# PRD 018 : une fusion dans develop qui ajoute une erreur de statut est refusée

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** `scripts/statuts.sh` signale les statuts incohérents, mais rien ne l'impose au moment où une branche entre dans `develop`. Le 2026-11-28, la fusion de `docs/readme-machine-etats` a fait entrer dans `develop` l'erreur E06 de F-37 (besoin `Spécifié` sans PRD), corrigée ensuite par ce08ca3. `consigner.sh` (F-31, F-37) protège les changements de statut qu'il écrit, pas ceux faits à la main ni ceux qu'apporte une fusion.

**Ce que ce besoin change**
1. **Contrôle à la fusion** : un hook Git `pre-merge-commit` lance `scripts/statuts.sh` sur l'état d'avant la fusion et sur son résultat, et refuse la fusion dans `develop` si le résultat contient une erreur nouvelle. Une erreur déjà présente avant (par exemple un besoin vu en retard depuis une autre branche) ne bloque pas ; les avis ne comptent pas.
2. **Installation** par `factory/sync.sh` (donc aussi par `factory/init-projet.sh`, avec ou sans `--sans-claude`), sans jamais écraser un hook existant : il est conservé et signalé.
3. **Documentation et version** : README, `AGENTS.md` et son modèle, skill `deliver` (un refus est remonté à l'utilisateur, jamais contourné par un agent), CHANGELOG, UPGRADE.

**Hors de ce besoin** : les autres vérifications de `statuts.sh` (inchangées) ; les fusions vers une autre branche que `develop` ; la correction automatique d'une erreur ; tout contrôle côté serveur (la forge distante n'est pas concernée).

**Comment lire la suite** : section 2, les règles (RG-xx) ; section 4, les messages exacts ; section 5, 22 critères ; section 6, 6 critères de sécurité ; section 9, quatre issues.

Besoin : F-38 (`backlog.md`, demandé par l'utilisateur le 2026-11-28). Décisions : D-115 (cadrage), D-111 (relance avant et après, sans cache). Dépend de F-37 (contexte), sans dépendance de code.
Le « produit » est la factory elle-même (scripts bash, Markdown). Contraintes : bash 3.2 de macOS, Git seul, aucune dépendance ajoutée, aucun réseau. Pas d'ADR : le choix du hook est tranché par D-115.

## 1. Contexte et besoin

### Acteurs
- **Utilisateur** : seul à pousser ; fusionne dans `develop` (ou la session le fait pour lui selon D-86) ; seul à pouvoir passer outre le contrôle.
- **Session orchestrateur** : fusionne dans ce dépôt après APPROUVÉ et `FIN-ISSUE OK` (D-86) ; subit le contrôle comme l'utilisateur ; ne le contourne jamais.
- **Projet qui copie la factory** : reçoit le hook par `factory/sync.sh` ou `factory/init-projet.sh`.

### Existant (observé)
- `scripts/statuts.sh` : lecture seule, une ligne par constat `<ERREUR|AVIS> <CODE> <objet> : <texte>` (erreurs avant avis), puis `STATUTS : <e> erreur(s), <a> avis` ; code 0 sans erreur, 1 avec au moins une erreur, 64 usage. Les valeurs lues sont neutralisées dans les messages. Objets : `backlog`, `besoin <id>`, `issue <id>`, `fichier <chemin>` (catalogue E01 à E15 dans `factory/README.md`). Il lit les fichiers du dossier où il est installé (`backlog.md`, `docs/issues/`, revues) et les références Git locales (branches, fusion dans `develop`). Coût mesuré : environ 1,4 s par lancement sur ce dépôt (D-111).
- `factory/sync.sh` : crée `.agents/skills`, appelle `factory/sync-claude.sh` si `CLAUDE.md` existe ou avec `--claude`, jamais avec `--sans-claude` ; aucun hook Git aujourd'hui.
- `factory/init-projet.sh` : n'écrase jamais un fichier existant (conservé, signalé), relie les scripts de la factory sous `scripts/`, puis lance `factory/sync.sh` (avec `--sans-claude` si demandé).
- Structure bare de ce dépôt : plusieurs worktrees partagent un même dossier Git commun, donc un même dossier de hooks.
- Comportement de Git (documenté par Git, à confirmer par les tests) : `pre-merge-commit` s'exécute quand `git merge` va créer un commit de fusion sans conflit ; il ne s'exécute ni pour une avance rapide (fast-forward), ni pour `--squash`, ni pour `--no-commit`, ni quand un conflit est résolu puis conclu par `git commit` (Git lance alors `pre-commit`) ; `git merge --no-verify` le saute. S'il échoue, la fusion reste en suspens (index fusionné, aucun commit) jusqu'à `git commit` ou `git merge --abort`.

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **fusion contrôlée** = fusion qui crée un commit de fusion alors que la branche courante est `develop` ; **état avant** = contenu suivi du commit courant de `develop` (HEAD) ; **état après** = contenu proposé par la fusion (l'index fusionné) ; **clé d'une erreur** = son code et son objet (ex. `E06 besoin F-37`) ; **erreur nouvelle** = erreur de l'état après dont la clé n'existe pas dans l'état avant.

### 2.1 Contrôle (F-38, D-115, D-111)
- **RG-01 (portée)** Le contrôle ne s'applique qu'à une fusion contrôlée. Branche courante autre que `develop` (une branche d'issue, `main`, une branche `hotfix/…`) ou HEAD détaché : aucun contrôle, `statuts.sh` n'est pas lancé, rien n'est affiché, la fusion continue.
- **RG-02 (avant et après, D-111)** Chaque fusion contrôlée lance `scripts/statuts.sh` exactement deux fois, une sur l'état avant et une sur l'état après. Aucune sortie n'est sauvegardée ni réutilisée d'une fusion à l'autre.
- **RG-03 (ce qui diffère)** Les deux lancements ne diffèrent que par le contenu des fichiers suivis : ils voient les mêmes références Git (la branche `develop` n'a pas encore bougé). Conséquence voulue : une erreur qui ne vient que de la fusion elle-même vue par les références (ex. E07 « toutes les issues sont Fait et fusionnées dans develop (attendu : Fait) » après la fusion de la dernière issue d'un besoin) n'est pas vue par le contrôle ; sa résolution reste la clôture de la règle 3 (`AGENTS.md`).
- **RG-04 (arbre de travail)** Une modification non indexée de l'arbre de travail ne compte ni avant ni après : seuls HEAD et l'index fusionné sont évalués.
- **RG-05 (même contrôle)** Les deux lancements utilisent la même version de `scripts/statuts.sh`, celle de l'état après : une branche qui ajoute une vérification n'est pas refusée pour des données que cette vérification signalait déjà avant la fusion.
- **RG-06 (comparaison, D-115)** Seules les lignes `ERREUR` comptent ; les lignes `AVIS` et la ligne récapitulative sont ignorées. La clé est le code et l'objet, l'objet étant le texte entre le code et le premier ` : `. La comparaison est une égalité littérale de chaînes (ni motif, ni expression régulière). Une erreur dont seul le texte change (même clé) n'est pas nouvelle ; une erreur qui en remplace une autre sur le même objet avec un autre code est nouvelle ; plusieurs erreurs de même clé comptent comme une seule clé.
- **RG-07 (décision)** Aucune erreur nouvelle : la fusion continue (code 0) et une ligne de succès est écrite. Au moins une erreur nouvelle : la fusion est refusée (code 1), le message de refus liste les erreurs nouvelles (texte de l'état après) dans l'ordre de `statuts.sh`, 50 lignes au plus suivies de `… et <m> autre(s)`.
- **RG-08 (contrôle impossible)** Si l'un des deux lancements ne peut avoir lieu (`scripts/statuts.sh` absent ou non exécutable dans l'état après, état avant ou après illisible), rend un code autre que 0 ou 1, ou produit une ligne `ERREUR` dont la clé ne peut être lue, la fusion est refusée (code 1) avec le motif : un contrôle qui ne peut pas conclure ne laisse pas passer.
- **RG-09 (refus)** Après un refus, la fusion reste en suspens comme Git le prévoit ; le message dit comment conclure ou annuler, et comment passer outre (décision de l'utilisateur seulement).
- **RG-10 (passer outre, D-115)** `git merge --no-verify` saute le contrôle ; c'est une décision de l'utilisateur. Un agent (session comprise) ne l'emploie jamais : un refus est remonté à l'utilisateur avec le message, sans contournement. [À CLARIFIER Q-02] Lecture provisoire : la règle est écrite dans `AGENTS.md`, son modèle et la skill `deliver`, et appliquée par une règle de refus dans `.claude/settings.json` et son modèle.
- **RG-11 (fusion sans hook)** Une fusion en avance rapide, `--squash`, `--no-commit` puis `git commit`, un rebase ou un cherry-pick ne passent pas par `pre-merge-commit` : ils ne sont pas contrôlés. La règle de la factory (`git merge --no-ff`, `AGENTS.md`) rend l'avance rapide hors processus ; la limite est écrite dans la documentation.
- **RG-12 (fusion avec conflit)** [À CLARIFIER Q-01] Lecture provisoire : une fusion dans `develop` dont le conflit est résolu puis conclu par `git commit` est contrôlée de la même façon (RG-02 à RG-09) par un hook `pre-commit` qui n'agit que lorsqu'une fusion est en cours sur `develop` ; hors fusion en cours, ce hook ne lance rien et ne retarde aucun commit. Il en va de même pour la conclusion par `git commit` d'une fusion refusée par RG-09.
- **RG-13 (commande)** Le contrôle est exposé par une commande versionnée de la factory, `scripts/controle-fusion.sh` (sans argument, liée sous `scripts/` comme les autres), que le hook installé appelle dans le dossier de travail où la fusion a lieu ; une mise à jour de la factory change donc le contrôle sans réinstaller le hook. Hors fusion contrôlée, la commande ne fait rien et rend 0 ; avec un argument, elle rend 64 (usage).

### 2.2 Installation (D-115)
- **RG-14** `factory/sync.sh` installe le hook dans le dossier de hooks du dépôt (le dossier Git commun : un seul hook pour tous les worktrees), exécutable, quel que soit le mode (`--claude`, `--sans-claude`, automatique). `factory/init-projet.sh` l'obtient par son appel à `factory/sync.sh`.
- **RG-15 (existant)** Un fichier de hook du même nom qui n'est pas celui de la factory (reconnu par une ligne marqueur fixe), ou un lien symbolique, n'est jamais modifié ni suivi : il est conservé et signalé avec la commande à y ajouter. Le hook de la factory déjà présent est laissé tel quel s'il est identique, remplacé sinon (mise à jour).
- **RG-16 (cas sans installation)** `core.hooksPath` réglé : rien n'est installé, la situation est signalée avec la commande à appeler depuis le hook de ce dossier. Hors dépôt Git : signalé. Dans ces cas, et en RG-15, `factory/sync.sh` poursuit (alias créés) et rend 0.
- **RG-17** L'installation ne touche à aucun fichier suivi, à aucune configuration Git, à aucun autre hook.

### 2.3 Coût
- **RG-18** Surcoût d'une fusion contrôlée : deux lancements de `statuts.sh` (environ 2 × 1,4 s sur ce dépôt), plus une préparation des deux états bornée à quelques commandes Git ; mesuré et consigné dans l'issue. Fusion non contrôlée : aucun lancement.

### 2.4 Documentation et version
- **RG-19** `factory/README.md` décrit le contrôle (portée, comparaison, messages, limites de RG-11, `--no-verify` réservé à l'utilisateur, installation et cas signalés) ; `AGENTS.md` et `factory/templates/AGENTS.md` ajoutent `scripts/controle-fusion.sh` à la liste des commandes et la règle de RG-10 ; la skill `deliver` dit qu'un refus du hook est remonté à l'utilisateur ; version suivante (`factory/VERSION`), `factory/CHANGELOG.md`, `factory/UPGRADE.md` (relancer `./factory/init-projet.sh` pour le lien du script puis `./factory/sync.sh` pour le hook ; un hook existant est à compléter à la main).

## 3. Modèle de données
Aucun fichier de données ni clé de configuration. Fichiers posés hors du dépôt suivi : le hook `pre-merge-commit` (et `pre-commit` selon Q-01) dans le dossier de hooks du dépôt. États d'une fusion : non contrôlée, acceptée, refusée (erreur nouvelle), refusée (contrôle impossible).

## 4. Messages et codes
Contrôle (sortie d'erreur) :

| Texte exact | Quand | Code |
|---|---|---|
| `STATUTS FUSION OK : aucune nouvelle erreur de statut (<k> déjà présente(s))` | RG-07 | 0 |
| `STATUTS FUSION REFUSÉE : <n> nouvelle(s) erreur(s) de statut` puis les lignes `ERREUR <code> <objet> : <texte>` (50 au plus, puis `… et <m> autre(s)`) | RG-07 | 1 |
| `STATUTS FUSION REFUSÉE : contrôle impossible (<motif>)` ; motifs : `scripts/statuts.sh absent ou non exécutable`, `scripts/statuts.sh a rendu le code <c>`, `ligne d'erreur illisible`, `état avant ou après illisible` | RG-08 | 1 |
| Après chaque refus : `La fusion est en suspens : corrigez puis concluez par git commit, ou annulez par git merge --abort.` puis `Passer outre (décision de l'utilisateur seulement) : git merge --abort, puis la même fusion avec --no-verify.` | RG-09 | 1 |
| Aucun texte | RG-01, RG-13 (hors fusion contrôlée) | 0 |
| `Usage : scripts/controle-fusion.sh` | argument fourni | 64 |

`<k>` = nombre de clés d'erreur présentes avant et après ; `<n>` = nombre de clés nouvelles. Chaque ligne recopiée de `statuts.sh` est neutralisée de nouveau (aucun caractère de contrôle, longueur bornée à 300 caractères).

Installation (sortie standard de `factory/sync.sh`, code 0 dans tous les cas) :
- `Hook installé : <hook> (<chemin>)`
- `Hook à jour : <hook>`
- `Hook <hook> existant conservé, contrôle de fusion non installé : <chemin> ; pour l'activer, ajoutez-y l'appel de scripts/controle-fusion.sh`
- `core.hooksPath réglé (<chemin>) : hook <hook> non installé ; pour l'activer, appelez scripts/controle-fusion.sh depuis le hook <hook> de ce dossier`
- `Pas de dépôt Git : hook <hook> non installé`

## 5. Critères d'acceptation
Les tests sont dans `factory/scripts/tests/run.sh`, nommés `ca01_…`, `cs01_…`. Seams : dépôts jetables créés sous le dossier temporaire de la suite (`GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM`, `HOME` isolés, sans réseau), avec `backlog.md`, `docs/issues/` et les scripts de la factory ; fusions réelles par `git merge` ; pour les issues 018-01 et 018-02, le hook est posé par le test ; nombre de lancements de `statuts.sh` compté par un double qui enveloppe le vrai script. **Preuve avant / après** : sur `develop` avant la livraison, la fusion de CA-02 crée son commit ; après, elle est refusée.

### Comparaison et refus
- **CA-01** Given un dépôt jetable sur `develop` avec le hook, sans erreur de statut, et une branche qui change le statut d'une issue de façon légale, When on lance `git merge --no-ff <branche>`, Then le commit de fusion est créé, la sortie d'erreur contient `STATUTS FUSION OK : aucune nouvelle erreur de statut (0 déjà présente(s))` et le code est 0.
- **CA-02** Given le même dépôt et une branche qui passe le besoin F-01 à `Spécifié` sans PRD (cas de F-37), When on lance `git merge --no-ff <branche>`, Then aucun commit n'est créé (HEAD inchangé), la fusion est en suspens (`git merge --abort` réussit ensuite), la sortie contient exactement `STATUTS FUSION REFUSÉE : 1 nouvelle(s) erreur(s) de statut`, la ligne `ERREUR E06 besoin F-01 : …` de l'état après et les deux lignes de RG-09, et le code de `git merge` est non nul.
- **CA-03** Given `develop` qui porte déjà E07 sur le besoin F-02, et une branche qui change le motif de cette erreur sans en ajouter, When on fusionne, Then la fusion est acceptée et la ligne de succès dit `(1 déjà présente(s))`.
- **CA-04** Given `develop` qui porte E05 sur le besoin F-03 et une branche après laquelle F-03 porte E06 à la place, When on fusionne, Then la fusion est refusée et seule `ERREUR E06 besoin F-03 : …` est listée ; et Given une branche qui supprime une erreur sans en ajouter, Then la fusion est acceptée.
- **CA-05** Given une branche qui n'ajoute que des avis (par exemple A10, dépendance inconnue), When on fusionne, Then la fusion est acceptée (RG-06).
- **CA-06** Given `develop` dont la dernière issue d'un besoin `En revue` est sur une branche à `Fait`, When on fusionne cette branche, Then la fusion est acceptée (RG-03) ; et Given une modification non indexée de `backlog.md` qui provoquerait une erreur, When on fusionne une branche sans erreur, Then la fusion est acceptée (RG-04).
- **CA-07** Given une branche qui modifie `statuts.sh` pour émettre une erreur supplémentaire sur des données déjà présentes dans `develop`, When on fusionne, Then la fusion est acceptée (RG-05) ; et Given la même branche dont les données ajoutent une nouvelle occurrence de cette erreur sur un autre objet, Then elle est refusée.
- **CA-08** Given une branche qui ajoute 60 erreurs nouvelles de clés distinctes, When on fusionne, Then le refus liste les 50 premières dans l'ordre de `statuts.sh` suivies de `… et 10 autre(s)`.

### Portée et cas Git
- **CA-09** Given une fusion `--no-ff` dans une branche d'issue, puis dans `main`, puis en HEAD détaché, When elle crée un commit de fusion, Then `statuts.sh` n'est lancé aucune fois, rien n'est affiché par le contrôle, la fusion aboutit.
- **CA-10** Given une fusion contrôlée acceptée et une refusée, When on compte les lancements, Then `statuts.sh` est lancé exactement deux fois pour chacune, et aucun fichier n'est ajouté ni laissé dans le dépôt de travail ni dans le dossier Git commun (hors objets et état de fusion de Git) ; la durée mesurée de CA-01 est consignée dans l'issue (RG-18).
- **CA-11** Given une branche qui ajoute une erreur, When on la fusionne en avance rapide (`git merge --ff-only`) dans `develop`, Then la fusion aboutit sans contrôle (aucun lancement) : la limite de RG-11 est celle que la documentation décrit (CA-21).
- **CA-12** Given une branche qui ajoute une erreur, When l'utilisateur lance `git merge --no-ff --no-verify <branche>`, Then le commit de fusion est créé et `statuts.sh` n'est pas lancé.
- **CA-13** Given une branche en conflit avec `develop` sur `backlog.md`, dont la résolution ajoute une erreur, When on résout puis on lance `git commit`, Then le commit est refusé avec les messages de la section 4 ; et Given un commit ordinaire sur une autre branche, Then le hook ne lance pas `statuts.sh` (RG-12, selon Q-01).
- **CA-14** Given un état après sans `scripts/statuts.sh`, puis un `statuts.sh` double qui rend 2, puis un qui écrit `ERREUR E06` sans objet ni ` : `, When on fusionne, Then chaque fusion est refusée avec le motif exact de la section 4 et le code 1 ; et Given `scripts/controle-fusion.sh x`, Then code 64 et la ligne d'usage.

### Installation
- **CA-15** Given un dépôt sans hook, When on lance `./factory/sync.sh`, Then le hook est créé dans le dossier de hooks du dossier Git commun, exécutable, avec `Hook installé : …` ; When on le relance, Then `Hook à jour : …` et le fichier est identique octet pour octet.
- **CA-16** Given un hook `pre-merge-commit` étranger, puis un lien symbolique de ce nom, When on lance `./factory/sync.sh`, Then chacun est identique avant et après (contenu, cible, droits), la ligne `Hook pre-merge-commit existant conservé, …` le signale, les alias sont créés et le code est 0.
- **CA-17** Given le hook de la factory d'une version précédente (marqueur présent, contenu différent), When on lance `./factory/sync.sh`, Then il est remplacé par le hook courant et `Hook installé : …` est écrit.
- **CA-18** Given un dépôt avec `CLAUDE.md`, When on lance `./factory/sync.sh --sans-claude`, Then le hook est installé et `factory/sync-claude.sh` n'est pas appelé ; et When on lance `./factory/init-projet.sh` puis, dans un autre dépôt jetable, `./factory/init-projet.sh --sans-claude`, Then le hook est installé dans les deux et `scripts/controle-fusion.sh` est un lien vers la factory.
- **CA-19** Given `core.hooksPath` réglé, puis un dossier hors dépôt Git, When on lance `./factory/sync.sh`, Then rien n'est écrit dans le dossier de `core.hooksPath` ni ailleurs, la ligne correspondante de la section 4 est écrite et le code est 0 ; la configuration Git est identique avant et après (RG-17).
- **CA-20** Given une structure bare avec deux worktrees, When on lance `./factory/sync.sh` dans le premier puis une fusion qui ajoute une erreur dans `develop` depuis le second, Then la fusion est refusée (un seul hook, dossier Git commun).

### Documentation, version, tests
- **CA-21** Given le dépôt livré, When on lit `factory/README.md`, `AGENTS.md`, `factory/templates/AGENTS.md`, la skill `deliver`, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then ils contiennent ce que RG-19 décrit (dont les limites de RG-11 et la règle de RG-10), la ligne de commande est identique dans `AGENTS.md` et son modèle, et la version suit celle de `develop` avant la livraison.
- **CA-22** Given `run.sh`, When on le lance, Then CA-01 à CA-21 et CS-01 à CS-06 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour les issues 018-01 à 018-04, et la suite ne modifie aucun fichier du dépôt de travail (`git status --porcelain` identique avant et après) ni le dossier de hooks de ce dépôt.

## 6. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : l'intégrité des statuts de `develop` ; le droit de passer outre (utilisateur seul) ; les hooks existants de l'utilisateur ; la machine qui exécute le hook.
- **Acteurs** : une branche dont les fichiers (backlog, issues, `statuts.sh` même) contiennent un texte hostile ; un agent tenté de contourner un refus ; un hook tiers déjà installé.
- **Points d'entrée** : sortie de `statuts.sh` (valeurs lues dans les fichiers de la branche) ; contenu de la fusion ; dossier de hooks.

### Catégories
- **A01 Contrôle d'accès** : passer outre est réservé à l'utilisateur (RG-10, CS-05) ; aucun droit nouveau, l'agent ne pousse ni ne fusionne hors des décisions existantes (D-86).
- **A03 Injection** : la sortie de `statuts.sh` est une donnée : jamais évaluée, jamais utilisée comme commande, motif ou expression régulière ; comparaison littérale (RG-06) ; lignes affichées neutralisées et bornées (CS-01, CS-02).
- **A04 Conception** : un contrôle qui ne conclut pas refuse (RG-08) ; avant et après sur les mêmes références et le même `statuts.sh` (RG-03, RG-05) ; limites écrites (RG-11).
- **A05 Configuration** : aucun hook existant écrasé ni suivi s'il est un lien (RG-15, CS-04) ; aucune configuration Git modifiée (RG-17).
- **A08 Intégrité** : le hook exécute le `statuts.sh` de l'état après, c'est-à-dire du code que l'utilisateur est en train de fusionner et que la branche a déjà testé (`fin-issue.sh`) ; il n'exécute rien d'autre de la branche ; aucun fichier ni état laissé (CS-06).
- **A02, A06, A07, A09, A10** : non applicables (aucun secret, aucune dépendance ajoutée, aucune identité, aucune journalisation au-delà des messages, aucune requête réseau).

### Validation des entrées
- Ligne de `statuts.sh` : retenue seulement si elle commence par `ERREUR ` suivi d'un code `E` et de chiffres, puis d'un objet non vide terminé par ` : ` ; sinon motif `ligne d'erreur illisible` (RG-08). Longueur affichée bornée à 300 caractères.
- Code de sortie de `statuts.sh` : 0 ou 1 seulement, tout autre code refuse.
- Fichier de hook existant : jamais lu comme script ni suivi s'il est un lien ; seule la présence de la ligne marqueur est testée.

### Critères d'acceptation de sécurité
- **CS-01** Given un backlog de branche dont un identifiant de besoin contient des séquences d'échappement de terminal et un retour chariot, et un `statuts.sh` double qui recopie ces octets bruts dans une ligne `ERREUR`, When on fusionne, Then le message de refus ne contient aucun caractère de contrôle (hors fins de ligne des messages) et chaque ligne fait 300 caractères au plus.
- **CS-02** Given des objets d'erreur contenant `$(touch pwned)`, des accents graves, `;`, `*` et `.*`, When on fusionne, Then aucun fichier `pwned` n'est créé, et `E06 besoin F-1.` avant n'est pas confondu avec `E06 besoin F-10` après (erreur nouvelle, refus).
- **CS-03** Given `statuts.sh` qui écrit une ligne `ERREUR` de plus de 10 000 caractères, When on fusionne, Then le contrôle conclut (accepte ou refuse selon la clé) sans erreur du shell et la ligne affichée est tronquée à 300 caractères.
- **CS-04** Given un hook `pre-merge-commit` qui est un lien symbolique vers un fichier hors du dépôt, When on lance `./factory/sync.sh`, Then ni le lien ni sa cible ne sont modifiés (empreintes identiques).
- **CS-05** Given le dépôt livré, When on lit `AGENTS.md`, son modèle et la skill `deliver`, Then la règle « `--no-verify` réservé à l'utilisateur, un refus est remonté sans contournement » y figure à l'identique (garde de texte, D-85) et la mutation qui la retire fait échouer la garde ; selon Q-02, `.claude/settings.json` et son modèle refusent `git merge --no-verify` et `git commit --no-verify`.
- **CS-06** Given une fusion refusée, une acceptée, puis une interrompue par un signal pendant le contrôle, When on compare le dépôt avant et après, Then aucun fichier temporaire ne subsiste (dossier temporaire du système compris), aucune référence n'est créée ni déplacée par le contrôle, et aucune commande réseau n'est lancée (double de `git` qui refuse `fetch`, `ls-remote`, `push`).

## 7. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| D-115 | Hook `pre-merge-commit`, clé code + objet, avis exclus, `--no-verify` réservé, installation par `sync.sh` et `init-projet.sh` sans écraser | RG-01 à RG-17 |
| D-111 | Relance avant et après, sans cache, environ 1,4 s par lancement | RG-02, RG-18, CA-10 |
| D-86 | La session fusionne dans ce dépôt après APPROUVÉ et `FIN-ISSUE OK` | RG-10 (elle subit le contrôle et ne le contourne pas) |
| D-85 | Gardes de texte à l'identique | CS-05 |

## 8. Questions
Choix de spécification à valider avec le PRD : contrôle limité à `develop` (texte du besoin) ; mêmes références avant et après (RG-03, évite de refuser la fusion de la dernière issue d'un besoin) ; `statuts.sh` de l'état après pour les deux lancements (RG-05) ; refus quand le contrôle ne conclut pas (RG-08) ; `core.hooksPath` signalé, non utilisé (RG-16) ; nom de la commande `scripts/controle-fusion.sh`.

## 9. Découpage proposé (issues)
| Issue | Contenu | Critères (champ `criteres` de l'issue) | Dépend de |
|---|---|---|---|
| 018-01 | Commande de contrôle : avant et après, comparaison par clé, refus et messages, sécurité des sorties | CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CA-08, CS-01, CS-02, CS-03 | aucune |
| 018-02 | Portée et cas Git : autres branches, coût, avance rapide, `--no-verify`, fusion avec conflit (Q-01), contrôle impossible, aucune trace | CA-09, CA-10, CA-11, CA-12, CA-13, CA-14, CS-06 | 018-01 |
| 018-03 | Installation par `sync.sh` et `init-projet.sh` : hook existant, lien, `core.hooksPath`, hors dépôt, worktrees | CA-15, CA-16, CA-17, CA-18, CA-19, CA-20, CS-04 | 018-02 |
| 018-04 | Documentation et version : README, `AGENTS.md` et modèle, skill `deliver`, règle `--no-verify` (Q-02), CHANGELOG, UPGRADE, VERSION, inventaire des tests | CA-21, CA-22, CS-05 | 018-03 |

018-01 compte 11 critères : la comparaison et la sécurité des sorties se testent ensemble (mêmes dépôts jetables). Zone `AGENTS.md` et skill `deliver` : 018-04 ne part pas en même temps qu'une autre issue qui les touche (dont 019-03).

## QUESTIONS
- **Q-01 (F-38)** Une fusion dans `develop` avec conflit, résolue puis conclue par `git commit`, ne passe pas par `pre-merge-commit` (Git lance `pre-commit`) ; de même la conclusion par `git commit` d'une fusion refusée. Les conflits sur `backlog.md` sont fréquents dans ce dépôt. Options : (a) limite documentée seulement, hook `pre-merge-commit` seul (texte strict de D-115) ; (b) installer aussi un hook `pre-commit` qui n'agit que lorsqu'une fusion est en cours sur `develop` (même contrôle, même règle de non-écrasement ; aucun coût pour un commit ordinaire) ; (c) (b) plus un avertissement après une avance rapide (hook `post-merge`, qui ne peut pas refuser). **Recommandation : (b)**, sans quoi le refus de RG-09 se contourne par un simple `git commit` et le cas le plus courant d'erreur (conflit de backlog) échappe au contrôle.
- **Q-02 (F-38)** Comment réserver `--no-verify` à l'utilisateur ? Options : (a) règle écrite seulement (`AGENTS.md`, modèle, skill `deliver`) ; (b) (a) plus des règles de refus dans `.claude/settings.json` et son modèle pour `git merge --no-verify` et `git commit --no-verify` (sujet « autorisation » : à trancher par l'utilisateur). **Recommandation : (b)**, comme pour `git push` et `git branch -D`.
