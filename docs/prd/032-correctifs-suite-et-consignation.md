# PRD 032 : faux échecs « Broken pipe » des tests, lignes de gravité qui disent une absence

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Deux défauts de la factory, indépendants, constatés le 2026-12-05.
1. (F-50) Un test de la factory peut échouer à tort sur GitHub Actions avec « printf: Broken pipe », alors qu'il est vert en local. La cause : 22 vérifications écrites `printf … | grep -q …` (21 dans `factory/scripts/tests/dashboard.sh`, 1 dans `factory/scripts/tests/fin-issue.sh`) ferment le tube dès la première correspondance ; si le texte fait plus de 64 Ko, `printf` écrit encore, reçoit l'erreur, et la vérification rend un faux verdict. Le remède existe déjà : `grep_entier` (`factory/scripts/tests/lib/entete.sh`), que 78 lignes de `dashboard.sh` utilisent.
2. (F-52) `scripts/consigner.sh` lit comme un constat toute ligne qui commence par `BLOQUANT`, `IMPORTANT` ou `MINEUR` dans la section « ## Constats » d'un rapport de relecteur, même quand elle dit une absence : `BLOQUANT : aucun.`, `IMPORTANT : aucun.`, `MINEUR (aucune action requise) :`. À la revue 1 de 023-01 (rapport APPROUVÉ sans aucun défaut), trois constats fantômes sont entrés au tableau de suivi et la règle 6 a abaissé le verdict en CHANGEMENTS DEMANDÉS à tort ; la session a dû les refuser à la main.

**Ce que ce besoin change**
1. (F-50) Les 22 vérifications passent par `grep_entier` : plus de faux échec dû au tube. Un test reproduit d'abord l'échec (texte de plus de 64 Ko, motif en tête, sous `pipefail`), puis la correction le fait passer. Aucune vérification ne change de sens.
2. (F-52) `consigner.sh` ne lit plus comme un constat une ligne de gravité qui dit une absence : un rapport APPROUVÉ sans constat réel reste APPROUVÉ et le tableau de suivi ne reçoit aucune ligne fantôme. Au moindre doute, la ligne reste un constat (on n'écarte jamais un vrai constat).
3. (F-52) `factory/prompts/report-format.md` (et les textes qui reprennent sa consigne) dit : une ligne de gravité n'est écrite que pour un constat réel ; sans constat, `Aucun constat.`.

**Hors de ce besoin** : les `grep -q` alimentés par un tube dans d'autres fichiers de tests (Q-04) ; le bloc de rapport lisible par machine et le validateur de rapport (F-53) ; la lecture comme constats des puces qui suivent une ligne de gravité seule (Q-02) ; la correction des revues déjà consignées ; tout changement du verdict, des règles 1 à 9, du format du fichier de revue ou de la table des statuts.

**Points à ne pas manquer**
- F-50 ne touche que des fichiers de tests : aucune sortie d'un script de la factory ne change.
- F-52 change le comportement de `consigner.sh` (moins de lignes au tableau dans un cas précis) : une entrée de `factory/CHANGELOG.md` et de `factory/UPGRADE.md`.
- La définition exacte d'une « ligne qui dit une absence » est une décision (Q-01 : lecture stricte retenue provisoirement).

Besoins : F-50 et F-52 (`backlog.md`, P2, approuvés par l'utilisateur le 2026-12-05). Décisions : règle 6 de l'orchestrateur (`AGENTS.md`). Le « produit » est la factory (scripts bash 3.2 et 5, aucune dépendance) : les lignes du tableau de suivi, les codes de sortie et les textes de `report-format.md` sont ici des contrats ; aucune autre structure de code n'est décrite. Pas d'ADR : aucune décision structurante.

## 1. Contexte et besoin

### Acteurs
- **Session** : lance la suite de tests et `scripts/consigner.sh revue …` ; consigne les verdicts (règle 7).
- **Relecteurs** (`code-reviewer`, `code-reviewer-conformite`, `-qualite`, `-securite`) : écrivent la section « ## Constats » de leur rapport.
- **Developer** : corrige les tests.
- **Utilisateur** : relit les revues et la preuve.

### Existant observé dans le dépôt (2026-12-08, version 1.36.0)

**F-50**
- `grep_entier [options] <motif>` (`factory/scripts/tests/lib/entete.sh`) lit l'entrée standard **en entier** avant de chercher (sentinelle pour garder les sauts de ligne finaux ; entrée vide : aucune correspondance), puis appelle `grep -q`. Son commentaire documente la cause : sous Linux (SIGPIPE ignoré, GNU sed), l'écrivain échoue en écrivant et, avec `pipefail`, la vérification rend un faux verdict.
- Lignes de la forme `… printf … | … grep -q …` (la dernière commande du tube est `grep -q`, aussi `-qi`, `-q -F`, `-q -E -i`, parfois derrière d'autres `grep`) : **22 lignes**, comptées au 2026-12-08 : `dashboard.sh` lignes 1943, 1944, 2757, 2763, 2766, 2778, 2779, 2784, 2785, 2792, 2794, 2795, 2796, 2800, 2817, 2819, 2822, 2862, 2871, 2872, 2873 (21) et `fin-issue.sh` ligne 212 (1). Le compte du backlog est un compte de **lignes** : certaines portent deux `grep -q` (2763, 2766, 2784).
- **78 lignes** de `dashboard.sh` utilisent déjà `grep_entier` (209 lignes dans 28 fichiers de tests au total).
- Autres fichiers de tests où un `printf` alimente un `grep -q` (observé, hors du compte du backlog) : `doc-factory.sh` (143, 159, dans un `sh -c`), `doc-revue-parallele.sh` (89), `verify-clean.sh` (167) : textes courts (moins de 64 Ko), voir Q-04.
- Le constat du 2026-12-05 : `ca09_readme` (`dashboard.sh`, `kn_contient`, ligne 2787) en échec sur GitHub Actions ; vert en local (résultat dépendant de l'ordonnancement). Un tube de 64 Ko est plein : au-delà, l'écrivain attend le lecteur ; si le lecteur sort à la première correspondance, l'écrivain reçoit l'erreur.

**F-52**
- `constats_ajouter` (`consigner.sh`) lit la section `## Constats` du rapport assaini (caractères de contrôle retirés) : toute ligne qui **commence** par `BLOQUANT`, `IMPORTANT` ou `MINEUR`, non suivi d'une lettre (`BLOQUANTE` est ignoré, `BLOQUANT :` est lu), devient une ligne du tableau de suivi ; le texte restant (après la gravité, puis les espaces, `:`, `.` et `-` de tête) est neutralisé, tronqué et `|` échappé. Au plus 200 constats par rapport, au-delà le rapport est refusé.
- Conséquences observées sur le rapport de 023-01 (itération 1) : `BLOQUANT : aucun.` et `IMPORTANT : aucun.` donnent les lignes 1 et 2 du tableau (texte `aucun.`), `MINEUR (aucune action requise) :` la ligne 3 (texte `(aucune action requise) :`) ; la règle 6 (abaissement quand le rapport porte un BLOQUANT ou IMPORTANT, même clos par `--suivi`) a abaissé APPROUVÉ en CHANGEMENTS DEMANDÉS (note « verdict abaissé (constat 1, BLOQUANT) ») ; la session a refusé les trois lignes à la main à l'itération 2 (`refusé (constat fantôme …)`). Voir `docs/reviews/023-01.md`.
- Les puces qui suivent une ligne de gravité seule (`MINEUR (aucune action requise) :` puis `- texte`) ne commencent pas par une gravité : elles ne sont pas lues (observé : les constats MINEUR réels du même rapport n'entrent au tableau qu'avec le rapport de l'itération 2, écrit avec une gravité par ligne).
- `factory/prompts/report-format.md` : la section « ## Constats » du reviewer dit « BLOQUANT / IMPORTANT / MINEUR : une ligne chacun … » sans dire qu'une gravité absente ne s'écrit pas ; celle du relecteur ajoute « « aucun » si rien », ce que des relecteurs ont écrit `BLOQUANT : aucun.`. Les briefs (`factory/prompts/briefs/reviewer.md`, `relecteurs.md`) et la skill `code-review` reprennent la consigne de format.

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **ligne de gravité** = ligne de la section « ## Constats » qui commence par `BLOQUANT`, `IMPORTANT` ou `MINEUR` non suivi d'une lettre ; **ligne d'absence** = ligne de gravité qui ne porte aucun constat (RG-07) ; **constat réel** = toute autre ligne de gravité.

### 2.1 F-50 : `grep_entier` à la place de `printf … | grep -q`
- **RG-01 (remplacement)** Dans chacune des 22 lignes de la section 1, la dernière commande `grep -q …` d'un tube devient `grep_entier …` (mêmes options, même motif, même négation `!`, mêmes branches de succès et d'échec, mêmes messages). Les `grep` intermédiaires d'un tube (par exemple `grep -F … | grep -q …`) restent des `grep` : seul le dernier change ; `grep_entier` lit tout son entrée avant de chercher et ne ferme donc jamais le tube.
- **RG-02 (sens inchangé)** Aucune vérification ne change de sens : même texte et même motif donnent le même verdict qu'avant dans tous les cas où l'ancienne forme ne rendait pas de faux verdict (correspondance, absence, entrée vide, plusieurs lignes, sauts de ligne finaux).
- **RG-03 (test qui reproduit)** Un test reproduit l'échec avant la correction : un texte de plus de 64 Ko dont le motif cherché est en tête, `printf '%s\n' "$texte" | grep -q <motif>` sous `set -o pipefail`, avec SIGPIPE ignoré (état de la CI Linux ; Q-05) : l'ancienne forme rend un échec alors que le motif est présent ; la même vérification par `grep_entier` rend le succès. Le test est déterministe (ni timing ni machine) et vaut pour bash 3.2 et bash 5.
- **RG-04 (contrôle durable)** Un contrôle lit le texte de `dashboard.sh` et `fin-issue.sh` (tests) et échoue si une ligne y garde un `grep -q` (toute forme d'option) comme dernière commande d'un tube alimenté par `printf` ou `echo` ; il est vérifié par mutation (une copie où une ligne est rétablie le fait échouer). Pas d'autre fichier de tests dans ce contrôle (Q-04).
- **RG-05 (documentation)** Aucun script de la factory ne change : pas de version ni d'entrée `UPGRADE` (Q-03) ; une mention dans `factory/CHANGELOG.md`.

### 2.2 F-52 : lecture des lignes de gravité
- **RG-06 (rapport sans constat)** Un rapport dont la section « ## Constats » ne contient que des lignes d'absence (ou `Aucun constat.`, ou rien) n'ajoute aucune ligne au tableau de suivi ; un verdict APPROUVÉ n'est pas abaissé et aucune note d'abaissement n'est écrite.
- **RG-07 (définition d'une ligne d'absence ; Q-01, lecture stricte retenue provisoirement)** Une ligne de gravité est une ligne d'absence si, après la gravité, on retire dans l'ordre : (1) une remarque entre parenthèses, une seule, directement après la gravité (par exemple `(aucune action requise)`), (2) les espaces, `:`, `-` et `.` de tête, (3) les espaces et `.` de fin, et qu'il reste : rien, ou exactement `aucun` ou `aucune`, sans tenir compte de la casse. Rien d'autre n'est une absence : `BLOQUANT : aucun test ne couvre CA-03`, `MINEUR : aucune validation de la taille`, `IMPORTANT : aucun, sauf le point 3` restent des constats. Au moindre doute la ligne est un constat (échec fermé).
- **RG-08 (constats réels intacts)** Les constats réels sont lus comme avant : mêmes lignes de tableau, même texte neutralisé et tronqué, même gravité, même relecteur (mode parallèle), même statut `ouvert`, même effet sur la règle 6. La numérotation reste consécutive : comme s'il n'y avait pas de ligne d'absence.
- **RG-09 (mélange)** Un rapport qui porte des lignes d'absence et des constats réels n'ajoute que les constats réels ; l'abaissement n'a lieu que si un constat réel est BLOQUANT ou IMPORTANT.
- **RG-10 (plafond)** Une ligne d'absence ne compte pas dans la limite de 200 constats par rapport ; la limite et son refus restent ceux d'avant pour les constats réels.
- **RG-11 (itérations et modes)** La règle s'applique à toute itération (confirmation comprise), en mode unique et en mode parallèle (un rapport par relecteur). Les lignes déjà au tableau (constats fantômes déjà refusés compris) ne sont jamais modifiées ; aucune revue déjà consignée n'est réécrite.
- **RG-12 (rien d'autre ne change)** Première ligne `VERDICT:`, règles 1 à 9, forme du fichier de revue, options `--suivi` et `--fusion`, codes de sortie, messages d'erreur et sorties de `consigner.sh` sont ceux d'avant, hors les lignes qu'ajoutait à tort une ligne d'absence.

### 2.3 F-52 : consigne aux relecteurs
- **RG-13 (format)** `factory/prompts/report-format.md` dit, pour le rapport du reviewer et pour celui d'un relecteur de la revue parallèle : une ligne commençant par `BLOQUANT`, `IMPORTANT` ou `MINEUR` n'est écrite que pour un constat réel (une ligne par constat) ; une gravité sans constat n'est pas écrite ; sans aucun constat la section contient la ligne exacte `Aucun constat.`. La formule « « aucun » si rien » des constats est remplacée. `BLOQUANT : aucun.` figure comme exemple à ne pas écrire.
- **RG-14 (cohérence)** Les briefs (`factory/prompts/briefs/reviewer.md`, `relecteurs.md`), les prompts des relecteurs et la skill `code-review` qui reprennent la consigne de format disent la même chose ou renvoient à `report-format.md` ; aucun ne demande « aucun » pour une gravité absente. Les contrôles d'empreinte ou de texte des prompts sont mis à jour par la même issue.
- **RG-15 (documentation et version)** Mis à jour : `factory/README.md` (section de `consigner.sh`), `AGENTS.md` si une phrase devient fausse, `factory/CHANGELOG.md` et `factory/UPGRADE.md` (**changement de comportement** : un rapport sans constat réel n'est plus abaissé ; aucune migration de données), version suivante libre à la livraison (la dernière livrée est 1.36.0), fixée par la dernière issue de F-52.

## 3. Modèle de données (point de vue métier)
- **Ligne de gravité d'un rapport** : (gravité ∈ {BLOQUANT, IMPORTANT, MINEUR}, texte, nature ∈ {constat réel, absence}).
- **Ligne du tableau de suivi** : (numéro, gravité, texte neutralisé, [relecteurs], statut, itération) ; seule la nature « constat réel » y entre.

## 4. Contrats externes et messages
- `scripts/consigner.sh revue …` : arguments, sorties, codes et messages inchangés (RG-12).
- Texte `Aucun constat.` : ligne exacte, seule dans la section « ## Constats » d'un rapport sans constat.
- Aucun nouveau message d'erreur.

### 4.1 Lecture d'une ligne de gravité (exemples ; la règle est RG-07)
| Ligne du rapport | Nature |
|---|---|
| `BLOQUANT : aucun.` / `BLOQUANT: Aucun` / `BLOQUANT - aucune.` / `IMPORTANT : aucun.` | absence |
| `MINEUR (aucune action requise) :` / `MINEUR (aucune action requise) : aucune.` / `MINEUR :` / `MINEUR` | absence |
| `BLOQUANT : aucun test ne couvre CA-03 (f.sh:12)` / `IMPORTANT : aucune validation de la taille` | constat réel |
| `BLOQUANT : aucun, sauf le point 3` / `MINEUR : aucun. Voir aussi f.sh:3` | constat réel (doute) |
| `MINEUR (aucune action requise) : texte du constat` | constat réel |
| `BLOQUANTE : …` / `Bloquant : aucun` | ni l'une ni l'autre (non lue, comme avant) |

## 5. Cas limites
- Section « ## Constats » absente : comme avant (aucun constat lu).
- Ligne d'absence avec espaces de fin, retour chariot ou caractères de contrôle : le rapport est assaini avant la lecture (comme avant) ; `BLOQUANT : aucun` suivi d'ESC reste une absence après assainissement.
- `BLOQUANT : aucun.` répété 1 000 fois : aucune ligne, pas de refus de plafond (RG-10), coût linéaire.
- Deux remarques entre parenthèses (`MINEUR (a) (b) :`) : la seconde est du texte, donc un constat réel (doute).
- Ligne de gravité seule suivie de puces (`MINEUR :` puis `- texte`) : la ligne est une absence, les puces ne sont pas lues (comme avant ; Q-02).
- Mode parallèle : un relecteur sans constat réel et un autre avec un MINEUR : le tableau n'a que le MINEUR, la colonne « Relecteurs » le nomme.
- F-50 : texte vide, texte d'une ligne sans saut final, motif seulement en dernière ligne, motif absent : mêmes verdicts qu'avec l'ancienne forme (RG-02).
- F-50 : une ligne qui porte deux `grep -q` (2763, 2766, 2784) : le dernier `grep -q` de chaque tube passe par `grep_entier` ; un tube dont la dernière commande est un `grep` sans `-q` n'est pas concerné.

## 6. Critères d'acceptation

Pour tous les critères : dépôts de test minimaux jetables, aucun service externe, bash 3.2 et bash 5.

### F-50 : tests sans faux échec « Broken pipe »
- **CA-01** Given un texte de plus de 64 Ko dont le motif cherché est sur la première ligne, `pipefail` actif et SIGPIPE ignoré When la vérification est écrite `printf '%s\n' "$texte" | grep -q <motif>` Then elle rend un échec (code non nul) alors que le motif est présent (reproduction du constat du 2026-12-05) ; et When elle est écrite avec `grep_entier <motif>` Then elle rend le succès ; le test échoue avant la correction (RED), passe après, et rend le même résultat sur 20 répétitions (aucune dépendance au timing).
- **CA-02** Given les 22 lignes de la section 1 When on lit le texte de `factory/scripts/tests/dashboard.sh` et de `factory/scripts/tests/fin-issue.sh` Then aucune ligne ne garde un `grep -q` (toute forme d'option) comme dernière commande d'un tube alimenté par `printf` ou `echo`, et le contrôle échoue sur une copie où l'une des 22 lignes est rétablie (mutation).
- **CA-03** Given une vérification remplacée de chaque forme (`grep -q 'motif'`, `-qi`, `-q -F`, `-q -E -i -e … -e …`, avec ou sans `!`, derrière zéro, un ou deux `grep` intermédiaires) When on lui donne un texte qui contient le motif, un texte qui ne le contient pas, un texte vide, un texte sans saut de ligne final Then elle rend les mêmes verdicts que l'ancienne forme (sur un texte de moins de 64 Ko, où l'ancienne forme est fiable).
- **CA-04** Given les sections `dashboard.sh` et `fin-issue.sh` de la suite de tests avant et après la correction When on les lance avec SIGPIPE ignoré et `pipefail` Then le nombre de vérifications, de réussites et d'échecs est le même qu'avant (aucune vérification perdue ni ajoutée, hors le test de CA-01 et le contrôle de CA-02), et les 22 vérifications réussissent sur une page de plus de 1 Mio.
- **CA-05** Given le dépôt livré When on lit `factory/CHANGELOG.md` et `factory/VERSION` Then F-50 est décrit (correction de tests, aucun changement de comportement des scripts) et `factory/VERSION` n'est pas modifié par F-50 (Q-03).

### F-52 : consignation des lignes de gravité
- **CA-06** Given le rapport de la revue 1 de 023-01 (première ligne `VERDICT: APPROUVÉ`, section « ## Constats » : `BLOQUANT : aucun.`, `IMPORTANT : aucun.`, `MINEUR (aucune action requise) :` suivies de deux puces ; valeurs fictives) en mode unique When `consigner.sh revue` consigne l'itération 1 Then le tableau de suivi n'a aucune ligne, la première ligne du fichier est `VERDICT: APPROUVÉ` et aucune note d'abaissement n'est écrite ; le test échoue sur le script d'avant (trois lignes fantômes, verdict abaissé : RED) et passe après.
- **CA-07** Given des lignes d'absence `BLOQUANT: aucun`, `BLOQUANT : Aucun.`, `BLOQUANT - aucune.`, `IMPORTANT : AUCUNE`, `MINEUR :`, `MINEUR`, `MINEUR (aucune action requise) :`, `MINEUR (aucune action requise) : aucune.` When le rapport est consigné Then aucune ligne n'est ajoutée au tableau pour aucune d'elles.
- **CA-08** Given des constats réels `BLOQUANT : aucun test ne couvre CA-03 (f.sh:12)`, `IMPORTANT : aucune validation de la taille`, `BLOQUANT : aucun, sauf le point 3`, `MINEUR : aucun. Voir aussi f.sh:3`, `MINEUR (aucune action requise) : texte`, `MINEUR (a) (b) :` When le rapport est consigné Then chacun est une ligne du tableau, texte neutralisé comme avant, et le verdict d'un rapport APPROUVÉ est abaissé (règle 6) dès que l'un des BLOQUANT ou IMPORTANT en fait partie.
- **CA-09** Given un rapport APPROUVÉ avec `BLOQUANT : aucun.`, `MINEUR : constat réel`, `IMPORTANT : aucun.` When il est consigné Then le tableau n'a qu'une ligne (numéro 1, MINEUR) et le verdict reste APPROUVÉ ; Given le même rapport avec `IMPORTANT : constat réel` à la place de la dernière ligne Then le tableau a deux lignes numérotées 1 et 2, le verdict est abaissé et la note désigne le constat IMPORTANT réel.
- **CA-10** Given le mode parallèle (trois relecteurs, un rapport chacun), deux rapports qui ne portent que des lignes d'absence et un troisième avec un MINEUR réel When les trois sont consignés Then le tableau (colonne « Relecteurs » comprise) n'a que le MINEUR, et le verdict global est APPROUVÉ si les trois premières lignes `VERDICT:` le sont.
- **CA-11** Given 250 lignes d'absence et 1 constat réel dans un rapport When il est consigné Then le rapport est accepté (une ligne au tableau) ; Given 201 constats réels Then il est refusé comme avant (« plus de 200 constats dans un rapport »).
- **CA-12** Given un fichier de revue d'itération 1 avec des constats réels ouverts et un rapport d'itération 2 qui ne porte que des lignes d'absence When l'itération 2 est consignée avec `--suivi` pour fermer ces constats Then les lignes existantes sont celles d'avant (statuts mis à jour), aucune ligne n'est ajoutée et le verdict n'est pas abaissé par une ligne d'absence.
- **CA-13** Given les cas de tests existants de `consigner.sh` pour la revue (constats, abaissement, plafond, neutralisation) When la suite s'exécute Then ils passent sans modification de leurs lignes, et le fichier de revue produit pour un rapport sans ligne d'absence est identique octet pour octet à celui d'avant.

### F-52 : consigne aux relecteurs et documentation
- **CA-14** Given le dépôt livré When on lit `factory/prompts/report-format.md` Then la section « ## Constats » du rapport du reviewer et celle du rapport d'un relecteur disent qu'une ligne de gravité n'est écrite que pour un constat réel, que sans constat la section contient la ligne exacte `Aucun constat.`, et donnent `BLOQUANT : aucun.` comme exemple à ne pas écrire ; la formule « « aucun » si rien » n'y figure plus pour les constats ; et `factory/prompts/briefs/reviewer.md`, `factory/prompts/briefs/relecteurs.md` et la skill `code-review` ne les contredisent pas (ils renvoient à `report-format.md` ou disent la même chose).
- **CA-15** Given le dépôt livré When on lit `factory/README.md`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` et `factory/VERSION` Then ils décrivent la lecture des lignes d'absence (RG-07, changement de comportement, aucune migration de données) et la version est supérieure à toute version déjà livrée (donc à 1.36.0).

## 7. Sécurité

### Modèle de menaces
- **Actifs** : intégrité du verdict de revue (un rapport ne doit pas cacher un vrai constat, ni en inventer un) ; intégrité des tests (un faux « vert » ou un faux échec) ; disponibilité de `consigner.sh` (aucune boucle, coût borné).
- **Acteurs** : un relecteur (agent) ou un rapport mal formé ou forgé ; un texte hostile dans une ligne de constat (retours chariot, caractères de contrôle, `|`, marqueurs de structure du fichier de revue).
- **Points d'entrée** : la section « ## Constats » d'un rapport (donnée non fiable) ; pour F-50, aucun (tests uniquement).

### OWASP
- **A01, A02, A06, A07, A10** : non applicables (aucun accès à une ressource d'utilisateur, secret, dépendance, identité ni requête sortante).
- **A03 Injection** : une ligne de rapport n'est jamais évaluée ni passée à un shell ; la comparaison à `aucun` / `aucune` est littérale, sans motif construit à partir du rapport ; la neutralisation du texte des constats réels (contrôles, `|`, longueur) est inchangée ; les lignes d'absence n'écrivent rien dans le fichier de revue.
- **A04 Conception** : **échec fermé** : seule une absence exacte (RG-07) est écartée, tout doute reste un constat ; chaque ligne est jugée seule (un `BLOQUANT : aucun.` n'annule jamais une autre ligne) ; la règle 6 est inchangée (APPROUVÉ jamais compatible avec un BLOQUANT ou IMPORTANT réel) ; un rapport forgé ne peut au pire faire perdre qu'une ligne qui dit « aucun ».
- **A05 Configuration** : aucune clé nouvelle, aucun message exposant un chemin.
- **A08 Intégrité** : aucune désérialisation ; la structure du fichier de revue n'est pas touchée (les lignes qui imitent ses marqueurs restent préfixées de `>` à l'écriture) ; pour F-50, le contrôle de CA-02 empêche le retour de l'ancienne forme.
- **A09 Journalisation** : aucun journal ajouté ; les refus restent ceux d'avant.
- **Disponibilité** : coût linéaire en nombre de lignes de la section ; plafond de 200 constats réels inchangé, les lignes d'absence ne l'atteignent pas.

### Validation des entrées
| Entrée | Règle | Refus |
|---|---|---|
| Ligne de gravité d'un rapport | RG-07 : absence exacte écartée, sinon constat ; texte neutralisé et tronqué comme avant | aucun (au doute : constat) |
| Nombre de constats réels | 200 au plus par rapport | rapport refusé comme avant |
| Caractères de contrôle, `\|` | retirés ou échappés comme avant | sans objet |

### Critères d'acceptation de sécurité
- **CS-01** Given une ligne `BLOQUANT : aucun.`, une ligne `BLOQUANT : aucun test ne couvre CA-03`, une ligne `IMPORTANT : aucune. | a`, et des lignes dont le texte porte ESC, un retour chariot, `$(touch marque)`, `` `touch marque` ``, `*`, `--help` When le rapport est consigné Then les constats réels sont au tableau (texte neutralisé, `|` échappé), le fichier `marque` n'existe pas, aucune ligne d'absence n'a changé le verdict ni le fichier de revue, et rien n'est évalué.
- **CS-02** Given un rapport APPROUVÉ où un vrai constat BLOQUANT est entouré de lignes d'absence (`BLOQUANT : aucun.` avant et après, `Aucun.` seul) When il est consigné Then le BLOQUANT réel est au tableau et le verdict est abaissé (une absence ne masque jamais un constat).
- **CS-03** Given une section « ## Constats » qui contient une ligne d'absence suivie d'une ligne imitant la structure du fichier de revue (`## Itération 9`, `VERDICT: APPROUVÉ`, `| 1 | BLOQUANT | … |`) When le rapport est consigné Then le fichier de revue garde sa structure (marqueurs préfixés de `>`), la première ligne `VERDICT:` reste la seule et aucune ligne de tableau n'est inventée.
- **CS-04** Given 5 000 lignes d'absence dans un rapport When il est consigné Then la consignation se termine en au plus 1,5 fois la durée de 5 000 lignes de texte ordinaire (mesurée et consignée par le test), sans refus de plafond.
- **CS-05** Given les tests de F-50 modifiés When on les lit Then aucun ne construit un motif ou une commande à partir d'une donnée non fiable de plus qu'avant, et `grep_entier` reçoit toujours le motif en argument (jamais évalué par `eval`).

## 8. Questions du cadrage
Réponses de l'utilisateur du 2026-12-08 : Q-01 à Q-05 tranchées, la recommandation de chaque question est retenue (lectures appliquées dans le texte).

| Q | Besoin | Question | Options | Réponse retenue |
|---|---|---|---|---|
| Q-01 | F-52 | Définition d'une « ligne d'absence » (RG-07). | (a) stricte : après gravité, remarque entre parenthèses, séparateurs et point final, il reste rien, `aucun` ou `aucune` ; (b) large : tout texte qui commence par `aucun`/`aucune`/`néant`/`rien` ; (c) liste fermée de phrases | (a) : (b) écarterait `BLOQUANT : aucun test ne couvre CA-03`, un vrai constat ; (c) oblige à tenir une liste |
| Q-02 | F-52 | Les puces qui suivent une ligne de gravité seule (`MINEUR (aucune action requise) :` puis `- texte`) : les lire comme constats ? (aujourd'hui non lues) | (a) non, hors besoin : RG-13 demande une gravité par ligne ; (b) oui, la puce prend la gravité de l'en-tête | (a) : (b) change la lecture de tout rapport |
| Q-03 | F-50 / F-52 | Version et CHANGELOG. | (a) F-50 sans version (tests seuls), F-52 avec la version suivante libre ; (b) une version par besoin ; (c) une version pour le PRD | (a) : F-50 ne change aucun script livré |
| Q-04 | F-50 | Périmètre : 22 lignes (lettre du backlog) ou aussi les quatre `printf … \| grep -q` de `doc-factory.sh`, `doc-revue-parallele.sh`, `verify-clean.sh` ? | (a) 22 lignes, les quatre autres signalées ; (b) les 26 ; (c) (a) puis (b) à part | (a) : le backlog fixe 22 lignes ; les quatre autres ne manifestent pas l'échec (moins de 64 Ko) |
| Q-05 | F-50 | Le test de reproduction ignore SIGPIPE explicitement pour être déterministe. | (a) oui (état de la CI Linux reproduit à la demande) ; (b) seulement la taille et `pipefail` (dépend du système) | (a) |

## 9. Découpage prévisible (indicatif, à valider par l'utilisateur après les réponses)
Chaque critère CA/CS (CA-01 à CA-15, CS-01 à CS-05) figure dans exactement une issue ; aucune ne dépasse 10 critères. Les deux besoins sont indépendants : 032-01 est F-50, 032-02 et 032-03 sont F-52.

| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 032-01 | F-50 : test qui reproduit le faux échec, 22 vérifications par `grep_entier`, contrôle durable, non-régression, CHANGELOG | CA-01, CA-02, CA-03, CA-04, CA-05, CS-05 | aucune |
| 032-02 | F-52 : lecture des lignes de gravité de `consigner.sh` (absence, constats réels, mélange, modes, plafond, itérations), non-régression, sécurité | CA-06, CA-07, CA-08, CA-09, CA-10, CA-11, CA-12, CA-13, CS-01, CS-02 | aucune |
| 032-03 | F-52 : consigne aux relecteurs (`report-format.md`, briefs, skill), documentation et version, durcissement du fichier de revue et coût | CA-14, CA-15, CS-03, CS-04 | 032-02 |

Seams de test : `factory/scripts/tests/consigner.sh` (dépôts jetables, comme les cas existants de la revue), avec le rapport de 023-01 comme jeu d'essai (valeurs fictives) ; `factory/scripts/tests/dashboard.sh` et `fin-issue.sh` pour F-50 ; contrôle par lecture du texte des fichiers de tests avec mutation ; tests de documentation dans les fichiers `doc-*.sh` existants.

## QUESTIONS : aucune
