# PRD 031 : lecteurs uniques du backlog et des en-têtes d'issue, suite complète sur la carte d'issue

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Deux constats sur le dashboard (`scripts/dashboard.sh`).
1. Il lit `backlog.md` et les en-têtes des issues par ses propres lecteurs (un script awk pour le backlog, un appel par champ et par issue pour les en-têtes), alors que `statuts.sh` et `consigner.sh` passent par les bibliothèques communes. Les deux familles de lecteurs n'appliquent pas les mêmes refus : un fichier d'issue qui est un lien symbolique ou qui dépasse 1 Mio est refusé (E14) par `statuts.sh` mais lu par le dashboard ; un octet NUL ou un séparateur interne ne sont pas traités pareil.
2. Quand une suite de tests complète tourne (ou vient de finir) pour une issue, le dashboard ne le montre pas : on voit l'issue En revue sans savoir si la suite avec historique est lancée, passée ou tombée (constat du 2026-12-05 : une issue est passée Fait alors que la suite avec historique n'avait pas passé).

**Ce que ce besoin change**
1. (F-46) **Un seul lecteur du backlog et un seul lecteur des en-têtes d'issue** : le dashboard cesse d'avoir les siens et passe par les bibliothèques communes, qui appliquent partout les mêmes refus (lien symbolique, taille), la même coupe au NUL et la même neutralisation des séparateurs internes. Les tableaux internes de lecture groupée ne sont plus lus directement par les scripts : des accesseurs les cachent.
2. (F-46) **Aucun comportement visible ne change**, sauf les refus alignés : sur un dépôt sans fichier refusé, sans NUL ni séparateur interne, la page du dashboard, la sortie de `statuts.sh` et celles de `consigner.sh` sont identiques octet pour octet à celles d'avant.
3. (F-49) **La carte d'une issue dit où en est la suite complète** : « suite en cours depuis 12 min », ou le résultat de la dernière (verte, en échec, interrompue), lu par `scripts/lancer-suite.sh etat` (seul lecteur de l'état des suites). **Aucun nouveau statut d'issue** : le cycle reste À faire, En cours, En revue, Fait ; les colonnes, les comptes, l'âge et les limites ne changent pas.

**Hors de ce besoin** : tout changement de la table des statuts (`factory/scripts/statuts.table`) ; lancer, arrêter ou relancer une suite depuis le dashboard (il ne fait jamais que lire) ; le statut `En test` (F-51, PRD 028, voir Q-11) ; une couleur ou une variable de palette nouvelle (PRD 017) ; les autres scripts qui lisent encore l'en-tête par `issue_champ` (Q-03).

**Points à ne pas manquer**
- Un fichier d'issue refusé n'est jamais ouvert : ce que le dashboard en montre est une décision à prendre (Q-01, Q-02).
- Le résultat d'une suite est celui du **dernier commit** du dossier de l'issue : une suite lancée sur un commit antérieur n'est pas montrée (Q-08).
- Ce PRD ne décide ni de l'ordre avec le PRD 023 (qui touche aussi le dashboard) ni des points ouverts de la section 8.

Besoins : F-46 et F-49 (`backlog.md`, P2). Décisions : D-139 (un seul lecteur ; l'unification de `dashboard.sh` est F-46 ; tout nouveau script lit par `lib-besoins.sh` / `lib-issues.sh`), D-125 (verrou et journal des suites), D-86 (la session fusionne ; sans effet ici). Le « produit » est la factory (scripts bash) : les scripts, les codes de sortie, les textes de la page et les lignes de `lancer-suite.sh` sont ici des contrats ; aucune autre structure de code n'est décrite, sauf l'exigence d'accesseurs que F-46 énonce (RG-09). Contraintes : bash 3.2 de macOS et bash 5, aucune dépendance ajoutée. Pas d'ADR : D-139 est la décision structurante déjà prise (Q-13).

## 1. Contexte et besoin

### Acteurs
- **Utilisateur** : lit le dashboard pour piloter (issues En cours, En revue, suites en cours).
- **Session** : lance les suites (`lancer-suite.sh lancer …`), lit `statuts.sh` et le dashboard.
- **Developer, spec-writer, relecteurs** : n'utilisent pas ces sorties comme preuve (le dashboard est un indicateur).

### Existant (observé dans le dépôt au 2026-12-08)
- **Lecteur du backlog du dashboard** : `besoins_backlog` (awk, `dashboard.sh`) lit le seul tableau de la section « Besoins fonctionnels », colonnes repérées par leur nom (ID, Besoin, Priorité, Statut, PRD, Décisions, Dépend de), positions historiques si l'en-tête manque ou si Statut et PRD manquent (le tableau est alors lu quand même), description = colonne Décisions ou, à défaut, la dernière sauf « Dépend de ». `besoins_lire` (`lib-besoins.sh`, lecteur de `statuts.sh` et de `consigner.sh`) lit le **premier** tableau qui a les colonnes ID, Statut et PRD, sans « Besoin » ni « Priorité » ; sans tel tableau : `N` (E02). Les deux coupent la cellule de la même façon (`\|` littéral, 0x1E et 0x1F remplacés par U+FFFD) et partagent la lecture de « Dépend de ». `besoins_lire` coupe la ligne au NUL ; le dashboard non.
- **Lecteur d'en-tête du dashboard** : `issues_dossier` appelle `issue_champ` (id, titre, statut, besoin, branche), `issue_liste` (dépendances), `issue_objectif` et d'autres lecteurs, un processus par champ et par issue. `issues_en_tetes_charger` (`lib-issues.sh`, lecteur de `statuts.sh`, `consigner.sh` et des preuves) lit en un seul passage, pour toutes les issues : id, statut, besoin, prd, branche, revue, `depend_de`, `commits`, la ligne `FIN-ISSUE OK`, la mention « Abandonnée » ; il **refuse** avant ouverture un lien symbolique, un fichier illisible ou de plus de 1 Mio (`fichier_motif_refus`), coupe au NUL, remplace 0x1E et 0x1F par 0x01 dans les valeurs. Il ne lit ni le titre ni l'objectif, que la carte affiche.
- **Refus affichés aujourd'hui** : `statuts.sh` signale E14 (`fichier d'issue illisible (<motif>)`) pour un tel fichier et ne le contrôle pas ; la section « Contrôle des statuts » du dashboard reprend ce message ; la carte de l'issue est pourtant produite, avec les valeurs lues dans le fichier suivi (lien symbolique) ou lu en entier (gros fichier).
- **Tableaux de lecture groupée** : plusieurs scripts (`statuts.sh`, `consigner.sh`, `lib-preuves.sh`) lisent directement les tableaux internes de `lib-issues.sh` (valeurs d'en-tête, indicateurs de refus) : c'est ce que F-46 appelle « tableaux `ent_*` cachés derrière des accesseurs ».
- **`lancer-suite.sh`** (PRD 021, issue 021-01) : `etat <type> <cible>` (type `fin-issue`, `avant-fusion`, `docs` ou `develop` ; cible = `NNN-NN` pour une issue) lit l'état pour le **HEAD du dossier de la cible** : lecture seule, sans verrou pris, une ligne sur la sortie standard et un code de sortie. Lignes et codes :

| Cas | Ligne (sortie standard) | Code |
|---|---|---|
| suite en cours (verrou vivant de même type, cible et commit) | `SUITE EN COURS : <type> <cible> sur <sha>, lancée le <date> ; journal : <chemin>` | 3 |
| dernière suite terminée OK | `SUITE TERMINÉE : <type> <cible> sur <sha> : OK ; journal : <chemin>` | 0 |
| dernière suite en échec | `SUITE TERMINÉE : <type> <cible> sur <sha> : ECHEC (code <n>) ; journal : <chemin>` | 1 |
| journal sans ligne de fin exacte et aucune suite en cours | `SUITE TERMINÉE : <type> <cible> sur <sha> : ECHEC (interrompue) ; journal : <chemin>` | 1 |
| aucune suite pour ce commit | `SUITE : aucune pour <type> <cible> sur <sha>` | 4 |
| dossier de la cible introuvable, emplacement du journal non sûr | `SUITE REFUSÉE : <motif>` | 1 |

  `<date>` est l'heure locale, forme `AAAA-MM-JJTHH:MM:SS`, sans fuseau. Le journal est dans le dossier de la cible, non versionné ; le verrou est unique par dépôt (une suite à la fois).
- **Carte d'une issue** : identifiant, titre, marqueurs (prochaine, bloquée, empilée), âge, objectif, besoin, dépendances, mention de rattachement, dernier commit de la branche, signal du worktree (fichiers non commités, activité). La durée d'activité s'écrit `moins d'1 min`, `<m> min` ou `<h> h <mm>`.
- **Coûts** : la génération fait au plus un appel Git pour l'âge des cartes (PRD 016, RG-26) et lit les worktrees en un appel ; `controle_statuts` appelle `statuts.sh` et ne montre rien d'autre que ses lignes validées, la section disant « Contrôle indisponible » sinon.
- `lancer-suite.sh` n'apparaît pas dans la liste des commandes d'`AGENTS.md` (observé) ; un fichier `scripts/lancer-suite.sh` n'existe pas à la racine de ce dossier de travail, le script est dans `factory/scripts/` (les commandes `scripts/…` d'`AGENTS.md` désignent la même racine après installation).

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **lecteur d'en-tête** = la lecture groupée des en-têtes d'issue (`issues_en_tetes_charger` et ses accesseurs) ; **lecteur du backlog** = la lecture des tableaux de `backlog.md` de `lib-besoins.sh` ; **fichier refusé** = fichier d'issue ou `backlog.md` qui est un lien symbolique, illisible, ou de plus de 1 Mio (`FICHIER_OCTETS_MAX`) ; **état de suite** = le couple (ligne, code) rendu par `lancer-suite.sh etat <type> <issue>`.

### 2.1 Un seul lecteur d'en-tête d'issue (F-46, D-139)
- **RG-01 (champs)** Tout ce que le dashboard lit dans l'en-tête d'une issue (identifiant, titre, statut, besoin, branche, dépendances `depend_de`, premier paragraphe de « ## Objectif », date de l'issue) vient du lecteur d'en-tête : aucun lecteur propre au dashboard ne reste. Le titre et l'objectif sont ajoutés au lecteur (il n'en lisait pas) ; ce qu'il lit déjà ne change pas.
- **RG-02 (un passage)** Les en-têtes de toutes les issues sont lus en un seul passage par génération de la page, quel que soit leur nombre : le nombre de processus lancés pour lire les en-têtes ne dépend pas du nombre d'issues.
- **RG-03 (refus alignés)** Un fichier d'issue refusé n'est jamais ouvert par le dashboard, comme par `statuts.sh` (même motif : `lien symbolique`, `lecture impossible`, `plus de 1 Mio`) ; un en-tête non fermé (ligne `---` absente) ne donne aucune valeur. Ce que la page montre d'un tel fichier : ; lecture retenue : aucune carte (le fichier reste signalé E14 dans « Contrôle des statuts »), les autres issues sont inchangées, le script rend 0.
- **RG-04 (NUL, séparateurs, neutralisation)** Dans un fichier d'issue, un octet NUL coupe la ligne à cet octet ; les séparateurs internes 0x1E et 0x1F d'une valeur sont remplacés (pas de champ décalé, pas de valeur qui en sépare une autre) ; ces valeurs sont ensuite échappées en HTML comme aujourd'hui. Aucune troncature nouvelle : un titre de plus de 120 caractères est affiché en entier, comme aujourd'hui. Le remplacement d'un séparateur donne le même caractère de remplacement dans la page quel que soit le lecteur (celui du lecteur d'en-tête).
- **RG-05 (espaces)** Une valeur scalaire est lue comme le lecteur d'en-tête la lit aujourd'hui pour `statuts.sh` (guillemets de bord retirés, puis espaces de bord retirés par le contrôle) : un statut `" Fait "` entre guillemets est la valeur `Fait` pour les deux scripts ; lecture retenue : alignement sur `statuts.sh`.

### 2.2 Un seul lecteur du backlog (F-46, D-139)
- **RG-06 (champs)** Tout ce que le dashboard lit dans `backlog.md` (identifiant, libellé, priorité, statut, PRD, décisions ou description, dépendances et leur statut) vient du lecteur du backlog : `besoins_backlog` disparaît du dashboard. Le libellé et la priorité sont ajoutés au lecteur (il ne lisait ni l'un ni l'autre).
- **RG-07 (même tolérance)** Le dashboard garde sa lecture actuelle : section « Besoins fonctionnels » seule, positions historiques si l'en-tête manque, tableau lu même sans colonne Statut ou PRD, description = « Décisions » ou la dernière colonne hors « Dépend de », un nom de colonne repris lu dans sa dernière colonne (« Dépend de » : la première). Cette tolérance est une option du lecteur du backlog ; la lecture de `statuts.sh` et de `consigner.sh` (premier tableau ayant ID, Statut et PRD ; E02 sinon) ne change pas ; lecture retenue : tolérance du dashboard conservée.
- **RG-08 (refus du backlog)** `backlog.md` refusé (lien symbolique, illisible, plus de 1 Mio) n'est jamais ouvert ; comme `consigner.sh` (`backlog.md illisible (<motif>)`). Le NUL coupe la ligne (le dashboard ne coupait pas) ; 0x1E et 0x1F d'une cellule sont remplacés comme aujourd'hui. Ce que la page montre : ; lecture retenue : la section « Besoins » dit `Backlog illisible (<motif>)` à la place des colonnes et le script rend 0.
- **RG-09 (accesseurs)** Aucun script n'a un accès direct aux tableaux internes de lecture groupée des bibliothèques (valeurs d'en-tête, indicateurs de refus, besoins) : `statuts.sh`, `consigner.sh`, `lib-preuves.sh`, le dashboard et les bibliothèques entre elles passent par des fonctions d'accès (par indice d'issue ou de besoin, ou par identifiant). Un contrôle automatique (lecture du texte des scripts) échoue à la première lecture directe d'un tableau interne hors de la bibliothèque qui le remplit.
- **RG-10 (inchangés)** `statuts.sh` (stdout, stderr, code), `consigner.sh` (commits, fichiers écrits, sortie), `etat-issues.sh`, `fin-issue.sh`, `couverture-prd.sh`, `criteres-sans-test.sh` et `demarrer-issue.sh` : aucune modification de comportement (les cas existants le prouvent, sans modification de leurs lignes).

### 2.3 Aucun comportement visible changé (F-46)
- **RG-11 (octet pour octet)** Sur un dépôt dont aucun fichier d'issue n'est refusé, aucun fichier ne contient d'octet NUL, de 0x1E ni de 0x1F dans un en-tête ou une cellule lue, et dont aucune valeur n'est entre guillemets avec espaces intérieurs (RG-05), la page produite (hors horodatage « Généré le … »), la sortie de `statuts.sh`, les fichiers et la sortie de `consigner.sh` sont identiques octet pour octet à ceux d'avant. Les cas de tests existants des PRD 003, 004, 011, 013, 016, 017 et 023 passent sans modification de leurs lignes, aux exceptions que listent les critères (CA-05, Q-01, Q-02).
- **RG-12 (coût)** La génération ne fait aucun appel à Git de plus et ne dure pas plus longtemps qu'avant, sur 300 issues et 200 besoins (mesure comme le cas de volume du PRD 016) ; le nombre de processus lancés pour lire les en-têtes ne croît pas avec le nombre d'issues (RG-02).
- **RG-13 (lecture seule)** Les lecteurs n'écrivent rien : le dashboard n'écrit que son fichier de sortie (PRD 016, RG-25).

### 2.4 Suite complète sur la carte d'issue (F-49)
- **RG-14 (source)** L'état d'une suite est lu uniquement par `lancer-suite.sh etat <type> <issue>` (seul lecteur du verrou et du journal, D-139) : le dashboard n'ouvre jamais un journal ni le verrou, n'appelle jamais `lancer`, ne prend aucun verrou. Pour chaque carte concernée il interroge `fin-issue` puis `avant-fusion` (les deux seuls types qui ont une issue pour cible).
- **RG-15 (cartes concernées)** Une carte d'issue porte la ligne de suite si l'issue a un worktree sur sa branche retenue (le signal du worktree est présent, PRD 003) et si son statut effectif n'est pas `Abandonnée` ; lecture retenue : cette règle (elle suit la présence d'un dossier de travail, quel que soit le statut du cycle, `En test` éventuel de F-51 compris, Q-11). Une issue sans worktree n'interroge pas le script.
- **RG-16 (identifiant)** L'identifiant passé au script est l'identifiant de l'issue lu dans son en-tête, **seulement** s'il a la forme `NNN-NN` (trois chiffres, un tiret, deux chiffres) ; sinon le script n'est pas appelé pour cette carte. Aucun autre argument que `etat`, le type et cet identifiant.
- **RG-17 (en cours)** État code 3 : la carte affiche `suite en cours (<type>) depuis <durée>`. `<durée>` = maintenant moins `<date>`, au format de durée du dashboard (`moins d'1 min`, `<m> min`, `<h> h <mm>`) ; une date illisible ou postérieure à maintenant (horloge en avance) : `moins d'1 min` pour une date postérieure, et pas de ` depuis <durée>` pour une date illisible (`suite en cours (<type>)`).
- **RG-18 (terminée)** État code 0 : `dernière suite (<type>) : verte`. Code 1 avec `ECHEC (code <n>)` : `dernière suite (<type>) : en échec (code <n>)`. Code 1 avec `ECHEC (interrompue)` : `dernière suite (<type>) : interrompue`. `<type>` = `fin-issue` ou `avant-fusion`, lu dans la ligne et vérifié contre ces deux valeurs.
- **RG-19 (aucune, refus)** Code 4 (aucune suite pour ce commit), `SUITE REFUSÉE` (code 1), type ou cible différents de ceux demandés, ligne qui n'a pas exactement une des formes du tableau, code et ligne incohérents (par exemple code 0 avec une ligne `EN COURS`), script absent ou non exécutable, sortie d'erreur : aucune ligne de suite sur la carte, la page est produite, code 0 ; aucun message d'erreur, aucun chemin.
- **RG-20 (deux types)** Si `fin-issue` et `avant-fusion` ont chacun un état pour le même commit, la carte porte les deux lignes (une par type) ; lecture retenue : une ligne par type, `avant-fusion` après `fin-issue`.
- **RG-21 (commit)** L'état est celui du HEAD du dossier de l'issue (sémantique du script) : la suite d'un commit antérieur n'est pas montrée ; lecture retenue : rien.
- **RG-22 (aucun nouveau statut)** Aucun statut d'issue ni de besoin n'est ajouté ; la table des statuts, les colonnes du kanban, les comptes, l'âge des cartes, les limites, l'avancement des besoins et la prochaine issue prête sont ceux d'avant ; la ligne de suite ne modifie le statut effectif d'aucune issue.
- **RG-23 (place et forme)** La ligne de suite est un détail de la carte (`<span class="detail">`), après la ligne du dernier commit et avant le signal du worktree ; texte échappé en HTML ; aucune variable de palette ni couleur nouvelle (PRD 017 : 23 variables par palette, inchangées). Aucune suite pour aucune carte : la page est identique octet pour octet à celle d'avant ce besoin (hors horodatage).
- **RG-24 (rafraîchissement)** L'état est lu à chaque génération (donc à chaque tour de `--boucle`) ; la page ne reste à jour que si la boucle tourne, comme le reste.
- **RG-25 (coût)** Au plus deux appels de `lancer-suite.sh etat` par carte concernée et par génération, aucun autre appel hors ceux-là ; aucune écriture, aucun verrou, aucune mise en attente (le script rend la main aussitôt).
- **RG-26 (suites sans issue)** Les suites de type `docs` et `develop` n'ont pas de carte d'issue : le dashboard ne les montre pas ; lecture retenue : rien.
- **RG-27 (documentation et version)** Mis à jour par les issues : en-tête de `scripts/dashboard.sh` (lecteurs uniques, refus, ligne de suite), `factory/README.md` (section du dashboard : refus alignés, ligne de suite, textes exacts), `AGENTS.md` (ligne de `dashboard.sh`, et celle de `lancer-suite.sh` absente de la liste des commandes), la skill `deliver` si une phrase devient fausse, entrée de `factory/CHANGELOG.md` et de `factory/UPGRADE.md` (aucune migration de données ; **changement de comportement** des refus alignés, Q-01 et Q-02), version suivante libre à la livraison, fixée dans la dernière issue.

## 3. Modèle de données (point de vue métier)
- **Fichier refusé** : (chemin, motif ∈ {lien symbolique, lecture impossible, plus de 1 Mio}) ; jamais ouvert.
- **Besoin lu** : identifiant, libellé, priorité, statut, PRD, description, dépendances (identifiant et statut de leur ligne) ; un statut d'un besoin n'est jamais recopié.
- **Issue lue** : identifiant, titre, statut local, besoin, branche déclarée, dépendances, objectif, date.
- **État de suite d'une issue** : (type ∈ {fin-issue, avant-fusion}, état ∈ {en cours depuis une date, verte, en échec avec un code, interrompue, aucune}) pour le HEAD de son dossier.

## 4. Contrats externes et messages

### 4.1 Textes de la carte d'issue (nouveaux ; échappés en HTML)
| Cas | Texte |
|---|---|
| suite en cours | `suite en cours (<type>) depuis <durée>` (sans `depuis <durée>` si la date est illisible) |
| terminée OK | `dernière suite (<type>) : verte` |
| en échec | `dernière suite (<type>) : en échec (code <n>)` (`<n>` : entier de 0 à 255 lu dans la ligne) |
| interrompue | `dernière suite (<type>) : interrompue` |
`<type>` : `fin-issue` ou `avant-fusion`. `<durée>` : `moins d'1 min`, `<m> min` ou `<h> h <mm>` (format existant du dashboard).

### 4.2 Commande appelée
`lancer-suite.sh etat fin-issue <issue>` et `lancer-suite.sh etat avant-fusion <issue>`, sortie standard et code lus, sortie d'erreur jetée, entrée standard fermée. Lignes et codes : tableau de la section 1.

### 4.3 Refus affichés
Provisoire (Q-01, Q-02) : fichier d'issue refusé : aucune carte, E14 dans « Contrôle des statuts » (inchangé) ; backlog refusé : `Backlog illisible (<motif>)` dans la section « Besoins ». `<motif>` ∈ {`lien symbolique`, `lecture impossible`, `plus de 1 Mio`}.

### 4.4 Inchangés
Options, codes de sortie (0, 1, 64), clés de configuration, section « Contrôle des statuts » (lignes de `statuts.sh`), thèmes, palettes, bandeau des agents, section « Pilotage », signal des worktrees.

## 5. Cas limites
- Issue À faire sans worktree : aucune ligne de suite, aucun appel du script.
- Issue Fait fusionnée dont le worktree a été nettoyé : aucune ligne de suite.
- Suite en cours pour une issue A : la carte de l'issue B ne porte rien (le script ne répond « en cours » que pour le type, la cible et le commit du verrou) ; l'état de B est celui de son journal.
- Verrou dont le processus n'existe plus : le script rend `ECHEC (interrompue)` ; la carte dit `interrompue`.
- Heure locale sans fuseau dans `<date>` : au changement d'heure, la durée peut être fausse d'une heure ; risque accepté (indicateur, pas une preuve).
- Dossier de l'issue non propre : `etat` ne l'exige pas (seul `lancer` le fait) ; la carte montre l'état du commit.
- Plusieurs worktrees ou branche ambiguë pour une issue : le script refuse (`dossier de travail introuvable`) ; rien sur la carte.
- Titre ou objectif contenant NUL, 0x1E, 0x1F, retour chariot, `<script>` : coupé au NUL, séparateurs remplacés, échappé en HTML (RG-04).
- Fichier d'issue de 1 Mio exactement : lu ; de 1 Mio plus un octet : refusé (frontière du lecteur existant).
- `backlog.md` sans tableau « Besoins fonctionnels » : aucune carte de besoin, comme aujourd'hui.
- Fichier d'issue modifié pendant la lecture groupée : un enregistrement incohérent ne produit aucune valeur hors des champs lus (pas de décalage).
- Une issue dont l'identifiant n'a pas la forme `NNN-NN` mais qui a un worktree : pas d'appel du script (RG-16), pas de ligne.

## 6. Critères d'acceptation

Pour tous les critères : un dépôt de test minimal (un `backlog.md`, des issues, `develop`, éventuellement des worktrees), aucun service externe ; l'état de suite est doublé par une copie de `lancer-suite.sh` qui rend les lignes et codes du tableau de la section 1 (aucune suite réelle, aucun journal réel dans les cas qui l'allument).

### Lecteur unique des en-têtes d'issue (F-46)
- **CA-01** Given un dépôt de référence sans fichier refusé ni octet particulier et une page produite par la version précédente (fichier de référence) When le dashboard est généré avec la même date d'horloge Then la page est identique octet pour octet hors la ligne « Généré le … » ; et les sorties de `statuts.sh` sur ce dépôt sont identiques.
- **CA-02** Given une issue dont le fichier est un lien symbolique vers un autre fichier d'issue lisible When le dashboard est généré Then le fichier cible n'est pas ouvert via le lien, aucun champ du lien n'apparaît sur une carte (comportement de RG-03, Q-01), la section « Contrôle des statuts » porte `ERREUR E14 … fichier d'issue illisible (lien symbolique)` et les autres issues sont inchangées.
- **CA-03** Given une issue de plus de 1 Mio et une de 1 Mio exactement When le dashboard est généré Then la première est refusée comme en CA-02 (`plus de 1 Mio`), la seconde a sa carte comme d'habitude.
- **CA-04** Given une issue dont le titre contient un octet NUL (`A<NUL>B`), 0x1E, 0x1F et un caractère de contrôle When le dashboard est généré Then le titre est coupé au NUL, les séparateurs sont remplacés, aucun autre champ de la carte ni d'une autre carte n'est décalé, et le reste de la page est celui d'avant.
- **CA-05** Given une issue dont le statut est `" Fait "` (guillemets, espaces intérieurs) When le dashboard est généré Then sa carte est dans la colonne `Fait` comme `statuts.sh` la lit (lecture retenue) ; c'est la seule différence de page admise par RG-11 pour une valeur de ce type.

### Lecteur unique du backlog, accesseurs, non-régression (F-46)
- **CA-06** Given un dépôt de référence (besoins de tous les statuts, dépendances, cellule avec `\|`, colonnes permutées, tableau sans colonne Statut ni PRD, tableau sans ligne de séparation) When le dashboard est généré avec chaque variante Then la section « Besoins » est identique octet pour octet à celle d'avant (cartes, libellés, priorités, statuts, PRD, descriptions, lignes « dépend de »).
- **CA-07** Given `backlog.md` lien symbolique, puis de plus de 1 Mio, puis illisible When le dashboard est généré Then le fichier n'est pas ouvert via le lien, la section « Besoins » dit `Backlog illisible (<motif>)` (lecture retenue, Q-02), la section « Issues » est produite, le code est 0 et `statuts.sh` rend ses lignes habituelles.
- **CA-08** Given un backlog dont une cellule contient un octet NUL, 0x1E et 0x1F When le dashboard est généré Then la ligne est coupée au NUL, les séparateurs sont remplacés par U+FFFD, aucune carte n'est décalée.
- **CA-09** Given le dépôt livré When un contrôle lit le texte des scripts (`factory/scripts/*.sh`, hors tests) Then aucune lecture directe d'un tableau interne de lecture groupée n'a lieu hors de la bibliothèque qui le remplit, et le contrôle échoue sur une copie où un script en lit un (garde vérifiée par mutation).
- **CA-10** Given les cas existants de `statuts.sh`, `consigner.sh`, `etat-issues.sh`, `fin-issue.sh` et du dashboard When la suite de tests s'exécute Then ils passent sans modification de leurs lignes (aux exceptions de RG-11) et les sorties, fichiers et commits comparés à ceux d'avant sont identiques octet pour octet.
- **CA-11** Given le dépôt livré When on lit l'en-tête de `scripts/dashboard.sh`, `factory/README.md`, `AGENTS.md`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` Then ils décrivent les lecteurs uniques, les refus alignés (changement de comportement), la ligne de `lancer-suite.sh` dans la liste des commandes et la version (RG-27).

### Suite complète sur la carte d'issue (F-49)
- **CA-12** Given une issue avec worktree dont l'état de `avant-fusion` est `SUITE EN COURS : avant-fusion 031-01 sur abc1234, lancée le <date d'il y a 12 minutes> ; journal : …` (code 3) When le dashboard est généré Then sa carte porte exactement `suite en cours (avant-fusion) depuis 12 min`, dans la colonne où son statut la met.
- **CA-13** Given une issue avec worktree dont l'état de `fin-issue` est `SUITE TERMINÉE : … : OK ; journal : …` (code 0) When le dashboard est généré Then sa carte porte `dernière suite (fin-issue) : verte`.
- **CA-14** Given les états `ECHEC (code 7)` et `ECHEC (code 0)` (code 1) When le dashboard est généré Then les cartes portent `dernière suite (fin-issue) : en échec (code 7)` et `… (code 0)`.
- **CA-15** Given l'état `ECHEC (interrompue)` (code 1) When le dashboard est généré Then la carte porte `dernière suite (fin-issue) : interrompue`.
- **CA-16** Given une issue avec worktree dont l'état est `SUITE : aucune pour …` (code 4), une autre dont il est `SUITE REFUSÉE : dossier de travail introuvable (…)` (code 1), une issue sans worktree (le double compte ses appels) When le dashboard est généré Then aucune des trois cartes ne porte de ligne de suite, aucune erreur n'est écrite, le code est 0, et le double n'a pas été appelé pour l'issue sans worktree.
- **CA-17** Given des issues dans chacun des statuts du cycle, des états de suite variés et une suite en cours When le dashboard est généré Then la table des statuts est inchangée (aucun nouveau statut), les colonnes et leurs titres, les comptes, l'âge, les limites, l'avancement des besoins et la prochaine issue prête sont identiques à ceux d'une génération sans état de suite.
- **CA-18** Given deux états (`fin-issue` verte, `avant-fusion` en cours) pour la même issue (Q-07, lecture retenue) When le dashboard est généré Then la carte porte les deux lignes, `fin-issue` d'abord.

### Robustesse, coût, documentation (F-49)
- **CA-19** Given un dépôt où aucune issue n'a d'état de suite (le double ne rend que le code 4, ou le script est absent, non exécutable ou termine par un signal) When le dashboard est généré Then la page est identique octet pour octet à celle d'avant ce besoin hors horodatage, le code est 0 et rien n'est écrit sur la sortie d'erreur.
- **CA-20** Given des dates `lancée le` postérieure d'une heure à maintenant, d'il y a 30 secondes, 59 minutes, 61 minutes et 2 h 05, illisible (`2026-13-45T99:99:99`) When le dashboard est généré Then les textes sont `moins d'1 min`, `moins d'1 min`, `59 min`, `1 h 01`, `2 h 05` et `suite en cours (<type>)` sans durée.
- **CA-21** Given le dépôt livré When on lit l'en-tête de `scripts/dashboard.sh`, `factory/README.md`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` Then ils décrivent la ligne de suite (textes exacts de 4.1, source, cartes concernées, aucune écriture) et la version est supérieure à toute version déjà livrée.

## 7. Sécurité

### Modèle de menaces
- **Actifs** : intégrité de ce que l'utilisateur lit pour piloter (un « verte » forgé laisserait croire qu'une suite a passé) ; disponibilité du dashboard (boucle sans surveillance) ; le poste (aucune exécution déclenchée par une valeur lue) ; confidentialité des fichiers hors dépôt (un lien symbolique ne doit pas révéler un fichier).
- **Acteurs** : un rédacteur d'issue ou de backlog (PR, collaborateur, agent) qui forge un en-tête ou une cellule ; un journal de suite ou une sortie de `lancer-suite.sh` forgé ; un nom de branche ou un fichier remplacé par un lien symbolique.
- **Points d'entrée** : en-têtes d'issue et `backlog.md` (données non fiables) ; la sortie standard et le code de `lancer-suite.sh etat` ; l'identifiant d'issue transmis au script.

### OWASP
- **A01 Contrôle d'accès / traversée** : un lien symbolique n'est jamais suivi (issue ni backlog, RG-03, RG-08) ; le dashboard n'ouvre ni journal, ni verrou, ni chemin tiré d'une valeur lue ; le chemin du journal que le script écrit sur sa sortie n'est jamais recopié dans la page.
- **A02, A06, A07, A10** : non applicables (aucun secret, aucune dépendance, aucune identité, aucune requête sortante).
- **A03 Injection** : valeurs d'en-tête, cellules, sortie de `lancer-suite.sh` : jamais évaluées, jamais motif ni option, jamais passées à un shell ; échappement HTML de tout texte écrit ; classes et couleurs d'une liste fixe ; le seul argument variable passé au script est l'identifiant `NNN-NN` validé (RG-16) ; la sortie est lue contre une liste blanche de formes (RG-19) et seul le nombre du code d'échec (entier) et le type (deux valeurs) en sont recopiés.
- **A04 Conception** : échec fermé (un refus du script, une sortie inattendue n'affiche rien, jamais un « verte » par défaut) ; le résultat ne vaut que pour le HEAD du dossier ; aucun statut recopié ; la ligne est un indicateur, la décision reste à `fin-issue.sh` et à la session ; coût borné (RG-12, RG-25).
- **A05 Configuration** : messages de refus fixes, sans chemin interne ; aucune clé nouvelle.
- **A08 Intégrité** : aucune désérialisation ; un journal ou un verrou forgé est lu par le script contre une liste blanche (D-125), le dashboard ne fait que relire sa ligne validée ; un `lancer-suite.sh` remplacé dans le dépôt est exécuté (même confiance que `statuts.sh`, appelé de la même façon) : risque accepté.
- **A09 Journalisation** : aucun journal ajouté ; sortie d'erreur du script jetée.
- **Disponibilité (A04/A05)** : au plus deux appels de `etat` par carte à worktree ; un script qui ne rend pas la main ralentit la génération (pas de délai d'attente portable en bash 3.2) : risque résiduel accepté, `etat` étant en lecture seule et immédiat.

### Validation des entrées
| Entrée | Règle | Refus |
|---|---|---|
| Fichier d'issue, `backlog.md` | régulier, lisible, 1 Mio au plus, ni lien symbolique ni fichier spécial | jamais ouvert, motif fixe |
| Octet NUL, 0x1E, 0x1F | NUL coupe la ligne ; 0x1E et 0x1F remplacés | valeur tronquée ou remplacée |
| Identifiant d'issue transmis au script | `NNN-NN` (3 chiffres, tiret, 2 chiffres) | script non appelé |
| Type de suite | `fin-issue` ou `avant-fusion` | ligne ignorée |
| Ligne de `lancer-suite.sh etat` | une des formes du tableau, cible et type demandés, code cohérent | aucune ligne sur la carte |
| Code d'échec lu | entier de 0 à 255 | aucune ligne |
| Date `lancée le` | `AAAA-MM-JJTHH:MM:SS` valide | durée omise |

### Critères d'acceptation de sécurité
- **CS-01** Given des titres, objectifs, identifiants, besoins et branches d'issue valant `<img src=x onerror=alert(1)>`, `"><script>alert(1)</script>`, `&amp;'`, `$(touch marque)`, `touch marque`, `x" class="signal`, un retour chariot, ESC, 0x1E, 0x1F, un NUL et une ligne de 1 Mio When le dashboard est généré Then aucune balise ni attribut issu d'une valeur n'apparaît brut, les cinq caractères sont échappés, aucune classe ni couleur ne vient d'une valeur, le fichier `marque` n'existe pas, et la génération réussit (code 0).
- **CS-02** Given les mêmes valeurs dans les cellules d'un `backlog.md` (identifiant, libellé, priorité, statut, PRD, décisions, dépendances) When le dashboard est généré Then mêmes résultats qu'en CS-01 (échappement partout, rien exécuté, aucune carte décalée).
- **CS-03** Given une issue et un `backlog.md` qui sont des liens symboliques vers un fichier hors dépôt contenant un texte marqueur When le dashboard est généré Then le texte marqueur n'apparaît nulle part dans la page ni sur la sortie d'erreur.
- **CS-04** Given 300 issues, 200 besoins et un dépôt de référence When on mesure la génération avant et après ce besoin Then la durée n'est pas plus longue (au plus 1,1 fois, mesurée et consignée par le test), le nombre d'appels Git est le même, et le nombre de processus lancés pour lire les en-têtes est le même avec 30 issues et avec 300.
- **CS-05** Given un double de `lancer-suite.sh` dont la sortie est forgée : `<img onerror=x>` dans le type, deux lignes dont une `SUITE TERMINÉE … : OK`, un retour chariot, une ligne de 1 Mio, un code d'échec `99999999999`, un type `docs`, une cible d'une autre issue, un code 0 avec la forme `EN COURS`, un nom de chemin de journal hostile When le dashboard est généré Then la page ne contient aucun de ces textes, aucune ligne de suite n'est écrite pour une sortie hors liste blanche, le chemin du journal n'apparaît jamais, et le code est 0.
- **CS-06** Given des issues dont l'identifiant vaut `-x`, `../001-01`, `001-01;touch marque`, `001-01 `, `0001-01`, `001-1`, `００１-０１` (chiffres larges) et un identifiant vide, avec un worktree sur leur branche When le dashboard est généré Then le double n'est jamais appelé avec un de ces identifiants, `marque` n'existe pas, les cartes n'ont pas de ligne de suite.
- **CS-07** Given une génération avec un journal et un verrou réels présents dans le dépôt de test When on compare les fichiers du dépôt avant et après Then rien n'a changé (ni `.factory/suites/`, ni le verrou, ni `backlog.md`, ni une issue), seul le fichier de sortie est écrit, et le double n'a été appelé qu'avec `etat` (jamais `lancer` ni `executer`), au plus deux fois par carte à worktree.

## 8. QUESTIONS (à poser à l'utilisateur)
Décisions du 2026-12-08 : Q-11 tranchée par l'utilisateur (F-49 reste indépendant de F-51 ; la carte d'une issue, y compris `En test`, affiche la suite) ; toutes les autres retiennent la recommandation, appliquée dans le texte ci-dessus (revue par l'utilisateur à la validation du PRD).

| Q | Besoin | Question | Options | Recommandation |
|---|---|---|---|---|
| Q-01 | F-46 | Un fichier d'issue refusé (lien symbolique, plus de 1 Mio, illisible) : que montre le dashboard ? (aujourd'hui sa carte est produite avec les valeurs lues) | (a) aucune carte, E14 déjà visible dans « Contrôle des statuts » ; (b) une carte minimale dans la colonne « (autre) » (`fichier d'issue illisible (<motif>)`, nom du fichier) ; (c) comme (a) avec une ligne de compte dans la section « Issues » | (a) : c'est le « refus » de `statuts.sh` (fichier non contrôlé) ; seul changement visible, à écrire dans UPGRADE |
| Q-02 | F-46 | `backlog.md` refusé (lien symbolique, plus de 1 Mio, illisible) : que montre le dashboard ? | (a) `Backlog illisible (<motif>)` à la place des colonnes de besoins ; (b) section « Besoins » vide sans texte ; (c) la génération échoue (code 1, aucune page écrite) | (a) : un échec (c) arrêterait la boucle de pilotage pour un fichier que `statuts.sh` signale déjà |
| Q-03 | F-46 | Périmètre : seulement `dashboard.sh`, ou aussi les scripts qui lisent encore l'en-tête par `issue_champ` (`etat-issues.sh`, `couverture-prd.sh`, `criteres-sans-test.sh`, `demarrer-issue.sh`, `fin-issue.sh`, titre de `consigner.sh`) ? | (a) `dashboard.sh` seul (la lettre de F-46 et de D-139) ; (b) tous les scripts de `factory/scripts/` ; (c) (a), puis (b) dans un besoin à part | (c) : (b) changerait le refus de plusieurs scripts à la fois |
| Q-04 | F-46 | Un statut `" Fait "` (guillemets autour d'espaces) : le dashboard le lit aujourd'hui `" Fait "` (colonne « (autre) »), `statuts.sh` le lit `Fait`. | (a) aligner le dashboard sur `statuts.sh` (colonne `Fait`) ; (b) garder l'ancienne lecture du dashboard | (a) : c'est l'objet de F-46 (une seule lecture) ; exception unique à l'identité octet pour octet (CA-05) |
| Q-05 | F-46 | Le lecteur du backlog du dashboard est plus tolérant (tableau sans colonne Statut ou PRD, positions historiques, section « Besoins fonctionnels » seule) que celui de `statuts.sh` (premier tableau ID, Statut, PRD ; E02 sinon). | (a) garder les deux tolérances comme deux modes d'un même lecteur (aucun changement visible) ; (b) aligner le dashboard sur `statuts.sh` (un tableau sans Statut ou PRD ne s'affiche plus) ; (c) aligner `statuts.sh` sur le dashboard (nouvelle tolérance, E02 change) | (a) : « aucun comportement visible changé » |
| Q-06 | F-49 | Quelles cartes portent la ligne de suite ? | (a) toute issue qui a un worktree sur sa branche retenue, hors Abandonnée (suit le dossier de travail, pas le statut) ; (b) seulement En cours et En revue ; (c) toutes les cartes sauf À faire et Abandonnée (même sans worktree, le script répond « introuvable ») | (a) : la plainte d'origine est une issue passée Fait sans suite passée ; (a) borne le coût et couvre `En test` si F-51 le crée |
| Q-07 | F-49 | Les types `fin-issue` et `avant-fusion` ont chacun un état pour le même commit (`avant-fusion` rejoue `fin-issue`). | (a) deux lignes, une par type ; (b) une seule ligne : celle de `avant-fusion` si elle existe, sinon `fin-issue` ; (c) la plus récente des deux (le script ne rend pas de date de fin : non réalisable sans lire le journal) | (b) : `avant-fusion` couvre `fin-issue` ; une ligne de moins par carte. Le texte provisoire (RG-20, CA-18) est (a) pour ne pas deviner |
| Q-08 | F-49 | La dernière suite connue est celle d'un commit antérieur (le HEAD de l'issue a avancé depuis). | (a) rien (sémantique du script : « aucune pour ce commit ») ; (b) la montrer avec `sur <sha court>` (nécessite de lire un journal ou d'ajouter une commande à `lancer-suite.sh`) | (a) : un résultat sur un autre commit n'est pas un résultat pour celui-ci |
| Q-09 | F-49 | Les suites `docs` et `develop` (sans issue) sont invisibles, alors qu'une suite en cours bloque toute autre suite (une à la fois). | (a) rien, hors besoin (F-49 parle de la carte d'une issue) ; (b) une ligne dans le bandeau de la page : `suite en cours : <type> <cible> depuis <durée>` (appel de `etat` sans argument) | (a) ; (b) en besoin à part si le blocage gêne |
| Q-10 | F-49 | `lancer-suite.sh` absent, non exécutable ou en échec : le dashboard se tait-il ? | (a) silence sur les cartes, comme pour une absence de suite ; (b) une mention unique en bas (« état des suites indisponible ») comme « Contrôle indisponible » ; (c) comme (a) en étant plus fort : une ligne de la section « Pilotage » | (a) : indistinguable d'« aucune suite » sur la carte, mais la génération ne dépend pas du script ; (b) à ajouter si l'indistinction gêne |
| Q-11 | F-49 / F-51 | F-51 (PRD 028, en cours de rédaction) pourrait ajouter un statut `En test` à l'issue ; F-49 dit « aucun nouveau statut » et F-51 mentionne un doublon avec F-49. Ce PRD ne décide rien. | (a) F-49 reste indépendant : la ligne suit le worktree (Q-06 a), `En test` s'affiche dans sa colonne sans effet sur 031 ; (b) F-49 est absorbé par F-51 ; (c) F-51 réutilise la ligne de suite de F-49 comme preuve de sortie de `En test` (dépendance de 028 vers 031) | (a) ; à confirmer à la validation du PRD 028 |
| Q-12 | F-46 / F-49 | Ordre avec le PRD 023 (issue 023-03 : carte du besoin, avancement, liste de besoins : touche le même code du dashboard) et le PRD 028. | (a) 031 après 023-03 (et après 028 s'il touche le dashboard) ; (b) 031 d'abord, 023-03 adapte ses cas | (a) : F-46 déplace la lecture des besoins par issue que 023 enrichit |
| Q-13 | F-46 | Faut-il un ADR pour « un seul lecteur par module et des accesseurs » ? | (a) non : D-139 est la décision, le contrôle de CA-09 la fait respecter ; (b) ADR `proposé` avant tout code | (a) |

## 9. Découpage prévisible (indicatif, à valider par l'utilisateur après les réponses)
Chaque critère CA/CS (CA-01 à CA-21, CS-01 à CS-07) figure dans exactement une issue ; aucune ne dépasse 10 critères.

| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 031-01 | Lecteur unique des en-têtes d'issue dans le dashboard : champs (titre, objectif ajoutés au lecteur), un passage, refus alignés, NUL, séparateurs, espaces | CA-01, CA-02, CA-03, CA-04, CA-05, CS-01, CS-03 | 023-03 (Q-12) |
| 031-02 | Lecteur unique du backlog (libellé, priorité, tolérance en option), refus du backlog, accesseurs et contrôle, non-régression de `statuts.sh` et `consigner.sh`, coût, documentation de F-46 | CA-06, CA-07, CA-08, CA-09, CA-10, CA-11, CS-02, CS-04 | 031-01 |
| 031-03 | Ligne de suite sur la carte : en cours, verte, échec, interrompue, aucune, cartes concernées, aucun nouveau statut, deux types | CA-12, CA-13, CA-14, CA-15, CA-16, CA-17, CA-18, CS-05 | 031-02 |
| 031-04 | Robustesse (script absent, sortie inattendue), durées, identifiants hostiles, lecture seule et coût, documentation et version de F-49 | CA-19, CA-20, CA-21, CS-06, CS-07 | 031-03 |

Seams de test : tests de scripts dans `factory/scripts/tests/dashboard.sh` (dépôts jetables, comme les cas existants), `statuts.sh` et `consigner.sh` pour la non-régression ; page de référence (`golden/`) construite sur la version précédente (comme CA-25 du PRD 023) ; double de `lancer-suite.sh` placé dans le dépôt de test (aucune suite réelle) ; mesure CS-04 comme le cas de volume du PRD 016 (CS-04) ; contrôle de CA-09 par lecture du texte des scripts, avec mutation.

## QUESTIONS : Q-01 à Q-13 (section 8)
