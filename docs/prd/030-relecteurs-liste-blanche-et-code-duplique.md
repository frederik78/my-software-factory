# PRD 030 : liste blanche d'outils des rôles de revue (F-22) et contrôle du code dupliqué (F-40)

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Deux besoins indépendants, regroupés parce qu'ils touchent les mêmes fichiers de configuration de la factory.**

**F-22, les relecteurs sont en lecture seule par construction.** Aujourd'hui `factory/sync-claude.sh` retire une liste d'interdits (`Write`, `Edit`, `MultiEdit`, `NotebookEdit`, `Agent`, `Task`) des outils d'un rôle de revue : tout autre outil déclaré dans `factory/claude/roles.conf` (`WebFetch`, `mcp__fs__write_file`…) passe. Et le `Bash` d'un relecteur peut lancer `claude` avec d'autres outils, par exemple après une injection de prompt dans le code relu (risque accepté en D-76, PRD 006, A01). Ce PRD :
1. remplace la liste d'interdits par une **liste blanche** : un rôle de revue ne peut déclarer que `Read`, `Glob`, `Grep`, `Bash` (et l'outil de suivi de progression) ; tout autre outil est **refusé** (code 64), il n'est plus retiré en silence ;
2. déclare dans l'enveloppe des quatre rôles de revue le **refus de `claude` lancé par `Bash`**.
Limite à dire clairement : `Bash` reste un outil qui peut écrire un fichier ; la lecture seule n'est donc **pas** totalement garantie (voir 2.2 et Q-04).

**F-40, détection du code dupliqué quelle que soit la stack.** Une clé `DUPLICATED_CODE_CHECK` (`jscpd`, `pmd` ou `none`) et un seuil règlent un contrôle que lancent `scripts/verify-clean.sh` (donc `scripts/fin-issue.sh`) et la CI : au-delà du seuil, la vérification échoue. `scripts/init-projet.sh` écrit la valeur proposée pour la stack choisie. Sans clé : `none`, comportement inchangé octet pour octet.

**Points à ne pas manquer**
- Ce PRD **ne choisit pas seul** les outils (jscpd, PMD CPD : dépendance et licence), l'unité du seuil, les valeurs par stack ni l'endroit du refus de `claude` : ce sont les questions Q-01 à Q-09 (section 8), à trancher avant tout découpage en issues.
- F-22 change un comportement livré : une entrée de `roles.conf` qui était acceptée (`Read, Glob, Grep, Bash, Write`) devient refusée. Entrée d'`UPGRADE.md` et version de la factory.
- Le PRD 020 (F-41) a fixé la valeur « aucune » de F-40 en `none` (section 2.6 du PRD 020) ; le texte du `backlog.md` (F-40) reste celui de l'utilisateur et garde « aucune ». Ce PRD écrit `none`.
- Les tests ne lancent jamais jscpd ni PMD : ils doublent l'outil (exécutable de test placé dans le `PATH`).

Besoins : F-22 (`backlog.md`, P2, demandé le 2026-11-25, D-76) et F-40 (`backlog.md`, P2, D-119). Décisions liées : D-76 (risque résiduel accepté et renvoi de la liste blanche à un besoin à part), D-70 (filtre élargi), D-119 (clé `DUPLICATED_CODE_CHECK` nommée par l'utilisateur), D-121 (clés nées en anglais, valeurs `yes` / `no` / `none`). Le « produit » est la factory (scripts bash, fichiers de configuration) ; les scripts, clés, codes de sortie et textes de messages sont ici des contrats ; aucune autre structure de code n'est décrite. Contraintes : bash 3.2 de macOS et bash 5. Dépendances à valider : voir Q-05 (F-40) ; F-22 n'en ajoute aucune. Pas d'ADR proposé tant que Q-05 n'est pas tranchée (une dépendance d'outil sur le poste ou la CI pourrait en exiger un).

## 1. Contexte et besoin

### Acteurs
- **Session** (orchestrateur) : lance `./factory/sync.sh`, `verify-clean.sh`, `fin-issue.sh`.
- **Rôles de revue** : `code-reviewer`, `code-reviewer-conformite`, `code-reviewer-qualite`, `code-reviewer-securite` ; ils lisent du code qui n'est pas de confiance (injection de prompt possible).
- **Mainteneur d'un projet** : édite `factory/claude/roles.conf`, `.factory.conf`, choisit la stack à l'initialisation.
- **CI** : lance la commande de vérification de la stack.

### Existant (observé dans `develop` / la branche courante, 2026-12-08)
**F-22**
- `factory/claude/roles.conf` : une ligne par rôle, `<rôle> | <outils> | <modèle> | <effort>` ; les quatre rôles de revue déclarent `Read, Glob, Grep, Bash`. Aucune clé de configuration ne règle les outils.
- `factory/sync-claude.sh` valide toute la table avant d'écrire (valeur invalide : code 64, incohérence : code 1, rien n'est écrit), puis retire des rôles de revue `Write`, `Edit`, `MultiEdit`, `NotebookEdit`, `Agent`, `Task` (comparaison sans casse ni blancs de bord) ; si plus aucun outil ne reste : code 64 et le message de D-76. Les autres outils passent tels quels. Il ajoute `mcp__savvy-progress__step` à chaque enveloppe si le plugin de suivi est installé.
- Une enveloppe `.claude/agents/<rôle>.md` contient un en-tête avec `name`, `description`, `tools`, `model`, `effort`, `skills`. Les règles de refus du dépôt (`.claude/settings.json` et son modèle `factory/templates/.claude/settings.json`) ne visent que Git et les secrets, aucune ne vise `claude`.
- PRD 006 : RG-35, CA-32, CA-44, CA-47, CA-51 et la section A01 décrivent le filtre d'interdits et le risque résiduel.

**F-40**
- Aucune détection de code dupliqué. `scripts/verify-clean.sh` lance la commande de build dans une copie propre (`.factory-verify`, sinon `./mvnw`, sinon `./gradlew`), résume les tests et l'analyse statique (SpotBugs), garde un résultat réutilisable (`REUSE_SUITE_RESULT`, PRD 013) lié au commit, à l'arbre et à l'empreinte de la commande, et rend `VERIFY OK` ou `VERIFY ECHEC (code n)`.
- La CI des stacks (`factory/stacks/<stack>/.github/workflows/ci.yml`) lance sa propre commande de build (`npm test`, `./mvnw -B verify`…), **pas** `verify-clean.sh` (voir Q-08).
- `scripts/init-projet.sh` copie les fichiers de la stack (`.github/…`, `.factory-verify`), crée `.factory.conf` depuis `factory/templates/`, ne modifie jamais un fichier existant.
- Stacks livrées : `java-maven`, `node`, `python`, `aucune`.

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **rôle de revue** = l'un des quatre rôles ci-dessus (quel que soit `MODE_REVUE`) ; **outil autorisé** = élément de la liste blanche (RG-01) ; **contrôle** = le contrôle du code dupliqué (F-40) ; **seuil** = valeur maximale tolérée de duplication.

### 2.1 Liste blanche des outils d'un rôle de revue (F-22)
- **RG-01 (liste blanche)** Un rôle de revue ne peut déclarer, dans son entrée de `roles.conf`, que les outils `Read`, `Glob`, `Grep`, `Bash` et `mcp__savvy-progress__step`. La comparaison est exacte, casse comprise ; les blancs de bord de chaque nom sont retirés comme aujourd'hui (Q-02).
- **RG-02 (refus)** Une entrée de rôle de revue qui déclare un autre outil (`Write`, `Edit`, `MultiEdit`, `NotebookEdit`, `Agent`, `Task`, `WebFetch`, `WebSearch`, `mcp__fs__write_file`, un nom d'une autre casse, tout autre nom valide) est une valeur invalide : code 64, aucune enveloppe créée, modifiée ni supprimée, et sur la sortie d'erreur exactement `Erreur : factory/claude/roles.conf, ligne <n> : outil non autorisé pour un rôle de revue (autorisés : Read, Glob, Grep, Bash, mcp__savvy-progress__step).` où `<n>` est le numéro de la ligne ; la valeur déclarée n'y est jamais recopiée (Q-01). Les outils retirés en silence jusqu'ici sont donc refusés : ce texte remplace celui de D-76.
- **RG-03 (ordre des contrôles)** Les contrôles de forme existants (rôle, noms d'outils, modèle, effort, taille de ligne, caractères de contrôle) gardent leur rang et leur message ; la liste blanche s'applique ensuite, sur une entrée de forme valide. La table entière est validée avant la première écriture, comme aujourd'hui.
- **RG-04 (autres rôles)** `spec-writer`, `developer` et tout rôle ajouté par un projet reçoivent les outils de leur entrée tels quels (`Agent` et `Task` compris) : inchangé.
- **RG-05 (outil de suivi)** Si le plugin de suivi est installé, l'outil `mcp__savvy-progress__step` figure une seule fois dans l'enveloppe de chaque rôle, même si l'entrée du rôle le déclare aussi.
- **RG-06 (aucune clé)** La liste blanche est définie une seule fois dans la factory ; aucune clé de `.factory.conf` ni variable `FACTORY_*` ne l'étend (Q-02).

### 2.2 Refus de `claude` par `Bash` (F-22)
- **RG-07 (déclaration)** L'enveloppe de chacun des quatre rôles de revue déclare le refus d'un `Bash` qui lance `claude` (motif de refus `Bash(claude *)`, et les variantes de la section 4.2 selon Q-04). Les enveloppes des autres rôles ne le déclarent pas (Q-03).
- **RG-08 (portée de la garantie)** Le refus est un garde-fou qui s'appuie sur la correspondance de motifs de l'outil hôte : il n'empêche ni un `Bash` d'écrire un fichier, ni un lancement indirect que le motif ne reconnaît pas. Cette limite est écrite dans `factory/README.md` et dans l'en-tête de `roles.conf` : la factory ne dit jamais « lecture seule garantie » (Q-04).
- **RG-09 (vérification manuelle)** L'effet du refus dans l'outil hôte ne se teste pas par script : l'issue consigne une preuve manuelle (capture ou sortie d'une session où un relecteur tente `claude -p …` et se voit refuser), CS-03.

### 2.3 Contrôle du code dupliqué (F-40)
- **RG-10 (clé)** `DUPLICATED_CODE_CHECK` est lue comme les autres clés (`FACTORY_DUPLICATED_CODE_CHECK`, `.factory.local.conf`, `.factory.conf`, défaut). Valeurs permises, exactement : `jscpd`, `pmd`, `none`. Défaut : `none`. Toute autre valeur (`aucune`, casse différente, vide, valeur avec blancs) : code 64 et, sur la sortie d'erreur, `DUPLICATED_CODE_CHECK invalide : jscpd, pmd ou none attendu (voir .factory.conf, .factory.local.conf, FACTORY_DUPLICATED_CODE_CHECK).` sans recopier la valeur. La clé est connue de `scripts/config-factory.sh` comme les autres (affichée dans la sortie sans argument) (Q-07).
- **RG-11 (seuil)** Une seconde clé règle le seuil : `DUPLICATED_CODE_THRESHOLD`, **entier décimal de 0 à 100, en pour cent de lignes dupliquées parmi les lignes analysées** (lecture retenue : pourcentage, car c'est l'unité native de jscpd ; le nom, l'unité et la valeur par stack sont à confirmer). Défaut provisoire : 5. Valeur invalide (non entière, négative, supérieure à 100, vide, avec blancs, notation `1e1`, `0x10`, plus de 3 chiffres) : code 64, message `DUPLICATED_CODE_THRESHOLD invalide : entier de 0 à 100 attendu (voir …)` sans la valeur. Le seuil n'est lu que si la clé principale n'est pas `none`.
- **RG-12 (verdict)** Avec `jscpd` ou `pmd`, le contrôle mesure la duplication de l'ensemble des fichiers que la copie propre contient (fichiers suivis et non ignorés par Git, comme `verify-clean.sh`) (périmètre : tous les fichiers de source reconnus par l'outil, tests compris ; les dossiers de dépendances et de build ne sont jamais comptés) puis compare : **mesure strictement supérieure au seuil = échec**, mesure égale ou inférieure = réussite.
- **RG-13 (sortie)** Réussite : une ligne `Code dupliqué : <outil> <mesure> % (seuil <seuil> %)`, code 0. Échec : cette même ligne puis, au plus 10 lignes `  - <fichier>:<ligne début>-<ligne fin> <-> <fichier>:<ligne début>-<ligne fin>` (les plus longues d'abord), une ligne `… et <r> autre(s)` s'il en reste, puis `CODE DUPLIQUÉ ÉCHEC : <mesure> % au-dessus du seuil <seuil> %` ; code 1. Fichiers et nombres viennent du rapport de l'outil, neutralisés (contrôles et C1 retirés, 300 caractères au plus par ligne).
- **RG-14 (échec fermé)** Le contrôle ne passe jamais « par défaut » : (a) outil introuvable dans le `PATH` : code 64 et `Outil de contrôle du code dupliqué introuvable : <jscpd|pmd> (installez-le, ou DUPLICATED_CODE_CHECK=none).` ; rien n'est téléchargé ni installé ; (b) outil qui se termine anormalement, rapport absent, tronqué, illisible ou plus gros que 1 Mio, ou durée au-delà de 600 secondes : code 1 et `CODE DUPLIQUÉ ÉCHEC : rapport de <outil> illisible` (la durée de 600 s est provisoire).
- **RG-15 (arguments fixes)** L'outil est lancé avec des arguments fixés par la factory (seuil, formats, dossier de la copie, exclusions des dossiers de dépendances et de build) ; aucune valeur de configuration ni aucun nom de fichier n'est interprété par un shell, jamais utilisé comme option. La configuration propre à l'outil que le dépôt pourrait contenir (fichier de réglages à la racine, clé dans le descripteur du projet) ne modifie ni le seuil, ni le périmètre, ni le verdict (lecture retenue : ignorée, comme d'un dépôt non fiable).
- **RG-16 (commande autonome)** Le contrôle est une commande de la factory utilisable seule, depuis la racine d'un dépôt, sans argument (nom : `scripts/code-duplique.sh`), qui applique RG-10 à RG-15 et sur laquelle s'appuient `verify-clean.sh` et la CI ; avec `none`, elle ne lance aucun outil, n'écrit rien, rend 0 et la ligne `Code dupliqué : none`.

### 2.4 Intégration à la vérification (F-40)
- **RG-17 (verify-clean)** Avec `DUPLICATED_CODE_CHECK` à `jscpd` ou `pmd`, `scripts/verify-clean.sh` lance le contrôle dans la copie propre **après** un build réussi et avant le résumé : la ligne `Code dupliqué : …` s'ajoute après `Tests :` (et `Analyse statique :` s'il y en a) ; un échec du contrôle donne `VERIFY ECHEC (code 1)` ; si le build échoue, le contrôle ne tourne pas et la sortie est celle d'aujourd'hui. Avec `none` ou sans clé : sortie, code et fichiers écrits identiques octet pour octet à ceux d'avant ce besoin.
- **RG-18 (résultat gardé)** Un résultat réutilisable n'est écrit que si le build **et** le contrôle ont réussi. L'empreinte de la commande (PRD 013) tient compte de la valeur de `DUPLICATED_CODE_CHECK` et du seuil quand le contrôle est actif : changer l'un ou l'autre rend le résultat gardé inutilisable (raison existante « commande ou arguments différents »). Avec `none`, l'empreinte est celle d'avant ce besoin : les résultats déjà gardés restent valides. Le format du fichier de résultat ne change pas.
- **RG-19 (fin d'issue)** `scripts/fin-issue.sh` appelle `verify-clean.sh` : un échec du contrôle donne `FIN-ISSUE ECHEC : …` comme un build en échec ; aucun autre changement.

### 2.5 Initialisation et CI (F-40)
- **RG-20 (valeur par stack)** `scripts/init-projet.sh --stack <stack>` écrit, dans le `.factory.conf` qu'il **crée**, la valeur de `DUPLICATED_CODE_CHECK` (et du seuil) proposée par la stack : `node` → `jscpd`, `java-maven` → `pmd`, `python` → (lecture retenue : `none`, aucun outil Node ni Java présumé), `aucune` → `none`. Un `.factory.conf` déjà présent n'est jamais modifié : le script signale « à faire » la ligne à y ajouter. Les valeurs par stack sont définies une seule fois, dans le dossier de chaque stack.
- **RG-21 (CI)** La CI de chaque stack dont la valeur proposée n'est pas `none` lance le contrôle (RG-16) dans un pas distinct, avec l'outil installé à une version épinglée ; avec `none`, le pas ne fait rien.
- **RG-22 (documentation)** Mis à jour par les issues : `factory/README.md` (clés, valeurs, seuil, sortie, liste blanche, limite de la lecture seule), `factory/stacks/*/README.md`, `factory/templates/.factory.conf` (clés commentées), `factory/START-A-PROJECT.md`, `AGENTS.md` (ligne de `scripts/verify-clean.sh`), en-tête de `roles.conf` et de `sync-claude.sh`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` (entrée sur le refus des outils non autorisés, sur le nouveau contrôle et sur les deux clés), `factory/VERSION` (version mineure, : l'entrée refusée rend le changement incompatible pour un `roles.conf` modifié).

## 3. Modèle de données (point de vue métier)
- **Liste blanche** : 5 noms d'outils, définie une fois, partagée par la validation de `roles.conf` et ses messages.
- **Entrée de rôle de revue** : 1 à 5 noms, tous dans la liste blanche, sans doublon utile.
- **Configuration F-40** : `DUPLICATED_CODE_CHECK` ∈ {`jscpd`, `pmd`, `none`}, défaut `none` ; `DUPLICATED_CODE_THRESHOLD` : entier 0 à 100.
- **Mesure** : pourcentage de lignes dupliquées (une décimale au plus, arrondi vers le haut avant comparaison au seuil entier), liste de blocs dupliqués.

## 4. Contrats externes

### 4.1 Messages (sortie d'erreur sauf mention)
| Cas | Texte | Code |
|---|---|---|
| outil de revue non autorisé | voir RG-02 | 64 |
| `DUPLICATED_CODE_CHECK` invalide | voir RG-10 | 64 |
| `DUPLICATED_CODE_THRESHOLD` invalide | voir RG-11 | 64 |
| outil de contrôle introuvable | voir RG-14 (a) | 64 |
| rapport illisible, durée dépassée | `CODE DUPLIQUÉ ÉCHEC : rapport de <outil> illisible` | 1 |
| seuil dépassé (sortie standard) | voir RG-13 | 1 |

### 4.2 Enveloppe d'un rôle de revue
Champs : ceux d'aujourd'hui, plus la déclaration du refus de `claude` par `Bash` (RG-07). Motifs retenus : `Bash(claude *)` (backlog F-22) ; variantes éventuelles (`Bash(*/claude *)`, `Bash(env claude *)`). Le nom du champ de l'enveloppe qui porte ce refus est celui que l'outil hôte documente pour un sous-agent (lecture retenue : `disallowedTools`) ; **non vérifié par le rédacteur** : l'issue le confirme dans la documentation de l'outil hôte avant d'écrire du code.

## 5. Cas limites
- Entrée de rôle de revue avec un doublon (`Read, Read`) : acceptée, recopiée telle quelle comme aujourd'hui ; avec l'outil de suivi déclaré et le plugin installé : une seule occurrence (RG-05).
- Entrée qui ne déclare que des outils retirés jusqu'ici (`Write, Edit`) : refusée par RG-02, plus par le message de D-76 (devenu sans objet).
- `roles.conf` en CRLF, ligne de plus de 1 024 caractères, caractère de contrôle : refus de forme d'avant, inchangés.
- Rôle de revue absent de `roles.conf` : incohérence (code 1) d'avant, inchangée.
- `DUPLICATED_CODE_CHECK=jscpd` dans un dépôt sans fichier de source reconnu : mesure 0 %, réussite, une ligne `Code dupliqué : jscpd 0 % (seuil …)`.
- Seuil à 0 : toute duplication détectée fait échouer ; seuil à 100 : le contrôle ne peut pas échouer sur le seuil (il échoue encore sur outil introuvable ou rapport illisible).
- Outil présent mais d'une autre version dont le rapport a une autre forme : rapport illisible (RG-14 b), jamais une mesure devinée.
- Fichier de la copie dont le nom commence par `-`, contient un blanc, un retour à la ligne, un caractère de glob ou du texte hostile : traité comme un nom (RG-15), affiché neutralisé.
- Deux lancements simultanés de `verify-clean.sh` : chaque copie a son propre rapport temporaire ; aucun fichier de rapport n'est écrit dans le dépôt.
- `verify-clean.sh --keep` : la copie conservée peut contenir le rapport de l'outil ; il n'est pas ajouté au dépôt.

## 6. Critères d'acceptation

Pour tous les critères : dépôt de test minimal jetable, aucun service externe, jamais jscpd ni PMD réels (exécutables de test placés en tête du `PATH` qui produisent un rapport fixé).

### 6.1 F-22 : liste blanche et refus de `claude`
- **CA-01** Given `roles.conf` tel que livré When `./factory/sync-claude.sh` s'exécute Then code 0 et la ligne `tools:` des quatre enveloppes de revue est exactement `Read, Glob, Grep, Bash` (suivie de `, mcp__savvy-progress__step` si le plugin est installé), identique à celle d'avant ce besoin.
- **CA-02** Given une entrée d'un rôle de revue qui déclare, tour à tour, `Write`, `Edit`, `MultiEdit`, `NotebookEdit`, `Agent`, `Task`, `WebFetch`, `WebSearch`, `mcp__fs__write_file`, et `Read, Bash, WebFetch` When le script s'exécute Then code 64, exactement le message de RG-02 avec le numéro de la ligne, sans la valeur déclarée, et aucune enveloppe n'est créée, modifiée ni supprimée (liste et contenu de `.claude/agents` identiques avant et après).
- **CA-03** Given `read`, `READ`, `Bash ` (blanc de bord : accepté) et `bash` dans l'entrée d'un rôle de revue When le script s'exécute Then `read`, `READ` et `bash` sont refusés (code 64, message de RG-02), `Bash ` avec blanc de bord est accepté et recopié sans blanc.
- **CA-04** Given les entrées de `spec-writer`, `developer` et d'un rôle ajouté qui déclarent `Write, Edit, Agent, Task, WebFetch` When le script s'exécute Then code 0 et les enveloppes recopient ces outils tels quels.
- **CA-05** Given le plugin de suivi installé, puis la même entrée de revue qui déclare aussi `mcp__savvy-progress__step` When le script s'exécute Then l'outil figure une seule fois dans l'enveloppe ; given le plugin absent et l'entrée qui le déclare, Then il est recopié (autorisé) sans doublon.
- **CA-06** Given chacun des quatre rôles de revue pris seul avec `WebFetch` dans son entrée, et `MODE_REVUE` à `unique` puis `parallele` When le script s'exécute Then dans les huit cas code 64 et message de RG-02 (le refus ne dépend pas du mode).
- **CA-07** Given une entrée qui était acceptée avant ce besoin (`Read, Glob, Grep, Bash, Write`) When le script s'exécute Then elle est refusée (code 64) ; given la même entrée sans `Write`, Then code 0 (régression voulue, documentée par CA-09).
- **CA-08** Given les quatre enveloppes de revue après `./factory/sync.sh` When on les lit Then chacune déclare le refus de `Bash(claude *)` (et des variantes retenues en Q-04), et les enveloppes de `spec-writer`, `developer` et d'un rôle ajouté n'en déclarent aucune ; le fichier de référence (`golden`) des enveloppes est mis à jour par une ligne, justifiée dans l'issue.
- **CA-09** Given `factory/README.md`, l'en-tête de `roles.conf`, l'en-tête de `sync-claude.sh`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` et `factory/VERSION` When on les lit Then ils décrivent la liste blanche, le refus (au lieu du retrait), le refus de `claude`, la limite de RG-08 (un `Bash` peut encore écrire) et la version ; le texte de D-76 et le PRD 006 ne sont pas modifiés par l'issue (la session amende le PRD 006, voir section 9).

### 6.2 F-40 : configuration et contrôle
- **CA-10** Given aucune clé `DUPLICATED_CODE_CHECK` (ni variable) When `verify-clean.sh` s'exécute sur un dépôt dont le build réussit Then sortie, code et fichiers écrits sont identiques octet pour octet à ceux d'avant ce besoin, aucun outil n'est lancé.
- **CA-11** Given `DUPLICATED_CODE_CHECK` à `jscpd`, `pmd` puis `none` (dans `.factory.conf`, `.factory.local.conf`, `FACTORY_DUPLICATED_CODE_CHECK`, ordre de priorité habituel) When `scripts/config-factory.sh` s'exécute Then la valeur effective est celle du niveau le plus prioritaire ; given `aucune`, `JSCPD`, `jscpd ` (blanc), valeur vide When on lit la clé Then code 64 et exactement le message de RG-10, sans la valeur.
- **CA-12** Given `DUPLICATED_CODE_THRESHOLD` à `0`, `5`, `100` Then valeurs acceptées ; given `-1`, `101`, `5.5`, `1e1`, `0x10`, `05` (zéro de tête : accepté comme 5), vide, `abc`, 4 chiffres When on lit la clé avec le contrôle actif Then code 64 et message de RG-11 sans la valeur (sauf les valeurs acceptées) ; avec `none`, la clé n'est pas lue.
- **CA-13** Given l'outil `jscpd` doublé qui rapporte 3 % de duplication et un seuil de 5 When `scripts/code-duplique.sh` s'exécute Then code 0 et la ligne `Code dupliqué : jscpd 3 % (seuil 5 %)` ; given un rapport à 5 % (égal), Then code 0 ; given 6 %, Then code 1, la ligne de mesure, la liste des blocs (10 au plus, plus longs d'abord, `… et <r> autre(s)` au-delà) et `CODE DUPLIQUÉ ÉCHEC : 6 % au-dessus du seuil 5 %`.
- **CA-14** Given les mêmes trois cas avec `pmd` doublé (rapport dans la forme de cet outil) Then mêmes verdicts, même sortie, même code.
- **CA-15** Given `DUPLICATED_CODE_CHECK=jscpd` et aucun exécutable `jscpd` dans le `PATH` When le contrôle s'exécute Then code 64, le message de RG-14 (a), et aucun appel à `npx`, `npm`, `curl`, `java -jar` ni autre installateur (journal du double de `PATH` vide).
- **CA-16** Given l'outil doublé qui rend un rapport vide, tronqué, non analysable, de plus de 1 Mio, ou qui se termine par un code d'erreur inattendu, ou dépasse la durée maximale (durée réduite pour le test) When le contrôle s'exécute Then code 1 et `CODE DUPLIQUÉ ÉCHEC : rapport de <outil> illisible`, jamais une réussite.
- **CA-17** Given `DUPLICATED_CODE_CHECK=none` et aucun outil installé When `scripts/code-duplique.sh` s'exécute Then code 0, la ligne `Code dupliqué : none`, aucun fichier écrit, aucun outil lancé.
- **CA-18** Given un dépôt sans fichier de source reconnu et le contrôle actif When il s'exécute Then mesure 0 %, code 0 ; given seuil 0 et une duplication de 0,1 %, Then code 1.

### 6.3 F-40 : vérification, résultat gardé, fin d'issue
- **CA-19** Given le contrôle actif, un build qui réussit et une duplication au-dessus du seuil When `verify-clean.sh` s'exécute Then la sortie contient `Tests :`, la ligne `Code dupliqué : …`, le bloc de RG-13, puis `VERIFY ECHEC (code 1)` en dernière ligne, code 1 ; given un build qui échoue, Then le contrôle ne tourne pas (journal de l'outil vide) et la sortie est celle d'avant ce besoin.
- **CA-20** Given le contrôle actif, build et contrôle réussis, arbre propre When `verify-clean.sh` s'exécute deux fois de suite Then la seconde réutilise le résultat (« Résultat réutilisé »), l'outil n'est pas relancé ; given ensuite le seuil ou `DUPLICATED_CODE_CHECK` modifié, Then `Résultat gardé ignoré : commande ou arguments différents` et le contrôle tourne ; given un contrôle en échec, Then aucun résultat n'est gardé ; given un résultat gardé avant ce besoin et `none`, Then il est encore réutilisé.
- **CA-21** Given le contrôle actif et en échec When `scripts/fin-issue.sh` s'exécute sur une issue prête Then la dernière ligne est `FIN-ISSUE ECHEC : …` et le motif nomme la vérification.

### 6.4 F-40 : initialisation, CI, documentation
- **CA-22** Given un dépôt vierge et `./factory/init-projet.sh --stack <stack>` pour `node`, `java-maven`, `python`, `aucune` When il s'exécute Then le `.factory.conf` créé contient la valeur de RG-20 (et le seuil) de la stack ; given un `.factory.conf` existant, Then il est inchangé (octets) et un « à faire » donne la ligne à y ajouter ; given un second lancement, Then rien ne change.
- **CA-23** Given les `ci.yml` des stacks `node` et `java-maven` (et `python` selon Q-07) When on les lit Then ils contiennent un pas qui lance le contrôle et installe l'outil à une version épinglée par empreinte ou numéro exact (Q-08), sans secret ; le pas des stacks à `none` n'est pas présent ou ne fait rien.
- **CA-24** Given `factory/README.md`, les READMEs de stack, `factory/templates/.factory.conf`, `factory/START-A-PROJECT.md`, `AGENTS.md`, `factory/CHANGELOG.md`, `factory/UPGRADE.md`, `factory/VERSION` When on les lit Then ils décrivent les deux clés, les valeurs, le seuil, la sortie, l'outil à installer, la valeur par stack et la version (RG-22).

## 7. Sécurité

### Modèle de menaces
**F-22.** Acteurs : un contenu relu qui contient une injection de prompt (code, commentaire, message de commit, fichier d'issue) ; un `roles.conf` modifié par erreur ou par une contribution. Actifs : l'intégrité du dépôt et des fichiers de revue (un relecteur ne doit rien écrire) ; les secrets du poste. Points d'entrée : les outils que reçoit l'agent de revue, le champ `outils` de `roles.conf`, ce que son `Bash` peut lancer.
**F-40.** Acteurs : un rédacteur de code ou de configuration malveillant ou maladroit (nom de fichier hostile, fichier de réglages d'outil dans le dépôt), un outil tiers compromis ou dans une autre version. Actifs : le verdict de vérification (ne pas le faire passer à tort), le poste et la CI (aucune exécution de code non voulue), la disponibilité. Points d'entrée : les valeurs de configuration, les noms et contenus de fichiers analysés, le rapport de l'outil, l'outil lui-même (chaîne d'approvisionnement).

### OWASP
- **A01 Contrôle d'accès** (F-22) : mesure principale du besoin. Liste blanche à la place de la liste d'interdits : un nouvel outil de l'hôte, ou un serveur MCP, n'entre pas dans un rôle de revue sans modification de la factory (RG-01, RG-02). Limite assumée : `Bash` écrit encore des fichiers ; le refus de `claude` ne couvre que les lancements que ses motifs reconnaissent (RG-08, Q-04).
- **A02** : non applicable (aucun secret, aucune donnée sensible ; le rapport de l'outil ne contient que des chemins et des numéros de ligne).
- **A03 Injection** : applicable. Les valeurs de `roles.conf` (déjà validées en liste blanche, jamais évaluées) et des clés F-40 ne sont jamais évaluées par un shell ni utilisées comme option (RG-10, RG-11, RG-15) ; l'outil est lancé avec des arguments fixes et des noms de fichiers passés comme données ; le rapport de l'outil est une donnée non fiable : lu contre une forme stricte, neutralisé et borné avant d'être affiché (RG-13, RG-14) ; les lignes finales (`VERIFY OK`, `VERIFY ECHEC`, `FIN-ISSUE …`) ne sont écrites que par la factory, jamais recopiées d'un rapport.
- **A04 Conception** : échec fermé (outil absent, rapport illisible, durée dépassée = échec, jamais réussite) ; défaut `none` sûr pour la compatibilité, mais un projet qui active le contrôle ne peut pas l'affaiblir en silence : le résultat gardé dépend de la configuration (RG-18) ; la configuration de l'outil située dans le dépôt ne change pas le verdict (RG-15, Q-09).
- **A05 Mauvaise configuration** : messages sans chemin interne ni valeur recopiée ; outil lancé sans réseau ni installation implicite ; limites de taille et de durée (RG-14).
- **A06 Composants vulnérables** : applicable à F-40 : jscpd et PMD CPD sont des dépendances d'outillage nouvelles (poste et CI), version épinglée en CI, licence à valider : **sujet à remonter, Q-05** ; F-22 : aucune dépendance.
- **A07** : non applicable (aucune authentification).
- **A08 Intégrité** : l'outil n'est jamais téléchargé à l'exécution par la factory (RG-14 a) ; en CI il est installé à une version épinglée (Q-08) ; aucune désérialisation d'objet : le rapport est analysé comme texte ou données plates, avec un analyseur à entités externes désactivées si le rapport est du XML (PMD).
- **A09** : applicable en petit : un contrôle en échec dit pourquoi (outil, mesure, seuil) sans donnée sensible ; un refus de `roles.conf` cite le numéro de ligne.
- **A10 SSRF** : non applicable (aucune requête sortante ; l'absence d'appel réseau est testée, CS-08).

### Règles d'autorisation
Aucune ressource d'utilisateur ; l'autorisation est celle des rôles : seul le rôle développeur a les outils d'écriture ; les rôles de revue n'ont que la liste blanche. La factory ne modifie jamais les permissions de la session de l'utilisateur ni `settings.json` (Q-03).

### Validation des champs
| Champ | Format et borne | Refus |
|---|---|---|
| outils d'un rôle de revue | 1 à 5 noms de la liste blanche, casse exacte, blancs de bord retirés | code 64, ligne citée, valeur jamais recopiée |
| `DUPLICATED_CODE_CHECK` | exactement `jscpd`, `pmd` ou `none` | code 64 |
| `DUPLICATED_CODE_THRESHOLD` | entier décimal 0 à 100, 3 chiffres au plus | code 64 |
| rapport de l'outil | 1 Mio au plus, forme stricte, 600 s au plus | code 1 |
| noms de fichiers et de lignes cités | neutralisés, 300 caractères au plus | (affichage) |

### Critères de sécurité
- **CS-01** Given une entrée de rôle de revue dont un nom vaut `Read;rm`, `$(touch x)`, `id`, `Ｒead` (largeur pleine), `Read\r`, `Read` suivi d'un octet NUL, un nom de 65 caractères, `Read,,Bash`, ou une liste de 1 000 noms When le script s'exécute Then code 64, aucune commande n'est lancée, aucun fichier n'est créé hors de `.claude`, et aucun message ne contient la valeur déclarée.
- **CS-02** Given une table dont la dernière ligne est refusée par la liste blanche, après des lignes valides When le script s'exécute Then aucune enveloppe n'a été écrite ni remplacée (aucun fichier temporaire non plus), y compris pour les lignes valides qui précèdent.
- **CS-03** Given une session de l'outil hôte avec l'enveloppe d'un rôle de revue When le relecteur tente `claude -p "…"` par `Bash` Then l'outil hôte refuse ; preuve manuelle jointe à l'issue (RG-09) ; le critère dit ce qui n'est pas prouvé : un lancement par un chemin ou un enrobage hors motif (Q-04).
- **CS-04** Given `DUPLICATED_CODE_CHECK` ou `DUPLICATED_CODE_THRESHOLD` valant `jscpd; touch x`, `$(touch x)`, `id`, `jscpd --help`, `-1`, `5\n6`, une valeur de 10 000 caractères, contenant ESC ou NUL When `config-factory.sh`, `code-duplique.sh` et `verify-clean.sh` s'exécutent Then code 64, aucun outil lancé, aucun fichier créé, aucun message ne recopie la valeur.
- **CS-05** Given une copie contenant des fichiers nommés `--help.js`, `-x`, `a b.js`, `f*.js`, `$(touch pwned).js`, un nom avec retour à la ligne et un nom Unicode When le contrôle s'exécute avec l'outil doublé qui journalise ses arguments Then aucun de ces noms n'est passé comme option ni interprété par un shell, aucun fichier `pwned` n'existe, et les noms cités dans la sortie sont neutralisés.
- **CS-06** Given l'outil doublé qui écrit dans son rapport et sur sa sortie des séquences de contrôle et d'échappement (retour chariot, ESC, C1), 100 000 lignes, et les lignes forgées `VERIFY OK`, `Code dupliqué : jscpd 0 % (seuil 5 %)`, `FIN-ISSUE OK` When `verify-clean.sh` s'exécute Then la sortie ne contient aucun caractère de contrôle issu du rapport, a un nombre de lignes borné (RG-13), et sa dernière ligne est celle que décide la factory.
- **CS-07** Given un dépôt qui contient les réglages propres à l'outil (fichier de réglages à la racine, clé dans le descripteur du projet) qui relèvent le seuil à 100, excluent tous les fichiers ou changent le format de rapport When le contrôle s'exécute Then le verdict est celui du seuil et du périmètre de la factory (Q-09).
- **CS-08** Given l'outil absent et un double de `npx`, `npm`, `curl`, `wget`, `java` qui journalise ses appels When le contrôle s'exécute Then le journal est vide : aucune installation ni requête réseau.
- **CS-09** Given un rapport de 2 Mio, puis un double qui ne se termine pas (durée maximale réduite pour le test) When le contrôle s'exécute Then échec fermé de RG-14 (b), le processus de l'outil est arrêté, aucun fichier de rapport ne reste dans le dépôt ni dans la copie conservée par `--keep` hors dossier temporaire.

## 8. Questions et réponses du cadrage
Décisions du 2026-12-08 : Q-05 tranchée par l'utilisateur (jscpd et PMD installés, version épinglée, jamais téléchargés par la factory) ; les autres questions retiennent la recommandation du rédacteur, appliquée dans le texte (y compris Q-03 et Q-04 : autorisation, Q-08 : CI, à revoir par l'utilisateur à la validation du PRD).

| Question | Besoin | Réponse |
|---|---|---|
| Q-01 refuser ou retirer un outil non autorisé ; version | F-22 | refus avec message (aucun retrait silencieux) ; RG-02 |
| Q-02 liste blanche fixe ou extensible ; casse ; outil de suivi | F-22 | liste blanche fixe, définie une seule fois, sans clé ; RG-01, RG-06 |
| Q-03 où déclarer le refus de `claude` | F-22 | refus de `claude` déclaré seulement dans l'enveloppe des relecteurs ; RG-07 |
| Q-04 motifs de refus, risque résiduel de `Bash` | F-22 | motifs de refus déclarés, risque résiduel de `Bash` dit clairement ; RG-07, RG-08 |
| Q-05 jscpd et PMD : dépendances, licences, installation | F-40 | tranchée par l'utilisateur : jscpd et PMD installés, version épinglée, jamais téléchargés par la factory ; RG-14 |
| Q-06 nom, unité et valeur du seuil | F-40 | recommandation retenue ; RG-10 à RG-13 |
| Q-07 valeur par stack, défaut sans clé | F-40 | recommandation retenue ; défaut `none` sans clé ; RG-10, RG-15 |
| Q-08 intégration à la CI | F-40 | chaque `ci.yml` reçoit un pas pour le contrôle du code dupliqué ; CA-23 |
| Q-09 périmètre, réglages de l'outil dans le dépôt, durée | F-40 | recommandation retenue ; RG-16 |

## 9. Découpage proposé (à faire valider après les réponses ; rien n'est publié)
- **030-01** (sans dépendance) : liste blanche des outils d'un rôle de revue, RG-01 à RG-06 ; CA-01 à CA-07, CS-01, CS-02 (9 critères).
- **030-02** (dépend de 030-01) : refus de `claude`, documentation de F-22, RG-07 à RG-09, partie F-22 de RG-22 ; CA-08, CA-09, CS-03 (3 critères).
- **030-03** (dépend de PRD 020, issue 020-01 pour le nom des clés) : clés, seuil et contrôle autonome, RG-10 à RG-16 ; CA-11 à CA-18, CS-04 (9 critères).
- **030-04** (dépend de 030-03) : intégration à `verify-clean.sh` et `fin-issue.sh`, résultat gardé, sécurité du contrôle, RG-17 à RG-19 ; CA-10, CA-19 à CA-21, CS-05 à CS-09 (9 critères).
- **030-05** (dépend de 030-03) : initialisation, CI, documentation de F-40, RG-20 à RG-22 ; CA-22 à CA-24 (3 critères) ; peut se regrouper avec 030-04 si Q-08 le permet (12 critères, à justifier).
Chaque CA (01 à 24) et chaque CS (01 à 09) figure dans exactement une issue. F-22 et F-40 sont indépendants : 030-01 et 030-03 peuvent partir en même temps (zones partagées : `.factory.conf`, `factory/README.md`, `AGENTS.md`, `factory/CHANGELOG.md`, `factory/UPGRADE.md`, `factory/VERSION`, avec les PRD 013, 016, 019, 020 ; ne pas les lancer en même temps qu'une issue 020 qui les touche).

Passages d'autres documents à amender par la session après validation (non modifiés ici) : PRD 006 (RG-35, CA-32, CA-44, CA-47, CA-51, section A01, D-76 : le filtre d'interdits devient une liste blanche, le risque résiduel est réduit) ; `backlog.md` (F-22 et F-40 : statuts, PRD lié, valeur `none` à la place de `aucune` pour F-40 si l'utilisateur l'accepte) ; `AGENTS.md` (ligne de `scripts/verify-clean.sh`, règle « INTERDIT » si les permissions de revue y sont décrites).

Seams de test : tests de scripts dans `factory/scripts/tests/` (un fichier par script : `sync-claude.sh` pour F-22, `code-duplique.sh`, `verify-clean.sh`, `fin-issue.sh`, `init-projet.sh` pour F-40), dépôts jetables comme les cas existants ; outils doublés par des exécutables de test en tête du `PATH` ; fichier de référence des enveloppes (`golden/`) mis à jour pour CA-08 ; tests documentaires comme les cas `doc-*` existants.
