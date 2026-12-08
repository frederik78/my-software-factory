# PRD 028 : preuves exigées au passage d'une issue et statut `En test`

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Deux défauts du cycle d'une issue, constatés en pratique.
1. Une issue peut passer à `Fait` alors que `scripts/statuts.sh` signale, pour elle, une preuve manquante ou un fichier de revue mal formé (avis A03, A04, A05, A16) : l'avis est lu après coup et nettoyé a posteriori (cas de 007-03, 011-03, 018-01).
2. `Fait` est écrit avant que la suite complète avec l'historique Git (celle qui précède la fusion dans `develop`) ait passé : l'issue 023-01 était `Fait` alors que cette suite n'avait pas passé. Le statut « Fait » dit donc moins que ce que l'on croit.

**Ce que ce PRD change** (F-47, F-51)
1. **F-47** : le passage d'une issue à un statut qui exige des preuves est refusé, comme pour une erreur, quand l'un des avis A03, A04, A05, A16 vise cette issue : rien n'est écrit, le texte de l'avis est rendu. Les avis qui visent d'autres objets restent informatifs. Un test du dépôt échoue si l'un de ces quatre avis vise une issue `Fait`.
2. **F-51** : un nouveau statut d'issue `En test`, entre `En revue` et `Fait`.
   - `En test` = revue APPROUVÉE et `FIN-ISSUE OK` : la suite avec l'historique (avant la fusion) est à passer, en cours ou à relancer.
   - `Fait` = la branche de l'issue est fusionnée dans `develop` (lu dans Git) et la suite a passé pour son dernier commit.
   - Transitions, preuves, limite de travail en cours de la colonne (une suite à la fois), règle de relance d'un test instable sans itération de revue.
   - Les contrôles (`statuts.sh`, `consigner.sh`, dashboard, skill `deliver`, `AGENTS.md`) et la version de la factory suivent.

**Hors de ce besoin**
- L'affichage, sur la carte d'une issue, de l'état de la suite (« tourne depuis N minutes », verte, en échec, interrompue) : c'est F-49, qui lit l'état écrit par `scripts/lancer-suite.sh`. Ce PRD ne lit ni n'affiche cet état dans le dashboard (pas de doublon) ; il ne fait que le lire dans `consigner.sh` pour autoriser `Fait` (RG-21).
- La fusion elle-même (D-86 : la session seule, en local, jamais de push), `scripts/lancer-suite.sh` (inchangé), les statuts de besoin hors la lecture de leurs issues (RG-17).
- Réécrire l'historique des issues déjà `Fait` : elles gardent leur statut (RG-18).

**Écart avec le backlog à relayer** : la ligne de F-49 dit « aucun nouveau statut d'issue (le cycle reste À faire, En cours, En revue, Fait) » ; F-51 ajoute `En test`. La ligne de F-49 est à amender par l'utilisateur (Q-09).

**Points à ne pas manquer**
- Les définitions de `En test` et `Fait` changent le sens de `Fait` : l'écriture de `Fait` passe après la fusion (Q-01, choix de conception à trancher avant le découpage).
- Les questions de cadrage sont tranchées (section 9) : Q-01 par l'utilisateur, les autres par la recommandation retenue.

Besoins : F-47 (P2, demandé le 2026-12-02), F-51 (P2, demandé le 2026-12-05, lié à F-49). Décisions liées : D-12 (la carte d'un besoin affiche le compte de ses issues par statut effectif), D-19 (cycle des besoins : `En revue` quand toutes les issues sont `Fait`, `Fait` quand toutes les branches sont fusionnées dans `develop`), D-23 (statut inconnu = erreur, sans correction automatique), D-86 (fusion par la session), D-124 à D-126 (`lancer-suite.sh` : une suite à la fois, journal). Le « produit » est la factory (scripts bash) : scripts, codes E/A et textes de messages sont ici des contrats ; aucune autre structure de code n'est décrite. Contraintes : bash 3.2 de macOS et bash 5, aucune dépendance ajoutée. Pas d'ADR (aucune décision structurante : le cycle reste défini une seule fois dans `factory/scripts/statuts.table`).

## 1. Contexte et besoin

### Acteurs
- **Session** : seule à lancer `consigner.sh`, `statuts.sh`, `lancer-suite.sh`, à fusionner dans `develop` (D-86) et à clore les besoins.
- **Developer, relecteurs** : ne touchent pas aux fichiers d'issue ni de revue ; ne lancent ni suite complète ni fusion.
- **Utilisateur** : lit le dashboard, décide des écarts, fusionne dans `main`.

### Existant (observé dans `develop` au 2026-12-08)
- Table des statuts d'une issue : `À faire`, `En cours`, `En revue`, `Fait` (cycle), `Abandonnée` (hors cycle) ; transition `En revue` vers `Fait` : « /deliver, définition de fini, après FIN-ISSUE OK », preuve : champ revue non vide, fichier de revue dont la dernière ligne est APPROUVÉ, ligne `FIN-ISSUE OK <id>` dans les Notes, au moins un commit (`factory/scripts/statuts.table`).
- `consigner.sh cloturer <issue> <sortie de fin-issue>` écrit `Fait`, `revue:`, `commits:` et la ligne `FIN-ISSUE OK` dans les Notes, lance `statuts.sh` et refuse (fichiers remis à l'identique, aucun commit) sur une **erreur** visant l'issue ou son besoin ; les avis ne l'arrêtent pas (sauf A12 pour certaines étapes de besoin). Il refuse sur `main`, `master`, `develop`.
- `statuts.sh` : une issue au statut local `Fait` reçoit A01 à A06 (preuves) ; A16 (revue mal formée) vise aussi une issue `En revue` ; A07 (`En revue` sans fichier de revue) ; A08 et A17 (branche) visent les statuts « en travail » (depuis `En cours`, avant le dernier) ; A11 (`Fait` dont une dépendance n'est pas terminée) ; A13 (`develop` absente) ; A19 (limite de colonne, clés `WIP_LIMIT_ISSUES_IN_PROGRESS`, `WIP_LIMIT_ISSUES_IN_REVIEW`, `WIP_LIMIT_NEEDS_IN_PROGRESS`, défaut 3). La fusion dans `develop` n'est contrôlée que pour les **besoins** (E07, E08, A13).
- Le statut effectif d'une issue est le plus avancé de son statut local et de celui de sa branche retenue ; le dashboard, `etat-issues.sh` et A19 le lisent. Les statuts, leur ordre et leurs colonnes viennent de la table seule (le dashboard crée une colonne par statut du cycle).
- `lancer-suite.sh lancer avant-fusion <issue>` : `fin-issue.sh` puis la suite avec l'historique, en série, sous un verrou unique par dépôt (une suite à la fois, refus immédiat) ; `etat avant-fusion <issue>` lit la dernière ligne du journal pour le `HEAD` du dossier de l'issue (code 0 terminée OK, 1 en échec, 3 en cours, 4 aucune).
- Besoins (D-19) : `En revue` quand toutes les issues sont `Fait` ; `Fait` quand la branche de chaque issue `Fait` est fusionnée dans `develop`.

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **étape à preuves** = tout passage d'une issue vers un statut qui exige les preuves de fin (A01 à A06) : le passage vers `En test` (RG-12) et vers `Fait` ; **avis bloquants** = A03, A04, A05, A16 quand ils visent l'issue de l'étape (objet `issue <id>`).

### 2.1 F-47 : les avis de preuve arrêtent l'étape
- **RG-01 (refus)** Une étape à preuves est refusée quand, après l'écriture et le contrôle, `statuts.sh` émet pour l'issue de l'étape l'un des avis bloquants : fichiers remis à l'identique octet pour octet, aucun commit, code 1, et sortie `CONSIGNATION ECHEC : AVIS <code> issue <id> : <texte>` (la ligne de `statuts.sh` recopiée, déjà neutralisée), une ligne par avis bloquant. Même comportement que pour une erreur qui vise l'issue.
- **RG-02 (périmètre)** Seuls A03, A04, A05, A16 arrêtent une étape, et seulement quand l'objet est l'issue de l'étape. Un avis A18, A19, A06, A11, etc., ou un avis bloquant visant une autre issue, n'arrête rien : il est reporté dans le compte rendu de la session.
- **RG-03 (A16 avant la clôture)** A16 vise aussi une issue `En revue` ; il n'arrête que les étapes à preuves (il ne bloque ni la mise en revue ni le retour en corrections).
- **RG-04 (test du dépôt)** Un test de la factory lance `statuts.sh` sur le dépôt courant et échoue si l'un des avis A03, A04, A05, A16 vise une issue dont le statut local est `Fait` (le test nomme l'issue et le code). Il ne juge ni les issues `En revue` ni les autres avis.
- **RG-05 (documentation)** La règle est écrite dans la skill `deliver`, section « Contrôle des statuts » (aujourd'hui : « les avis n'arrêtent rien »), dans le catalogue de `factory/README.md` et dans `AGENTS.md` si une phrase devient fausse.

### 2.2 F-51 : le statut `En test`
- **RG-10 (cycle)** Le cycle d'une issue devient `À faire`, `En cours`, `En revue`, `En test`, `Fait` ; `Abandonnée` reste hors cycle. `En test` est ajouté dans `factory/scripts/statuts.table` (source unique : le dashboard, `etat-issues.sh`, `statuts.sh --table` et l'ordre des statuts le lisent), avec sa colonne et sa classe de titre propres.
- **RG-11 (définitions)**
  - `En revue` : inchangé (le developer a livré, vérification de la session faite).
  - `En test` : la dernière revue est APPROUVÉE sans BLOQUANT ni IMPORTANT ouvert, `scripts/fin-issue.sh` a rendu `FIN-ISSUE OK <id>` ; la suite avec l'historique, avant la fusion, est à passer, en cours ou à relancer.
  - `Fait` : la branche de l'issue est fusionnée dans `develop` (lu dans Git, comme pour les besoins) et la suite avec l'historique a passé pour le dernier commit de la branche.
- **RG-12 (transitions légales)** Dans la table, chacune avec son déclencheur et sa preuve :

| De | Vers | Déclencheur | Preuve exigée |
|---|---|---|---|
| En revue | En test | /deliver, après FIN-ISSUE OK et verdict APPROUVÉ | champ revue non vide ; fichier de revue APPROUVÉ sans BLOQUANT ni IMPORTANT ouvert ; ligne `FIN-ISSUE OK <id>` dans les Notes ; au moins un commit (c'est l'actuelle preuve de `Fait`) |
| En test | Fait | la session, après la fusion dans `develop` | branche fusionnée dans `develop` (Git) ; suite avec l'historique OK pour le dernier commit de la branche |
| En test | En cours | la suite échoue pour une raison réelle (RG-24) | ligne de motif dans les Notes |
| En cours, En revue, En test | Abandonnée | décision de l'utilisateur | raison écrite dans les Notes |

  `En revue` vers `Fait` n'est plus une transition légale ; toute transition non listée reste illégale. `En test` vers `En revue` n'existe pas : après un échec réel, le cycle repasse par `En cours` puis `En revue` (nouvelle revue, itération comptée normalement).
- **RG-13 (preuves)** Les avis A01 à A06 s'appliquent aux issues `En test` et `Fait` (statut local) ; le texte porte le statut de l'issue à la place du mot « Fait » en tête (`En test sans champ revue renseigné`, `En test : la dernière ligne de <chemin> n'est pas APPROUVÉ`, …) ; pour une issue `Fait` les textes sont ceux d'aujourd'hui, octet pour octet. A07 reste réservé à `En revue`.
- **RG-14 (fusion d'une issue Fait)** Une issue `Fait` dont la branche retenue existe et n'est pas fusionnée dans `develop` donne l'avis A20 `Fait alors que la branche n'est pas fusionnée dans develop` (objet `issue <id>`) ; branche absente (supprimée après fusion) ou `develop` absente (A13 existant) : pas d'avis A20. La lecture de la fusion ne coûte aucun appel Git de plus pour les dépôts sans issue `Fait` à branche retenue.
- **RG-15 (branche)** A08 (statut sans branche retenue) et A17 (champ `branche:` vide) visent aussi `En test`, qui est un statut « en travail » (depuis `En cours`, avant le dernier du cycle) : c'est le résultat de la table, sans règle écrite à part.
- **RG-16 (A19 et limite)** Voir RG-30 (clé de la colonne `En test`).
- **RG-17 (besoins)** Le sens de `En revue` d'un besoin ne change pas (« tout le code est approuvé, il reste à fusionner ») : un besoin `En cours` passe `En revue` quand toutes ses issues non abandonnées sont `En test` ou `Fait` (au moins une), et passe `Fait` quand toutes sont `Fait` et fusionnées dans `develop` (l'actuel E08 : `l'issue <id> n'est ni Fait ni Abandonnée` vise une issue `En test`). Les motifs de E07 et A12 disent `En test ou Fait` seulement quand au moins une issue est `En test` ; sinon leurs textes sont ceux d'aujourd'hui. `consigner.sh cloturer` de la dernière issue d'un besoin `En cours` écrit son passage `En revue` quand toutes les autres issues sont `En test`, `Fait` ou `Abandonnée` (statut effectif).
- **RG-18 (existant)** Les issues déjà `Fait`, `En revue` ou autres gardent leur statut : aucune migration. Les tests et sorties des PRD 003, 004, 013, 016 sur des dépôts sans issue `En test` passent sans modification de ligne, aux seules exceptions des textes qui énumèrent les statuts (E10 : `attendus : …` contient `En test`) et de `--table`.
- **RG-19 (dépendances)** Une issue dépend d'une autre : elle peut être démarrée quand chaque dépendance est au moins `En test` (branches empilées, base = pointe de la branche de la dépendance, comme `AGENTS.md` le permet) ; A11 (`Fait` alors que la dépendance n'est pas terminée) est inchangé : une issue ne devient `Fait` qu'après ses dépendances. `etat-issues.sh --prochaine` applique la même règle.

### 2.3 F-51 : consigner.sh
- **RG-20 (clôture vers En test)** `consigner.sh cloturer <issue> <sortie de fin-issue>` garde ses préconditions (ligne `FIN-ISSUE OK <id>` en dernière ligne, revue APPROUVÉE, aucun BLOQUANT ni IMPORTANT ouvert, commits sur la branche, statut `En revue`, arbre propre), écrit `En test` (statut d'arrivée lu dans le cycle de la table), `revue:`, `commits:` et la ligne `FIN-ISSUE OK` dans les Notes, en un commit `docs: issue <id> en test`. Dernière ligne : `CONSIGNE <id> cloturer : En test (<sha court>)`, suivie du suffixe besoin (RG-17). Il n'écrit jamais `Fait`. Les avis bloquants (RG-01) l'arrêtent.
- **RG-21 (étape fait)** Une nouvelle étape `scripts/consigner.sh fait <issue>` écrit `Fait` après la fusion : elle exige le statut `En test`, la branche de l'issue fusionnée dans `develop` (lue dans Git), et une suite avec l'historique verte pour le dernier commit de la branche (lue par `lancer-suite.sh etat avant-fusion <issue>`, code 0, sans la relancer). Elle écrit, dans les Notes, la ligne `<date> : SUITE OK avant fusion <commit court>` (la preuve de RG-12), un seul commit limité au fichier d'issue, sortie `CONSIGNE <id> fait : Fait (<sha court>)`. Les avis bloquants (RG-01) l'arrêtent. Elle ne modifie jamais `backlog.md` : la clôture du besoin reste une étape séparée (règle 3 d'`AGENTS.md`).
- **RG-22 (échec réel)** `scripts/consigner.sh suite <issue> echec <motif>` : de `En test` vers `En cours`, une ligne de motif ajoutée aux Notes (donnée neutralisée), un commit, sortie `CONSIGNE <id> suite : En cours (<sha court>)`. Il n'efface rien : le fichier de revue et ses itérations sont intacts.
- **RG-23 (test instable : relance)** Quand un test échoue puis passe à la relance sur le même commit, le statut reste `En test`, aucune itération de revue n'est consommée (une itération est une relecture, la numérotation de `consigner.sh revue` ne bouge pas) et rien n'est renvoyé au developer. `scripts/consigner.sh suite <issue> relance <nom du test>` consigne la relance : une ligne dans les Notes (`<date> : relance de la suite, test instable <nom>, commit <commit court>`), un commit limité au fichier d'issue ; une seule relance par commit de tête de branche, une deuxième demande est refusée (« instabilité confirmée : motif d'échec réel attendu », RG-24). La session signale le test instable à l'utilisateur dans son compte rendu (un constat à traiter par ailleurs, pas dans l'issue).
- **RG-24 (qualification)** Un échec est **instable** si la même suite, relancée une fois sur le même commit, passe ; il est **réel** s'il persiste à la relance ou si le test visé est modifié par le dernier commit de l'issue. Seul l'échec réel déclenche `suite … echec` (RG-22).
- **RG-25 (garde)** Les étapes `cloturer`, `fait` et `suite` suivent la garde actuelle : une erreur de `statuts.sh` qui vise l'issue ou son besoin, ou un avis bloquant (RG-01), remet les fichiers à l'identique, sans commit. Refus avant toute écriture sur `main`, sur HEAD détachée, sur arbre sale ; `develop` n'est permise qu'à l'étape `fait` (Q-01).
- **RG-26 (arguments)** L'identifiant d'issue est comparé à une liste blanche (trois chiffres, tiret, deux chiffres, comme `lancer-suite.sh`) ; le nom du test, le motif et toute valeur lue (journal, fichier d'issue) sont des données : neutralisés, jamais évalués, jamais utilisés comme option, motif ou chemin.

### 2.4 F-51 : dashboard, limite, documentation
- **RG-30 (limite de travail en cours)** Une nouvelle clé `WIP_LIMIT_ISSUES_IN_TEST` (défaut 1, 0 à 999, 0 = sans limite, valeur refusée : code 64, comme les trois clés existantes) limite la colonne `En test` : au-delà, avis A19 `colonne issues En test : <n> issues pour une limite de 1`. `scripts/config-factory.sh` la liste. Une suite complète à la fois reste garantie par le verrou de `lancer-suite.sh`, que ce PRD ne change pas.
- **RG-31 (dashboard)** Le dashboard crée la colonne `En test` entre `En revue` et `Fait`, y range les issues dont le statut effectif est `En test`, l'inclut dans la carte d'un besoin (`<f>/<n> Fait · <k> En test · …`, D-12) et dans le motif « à vérifier » selon RG-17 ; aucun code propre au dashboard ne nomme le statut (il vient de la table). Le dashboard n'affiche pas l'état de la suite (F-49).
- **RG-32 (documentation)** Mis à jour par les issues : `factory/README.md` (catalogue : A20, textes de RG-13, clé de RG-30, définitions de `En test` et `Fait`), `factory/skills/deliver/SKILL.md` et son annexe `apres-fusion.md` (étape 5 : `cloturer` écrit `En test` ; après la fusion et la suite : `fait` ; règle de relance de RG-23, règle de F-47), `AGENTS.md` (liste des étapes de `consigner.sh`, séquence d'un besoin, définition de `Fait`), `docs/issues/_template.md` (liste des statuts), l'en-tête de `statuts.sh` et de `consigner.sh`.
- **RG-33 (version)** `factory/VERSION` passe à la version mineure suivante (1.37.0), avec une entrée de `factory/CHANGELOG.md` et de `factory/UPGRADE.md` (changement de comportement : `Fait` est écrit après la fusion ; les issues déjà `Fait` ne bougent pas ; clé `WIP_LIMIT_ISSUES_IN_TEST`).

## 3. Modèle de données (point de vue métier)
Issue : `statut` ∈ {`À faire`, `En cours`, `En revue`, `En test`, `Fait`, `Abandonnée`} ; `revue`, `commits` et la ligne `FIN-ISSUE OK <id>` sont écrits au passage à `En test` et ne changent plus ; les Notes reçoivent, à `En test`, des lignes de relance et d'échec réel, et, à `Fait`, la ligne `SUITE OK avant fusion`. Besoin : statuts inchangés (RG-17). Aucun nouveau champ d'en-tête.

## 4. Messages
- Nouveau : `AVIS A20 issue <id> : Fait alors que la branche n'est pas fusionnée dans develop`.
- Modifié : A01 à A06 prennent le statut de l'issue en tête (RG-13), identiques pour `Fait`. E10 : la liste « attendus » contient `En test`. E07 et A12 : RG-17.
- Sorties de `consigner.sh` : `CONSIGNE <id> cloturer : En test (…)`, `CONSIGNE <id> fait : Fait (…)`, `CONSIGNE <id> suite : <statut> (…)` ; refus : `CONSIGNATION ECHEC : <raison>` (avis bloquants : RG-01).
- Les valeurs lues sont neutralisées (contrôles retirés, 120 caractères au plus) comme tout message.

## 5. Cas limites
- Issue `En test` dont la branche est supprimée avant `fait` : refus (fusion non lisible) ; issue déjà `Fait` : `fait` refusé (statut).
- Deux issues `En test` en même temps : A19 (RG-30) ; leurs suites tournent l'une après l'autre (verrou de `lancer-suite.sh`).
- Suite `en cours` ou `interrompue` ou journal absent au moment de `fait` : refus (RG-21).
- `develop` absente : `fait` refusé (fusion non vérifiable), A13 existant.
- Fusion d'une branche dont le statut local est `En test` : `develop` porte `En test` jusqu'à l'étape `fait` ; le contrôle des besoins (E07, E08) le dit (`l'issue <id> n'est ni Fait ni Abandonnée`).
- Un fichier de revue d'avant F-01 (sans ligne `VERDICT:`) reste lu comme aujourd'hui (dernière ligne `APPROUVÉ`).
- Avis bloquant visant une issue dont le fichier est illisible (E14) : l'issue n'est pas contrôlée, E14 arrête déjà l'étape.

## 6. Critères d'acceptation

Pour tous : dépôt de test minimal (un `backlog.md`, des issues, `develop`), `statuts.sh` doublé par un script de test quand l'avis visé ne peut pas naître d'un état réel ; aucun service externe.

### F-47 (issue 028-01)
- **CA-01** Given `statuts.sh` qui émet `AVIS A03 issue <id> : …` après l'écriture de la clôture When `consigner.sh cloturer` s'exécute Then sortie `CONSIGNATION ECHEC : AVIS A03 issue <id> : …`, code 1, fichiers d'issue et de revue identiques à l'état d'avant, aucun commit.
- **CA-02** Given le même cas pour `AVIS A04` When la clôture s'exécute Then même refus.
- **CA-03** Given le même cas pour `AVIS A05` When la clôture s'exécute Then même refus.
- **CA-04** Given le même cas pour `AVIS A16` When la clôture s'exécute Then même refus ; given A16 visant une issue `En revue` When `consigner.sh en-revue` ou `revue` s'exécute Then l'étape n'est pas arrêtée (RG-03).
- **CA-05** Given `AVIS A18`, `AVIS A19`, `AVIS A06`, ou `AVIS A03` visant une autre issue When la clôture s'exécute Then elle réussit (un commit, `CONSIGNE …`) ; les avis ne sont pas recopiés comme refus.
- **CA-06** Given un dépôt de test où l'avis A03, A04, A05 ou A16 vise une issue `Fait` When le test du dépôt (RG-04) s'exécute Then il échoue en nommant l'issue et le code ; given les mêmes avis visant des issues `En revue`, Then il passe ; given aucun, Then il passe.

### F-51, statuts (issue 028-02)
- **CA-07** Given la table When `statuts.sh --table` s'exécute Then les statuts d'une issue sont dans l'ordre `À faire`, `En cours`, `En revue`, `En test`, `Fait`, `Abandonnée (hors cycle)` et les transitions sont celles de RG-12 (aucune `En revue -> Fait`).
- **CA-08** Given une issue `En test` avec champ revue vide, fichier de revue non APPROUVÉ, sans ligne `FIN-ISSUE OK`, sans commit When `statuts.sh` s'exécute Then `AVIS A01`, `A03`, `A04`, `A05` avec le texte de RG-13 (`En test …`) ; given une issue `En test` complète Then aucun avis de preuve.
- **CA-09** Given une issue `Fait` sans preuve When `statuts.sh` s'exécute Then les lignes A01 à A06 sont identiques octet pour octet à celles d'avant ce besoin.
- **CA-10** Given une issue `En revue` sans fichier de revue When `statuts.sh` s'exécute Then `AVIS A07` seulement (aucun A01 à A06).
- **CA-11** Given une issue `Fait`, sa branche retenue non fusionnée dans `develop` When `statuts.sh` s'exécute Then `AVIS A20 issue <id> : Fait alors que la branche n'est pas fusionnée dans develop` ; given la branche fusionnée, ou supprimée, ou `develop` absente (A13), Then aucun A20 ; given aucune issue `Fait` à branche retenue, Then aucun appel Git de plus.
- **CA-12** Given une issue `En test` sans branche retenue, puis avec le champ `branche:` vide When `statuts.sh` s'exécute Then `AVIS A08 issue <id> : En test sans branche retenue`, puis `AVIS A17 issue <id> : En test sans champ branche renseigné`.
- **CA-13** Given un besoin `En cours` dont toutes les issues sont `En test` ou `Fait` (au moins une `En test`) When `statuts.sh` s'exécute Then `ERREUR E07 besoin <id> : statut En cours en retard : toutes les issues sont En test ou Fait (attendu : En revue)` ; given un besoin `En revue` avec une issue `En cours` Then `AVIS A12 …` ; given aucune issue `En test`, Then les textes sont ceux d'avant (RG-17).
- **CA-14** Given un besoin `Fait` dont une issue est `En test` When `statuts.sh` s'exécute Then `ERREUR E08 besoin <id> : statut Fait non justifié : l'issue <id> n'est ni Fait ni Abandonnée`.
- **CA-15** Given un dépôt sans issue `En test` et dont les issues `Fait` sont fusionnées ou sans branche When on compare avant / après Then la sortie de `statuts.sh` (stdout, stderr, code) et celle du dashboard (hors horodatage) sont identiques octet pour octet ; les tests existants des PRD 003, 004, 013, 016 passent sans modification de ligne, à l'exception des cas qui énumèrent les statuts ou affichent `--table` (RG-18).
- **CS-03** Given un statut `en test`, `En  test`, `En test;rm -rf` ou `En test` suivi d'un caractère de contrôle When `statuts.sh` s'exécute Then `ERREUR E10` (statut inconnu, valeur neutralisée), aucune correction automatique (D-23), aucune ligne de sortie forgée.

### F-51, consigner et `fait` (issue 028-03)
- **CA-16** Given une issue `En revue` dont la revue est APPROUVÉE et la sortie de fin-issue valide When `consigner.sh cloturer` s'exécute Then un commit `docs: issue <id> en test` écrit `En test`, `revue:`, `commits:` et la ligne `FIN-ISSUE OK` ; dernière ligne `CONSIGNE <id> cloturer : En test (<sha>)` ; le statut `Fait` n'est jamais écrit.
- **CA-17** Given chacune des préconditions actuelles qui manque (ligne `FIN-ISSUE OK`, revue non APPROUVÉE, BLOQUANT ouvert, statut autre que `En revue`, arbre sale, `develop`, HEAD détachée) When `cloturer` s'exécute Then le refus d'avant ce besoin, sans écriture ; et given les avis de F-47 (CA-01 à CA-04) Then ils continuent d'arrêter l'étape.
- **CA-18** Given une issue `En test`, sa branche fusionnée dans `develop`, la suite avec l'historique verte pour le dernier commit de sa branche When `consigner.sh fait <issue>` s'exécute Then `Fait` est écrit, la ligne `SUITE OK avant fusion <commit>` est ajoutée aux Notes, un seul commit ne contient que le fichier d'issue, sortie `CONSIGNE <id> fait : Fait (<sha>)`.
- **CA-19** Given une issue `En test` dont la branche n'est pas fusionnée dans `develop`, ou `develop` absente, ou la branche supprimée When `fait` s'exécute Then `CONSIGNATION ECHEC : …` (raison : branche non fusionnée / fusion non vérifiable), code 1, rien d'écrit.
- **CA-20** Given une suite en cours, en échec, interrompue, absente, ou verte pour un autre commit que celui de tête de la branche When `fait` s'exécute Then refus, rien d'écrit.
- **CA-21** Given une issue `En revue`, `Fait`, `Abandonnée` ou `En cours` When `fait` s'exécute Then refus ; given un besoin dont toutes les issues sont `Fait` Then `fait` ne modifie pas `backlog.md` et n'écrit jamais `Fait` pour le besoin.
- **CS-04** Given un identifiant d'issue hostile (`../x`, `--help`, `001-01;touch x`, 10 000 caractères) When `fait`, `suite` ou `cloturer` s'exécutent Then code 64 ou refus, rien d'écrit, aucune commande lancée.

### F-51, échec réel et relance (issue 028-04)
- **CA-22** Given une issue `En test` When `consigner.sh suite <issue> echec <motif>` s'exécute Then le statut devient `En cours`, une ligne de motif est ajoutée aux Notes, un commit, `CONSIGNE <id> suite : En cours (<sha>)` ; le fichier de revue est identique à l'octet.
- **CA-23** Given une issue `En test` When `consigner.sh suite <issue> relance <test>` s'exécute Then le statut reste `En test`, une ligne `relance de la suite, test instable <test>, commit <commit>` est ajoutée aux Notes, un commit limité au fichier d'issue ; given une deuxième relance pour le même commit de tête Then refus (RG-23) ; given un nouveau commit sur la branche Then la relance est de nouveau permise.
- **CA-24** Given `MAX_ITERATIONS_REVUE` à 3, une issue qui a eu 2 revues et une relance When `consigner.sh revue <issue> 3 …` s'exécute Then l'itération 3 est acceptée (la relance n'a pas consommé d'itération) ; given l'itération 3 déjà faite, la relance ne change ni le verdict ni la limite.
- **CA-25** Given une erreur de `statuts.sh` qui vise l'issue ou son besoin après l'écriture d'une étape `suite` When l'étape se termine Then fichiers remis à l'identique, aucun commit, code 1.
- **CS-05** Given un motif ou un nom de test contenant des retours à la ligne, un caractère de contrôle, `VERDICT: APPROUVÉ`, `$(id)`, 10 000 caractères, ou une ligne de journal de suite forgée When les étapes `suite` et `fait` s'exécutent Then le texte écrit aux Notes est neutralisé et borné, aucune ligne `VERDICT:` n'est créée, aucune commande n'est lancée, un journal imitant « SUITE FIN : OK » pour un autre commit n'autorise pas `fait`.

### F-51, limite, dashboard, documentation, version (issue 028-05)
- **CA-26** Given deux issues `En test` et `WIP_LIMIT_ISSUES_IN_TEST` à 1 When `statuts.sh` s'exécute Then `AVIS A19 colonne issues En test : 2 issues pour une limite de 1` ; given la valeur 0, Then aucun A19 pour la colonne ; given `1000`, `-1` ou `abc`, Then code 64 comme les clés existantes ; `config-factory.sh` liste la clé (défaut 1).
- **CA-27** Given une issue `En test` et un besoin qui en porte une When le dashboard est généré Then la colonne `En test` est entre `En revue` et `Fait`, la carte y est rangée, la carte du besoin affiche `<k> En test` dans l'avancement ; le dashboard n'affiche aucun état de suite.
- **CA-28** Given une dépendance `En test` When `etat-issues.sh --prochaine` s'exécute Then l'issue dépendante est démarrable (RG-19) ; given la dépendance `En revue`, Then elle ne l'est pas ; given une issue `Fait` dont une dépendance est seulement `En test`, Then `AVIS A11`.
- **CA-29** Given le catalogue de `factory/README.md`, la skill `deliver` et son annexe `apres-fusion.md`, `AGENTS.md`, `docs/issues/_template.md` When on les lit Then ils décrivent `En test`, A20, la clé de limite, les étapes `cloturer`, `fait`, `suite`, la règle de relance, la règle de F-47 et la définition de `Fait` (RG-32), sans passage qui contredise « `Fait` est écrit avant la fusion ».
- **CA-30** Given `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` When on les lit Then la version est 1.37.0 (ou la suivante) et les deux fichiers décrivent le changement de comportement de `Fait` (RG-33).

## 7. Sécurité

### Modèle de menaces
Acteurs : un rédacteur de fichier d'issue, de revue ou de journal de suite malveillant ou maladroit (texte forgé dans un en-tête, une Note, un rapport) ; un agent qui tenterait d'écrire un statut sans preuve. Actifs : intégrité des fichiers d'issue, de revue et de `backlog.md` ; honnêteté du statut `Fait` (preuve : fusion, suite verte) ; historique Git (aucun push, aucune réécriture). Entrées : identifiant d'issue, motif, nom de test, contenu des fichiers lus (issue, revue, journal), sortie de `statuts.sh`. Aucun réseau, aucun secret, aucun utilisateur applicatif.

### OWASP
- **A01** non applicable (outil local sans utilisateurs) ; chaque étape n'écrit que les fichiers de l'issue visée (jamais `backlog.md` pour `fait` et `suite`). Moindre privilège : `fait` est la seule étape permise sur `develop` (Q-01) et refuse partout ailleurs.
- **A03 Injection** : applicable. Identifiants en liste blanche ; motif, nom de test, valeurs lues (journal, revue, Notes) sont des données : jamais évalués, jamais motifs ni options, neutralisés avant message ou écriture ; une ligne de journal n'est reconnue que si elle est exactement la dernière ligne attendue, jamais recopiée (CS-04, CS-05). Un texte forgé qui imite une ligne `AVIS …` dans une Note ne crée ni ne supprime un refus : seule la sortie de `statuts.sh` est lue (CS-01, CS-02).
- **A04 Insecure Design** : les preuves de `En test` et `Fait` sont des règles validées à l'écriture et relues par `statuts.sh` ; `Fait` exige fusion et suite verte lues dans Git et dans le journal, jamais déclarées ; aucune transition hors de la table ; la relance est bornée (une par commit) pour qu'un test instable ne masque pas un défaut réel.
- **A05** : valeur de la clé de limite validée (0 à 999, sinon code 64) ; messages sans chemin interne.
- **A08** : table des statuts lue comme donnée, jamais sourcée ; aucune désérialisation.
- **A09** : les refus et relances laissent une trace dans les Notes de l'issue et dans les commits (relance, échec réel, preuve de suite).
- **A02, A06, A07, A10** : non applicables (aucun secret, aucune dépendance ajoutée, aucune authentification, aucune requête sortante).

### Validation des champs
`issue` : trois chiffres, tiret, deux chiffres (liste blanche, comme `lancer-suite.sh`) ; `motif` et `nom du test` : texte quelconque, contrôles retirés, 300 caractères au plus par ligne, une ligne ; `statut` lu : comparé en texte littéral à la table (casse comprise, D-23) ; `WIP_LIMIT_ISSUES_IN_TEST` : entier de 0 à 999.

### Critères de sécurité
- **CS-01** Given un refus d'étape (CA-01 à CA-04) dont le texte de l'avis contient un chemin de revue avec contrôles, retours à la ligne ou 10 000 caractères When la sortie est lue Then la ligne `CONSIGNATION ECHEC` ne contient aucun caractère de contrôle, la valeur est bornée à 120 caractères, le nombre de lignes de sortie est celui attendu.
- **CS-02** Given une Note d'issue qui contient `AVIS A03 issue <id> : …` ou `ERREUR E08 …` en début de ligne When une étape à preuves s'exécute alors que `statuts.sh` n'émet aucun avis bloquant Then l'étape réussit ; given un avis bloquant réel Then elle est refusée quoi que disent les Notes.

## 8. Découpage prévisible (à valider par l'utilisateur après les réponses)
Chaque CA et chaque CS figure dans exactement une issue ; au plus 10 critères par issue.
- **028-01** (sans dépendance) : F-47, RG-01 à RG-05 ; CA-01 à CA-06, CS-01, CS-02 (8 critères).
- **028-02** (sans dépendance) : table, `statuts.sh`, RG-10 à RG-15, RG-17 (lecture des besoins), RG-18 ; CA-07 à CA-15, CS-03 (10 critères).
- **028-03** (dépend de 028-01 et 028-02) : `cloturer` vers `En test`, étape `fait`, RG-20, RG-21, RG-25, RG-26 ; CA-16 à CA-21, CS-04 (7 critères).
- **028-04** (dépend de 028-03) : `suite … echec` et `relance`, RG-22 à RG-24 ; CA-22 à CA-25, CS-05 (5 critères).
- **028-05** (dépend de 028-02 ; 028-04 pour les textes de la skill) : RG-16, RG-19, RG-30 à RG-33 ; CA-26 à CA-30 (5 critères).
Les critères CA-01 à CA-04 de 028-01 s'écrivent sur la clôture actuelle ; 028-03 les conserve sur la clôture vers `En test` et sur `fait` (CA-17).
Seams de test : tests de scripts dans `factory/scripts/tests/` (`statuts.sh`, `consigner.sh`, `dashboard.sh`, `config-factory.sh`, `etat-issues.sh`), dépôts jetables et `statuts.sh` doublé pour les avis qui ne naissent pas d'un état réel ; journal de suite simulé par un fichier de journal de test (aucune suite réelle lancée) ; test du dépôt de RG-04 dans la suite de la factory ; comparaison avant / après de CA-09 et CA-15 par fichiers de référence construits sur la version précédente.

## 9. Réponses du cadrage
- **Q-01** (qui écrit `Fait`) : tranchée par l'utilisateur le 2026-12-08 : l'étape `scripts/consigner.sh fait <issue>`, lancée sur `develop` juste après la fusion (RG-21).
- **Q-09** (lien avec F-49) : tranchée par l'utilisateur : F-49 reste un besoin indépendant ; sa ligne du backlog est amendée (« la carte d'une issue, y compris `En test`, affiche l'état de la suite »).
- **Q-02 à Q-08 et Q-10** : recommandation du rédacteur retenue (2026-12-08), appliquée dans les règles et critères ci-dessus ; l'utilisateur les revoit à la validation.
