# PRD 023 : une issue peut couvrir plusieurs besoins

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** L'en-tête d'une issue (`docs/issues/`) porte un seul besoin (`besoin: F-28`). Quand une issue livre en fait deux besoins (cas réel : l'issue 013-06 livre F-28 et F-29), le second ne peut jamais passer à Fait : `scripts/statuts.sh` n'y voit aucune issue propre et signale E08 (« Fait sans issue propre »), ou E07 si on le laisse Spécifié (D-151).

**Ce que ce besoin change** (F-48, D-152)
1. **Le champ `besoin:` accepte une liste** : `besoin: [F-28, F-29]`. La forme scalaire `besoin: F-28` reste valide et se comporte exactement comme avant. Le premier élément est le **besoin principal**.
2. **Une issue listée compte comme issue de chacun de ses besoins** : pour `statuts.sh`, le dashboard et `consigner.sh`, elle avance, justifie et clôt chaque besoin de sa liste comme le ferait une issue à besoin unique. Le besoin secondaire peut donc passer à Fait.
3. **Les erreurs de liste sont dites** : liste vide, plus de 64 identifiants, identifiant inconnu (E12, messages en 4).
4. **Rétrocompatibilité** : pour toute issue à besoin scalaire, toutes les sorties (`statuts.sh`, `dashboard.html`, `consigner.sh`, `etat-issues.sh`) sont identiques octet pour octet à celles d'avant ce besoin.

**Hors de ce besoin** (D-152) : renseigner les en-têtes des issues 013 (commit `docs:` séparé, hors issue, après livraison du mécanisme) ; un champ `besoins_couverts:` (écarté) ; la forme de liste en tirets pour `besoin:` (RG-05) ; tout changement de la table des statuts (`factory/scripts/statuts.table` inchangée).

**Points à ne pas manquer**
- Une issue listée pour un besoin pèse sur lui comme n'importe laquelle de ses issues : lister une issue qui ne livre pas ce besoin le bloquerait (E07, E08). Le commit docs des en-têtes 013 ne liste que les issues qui livrent réellement le besoin.
- Après l'ajout de F-29 à l'en-tête de 013-06, F-29 (Spécifié) est signalé E07 tant qu'on ne l'a pas fait avancer (`scripts/consigner.sh besoin F-29 en-cours`, `en-revue`, `fait`) : c'est le comportement voulu, pas un défaut.
- `consigner.sh` n'écrit jamais Fait : cette transition reste la clôture du besoin (règle 3 d'AGENTS.md).

Besoin : F-48 (`backlog.md`, P1, demandé le 2026-12-04). Décisions : D-151 (cause), D-152 (liste dans le champ existant, forme scalaire conservée, premier = principal, mécanisme seul, F-29 passe à Fait par ce mécanisme). Le « produit » est la factory (scripts bash) ; les scripts, les codes E/A et les textes de messages sont ici des contrats ; aucune autre structure de code n'est décrite. Contraintes : bash 3.2 de macOS et bash 5, aucune dépendance ajoutée. Pas d'ADR (aucune décision structurante).

## 1. Contexte et besoin

### Acteurs
- **Session** : lance `statuts.sh` (à chaque changement de statut), `consigner.sh` (étapes `demarrer`, `cloturer`, `besoin`), le dashboard.
- **Developer, spec-writer** : écrivent l'en-tête des issues (`/to-tickets`, `docs/issues/_template.md`).
- **Utilisateur** : lit le dashboard et valide les passages à Fait.

### Existant (observé dans `develop` au 2026-12-04)
- L'en-tête est lu en un seul passage ; `besoin` est une valeur scalaire (guillemets de bord et espaces retirés). Les listes `depend_de` et `criteres` acceptent déjà la forme `[a, b]`.
- `statuts.sh` rapproche chaque issue **contrôlée** (identifiant unique, statut connu) de **un** besoin : issue dont le besoin n'est l'identifiant d'aucune ligne du backlog = E12 (`besoin « <valeur> » inconnu du backlog`, objet `issue <id>`) ; pour chaque besoin contrôlé : nombre d'issues non abandonnées, terminées, démarrées, première non terminée, première non fusionnée dans `develop`.
- Contrôles qui en dépendent : E07 (statut en retard), A12 (statut en avance), E08 (Fait non justifié : `aucune issue Fait`, `l'issue <id> n'est ni Fait ni Abandonnée`, `la branche de l'issue <id> n'est pas fusionnée dans develop`), A13 (develop absente), A14 (PRD de l'issue), A15 (besoin Abandonnée, issue non terminée), E12.
- `consigner.sh demarrer` écrit aussi le passage du besoin de l'issue à En cours (s'il est Spécifié), `cloturer` son passage à En revue (s'il est En cours et que toutes ses autres issues sont terminées) ; suffixe de la ligne de sortie ` ; besoin <id> : <statut>`.
- Le dashboard affiche le besoin sur la carte de l'issue, et sur la carte du besoin l'avancement de ses issues (`<f>/<n> Fait · …`) et le motif de divergence (« à vérifier : … ») ; la date d'une carte de besoin est celle de sa dernière issue.
- `etat-issues.sh`, `fin-issue.sh`, `couverture-prd.sh` et `criteres-sans-test.sh` ne lisent pas le champ `besoin:` (observé) : aucun changement.

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **liste de besoins** = la valeur de `besoin:` en forme de liste ; **besoin principal** = son premier identifiant (le besoin scalaire est son propre principal) ; **besoins secondaires** = les suivants ; **besoin listé** = tout identifiant de la liste ; **issue d'un besoin** = issue qui le liste (principal ou secondaire).

### 2.1 Forme du champ (F-48)
- **RG-01 (liste)** Une valeur de `besoin:` qui, espaces de bord retirés, commence par `[` et finit par `]` est une liste : identifiants séparés par des virgules, espaces et guillemets simples ou doubles de bord de chaque élément retirés (comme `depend_de`). Toute autre valeur est un scalaire, lu exactement comme avant (une valeur `[F-28, F-29` sans crochet fermant, ou `F-28, F-29` sans crochets, est un scalaire inconnu : E12 comme aujourd'hui).
- **RG-02 (éléments)** Les éléments vides sont ignorés ; un identifiant répété n'est gardé qu'à sa première place (comme la colonne « Dépend de »), sans erreur ni avis (réponse Q-02). L'ordre est conservé : le premier élément restant est le principal. Un identifiant est comparé en texte littéral, casse comprise, jamais comme motif.
- **RG-03 (taille)** 64 identifiants distincts au plus par liste ; au-delà, les 64 premiers sont retenus et E12 le dit (4.1).
- **RG-04 (liste sans identifiant)** `besoin: []` ou une liste d'éléments vides : l'issue n'a aucun besoin ; E12 `liste de besoins vide` (4.1). Le champ vide ou absent garde son comportement actuel (E12 `besoin « » inconnu du backlog`).
- **RG-05 (autres formes)** La forme en tirets (`besoin:` suivi de lignes `- F-28`) n'est pas une liste de `besoin:` : elle reste lue comme aujourd'hui (champ vide) (décision de la session, Q-04).

### 2.2 Une issue listée compte pour chacun de ses besoins (D-151, D-152)
- **RG-06 (principe)** Pour chaque besoin listé existant au backlog, l'issue est une issue de ce besoin, sans distinction principal / secondaire, dans tous les contrôles de statuts : mêmes comptes (issues non abandonnées, terminées, démarrées), mêmes « première démarrée », « première non terminée », « première non fusionnée ». Une issue Abandonnée reste écartée des comptes du besoin.
- **RG-07 (E07, A12)** Le statut d'un besoin secondaire est jugé sur ses issues exactement comme celui d'un principal. Un besoin Spécifié dont une issue listée est démarrée : E07 `statut Spécifié en retard : l'issue <id> est démarrée`. Toutes ses issues Fait et fusionnées dans `develop` alors qu'il n'est pas Fait : E07 `… toutes les issues sont Fait et fusionnées dans develop (attendu : Fait)` ; etc. Messages inchangés.
- **RG-08 (E08)** Un besoin Fait est justifié par au moins une issue Fait qui le liste, même si elle porte un autre besoin comme principal ; toutes ses issues (listées) doivent être Fait ou Abandonnée, et leur branche fusionnée dans `develop` (comme aujourd'hui). Les trois motifs et leurs textes sont inchangés ; l'issue citée est une issue qui liste le besoin.
- **RG-09 (fusion, A13)** La lecture de la fusion dans Git concerne les issues Fait dont au moins un besoin listé est En cours, En revue ou Fait ; aucun appel Git de plus qu'avant pour les issues à besoin scalaire.
- **RG-10 (A14)** Le PRD de l'issue est comparé à la colonne PRD du **besoin principal** seulement ; le message nomme ce besoin (texte inchangé) (réponse Q-05).
- **RG-11 (A15)** Pour chaque besoin listé Abandonnée, tant que l'issue est À faire, En cours ou En revue : A15 sur ce besoin (`Abandonnée alors que l'issue <id> est <statut>`), un avis par besoin.
- **RG-12 (E12)** Un identifiant listé qui n'est celui d'aucune ligne du backlog donne un E12 `besoin « <identifiant> » inconnu du backlog` (objet `issue <id>`), un par identifiant inconnu, dans l'ordre de la liste ; les autres identifiants de la liste restent pris en compte. Pour un scalaire, la valeur citée est la valeur entière, comme aujourd'hui.
- **RG-13 (inchangés)** E06, E09, A18, A19 et tous les contrôles sur les issues seules (E10, E11, E14, A01 à A11, A16, A17) ne changent pas. A19 compte chaque issue une fois (un besoin secondaire n'ajoute aucune carte d'issue) et chaque besoin une fois.
- **RG-14 (pas d'avis nouveau)** Aucun code E ni A n'est ajouté ; l'ensemble des codes reste E01 à E15, A01 à A19 (réponse Q-03).

### 2.3 consigner.sh
- **RG-15 (enchaînement)** `demarrer` d'une issue écrit, dans le même commit, le passage à En cours de **chacun de ses besoins listés** qui est Spécifié (aujourd'hui : le seul besoin de l'issue) ; `cloturer` écrit le passage à En revue de chacun de ses besoins listés qui est En cours et dont toutes les **autres** issues (celles qui le listent) sont terminées (Fait ou Abandonnée, statut effectif) (réponse Q-01). Les besoins sont traités dans l'ordre de la liste ; un besoin déjà plus avancé, ou dont la transition n'est pas légale, est laissé tel quel (comme aujourd'hui).
- **RG-16 (sortie)** Dernière ligne : le suffixe ` ; besoin <id> : <statut>` est répété, dans l'ordre de la liste, pour chaque besoin dont le statut a changé (un seul pour un besoin scalaire : ligne identique à aujourd'hui). `<id>` est neutralisé.
- **RG-17 (garde)** Après l'écriture, une erreur de `statuts.sh` qui vise l'issue ou **un** des besoins listés remet les fichiers à l'identique, sans commit (comportement actuel étendu à la liste) ; l'avis A12 d'un besoin listé compte comme aujourd'hui pour l'étape concernée.
- **RG-18 (jamais Fait)** `demarrer` et `cloturer` n'écrivent jamais Fait ; l'étape `besoin <id> fait` reste la seule voie, besoin par besoin (transitions de la table inchangées).

### 2.4 Dashboard
- **RG-19 (carte d'issue)** La ligne « besoin » de la carte d'issue affiche la liste normalisée des besoins listés, principal d'abord, séparés par `, ` (`F-28, F-29`) ; pour un scalaire : la valeur seule, comme aujourd'hui.
- **RG-20 (carte de besoin)** L'avancement (`<f>/<n> Fait · <k> <statut>…`) et le motif « à vérifier : … » d'un besoin comptent ses issues listées, secondaires comprises ; la date de la carte est celle de sa dernière issue listée. Texte et format inchangés ; une issue à deux besoins est comptée sur chacun des deux.
- **RG-21 (contrôle des statuts)** La section « Contrôle des statuts » reprend la sortie de `statuts.sh` (RG-07 à RG-14), sans effet sur le code de sortie du dashboard.

### 2.5 Autres scripts et documentation
- **RG-22 (inchangés)** `etat-issues.sh`, `fin-issue.sh`, `couverture-prd.sh`, `criteres-sans-test.sh` et `scripts/statuts.sh --table` : aucune modification de comportement (les cas existants le prouvent).
- **RG-23 (documentation)** Mis à jour par l'issue : le catalogue des messages (`factory/README.md`, E12 : deux messages, et le sens de « issue d'un besoin » pour E07, E08, A12, A14, A15), le modèle `docs/issues/_template.md` (forme liste en commentaire), l'en-tête de `statuts.sh`, la skill `deliver` (étape de clôture : un besoin secondaire se clôt comme un autre) et la section « Séquence d'un besoin » d'AGENTS.md si une phrase devient fausse.

### 2.6 Rétrocompatibilité (octet pour octet)
- **RG-24** Sur un dépôt dont toutes les issues ont un besoin scalaire (valeur sans crochets : y compris vide, inconnue, avec virgule ou avec crochet non fermé), `statuts.sh` (stdout, stderr, code), `dashboard.sh` (page produite, hors horodatage), `consigner.sh` (commits, fichiers écrits, sortie) et `etat-issues.sh` produisent exactement les mêmes octets qu'avant le besoin. Les tests des PRD 003, 004, 013 et 016 qui portent sur ces sorties passent sans modification de ligne, à une exception (D-153) : le cas `cs02_valeurs_hostiles` du PRD 004 écrit la valeur `[a-z]`, qui est désormais une liste d'un élément (RG-01) ; seule sa valeur attendue change (l'erreur cite `a-z`).

## 3. Modèle de données (point de vue métier)
Issue : `besoin` = un identifiant (F-<n> ou NF-<n>) ou une liste de 1 à 64 identifiants ; le premier est le principal. Le besoin garde un statut et un PRD uniques ; il n'a pas de champ « issues » : ses issues sont celles qui le listent.

## 4. Messages

### 4.1 Nouveaux (objet `issue <id>`, code E12, rang inchangé : celui de l'issue)
| Cas | Texte |
|---|---|
| liste sans identifiant (`[]`, `[ , ]`) | `liste de besoins vide` |
| plus de 64 identifiants distincts | `liste de besoins : plus de 64 identifiants` |
| identifiant listé inconnu | `besoin « <identifiant> » inconnu du backlog` (texte déjà existant) |
Ligne complète : `ERREUR E12 issue <id> : <texte>`. Les valeurs sont neutralisées (contrôles retirés, 120 caractères au plus) comme tout message.

### 4.2 Inchangés
Tous les autres messages de `statuts.sh`, `consigner.sh` (hors la répétition du suffixe, RG-16) et du dashboard.

## 5. Cas limites
- `besoin: [F-28]` : liste d'un élément, équivalente au scalaire `F-28` pour tous les contrôles ; sorties de `statuts.sh` identiques à celles de `besoin: F-28`.
- `besoin: [F-28, F-28]` : un seul F-28 (RG-02).
- `besoin: [F-28, F-99]` (F-99 absent du backlog) : E12 pour F-99 ; F-28 reste contrôlé.
- `besoin: [F-28, F-29]` où F-29 est Abandonnée : A15 sur F-29 tant que l'issue n'est pas terminée ; l'issue compte pour F-28.
- Issue Abandonnée listant deux besoins : écartée des comptes des deux.
- Deux issues pour un même besoin, l'une le listant en principal, l'autre en secondaire : les deux comptent (E08 `l'issue <id> n'est ni Fait ni Abandonnée` vise la première non terminée dans l'ordre des fichiers).
- Valeur contenant un caractère de contrôle, un séparateur interne (0x1E, 0x1F) ou un octet NUL : pas de crash ; l'élément est inconnu (E12, valeur neutralisée), jamais pris pour un identifiant valide.
- Un fichier d'issue de plus de 1 Mio ou lien symbolique : refusé comme aujourd'hui (E14), sa liste n'est pas lue.
- Besoin secondaire déjà Fait avant l'ajout de la liste : justifié par l'issue listée si elle est Fait et fusionnée (c'est le cas de F-29).
- Chaîne de clôture de F-29 après l'ajout de F-29 à 013-06 (Spécifié, issue Fait fusionnée) : E07 puis `besoin F-29 en-cours`, `en-revue`, `fait`, chaque étape sous la garde de `statuts.sh` (RG-17). Cette chaîne est faite par la session, hors de ce mécanisme.

## 6. Critères d'acceptation

Pour tous les critères : un dépôt de test minimal (un `backlog.md`, des issues, `develop`), aucun service externe.

- **CA-01** Given une issue dont l'en-tête est `besoin: [F-28, F-29]` et un backlog qui contient F-28 et F-29 When `statuts.sh` s'exécute Then aucun E12 n'est émis pour cette issue.
- **CA-02** Given la même issue Fait et fusionnée dans `develop`, F-28 à `Fait` et F-29 à `Fait`, sans autre issue When `statuts.sh` s'exécute Then aucun E08 ni E07 ne vise F-29 (F-29 est justifié par l'issue dont il est secondaire).
- **CA-03** Given F-29 à `Fait` et une seule issue qui le liste, À faire When `statuts.sh` s'exécute Then `ERREUR E08 besoin F-29 : statut Fait non justifié : aucune issue Fait`.
- **CA-04** Given F-29 à `Spécifié` et une issue `[F-28, F-29]` En cours (branche retenue) When `statuts.sh` s'exécute Then `ERREUR E07 besoin F-29 : statut Spécifié en retard : l'issue <id> est démarrée` (et la même ligne pour F-28 s'il est Spécifié).
- **CA-05** Given F-29 à `En cours` et deux issues qui le listent, l'une Fait fusionnée, l'autre En cours When `statuts.sh` s'exécute Then aucune erreur E07 ni E08 ne vise F-29 ; given l'autre issue passée Fait fusionnée, Then `ERREUR E07 besoin F-29 : statut En cours en retard : toutes les issues sont Fait et fusionnées dans develop (attendu : Fait)` (cas fusionnée) ou `… toutes les issues sont Fait (attendu : En revue)` (cas non fusionnée).
- **CA-06** Given F-29 à `Fait`, l'issue listée Fait mais sa branche non fusionnée dans `develop` When `statuts.sh` s'exécute Then `ERREUR E08 besoin F-29 : statut Fait non justifié : la branche de l'issue <id> n'est pas fusionnée dans develop`.
- **CA-07** Given F-29 à `En revue` et une issue listée En cours (autre issue Fait) When `statuts.sh` s'exécute Then `AVIS A12 besoin F-29 : statut En revue en avance : toutes les issues ne sont pas Fait`.
- **CA-08** Given `besoin: [F-28, F-99]`, F-99 absent du backlog When `statuts.sh` s'exécute Then exactement `ERREUR E12 issue <id> : besoin « F-99 » inconnu du backlog`, et l'issue compte pour F-28 (comptes et E07/E08 de F-28 inchangés par rapport à `besoin: F-28`).
- **CA-09** Given `besoin: [F-98, F-99]` tous deux inconnus When `statuts.sh` s'exécute Then deux lignes E12, dans l'ordre F-98 puis F-99.
- **CA-10** Given `besoin: []` (et `besoin: [ , ]`) When `statuts.sh` s'exécute Then `ERREUR E12 issue <id> : liste de besoins vide` et aucun autre E12 pour cette issue.
- **CA-11** Given une liste de 65 identifiants distincts, tous connus du backlog When `statuts.sh` s'exécute Then `ERREUR E12 issue <id> : liste de besoins : plus de 64 identifiants` ; given une liste de 64 identifiants distincts, Then aucun E12 de taille.
- **CA-12** Given `besoin: [F-28, F-28, , F-29]` When `statuts.sh` s'exécute Then la sortie est celle de `besoin: [F-28, F-29]` ; given `besoin: ['F-28', "F-29"]`, Then idem (guillemets de bord retirés).
- **CA-13** Given `besoin: [F-28]` puis `besoin: F-28` sur le même dépôt When `statuts.sh` s'exécute Then les deux sorties (stdout, stderr, code) sont identiques.
- **CA-14** Given `besoin: [F-28, F-29` (crochet non fermé), `besoin: F-28, F-29` et `besoin:` vide When `statuts.sh` s'exécute Then respectivement `besoin « [F-28, F-29 » inconnu du backlog`, `besoin « F-28, F-29 » inconnu du backlog` et `besoin «  » inconnu du backlog` (texte et espaces identiques à ceux d'avant ce besoin).
- **CA-15** Given une issue `[F-28, F-29]` avec F-29 Abandonnée (raison présente) et l'issue En cours When `statuts.sh` s'exécute Then `AVIS A15 besoin F-29 : Abandonnée alors que l'issue <id> est En cours` et aucun avis A15 pour F-28.
- **CA-16** Given une issue `[F-28, F-29]` Abandonnée (raison dans les Notes) When `statuts.sh` s'exécute Then elle n'est comptée ni pour F-28 ni pour F-29 (aucun E08 « aucune issue Fait » ne change de cause par sa présence).
- **CA-17** Given une issue dont le champ `prd` est listé dans la colonne PRD de F-28 mais pas dans celle de F-29, `besoin: [F-28, F-29]` When `statuts.sh` s'exécute Then aucun A14 ; given un `prd` absent de la colonne PRD de F-28, Then `AVIS A14 issue <id> : PRD <chemin> non listé dans le backlog pour le besoin F-28`.
- **CA-18** Given F-28 et F-29 Spécifiés, une issue `[F-28, F-29]` À faire sur sa branche When `consigner.sh demarrer <issue> <branche>` Then un seul commit change le statut de l'issue, de F-28 et de F-29 à En cours, et la dernière ligne finit par ` ; besoin F-28 : En cours ; besoin F-29 : En cours`.
- **CA-19** Given F-28 et F-29 En cours, une issue `[F-28, F-29]` En revue, dernière issue de chacun When `consigner.sh cloturer …` Then F-28 et F-29 passent En revue dans le même commit ; given une autre issue de F-29 non terminée, Then seul F-28 passe En revue (suffixe ` ; besoin F-28 : En revue`).
- **CA-20** Given l'étape `demarrer` d'une issue `[F-28, F-29]` après laquelle `statuts.sh` signale une erreur visant F-29 When l'étape se termine Then les fichiers sont remis à l'identique, aucun commit, code 1, erreur recopiée.
- **CA-21** Given une issue à besoin scalaire When `consigner.sh demarrer` et `cloturer` s'exécutent Then fichiers écrits, commit et dernière ligne sont ceux d'avant ce besoin (` ; besoin <id> : <statut>` une seule fois).
- **CA-22** Given F-29 En revue, son issue unique `[F-28, F-29]` Fait et fusionnée When `consigner.sh besoin F-29 fait` Then F-29 passe à Fait, `statuts.sh` ne signale ni E07 ni E08 sur F-29, et la sortie est `CONSIGNE F-29 fait : Fait (<sha court>)`.
- **CA-23** Given une issue `[F-28, F-29]` En cours When le dashboard est généré Then la carte de l'issue affiche `F-28, F-29` comme besoin, et les cartes de F-28 et de F-29 affichent chacune l'avancement `0/1 Fait · 1 En cours` ; given l'issue Fait, Then `1/1 Fait` sur les deux.
- **CA-24** Given F-29 Spécifié et une issue listée En cours When le dashboard est généré Then la carte de F-29 porte le motif « à vérifier : des issues sont déjà démarrées » (motif existant, inchangé).
- **CA-25** Given un dépôt dont toutes les issues ont un besoin scalaire (ou une valeur sans crochets : vide, inconnue, avec virgule) When on compare avant / après ce besoin la sortie de `statuts.sh`, la page du dashboard (hors horodatage) et les fichiers et sorties de `consigner.sh` Then ils sont identiques octet pour octet ; les cas existants des PRD 003, 004, 013 et 016 passent sans modification de leurs lignes, à une exception (D-153) : le cas `cs02_valeurs_hostiles` du PRD 004 (valeur `[a-z]`, désormais une liste d'un élément selon RG-01), dont seule la valeur attendue change.
- **CA-26** Given les en-têtes de `etat-issues.sh`, `fin-issue.sh`, `couverture-prd.sh` avec une issue à liste de besoins When ils s'exécutent Then leur sortie est identique à celle de la même issue à besoin scalaire (principal seul).
- **CA-27** Given le catalogue de `factory/README.md` et `docs/issues/_template.md` When on les lit Then ils décrivent la forme liste, les deux nouveaux messages E12 et l'issue d'un besoin (RG-23).

## 7. Sécurité

### Modèle de menaces
Acteurs : un rédacteur d'issue ou de backlog malveillant ou maladroit (en-tête forgé, branche d'une contribution). Actifs : intégrité de `backlog.md` (écrit par `consigner.sh`), des fichiers d'issue, de la page du dashboard ; disponibilité des scripts (coût). Entrée : la valeur de `besoin:` (donnée non fiable). Aucun accès réseau, aucun secret, aucun utilisateur applicatif.

### OWASP
- **A01** non applicable (outil local sans utilisateurs) ; l'écriture se limite aux fichiers de l'étape (inchangé).
- **A03 Injection** : applicable. La valeur de `besoin:` et chaque élément de la liste ne sont que des clés de texte : jamais évalués (`eval`, substitution de commande), jamais utilisés comme motif (expression régulière, glob), jamais comme option ni chemin, jamais passés à un shell. Dans les messages, neutralisés (contrôles retirés, 120 caractères au plus) ; dans la page du dashboard, échappés en HTML après neutralisation ; dans le suffixe de `consigner.sh`, neutralisés.
- **A04** : règles de statut validées par `statuts.sh` après chaque écriture ; aucune transition de la table n'est ajoutée ; Fait n'est jamais écrit par enchaînement (RG-18).
- **A05** : valeurs de configuration inchangées ; messages sans chemin interne.
- **A08** : aucune désérialisation ; `statuts.table` inchangée.
- **A02, A06, A07, A09, A10** : non applicables (pas de secret, pas de dépendance ajoutée, pas d'authentification, pas de service, pas de requête sortante).
- **Disponibilité (A04/A05)** : 64 identifiants au plus par liste ; coût du rapprochement linéaire en (issues × besoins listés) ; fichier d'issue refusé au-delà de 1 Mio (inchangé).

### Validation des champs
`besoin` : liste de 1 à 64 éléments, chacun une chaîne de texte quelconque comparée littéralement à la colonne ID du backlog ; tout élément qui n'y figure pas est signalé (E12), jamais ignoré ni interprété. Les caractères 0x1E et 0x1F (séparateurs internes) et NUL ne peuvent pas désigner un besoin.

### Critères de sécurité
- **CS-01** Given une liste dont un élément vaut `$(touch /tmp/x)`, `` `id` ``, `F-*`, `.*`, `F-28;rm` ou `--help` When `statuts.sh`, le dashboard et `consigner.sh demarrer` s'exécutent Then aucune commande n'est lancée, aucun fichier n'est créé hors des fichiers de l'étape, l'élément est signalé E12 (valeur neutralisée) et ne désigne aucun besoin (`F-*` ne désigne pas F-28).
- **CS-02** Given un élément contenant des séquences de contrôle (retour chariot, ESC, 0x1E, 0x1F) ou 10 000 caractères When `statuts.sh` s'exécute Then la ligne E12 ne contient aucun caractère de contrôle, la valeur est tronquée à 120 caractères au plus, et le nombre de lignes de sortie est celui attendu (aucune ligne forgée) ; un octet NUL coupe la ligne lue comme pour les autres champs.
- **CS-03** Given un élément `<script>alert(1)</script>` ou `"><img onerror=x>` dans `besoin:` When le dashboard est généré Then la page ne contient ces textes qu'échappés (`&lt;`, `&quot;`), jamais en balise.
- **CS-04** Given 300 issues dont chacune liste 64 besoins existants dans un backlog de 200 besoins When `statuts.sh` s'exécute Then la durée reste du même ordre que pour 300 issues à besoin scalaire (au plus 3 fois, mesurée) et le contrôle ne dépasse pas la mémoire de la suite actuelle ; aucun appel Git supplémentaire.
- **CS-05** Given une liste dont un identifiant désigne un besoin existant et dont un identifiant voisin est une chaîne contenant le premier comme préfixe ou sous-chaîne (`F-2` et `F-28`, `F-28 ` et `F-28`) When `statuts.sh` s'exécute Then seul l'identifiant égal octet pour octet à une ligne du backlog est reconnu (`F-2` inconnu si absent).
- **CS-06** Given l'exécution de `consigner.sh demarrer` avec une liste hostile (CS-01) When le commit est fait Then il ne contient que le fichier d'issue et `backlog.md`, `backlog.md` ne diffère que par les cellules de statut des besoins existants, et rien n'est poussé.

## 8. Réponses du cadrage (2026-12-04)
Choix de spécification : une issue listée pèse sur chaque besoin comme une issue propre (RG-06), plutôt qu'un statut « secondaire » à part : cela donne F-29 Fait sans toucher à la table des statuts ni créer de code, et se teste par les contrôles existants.

| Question | Réponse | Effet |
|---|---|---|
| Q-01 (consigner, besoins secondaires) | (a) enchaîner tous les besoins listés (utilisateur) | RG-15 à RG-17, CA-18 à CA-20 |
| Q-02 (doublon, élément vide) | (a) ignorés sans message (utilisateur) | RG-02, CA-12 |
| Q-03 (messages de liste) | (a) E12 avec deux textes nouveaux, pas de code E16 (utilisateur) | RG-04, RG-14, 4.1, CA-10, CA-11 |
| Q-04 (forme en tirets) | (a) non supportée : décision de la session, non posée à l'utilisateur | RG-05 |
| Q-05 (A14) | (a) PRD comparé au besoin principal seulement (utilisateur) | RG-10, CA-17 |

## 9. Découpage retenu (validé par l'utilisateur le 2026-12-04 ; 023-01 scindée)
- **023-01** (sans dépendance) : lecture de la liste et ses erreurs, RG-01 à RG-05 et RG-14 ; CA-01, CA-08 à CA-14, CS-01, CS-02, CS-05 (11 critères).
- **023-02** (dépend de 023-01) : contrôles de statuts et non-régression, RG-06 à RG-13, RG-22, RG-24 ; CA-02 à CA-07, CA-15 à CA-17, CA-25, CA-26, CS-04 (12 critères).
- **023-03** (dépend de 023-02) : `consigner.sh`, dashboard, documentation et version, RG-15 à RG-21, RG-23 ; CA-18 à CA-24, CA-27, CS-03, CS-06 (10 critères).
Chaque CA (01 à 27) et chaque CS (01 à 06) figure dans exactement une issue.
Seams de test : tests de scripts dans `factory/scripts/tests/statuts.sh`, `consigner.sh` et `dashboard.sh` (dépôts jetables, comme les cas existants) ; comparaison avant / après de CA-25 par fichiers de référence (`golden/`) construits sur la version précédente ; mesure CS-04 comme le cas `cs04_volumes`.
