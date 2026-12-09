# PRD 034 : les rapports des agents portent un bloc lisible par machine, vérifié avant toute consignation

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Les rapports des agents (developer, relecteurs) sont du texte libre. La session et `scripts/consigner.sh` en retirent des faits (verdict, constats, commits, nombres de tests) par des motifs de lecture : une ligne qui commence par `BLOQUANT`, une première ligne `VERDICT:`. Chaque défaut de forme coûte cher : le 2026-12-05, trois lignes « aucun » ont été lues comme trois constats (besoin F-52, PRD 026), et un rapport mal formé fait perdre une itération de revue. Les agents ne sont pas contraints côté modèle : on ne peut pas les forcer à bien écrire, seulement vérifier ce qu'ils ont écrit.

**Ce que ce besoin change** (F-53)
1. Chaque rapport de relecteur (les trois relecteurs du mode `parallele` et le `code-reviewer` du mode `unique`) se termine par un **bloc lisible par machine** : le verdict et une ligne `CONSTAT|gravité|fichier:ligne|catégorie|texte` par constat (aucune ligne s'il n'y en a pas). Le rapport du developer se termine par un bloc de **champs contrôlables** : commits, commandes lancées avec leurs nombres, nombre de questions.
2. Un **validateur**, `scripts/valider-rapport.sh`, vérifie le bloc (forme, bornes, caractères) et refuse un rapport mal formé, sans jamais évaluer une ligne.
3. Un rapport mal formé, ou sans bloc, est **renvoyé une seule fois** à l'agent, sans compter une itération de revue ; au second échec la session s'arrête et remonte à l'utilisateur le rapport et les erreurs.
4. `scripts/consigner.sh` lit les constats dans le bloc seul quand il est présent : les lignes de gravité du texte ne sont plus lues, la question des lignes « aucun » (PRD 026) ne se pose plus pour lui.
5. Le validateur **vérifie, il ne contraint pas** : il constate une forme, il n'oblige pas le modèle à la produire.

**Hors de ce besoin** : le rapport du spec-writer (son bloc `## QUESTIONS` est déjà lu par la session) ; la règle 6 (un APPROUVÉ avec un BLOQUANT ou IMPORTANT reste à la session) ; `scripts/verdict-revue.sh` (lit toujours la première ligne) ; le format du fichier de revue et du tableau de suivi ; les revues déjà consignées ; la mesure du contenu du texte libre du rapport.

**Points à ne pas manquer**
- Les prompts sont figés par des tests d'empreinte : modifier `factory/prompts/report-format.md` et les prompts des rôles concernés change leurs empreintes ; ces tests, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` suivent dans la même issue (RG-17, CA-18).
- Ce PRD s'appuie sur F-52 livré (PRD 026, issues 026-01 à 026-03) : il modifie les mêmes fichiers (`consigner.sh`, `report-format.md`) ; l'ordre de livraison est fixé en section 9.
- Le rapport est une donnée non fiable : aucune ligne du bloc n'est évaluée, jamais exécutée, jamais utilisée comme motif ; les messages du validateur ne recopient aucun contenu du rapport.

Besoin : F-53 (`backlog.md`, P2). Décisions de l'utilisateur au cadrage (2026-12-09) : section 8. Le « produit » est la factory (scripts bash, prompts Markdown) ; noms de scripts, formats et textes de messages sont des contrats. Contraintes : bash 3.2 de macOS et bash 5, aucune dépendance ajoutée, aucun réseau. Pas d'ADR.

## 1. Contexte et besoin

### Existant (observé dans `develop`, à la rédaction)
- `factory/prompts/report-format.md` décrit trois rapports en Markdown libre : developer (sections `## Résumé`, `## Vérification`, `## Commits`, …), reviewer (première ligne `VERDICT: …`, `## Constats` : une ligne par constat), relecteur (même première ligne, `## Constats`). Plafonds : 60 lignes (developer), 100 (reviewer), 80 (relecteur).
- `scripts/verdict-revue.sh` lit la première ligne et rend la valeur ou `INCONNU` ; la session redemande alors le rapport (le `INCONNU` remonte à l'utilisateur au second échec).
- `scripts/consigner.sh revue` lit, dans `## Constats` de chaque rapport assaini, les lignes qui commencent par une gravité ; résumé neutralisé et tronqué à 200 caractères ; `CONSTATS_PAR_RAPPORT_MAX` = 200 ; règle 6 ; les lignes d'absence de F-52 (PRD 026) sont ignorées avec une note sur la sortie d'erreur. Neutralisation des valeurs : caractères de contrôle, séquences d'échappement, retours chariot, caractères bidirectionnels.
- Les commits, commandes et nombres du rapport du developer ne sont lus par aucun script ; la session les recoupe à la main (`git log`, `scripts/verify-clean.sh`).
- Dernière version dans `factory/VERSION` à la rédaction : 1.37.0 (les issues 026 et d'autres peuvent en avoir pris de plus récentes à la livraison).

## 2. Exigences et règles de gestion

Vocabulaire : **bloc** = la zone délimitée par les deux lignes de délimitation (RG-01) ; **ligne du bloc** = une ligne entre elles ; **genre** = le premier champ d'une ligne ; **champ** = texte entre deux `|` ; **rapport de relecteur** = rapport du `code-reviewer` (mode `unique`) ou de l'un des trois relecteurs ; **rôle du validateur** = `relecteur` ou `developer`.

### 2.1 Format du bloc
- **RG-01 (délimiteurs, place)** Le bloc est encadré par deux lignes exactes, en début de ligne, sans espace : `RAPPORT-MACHINE DEBUT` et `RAPPORT-MACHINE FIN`. Il est **la dernière chose du rapport** : après la ligne de fin, seules des lignes vides sont permises. Il ne remplace aucune section du texte : le rapport garde sa forme actuelle, et la première ligne `VERDICT:` du rapport de relecteur reste en première ligne.
- **RG-02 (une seule occurrence)** Chacune des deux lignes de délimitation figure **exactement une fois** dans tout le rapport, ligne de début avant ligne de fin. Un bloc cité (dans une citation, un bloc de code, un exemple) compte comme une occurrence : le rapport est refusé (B02) ; l'agent décale ou entoure d'un autre texte la citation. Il n'y a jamais de « premier bloc retenu ».
- **RG-03 (forme d'une ligne)** Une ligne du bloc est `GENRE|champ|champ…` : champs séparés par `|`, nombre de champs fixé par le genre, aucun espace de bord autour des champs, aucune ligne vide dans le bloc, un genre inconnu ou propre à l'autre rôle refusé. Le caractère `|` n'existe pas dans un champ (il est refusé, jamais échappé : l'agent écrit `/` ou `,`).
- **RG-04 (rapport de relecteur : lignes permises)** Le bloc d'un rapport de relecteur contient **exactement une** ligne `VERDICT|<valeur>` (`APPROUVÉ` ou `CHANGEMENTS DEMANDÉS`, comparée littéralement, accents compris) et **zéro ou plusieurs** lignes `CONSTAT`. Aucun autre genre.
- **RG-05 (ligne CONSTAT)** `CONSTAT|<gravité>|<fichier:ligne>|<catégorie>|<texte>` :
  - gravité : exactement `BLOQUANT`, `IMPORTANT` ou `MINEUR` (casse comprise) ;
  - fichier:ligne : un chemin relatif fait de lettres ASCII, chiffres, `.`, `_`, `-`, `/`, sans segment `..`, ne commençant ni par `/` ni par `-`, puis `:` et un entier de 1 à 6 chiffres sans zéro de tête ; ou le seul caractère `-` (constat sans emplacement : décision de conception, absence d'un test, par exemple). Le validateur **n'ouvre jamais** ce chemin : il le lit comme une chaîne ;
  - catégorie : vide, ou exactement `A01` à `A10` (sans crochets, majuscule). Une seule catégorie ;
  - texte : 1 à 400 caractères, au moins un caractère qui n'est pas un espace ; le scénario d'échec concret et la correction attendue (contenu libre pour le lecteur humain, jamais interprété).
  Une ligne `CONSTAT` est un constat, quel que soit son texte : le format supprime l'ambiguïté des lignes « aucun » de F-52 (aucune heuristique de mots dans le bloc).
- **RG-06 (zéro constat)** « Rien s'il n'y en a pas » : un rapport sans constat n'a aucune ligne `CONSTAT` ; son bloc contient alors la seule ligne `VERDICT`. Un bloc **vide** (aucune ligne entre les deux délimiteurs) est refusé (B05) : sans ligne `VERDICT`, il ne dit rien, et il ne se distingue pas d'un oubli.
- **RG-07 (developer : lignes permises)** Le bloc du developer contient : exactement une ligne `COMMITS|<n>` ; exactement `<n>` lignes `COMMIT|<hash>|<message>`, dans l'ordre des commits ; au moins une ligne `COMMANDE|<commande>|<code>|<nombres>` ; exactement une ligne `QUESTIONS|<n>`.
  - `<n>` : entier de 1 à 6 chiffres sans zéro de tête, ou `0` ; `COMMITS|<n>` doit égaler le nombre de lignes `COMMIT` (détecte un bloc tronqué) ; au plus 100 lignes `COMMIT` et 100 lignes `COMMANDE` ;
  - `<hash>` : 7 à 40 chiffres hexadécimaux minuscules ; `<message>` : 1 à 200 caractères ;
  - `<commande>` : 1 à 200 caractères (la commande lancée, telle qu'écrite) ; `<code>` : code de sortie, entier de 0 à 255 ;
  - `<nombres>` : zéro ou plusieurs paires `<clé>=<entier>` séparées par une seule espace ; clés de la liste fermée `tests`, `echecs`, `erreurs`, `ignores`, `criteres-sans-test`, `avant`, `apres` (`avant` et `apres` : nombre de tests avant et après la tâche) ; entier de 0 à 999999 ; une clé au plus une fois par ligne ;
  - `QUESTIONS|<n>` : nombre de points que le developer range dans « À trancher par l'utilisateur » (0 si aucun) ; la session le recoupe avec le texte.
- **RG-08 (place des plafonds de lignes)** Les plafonds de lignes de `report-format.md` (60, 100, 80) s'appliquent au rapport **sans** son bloc ; le bloc a ses propres bornes (RG-09).

### 2.2 Bornes et caractères
- **RG-09 (bornes)** Au plus 600 octets par ligne du bloc ; au plus 250 lignes dans le bloc (un relecteur : jusqu'à `CONSTATS_PAR_RAPPORT_MAX` = 200 constats plus la ligne de verdict, avec marge) ; un rapport de plus de 1 Mio est refusé sans être lu en entier. Les bornes sont écrites dans le validateur et dans `report-format.md` ; aucune clé de configuration.
- **RG-10 (caractères)** Dans le bloc, le validateur **refuse** (B09) : tout caractère de contrôle (U+0000 à U+001F, dont tabulation, retour chariot, ESC ; U+007F), les caractères de contrôle C1 (U+0080 à U+009F), les séparateurs de ligne et de paragraphe Unicode (U+2028, U+2029), les caractères de contrôle bidirectionnels (U+200E, U+200F, U+061C, U+202A à U+202E, U+2066 à U+2069), et tout octet qui n'est pas de l'UTF-8 valide. Il ne neutralise rien : il refuse. Le texte du rapport hors bloc n'est pas contrôlé par le validateur (c'est l'affaire de `consigner.sh`, comme avant).

### 2.3 Le validateur
- **RG-11 (commande)** `scripts/valider-rapport.sh [--depot <dossier>] <rôle> <fichier>` : `<rôle>` vaut `relecteur` ou `developer` ; `<fichier>` est le rapport (`-` : entrée standard). Lecture seule : il n'écrit aucun fichier, ne modifie ni le dépôt ni l'environnement, n'ouvre aucun réseau, n'évalue aucune ligne (ni `eval`, ni expansion, ni motif construit à partir du rapport). Résultat identique avec bash 3.2 et bash 5. Lié sous `scripts/` comme les autres scripts de la factory.
- **RG-12 (sortie et codes)** Une ligne par erreur sur la sortie d'erreur, de texte exact `valider-rapport.sh : ligne <n> : <code> <message>` (numéro de ligne du rapport, 0 si l'erreur ne vise pas une ligne), 20 erreurs au plus (puis `valider-rapport.sh : … 20 premières erreurs seulement`), **sans jamais recopier un morceau du rapport** (ni extrait, ni valeur). Dernière ligne de la sortie standard : `RAPPORT OK <rôle> : <c> constat(s), <a> avis` ou `RAPPORT REFUSÉ <rôle> : <e> erreur(s)`. Codes de sortie : 0 (valide, avis permis), 1 (rapport refusé), 64 (mauvais usage : rôle inconnu, fichier absent ou illisible, option inconnue, argument manquant). Les codes d'erreur sont `B01` à `B21` (section 4) ; un avis est `valider-rapport.sh : ligne <n> : V01 <message>` sur la sortie d'erreur, sans effet sur le code.
- **RG-13 (cohérence verdict et constats)** La valeur de `VERDICT|…` doit égaler la première ligne `VERDICT:` du rapport (B12 sinon). Un APPROUVÉ qui porte un constat BLOQUANT ou IMPORTANT n'est **pas refusé** : le validateur émet l'avis V01 (code 0) et la règle 6 reste à la session (abaissement par `consigner.sh`, inchangé). Un CHANGEMENTS DEMANDÉS sans BLOQUANT ni IMPORTANT n'est ni refusé ni signalé (des MINEUR peuvent justifier un renvoi).
- **RG-14 (commits recoupés)** Avec `--depot <dossier>` et le rôle `developer`, le validateur vérifie en lecture seule (`git cat-file -e <hash>^{commit}`, hash déjà validé comme hexadécimal, passé après `--`) que chaque `COMMIT` existe dans ce dépôt (B21 sinon). Sans `--depot`, aucun accès à Git ; avec le rôle `relecteur`, l'option est une erreur d'usage (64). Le validateur ne vérifie pas que les commits sont ceux de la branche ni les nombres : la session recoupe (`git log`, `scripts/verify-clean.sh`).

### 2.4 Renvoi, consignation, lecture
- **RG-15 (rapport mal formé, un seul renvoi)** La session lance le validateur sur tout rapport de developer ou de relecteur **avant** de le lire ou de le consigner. Un rapport refusé (bloc absent compris : refus net, **sans repli** sur la lecture du texte) est renvoyé à l'agent avec les erreurs du validateur ; ce renvoi **ne compte pas** comme une itération de revue (`MAX_ITERATIONS_REVUE` inchangé, numéro d'itération non consommé). Au **second** échec sur la même mission, la session s'arrête et remonte à l'utilisateur le rapport et les erreurs du validateur, sans nouveau renvoi (comme le `INCONNU` de `verdict-revue.sh`). Cette procédure est écrite dans le skill `deliver` ; le compte des renvois est tenu par la session, les scripts n'ont pas d'état.
- **RG-16 (consigner.sh lit le bloc seul)**
  - `consigner.sh revue` cherche un bloc dans chaque rapport. **Bloc présent** : il est validé avec les règles du rôle `relecteur` ; s'il est refusé, `consigner.sh` s'arrête avant d'écrire quoi que ce soit (aucun fichier, aucun commit, issue et tableau inchangés), avec le code 65, les erreurs du validateur sur la sortie d'erreur et la dernière ligne de sortie standard `CONSIGNATION REFUSÉE : rapport mal formé (<fichier ou relecteur>)` ; le numéro d'itération n'est pas consommé (la même commande relancée avec le rapport corrigé réussit). Bloc valide : le tableau de suivi est construit des **seules lignes `CONSTAT` du bloc** (gravité, résumé = texte du constat, neutralisé, tronqué à 200 caractères et `|` échappé comme aujourd'hui) ; les lignes de gravité du texte du rapport ne sont plus lues, et les règles des lignes d'absence (PRD 026) et leur note sur la sortie d'erreur ne s'appliquent pas à ce rapport.
  - **Bloc absent** : `consigner.sh` lit le rapport comme avant (lignes de gravité du texte, règles et note de F-52) et écrit une note sur la sortie d'erreur `consigner.sh : rapport sans bloc lisible par machine : lu hors bloc` (une par rapport, sans extrait) ; le refus net du rapport sans bloc est celui du validateur (RG-15), lancé par la session.
  - La règle 6, `CONSTATS_PAR_RAPPORT_MAX`, la numérotation, les modes `unique` et `parallele` et le format du fichier de revue sont inchangés.
- **RG-17 (mode `parallele`)** Le contrôle de RG-16 porte sur chacun des rapports de relecteurs ; un seul bloc refusé refuse **toute** la consignation du tour (rien n'est écrit), avec le nom du relecteur dans le message ; la session ne renvoie que le rapport fautif. Un tour peut mêler rapports avec et sans bloc (chacun lu selon RG-16).
- **RG-18 (le bloc est la seule lecture mécanique)** Aucun script de la factory ne lit le texte d'un rapport pour en tirer un constat, un commit, une commande ou un nombre quand un bloc valide existe ; le texte reste la lecture de l'humain.

### 2.5 Prompts, documentation, versions
- **RG-19 (prompts et format)** `factory/prompts/report-format.md` décrit le bloc (délimiteurs, genres, grammaires, bornes, caractères, un exemple valide par rôle, un exemple de rapport sans constat) et la règle « le bloc ne remplace pas le texte ». Les prompts des cinq rôles qui écrivent un rapport avec bloc (`developer`, `code-reviewer`, `code-reviewer-conformite`, `code-reviewer-qualite`, `code-reviewer-securite`) et les briefs qui leur décrivent la fin de leur rapport disent de le terminer par ce bloc ; le prompt `spec-writer` ne change pas.
- **RG-20 (empreintes, version)** Les prompts étant figés par des tests d'empreinte, chaque modification de prompt et la mise à jour de l'empreinte correspondante sont faites dans la même issue et dites dans le rapport du developer ; `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` suivent la règle de `factory/README.md` : incrément mineur de la version courante à la livraison, entrée de CHANGELOG qui dit le changement de comportement (un projet qui met à jour, sans mettre à jour ses agents, a des rapports sans bloc : `consigner.sh` les lit hors bloc avec une note, le validateur les refuse), UPGRADE : remplacer `factory/`, relancer `./factory/init-projet.sh` puis `./factory/sync.sh`, aucune donnée migrée.
- **RG-21 (documentation)** `AGENTS.md` et son modèle ajoutent la commande `scripts/valider-rapport.sh` ; `factory/README.md` (tableau des scripts, formats de référence) et le skill `deliver` (étapes de lecture des rapports, procédure de RG-15) la décrivent ; l'en-tête de `consigner.sh` décrit la lecture du bloc.

## 3. Modèle de données
Aucune donnée persistante nouvelle, aucune clé de configuration. Un rapport devient : texte (inchangé) puis bloc (grammaire de la section 2). Le tableau de suivi et le fichier de revue sont inchangés ; le texte du rapport recopié au fichier de revue contient le bloc tel quel (le rapport n'est pas modifié).

Exemple valide, rapport de relecteur (fin du rapport) :
```
RAPPORT-MACHINE DEBUT
VERDICT|CHANGEMENTS DEMANDÉS
CONSTAT|IMPORTANT|factory/scripts/exemple.sh:42||le garde-fou manque ; ajouter le test qui le montre
CONSTAT|MINEUR|-|A05|message d'erreur trop bavard ; le raccourcir
RAPPORT-MACHINE FIN
```
Exemple valide, rapport du developer :
```
RAPPORT-MACHINE DEBUT
COMMITS|2
COMMIT|3f9a1c2|test: ca01 rouge
COMMIT|8d0be47|feat: lecture du bloc
COMMANDE|factory/scripts/tests/run.sh --touchees develop|0|tests=412 echecs=0 erreurs=0 ignores=0 avant=398 apres=412
COMMANDE|scripts/criteres-sans-test.sh 034-01|0|criteres-sans-test=0
QUESTIONS|0
RAPPORT-MACHINE FIN
```

## 4. Messages et codes d'erreur du validateur
Sur la sortie d'erreur, `valider-rapport.sh : ligne <n> : <code> <message>`. Messages génériques, sans contenu du rapport.

| Code | Message | Cas |
|---|---|---|
| B01 | bloc absent | aucune ligne de début ni de fin |
| B02 | délimiteur de début en nombre différent de 1 | zéro (fin seule) ou plusieurs, bloc cité compris |
| B03 | délimiteur de fin en nombre différent de 1 ou avant le début | |
| B04 | contenu après le bloc | autre chose que des lignes vides après la fin |
| B05 | bloc vide | |
| B06 | ligne vide dans le bloc | |
| B07 | genre inconnu, interdit pour ce rôle ou en nombre incorrect | `VERDICT` en double, `COMMITS` absent… |
| B08 | nombre de champs incorrect | |
| B09 | caractère interdit ou UTF-8 invalide | RG-10 |
| B10 | ligne trop longue | > 600 octets |
| B11 | trop de lignes | bloc > 250 lignes, rapport > 1 Mio, > 100 COMMIT ou COMMANDE |
| B12 | verdict absent, invalide ou différent de la première ligne | |
| B13 | gravité inconnue | |
| B14 | fichier:ligne mal formé | |
| B15 | catégorie inconnue | |
| B16 | texte vide ou trop long | |
| B17 | nombre de COMMIT différent de COMMITS | |
| B18 | hash ou message de commit mal formé | |
| B19 | commande, code ou nombres mal formés | |
| B20 | QUESTIONS mal formée | |
| B21 | commit inconnu du dépôt | `--depot` seulement |

Avis : `V01` APPROUVÉ avec un constat BLOQUANT ou IMPORTANT (règle 6 à appliquer par la session). Autres messages : `consigner.sh` (RG-16) : `CONSIGNATION REFUSÉE : rapport mal formé (…)` ; `consigner.sh : rapport sans bloc lisible par machine : lu hors bloc`. Aucun autre.

## 5. Cas limites (une variante par cas de test)
CONSTAT valides : **v1** `CONSTAT|BLOQUANT|a/b.sh:1||x` ; **v2** avec `A10` ; **v3** fichier `-` ; **v4** texte de 400 caractères ; **v5** texte `aucun test ne couvre CA-03` (un constat, aucune heuristique) ; **v6** zéro CONSTAT.

CONSTAT refusés : **m1** gravité `bloquant` ; **m2** `GRAVE` ; **m3** fichier `../x:1` ; **m4** fichier `/etc/passwd:1` ; **m5** `a.sh:0` ; **m6** `a.sh` sans ligne ; **m7** catégorie `[A05]` ; **m8** catégorie `A11` ; **m9** texte vide ; **m10** texte de 401 caractères ; **m11** texte contenant `|` (six champs) ; **m12** quatre champs seulement.

Bloc : **b1** rapport sans bloc (avec des lignes `BLOQUANT : …` dans le texte) ; **b2** début sans fin ; **b3** fin sans début ; **b4** deux blocs ; **b5** bloc cité dans un bloc de code puis vrai bloc ; **b6** texte après la fin ; **b7** bloc vide ; **b8** ligne vide dans le bloc ; **b9** deux `VERDICT` ; **b10** `VERDICT|APPROUVÉ` avec première ligne `VERDICT: CHANGEMENTS DEMANDÉS` ; **b11** `VERDICT|approuvé` ; **b12** CRLF en fin de ligne.

Developer : **d1** `COMMITS|2` avec un seul `COMMIT` ; **d2** hash `ZZZ1234` ; **d3** hash de 6 caractères ; **d4** aucune `COMMANDE` ; **d5** clé `couverture=3` ; **d6** `tests=-1` ; **d7** `tests=1 tests=2` ; **d8** code de sortie 256 ; **d9** `QUESTIONS|x` ; **d10** `CONSTAT` dans un bloc developer ; **d11** `COMMITS|0` sans `COMMIT`, avec `COMMANDE`, valide.

Cas de lecture : un APPROUVÉ avec `CONSTAT|BLOQUANT` (valide, avis V01) ; un CHANGEMENTS DEMANDÉS avec un seul MINEUR (valide, sans avis).

## 6. Critères d'acceptation
Tests dans `factory/scripts/tests/valider-rapport.sh` (nouveau fichier, rapports fabriqués dans un dossier jetable) et `factory/scripts/tests/consigner.sh` (dépôts jetables, comme les cas existants), nommés `ca01_…`, `cs01_…` (déclarés par `verifier "ca01_…"` : `scripts/criteres-sans-test.sh`). **Preuve avant / après** : sur `develop`, `scripts/valider-rapport.sh` n'existe pas (CA-01 à CA-12 échouent, code 127) ; CA-13 échoue (le tableau suit le texte, pas le bloc) ; après, ils réussissent.

- **CA-01** Given un rapport de relecteur valide (un cas par forme : rapport du `code-reviewer`, de chacun des trois relecteurs, avec CONSTAT BLOQUANT, IMPORTANT et MINEUR), When `valider-rapport.sh relecteur <fichier>` s'exécute, Then le code est 0, la dernière ligne de sortie standard est `RAPPORT OK relecteur : <c> constat(s), <a> avis` avec le bon nombre de constats, et le fichier est inchangé.
- **CA-02** Given les variantes v1 à v6 (un cas de test par variante), When le validateur s'exécute, Then chacune est acceptée (code 0) ; v5 compte comme un constat et v6 comme zéro.
- **CA-03** Given les variantes m1 à m12 (un cas de test par variante), When le validateur s'exécute, Then chacune est refusée (code 1) avec une ligne d'erreur de code attendu (B13 à B16, B08) à la bonne ligne du rapport, et la dernière ligne de sortie standard est `RAPPORT REFUSÉ relecteur : <e> erreur(s)`.
- **CA-04** Given un rapport sans bloc (b1), y compris un ancien rapport entièrement valide à l'ancien format, avec des lignes `BLOQUANT : …` dans le texte, When le validateur s'exécute, Then le code est 1, l'erreur est B01 et rien du texte n'est lu comme un constat (aucune ligne `CONSTAT` n'est déduite du texte, pas de repli).
- **CA-05** Given les variantes b2 à b8 et b12 (un cas par variante), When le validateur s'exécute, Then chacune est refusée avec le code d'erreur attendu (B02 à B06, B09 pour b12) ; Given b5, Then le refus vise le bloc cité (B02) et aucun des deux blocs n'est retenu.
- **CA-06** Given les variantes b9, b10 et b11 et un rapport dont la première ligne n'est pas `VERDICT: …`, When le validateur s'exécute, Then chacune est refusée (B07 ou B12) ; Given un rapport dont la ligne `VERDICT|…` égale la première ligne, pour chaque valeur, Then il est accepté.
- **CA-07** Given un rapport de developer valide (variante d11, et un cas avec commits, commandes et nombres de la section 3), When `valider-rapport.sh developer <fichier>` s'exécute, Then le code est 0 et la dernière ligne est `RAPPORT OK developer : 0 constat(s), 0 avis`.
- **CA-08** Given les variantes d1 à d10 (un cas par variante), When `valider-rapport.sh developer` s'exécute, Then chacune est refusée avec le code attendu (B17, B18, B19, B20, B07) ; Given un bloc de relecteur soumis au rôle `developer` (et l'inverse), Then il est refusé (B07).
- **CA-09** Given un bloc de 251 lignes, une ligne de 601 octets, un rapport de plus de 1 Mio, 101 COMMIT, 101 COMMANDE, When le validateur s'exécute, Then chacun est refusé (B10 ou B11) ; Given 250 lignes dont 200 CONSTAT et une ligne de 600 octets, Then ils sont acceptés ; Given le rapport de plus de 1 Mio, Then le validateur rend sa réponse sans le lire en entier (borne de temps du test).
- **CA-10** Given un rôle inconnu, un fichier absent ou illisible, une option inconnue, un argument manquant, `--depot` avec le rôle `relecteur`, When le validateur s'exécute, Then le code est 64 et un message d'usage sort ; Given un rapport avec plus de 20 erreurs, Then 20 lignes d'erreur exactement sortent, suivies de la mention des 20 premières erreurs, et le compte de la dernière ligne est le total ; Given un rapport refusé dont les lignes contiennent des valeurs reconnaissables, Then aucune ligne de sortie ne contient un morceau du rapport ; Given deux exécutions sur le même rapport, Then les sorties sont identiques, et le dépôt de travail n'est modifié par aucune exécution.
- **CA-11** Given un APPROUVÉ avec un CONSTAT BLOQUANT (puis un IMPORTANT), When le validateur s'exécute, Then le code est 0, l'avis V01 est écrit sur la sortie d'erreur et le compte d'avis est 1 ; Given un CHANGEMENTS DEMANDÉS avec un seul MINEUR, Then le code est 0 sans avis ; Given un APPROUVÉ avec seulement des MINEUR, Then le code est 0 sans avis.
- **CA-12** Given un rapport de developer dont les commits existent dans un dépôt jetable, When `valider-rapport.sh --depot <dépôt> developer` s'exécute, Then le code est 0 ; Given un hash hexadécimal valide absent du dépôt, Then le code est 1 avec B21 ; Given le même rapport sans `--depot`, Then aucun accès à Git n'a lieu (Git absent du `PATH` du test : le résultat est le même) ; Given le dépôt jetable, Then son état Git (références, index, journal des références) est identique avant et après.
- **CA-13** Given un rapport de relecteur avec un bloc valide dont les CONSTAT diffèrent des lignes de gravité du texte (le texte porte `BLOQUANT : autre chose` et `IMPORTANT : aucun.`, le bloc deux constats MINEUR), When `consigner.sh revue … unique <rapport>` s'exécute, Then le tableau de suivi a exactement les deux lignes MINEUR du bloc (numérotées 1 et 2, résumé = texte du constat), aucune note de F-52 n'est émise, le verdict reste celui de la première ligne ; Given un bloc portant `CONSTAT|BLOQUANT` pour un APPROUVÉ, Then le verdict est abaissé (règle 6) avec la note `constat 1, BLOQUANT` ; Given un CHANGEMENTS DEMANDÉS dont le bloc n'a que des MINEUR, Then il n'est pas relevé.
- **CA-14** Given un rapport dont le bloc est mal formé, When `consigner.sh revue` s'exécute dans un dépôt jetable, Then le code est 65, les erreurs du validateur sortent, la dernière ligne de sortie standard est `CONSIGNATION REFUSÉE : rapport mal formé (…)`, aucun fichier n'est créé ni modifié, aucun commit n'est ajouté, l'issue garde son statut ; Given la même commande relancée avec le rapport corrigé et le même numéro d'itération, Then elle réussit et consigne l'itération `n`.
- **CA-15** Given un rapport sans bloc (cas de F-52 : `BLOQUANT : aucun.` dans le texte), When `consigner.sh revue` s'exécute, Then il est lu comme avant (même tableau, même verdict qu'avec la livraison de 026), une note `rapport sans bloc lisible par machine : lu hors bloc` sort sur la sortie d'erreur, et les cas de test existants de `factory/scripts/tests/consigner.sh` (dont ceux de F-52) rendent le même résultat qu'avant.
- **CA-16** Given le mode `parallele` avec trois rapports, dont celui du relecteur sécurité au bloc mal formé, When `consigner.sh revue … parallele` s'exécute, Then le code est 65, le message nomme le relecteur sécurité, rien n'est écrit pour aucun des trois ; Given le rapport corrigé de ce seul relecteur (les deux autres inchangés), Then la consignation réussit ; Given un tour avec un rapport à bloc et deux sans bloc, Then chacun est lu selon RG-16.
- **CA-17** Given un CONSTAT d'un bloc de 200 lignes et un 201e, When `consigner.sh revue` s'exécute, Then la consignation de 200 réussit et celle de 201 échoue comme avant (`plus de … constats dans un rapport`) ; Given un constat dont le texte fait 400 caractères, Then le résumé du tableau fait 200 caractères au plus et ne contient ni `|` non échappé ni caractère de contrôle.
- **CA-18** Given `factory/prompts/report-format.md`, les prompts des cinq rôles et les briefs concernés, When on les lit, Then chacun décrit le bloc de son rôle (délimiteurs, genres, bornes) avec l'exemple de la section 3 ; Given les tests d'empreinte de prompts, Then ils passent avec les nouvelles empreintes ; Given `factory/VERSION`, `CHANGELOG.md` et `UPGRADE.md`, Then ils décrivent le changement (comportement, migration) et la version est celle qui suit la version courante de `develop` à la livraison ; Given `factory/prompts/spec-writer.md`, Then il est identique à `develop`.
- **CA-19** Given `AGENTS.md`, son modèle, `factory/README.md` et le skill `deliver`, When on les lit, Then la commande `scripts/valider-rapport.sh` y figure avec ses codes ; le skill dit de la lancer sur chaque rapport de developer et de relecteur avant de le lire, de renvoyer une seule fois sans compter d'itération, et au second échec de s'arrêter et de remonter à l'utilisateur le rapport et les erreurs ; les tests de documentation existants passent.
- **CA-20** Given `run.sh`, When on le lance, Then CA-01 à CA-19 et CS-01 à CS-06 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour les issues de ce PRD, la suite ne modifie aucun fichier du dépôt de travail, et elle est verte avec bash 3.2 et bash 5.

## 7. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : l'intégrité du verdict et du tableau de suivi (un constat perdu ou forgé) ; le dépôt de travail et la machine de l'utilisateur (le rapport est lu par un script) ; la sortie d'erreur lue par la session.
- **Acteurs** : un rapport hostile (un agent qui a lu un fichier de dépôt, de la sortie d'outil ou de la donnée contenant une consigne ou un faux bloc, qui le recopie) ; un agent maladroit ; une citation d'un ancien rapport qui contient un bloc.
- **Points d'entrée** : le fichier de rapport (octets quelconques, taille quelconque) ; l'option `--depot` et le fichier désigné ; le chemin `fichier:ligne` d'un CONSTAT.

### Catégories
- **A03 Injection** : chaque ligne du bloc est lue comme du texte, comparée littéralement à une liste fermée ou à une grammaire (jamais construite en motif, jamais évaluée, jamais passée à un interpréteur) ; le hash n'atteint Git qu'après validation hexadécimale, après `--` ; les messages ne recopient rien du rapport (CS-01, CS-03, CS-06).
- **A04 Conception** : refus par défaut ; un seul bloc, jamais « le premier » (CS-02) ; aucun repli sur le texte quand le validateur est lancé (CA-04) ; le format ne contraint pas le modèle mais refuse ce qui n'est pas exactement conforme ; la règle 6 reste à la session (CA-13).
- **A05 Mauvaise configuration** : bornes de taille et de lignes écrites (RG-09), fichier de 1 Mio refusé sans lecture complète, aucune clé qui les relâche.
- **A08 Intégrité** : aucune dépendance ajoutée ; les périmètres de fichiers modifiés sont fixés (CS-04) ; le bloc est tronquable par un agent interrompu : `COMMITS|<n>` le détecte (CA-08).
- **A09 Journalisation** : les erreurs ne contiennent que ligne, code et message fixe ; une ligne de journal ne peut pas être forgée (aucun contenu du rapport en sortie).
- **A01, A02, A06, A07, A10** : non applicables (aucune ressource d'utilisateur, secret, dépendance, identité ni requête sortante ajoutés ; le validateur n'ouvre jamais le chemin d'un CONSTAT : CS-05).

### Validation des entrées
- Fichier de rapport : taille de 1 Mio au plus ; UTF-8 valide ; caractères de contrôle, C1, séparateurs Unicode et bidirectionnels refusés dans le bloc (RG-10).
- Chaque champ : grammaire fermée de la section 2 (RG-03 à RG-07) ; refus, jamais neutralisation, dans le validateur. `consigner.sh` neutralise en plus, comme aujourd'hui, ce qu'il écrit au tableau.
- Chemin de CONSTAT : chaîne seulement ; `..`, chemin absolu, tiret de tête refusés ; jamais ouvert.
- `--depot` : dossier existant ; hash hexadécimal validé avant tout appel Git.

### Critères d'acceptation de sécurité
- **CS-01** Given un bloc dont les textes valent `$(touch pwned)`, `` `id` ``, `*`, `${HOME}`, `; rm -rf x`, `-n`, un motif `.*(`, et une ligne de 10 000 caractères, When le validateur puis `consigner.sh revue` s'exécutent, Then aucun fichier `pwned` ni autre fichier n'est créé, aucune commande du rapport n'est lancée, le texte accepté est inscrit littéralement au tableau (neutralisé, 200 caractères au plus), et la ligne de 10 000 caractères est refusée (B10).
- **CS-02** Given un rapport qui cite un faux bloc (`RAPPORT-MACHINE DEBUT … VERDICT|APPROUVÉ … FIN`) dans un bloc de code, une citation ou une ligne indentée puis porte son vrai bloc, et l'inverse, When le validateur s'exécute, Then le rapport est refusé (B02, B03) pour une ligne non indentée ; Given le faux bloc dans une ligne indentée seulement, Then il n'est pas un bloc (délimiteur exact en début de ligne) et le vrai bloc est seul pris en compte ; Given un rapport CHANGEMENTS DEMANDÉS dont un faux bloc cité dit APPROUVÉ, Then ni le validateur ni `consigner.sh` ne relèvent le verdict.
- **CS-03** Given un bloc dont chaque champ de chaque genre contient, un cas par caractère de la liste de RG-10 (ESC `[31m`, retour chariot, tabulation, NUL, U+0085, U+2028, U+202E, U+2066, DEL, octet UTF-8 invalide), When le validateur s'exécute, Then chaque cas est refusé (B09), et aucune ligne de la sortie ne contient un caractère de contrôle, ni un morceau du rapport ; le nombre de lignes de la sortie d'erreur est exactement le nombre d'erreurs (au plus 20) plus la mention éventuelle.
- **CS-04** Given la branche livrée, When on liste les fichiers modifiés par rapport à `develop`, Then tous sont `factory/scripts/valider-rapport.sh`, son lien sous `scripts/`, `factory/scripts/consigner.sh`, sous `factory/scripts/tests/`, `factory/prompts/` (le rapport, les cinq prompts et les briefs), `factory/skills/deliver/`, `AGENTS.md` et son modèle, `factory/README.md`, `docs/`, `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` ou `backlog.md` (statuts) ; aucun autre script, aucune règle de refus, aucun autre prompt, aucune dépendance.
- **CS-05** Given des CONSTAT dont le fichier vaut `../../etc/passwd:1`, `/etc/passwd:1`, `-rf:1`, `a/../b:1`, un lien symbolique du dossier de travail vers un fichier extérieur, When le validateur s'exécute, Then chacun est refusé (B14) ou lu comme une simple chaîne, et le validateur n'ouvre aucun fichier désigné par un CONSTAT (vérifié par une trace d'accès aux fichiers ou un dossier de test où l'ouverture serait visible).
- **CS-06** Given `--depot` avec un dossier hostile (nom commençant par `-`, contenant un espace, un lien symbolique), un hash `--output=x`, `-x`, `HEAD`, `refs/heads/main`, When le validateur s'exécute, Then les hash non hexadécimaux sont refusés (B18) avant tout appel Git, le dossier est passé comme argument unique, aucune option Git n'est interprétée, aucun fichier n'est créé, et la structure Git du dépôt de test est inchangée.

## 8. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| Utilisateur, 2026-12-09 (1) | Les trois relecteurs et le `code-reviewer` portent le bloc des constats et le verdict ; le developer porte le bloc de ses champs contrôlables (commits, commandes avec leurs nombres) ; le spec-writer garde son format (`## QUESTIONS` déjà lu par la session) | RG-04 à RG-07, RG-19, CA-18 |
| Utilisateur, 2026-12-09 (2) | Rapport sans bloc (ancien rapport ou oubli) : refus net par le validateur, sans repli sur la lecture du texte ; le rapport est renvoyé à l'agent | RG-15, CA-04 |
| Utilisateur, 2026-12-09 (3) | Un seul renvoi d'un rapport mal formé, sans compter une itération de revue ; au second échec la session s'arrête et remonte à l'utilisateur le rapport et les erreurs (comme le `INCONNU` de `verdict-revue.sh`) | RG-15, CA-14, CA-19 |
| Utilisateur, 2026-12-09 (4) | F-53 s'appuie sur F-52 livré (026-01 à 026-03) ; bloc présent : les lignes de gravité du texte ne sont plus lues par `consigner.sh`, le bloc seul fait foi ; les lignes d'absence et la note de 026 restent pour un rapport lu hors bloc ; PRD 034 dépend de la livraison de 026-03 (empreinte de `report-format.md`) | RG-16, CA-13, CA-15, section 9 |
| Backlog F-53 | Une ligne par constat, `CONSTAT\|gravité\|fichier:ligne\|[catégorie OWASP]\|texte`, rien s'il n'y en a pas ; champs contrôlables ; validateur `scripts/valider-rapport.sh` ; le format se vérifie, il ne s'impose pas ; prompts (empreintes), version, CHANGELOG, UPGRADE | RG-01 à RG-13, RG-20, CA-01 à CA-12, CA-18 |

## 9. Découpage proposé (issues)
Dépendance générale : le PRD 034 dépend de la livraison de 026-03 (empreinte de `report-format.md`) ; 034-01 et 034-02 ne touchent ni `consigner.sh` ni `report-format.md` et peuvent démarrer avant.

| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 034-01 | Validateur, rapport de relecteur : délimiteurs, genres, CONSTAT, verdict, rapport sans bloc, bloc cité, caractères, chemins | CA-01 à CA-06, CS-01, CS-02, CS-03, CS-05 (10) | aucune |
| 034-02 | Validateur : rapport du developer, bornes, codes et messages, cohérence verdict, `--depot` | CA-07 à CA-12, CS-06 (7) | 034-01 |
| 034-03 | `consigner.sh` lit le bloc seul : tableau, code 65 sans écriture, rapport sans bloc lu hors bloc, mode `parallele`, bornes | CA-13 à CA-17 (5) | 034-01, 026-02 |
| 034-04 | `report-format.md`, prompts et briefs des cinq rôles, empreintes, documentation, skill `deliver`, version, CHANGELOG, UPGRADE, preuve de la suite | CA-18 à CA-20, CS-04 (4) | 034-02, 034-03, 026-03 |

Chaque critère (CA-01 à CA-20, CS-01 à CS-06, soit 26) figure dans exactement une issue ; 10, 7, 5 et 4 critères, dans la limite de 10 (`MAX_CRITERIA_PER_ISSUE`). 034-04 passe en dernier : sa suite (CA-20) vérifie les critères des trois autres.

## 10. Questions
Toutes tranchées par l'utilisateur le 2026-12-09, hors les quatre décisions de la section 8 :
- Q-01 à Q-10 : recommandations acceptées en bloc, telles qu'écrites dans les règles ci-dessus (délimiteurs, format de ligne, catégorie, bloc vide refusé, grammaire du developer, bornes et refus des caractères, codes et messages sans contenu recopié, APPROUVÉ avec constat bloquant = avis V01, `--depot` facultatif, renvoi compté par la session).
- Q-11 : (a) `consigner.sh` lit un rapport sans bloc comme avant (règles et note de F-52) avec une note sur la sortie d'erreur ; le refus net est celui du validateur lancé par la session.
- Q-12 : (a) incrément mineur de version à la livraison de 034-04.
- Q-13 : (a) quatre issues.

## QUESTIONS : aucune
