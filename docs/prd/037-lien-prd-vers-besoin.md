# PRD 037 : chaque PRD nomme le besoin qu'il spécifie, et `statuts.sh` contrôle le lien du besoin vers son PRD

besoin: F-16

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Le lien entre un besoin et son PRD n'existe aujourd'hui que dans un sens : la colonne « PRD » de `backlog.md` (besoin vers PRD). Un PRD ne dit pas, dans sa tête, quel besoin il spécifie : il faut chercher son numéro dans le backlog, et rien ne détecte un besoin cité qui n'existe pas, ou une colonne « PRD » qui désigne un fichier consacré à un autre besoin. Les numéros de PRD et de besoin sont indépendants (le PRD 007 spécifie F-06) et ne sont pas renumérotés. Au 2026-12-11, 38 PRD (001 à 036, 038 et 039) n'ont aucune ligne `besoin:` ; seul le PRD 037 en porte une.

**Ce que ce besoin change** (F-16)
1. **Une ligne de tête dans chaque PRD** : `besoin: F-xx`, dans les 10 premières lignes du fichier. Un PRD qui spécifie plusieurs besoins porte une liste : `besoin: [F-24, F-26]` (même forme que le champ `besoin:` d'une issue, PRD 023). Aujourd'hui 7 PRD nomment plusieurs besoins (013, 016, 028, 029, 030, 031, 032).
2. **Trois avis nouveaux** de `scripts/statuts.sh`, jamais une erreur (le contrôle de fusion ne refuse que les nouvelles erreurs : un PRD hors liste ne bloque aucune fusion) :
   - **A20** : un PRD n'a pas de ligne `besoin:` exploitable (absente, vide, plus de 64 identifiants, fichier illisible) ;
   - **A21** : un PRD nomme un besoin qui n'existe pas au backlog ;
   - **A22** : un besoin dont la colonne « PRD » liste un PRD qui ne le nomme pas.
3. **Rattrapage** de tous les PRD sans ligne de tête (38 au 2026-12-11) dans une issue à part qui ne change que des lignes de tête de PRD ; le PRD 037 porte déjà la ligne, et les PRD à venir la portent dès leur rédaction.
4. **Sûr** : la ligne, comme le backlog, est une donnée non fiable (jamais évaluée, neutralisée dans les messages, échappée dans le dashboard) ; le contrôle reste en lecture seule, sans appel Git de plus, à coût borné.

**Hors de ce besoin** : modifier `backlog.md` (propriété de l'utilisateur : le contrôle ne corrige rien, et la colonne « PRD » de F-16 est remplie par lui) ; renuméroter un PRD ou un besoin ; le sens inverse « un PRD nomme un besoin dont la colonne ne le liste pas » (écarté par l'utilisateur, Q-02, pas d'avis A23) ; le champ `prd:` des issues et l'avis A14 (inchangés) ; une carte de besoin ou de PRD au dashboard autre que la section « Contrôle des statuts » existante ; réécrire la prose « Besoin : F-xx (`backlog.md`, …) » que beaucoup de PRD portent plus bas (elle reste, la nouvelle ligne est distincte).

**Points à ne pas manquer**
- La clé est `besoin:` en minuscules, collée au début de la ligne, deux-points collés au mot : la prose existante `Besoin : F-01 (...)` (majuscule, espace avant les deux-points) n'est pas la ligne de tête et n'est pas lue.
- Un PRD sans ligne donne A20 seul : A22 n'est émis que si la ligne existe et ne nomme pas le besoin (pas de double signalement).
- Après le rattrapage, le dépôt courant ne doit produire aucun A20, A21 ni A22 (prouvé par un critère).
- Entre la livraison du contrôle (037-02) et celle du rattrapage (037-03), `statuts.sh` signale un A20 par PRD sans ligne (38 au 2026-12-11) : c'est attendu, ce sont des avis.

Besoin : F-16 (`backlog.md`, P3, demandé par l'utilisateur le 2026-11-19 ; dépend de F-15, PRD 011). Décisions : voir section 8 (numérotation D-xx à faire par la session). Le « produit » est la factory (scripts bash 3.2 et 5, Markdown, aucune dépendance) : les noms de script, la clé `besoin:`, les codes A20 à A22 et leurs textes sont ici des contrats ; aucune structure de code n'est décrite. Pas d'ADR : aucune décision structurante. Préalables livrés : PRD 004 (statuts, catalogue, tri, neutralisation, lecture seule), PRD 011 (dépendances entre besoins, lecture du backlog par nom de colonne, borne de 64 identifiants), PRD 023 (forme liste d'un champ `besoin:`), PRD 031 (lecteurs uniques : le contrôle lit le backlog et les PRD par les lecteurs communs de la factory, sans second lecteur).

## 1. Contexte et besoin

### Acteurs
- **Utilisateur** : tient `backlog.md` (colonne « PRD »), valide les PRD, lit le dashboard.
- **Spec-writer** : écrit la ligne `besoin:` dans chaque nouveau PRD (son prompt le lui dit).
- **Session orchestrateur** : lance `scripts/statuts.sh` à chaque changement de statut ; copie le PRD dans le dépôt ; fait le rattrapage via l'issue 037-03.
- **Contrôle de fusion** : refuse seulement une fusion qui ajoute une erreur de statut (PRD 018) ; les avis ne comptent pas.

### Existant observé (dépôt `develop`, 2026-12-09, version 1.39.0)
- `scripts/statuts.sh` : erreurs E01 à E15, avis A01 à A19 (dernier code utilisé : A19, avis de limite de travail en cours, émis après tous les autres constats). Le catalogue est dans `factory/README.md`. Les trois codes de ce PRD sont donc A20, A21, A22 ; aucun code d'erreur n'est ajouté.
- Le backlog est lu par nom de colonne (`ID`, `Statut`, `PRD`, `Dépend de`, `Décisions`). Les chemins de PRD de la cellule « PRD » sont déjà extraits : suites maximales de caractères `[A-Za-z0-9._/-]` de la forme `docs/prd/<nom>.md`, 64 au plus (PRD 004 RG-04, RG-08). E06 (besoin Spécifié, En cours, En revue ou Fait sans PRD valide) et A14 (PRD d'une issue non listé ou introuvable) existent.
- `docs/prd/` (relevé du 2026-12-11) : 39 fichiers numérotés `001-…` à `039-…` plus `README.md`. Recherche sensible à la casse d'une ligne commençant par `besoin:` : un seul fichier la porte (037) ; les 38 autres sont à rattraper et portent déjà plus bas, en prose, une ligne `Besoin : F-xx (…)` ou `Besoins : …` (forme libre, non contrôlée).
- Lignes du backlog (54 besoins F-01 à F-54) : chaque cellule « PRD » nomme au plus un PRD (aucune ligne n'en nomme plusieurs). Besoins sans PRD : F-03, F-04, F-07, F-10, F-16, F-19, F-21, F-23, F-44. En sens inverse, des PRD sont nommés par plusieurs lignes : 013 (F-24, F-26, F-27, F-28, F-29, F-30, F-31, F-37), 016 (F-33, F-34), 028 (F-47, F-51), 029 (F-25, F-43), 030 (F-22, F-40), 031 (F-46, F-49).
- Écarts actuels entre PRD et colonne (lus dans le backlog et les PRD) : le PRD 024 nomme F-50 alors que la colonne « PRD » de F-50 ne liste que 032 ; le PRD 032 nomme F-50 et F-52 alors que la colonne de F-52 ne liste que 026. Le sens inverse n'étant pas contrôlé (Q-02), ces deux cas ne donnent aucun avis.

### Analyse : tableau du rattrapage (observé)
Valeurs de la ligne `besoin:` à écrire, d'après la ligne `Besoin(s) :` du PRD et la colonne « PRD » du backlog (qui concordent, hors les écarts ci-dessus) :

| PRD | Valeur | PRD | Valeur | PRD | Valeur |
|---|---|---|---|---|---|
| 001 | F-01 | 013 | [F-24, F-26, F-27, F-28, F-29, F-30, F-31, F-37] | 025 | F-18 |
| 002 | F-05 | 014 | F-32 | 026 | F-52 |
| 003 | F-08 | 015 | F-35 | 027 | F-20 |
| 004 | F-09 | 016 | [F-33, F-34] | 028 | [F-47, F-51] |
| 005 | F-12 | 017 | F-36 | 029 | [F-25, F-43] |
| 006 | F-02 | 018 | F-38 | 030 | [F-22, F-40] |
| 007 | F-06 | 019 | F-39 | 031 | [F-46, F-49] |
| 008 | F-11 | 020 | F-41 | 032 | [F-50, F-52] |
| 009 | F-14 | 021 | F-42 | 033 | F-54 |
| 010 | F-13 | 022 | F-45 | 034 | F-53 |
| 011 | F-15 | 023 | F-48 | 035 | F-55 |
| 012 | F-17 | 024 | F-50 | 036 | F-44 |
| | | | | 038 | F-56 |
| | | | | 039 | F-58 |

Le PRD 037 lui-même porte `besoin: F-16` (première ligne après le titre) et n'est pas touché par l'issue de rattrapage. Un PRD ajouté à `docs/prd/` après ce relevé et encore sans ligne de tête au moment du rattrapage la reçoit aussi, avec la valeur lue dans la colonne « PRD » du backlog (RG-15).

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **ligne de tête** = la première ligne, parmi les 10 premières du fichier, qui commence par `besoin:` ; **besoins nommés** = les identifiants qu'elle porte, après lecture (RG-02) ; **PRD examiné** = fichier retenu par RG-04 ; **besoin source** = besoin du backlog contrôlé (identifiant unique, statut connu : mêmes lignes que les autres contrôles de besoin, PRD 011 RG-05).

### 2.1 La ligne de tête
- **RG-01 (forme et place)** La ligne de tête est une ligne qui commence exactement par `besoin:` (minuscules, sans espace ni retrait avant, deux-points collés au mot), n'importe où dans les 10 premières lignes du fichier (titre et lignes vides comprises) (Q-01). Seule la première est lue ; les suivantes sont ignorées sans message. Aucune syntaxe Markdown n'est interprétée (une ligne `besoin:` dans un bloc de code des 10 premières lignes compte comme une ligne de tête). Ne sont pas la ligne de tête : `Besoin :`, `besoin :`, `BESOIN:`, ` besoin:` (retrait), `- besoin:`, ou toute ligne placée après la 10e.
- **RG-02 (valeur)** La valeur est ce qui suit les deux-points, espaces de bord (retour chariot final d'un fichier CRLF compris) retirés. Une valeur qui, ainsi nettoyée, commence par `[` et finit par `]` est une liste (Q-03) : identifiants séparés par des virgules, espaces et guillemets simples ou doubles de bord de chaque élément retirés ; éléments vides ignorés ; identifiant répété gardé à sa première place sans message ; ordre conservé. Toute autre valeur est un scalaire : un identifiant (guillemets de bord retirés). Un scalaire avec virgule (`F-13, F-24`) ou une liste au crochet non fermé (`[F-13, F-24`) est un seul identifiant, inconnu du backlog (A21). Comparaison en texte littéral, casse comprise (`F-1` n'est pas `F-10`, `f-01` n'est pas `F-01`) ; jamais un motif, une option, une expression ni un chemin.
- **RG-03 (limite)** 64 identifiants distincts au plus par ligne : au-delà, les 64 premiers sont examinés et A20 le dit.
- **RG-04 (fichiers examinés)** Sont examinés les fichiers réguliers `docs/prd/<nom>.md` dont `<nom>` commence par trois chiffres et un tiret (`001-…`) et ne contient que `[A-Za-z0-9._-]` ; `README.md`, un autre nom, un fichier d'un sous-dossier ne sont pas examinés et ne donnent aucun avis. Au plus 2 000 fichiers sont examinés (par ordre d'octets du nom) ; au-delà, les suivants sont ignorés sans message. Un dossier `docs/prd/` absent ou sans fichier examiné : aucun avis de ce chef.
- **RG-05 (lecture bornée)** Seuls les 64 premiers Kio d'un PRD et ses 10 premières lignes sont lus (une ligne plus longue que la borne est coupée) ; un lien symbolique n'est pas suivi ; un fichier non lisible n'interrompt pas le contrôle.

### 2.2 Avis A20 : ligne de tête absente ou inexploitable
- **RG-06** Pour chaque PRD examiné, un avis A20, objet `fichier <chemin>`, dans l'un de ces cas : aucune ligne de tête (`ligne « besoin: » absente`) ; ligne de tête dont la liste est vide (`besoin:`, `besoin: []`, `besoin: [ , ]`, `besoin: ""`) (`ligne « besoin: » vide`) ; plus de 64 identifiants (`ligne « besoin: » : plus de 64 identifiants` ; les 64 premiers restent examinés, RG-07 et RG-08) ; fichier qui est un lien symbolique ou qui ne peut pas être lu (`fichier illisible (lien symbolique)` ou `fichier illisible (lecture impossible)` ; son contenu n'est pas lu, aucun A21 ni A22 pour lui).

### 2.3 Avis A21 : le PRD nomme un besoin inconnu
- **RG-07** Pour chaque identifiant nommé par un PRD examiné qui n'est l'identifiant d'aucune ligne du tableau des besoins (quelle que soit la lisibilité ou le statut de la ligne : PRD 011 RG-04), un avis A21, objet `fichier <chemin>`, `besoin « <identifiant> » inconnu du backlog`, un par identifiant inconnu, dans l'ordre de la ligne. Le besoin `Abandonnée` existe. Sans tableau des besoins reconnu (E01, E02) : aucun A21 (rien à comparer).

### 2.4 Avis A22 : la colonne « PRD » d'un besoin liste un PRD qui ne le nomme pas
- **RG-08** Pour chaque besoin source, et pour chaque chemin de sa cellule « PRD » (les 64 premiers, dans l'ordre de la cellule, comme PRD 004 RG-04) qui désigne un PRD examiné (RG-04) dont la ligne de tête est exploitable (non vide, RG-06) : si le besoin n'est pas parmi les besoins nommés (les 64 premiers), un avis A22, objet `besoin <id>`, `PRD <chemin> ne nomme pas ce besoin (ligne « besoin: » : <liste>)`, où `<liste>` est la liste des identifiants nommés (10 au plus, puis `, …`), un avis par chemin distinct (Q-05 : chaque PRD listé doit nommer le besoin). Le statut du besoin n'a pas d'effet (Q-06).
- **RG-09 (pas de double signalement, échec sûr)** Aucun A22 pour : un chemin dont le fichier est absent (E06 ou A14 le disent déjà) ; un chemin hors des fichiers examinés (`README.md`, nom non numéroté) ; un PRD sans ligne de tête exploitable (A20 seul) ; un PRD illisible ; un besoin dont la ligne du backlog est illisible (E03), à identifiant en double (E04) ou à statut inconnu (E05) (une ligne douteuse ne se juge pas). Sans tableau des besoins (E01, E02), aucun A22.
- **RG-09 bis (sens inverse écarté, Q-02)** Un PRD qui nomme un besoin dont la colonne « PRD » ne le liste pas ne donne aucun avis : pas d'avis A23.

### 2.5 Gravité, forme, ordre
- **RG-10 (jamais une erreur)** A20, A21 et A22 sont des avis : code de sortie de `statuts.sh` inchangé (0 s'il n'y a que des avis, 1 s'il y a une erreur, 64 pour un mauvais usage). Le récapitulatif `STATUTS : <e> erreur(s), <a> avis` les compte. Une fusion dans `develop` qui n'ajoute que de tels avis n'est pas refusée par le contrôle de fusion.
- **RG-11 (forme et tri)** Ligne `AVIS A2x <objet> : <texte>`, forme, tri (erreurs puis avis ; objets `besoin` dans l'ordre du tableau, objets `fichier` par ordre d'octets du chemin, A20 avant A21 pour un même fichier, A22 avec les constats de son besoin, dans l'ordre des chemins de la cellule) comme PRD 004 RG-20. A19 reste le dernier constat émis. Les valeurs insérées sont neutralisées (contrôles retirés, 120 caractères au plus, PRD 004 RG-21).
- **RG-12 (dashboard)** La section « Contrôle des statuts » du dashboard reprend les trois avis comme les autres, échappés ; le code de sortie du dashboard ne dépend pas du résultat (PRD 004 RG-26). Aucune autre modification du dashboard.
- **RG-13 (lecture seule, coût)** Le contrôle ne modifie ni `backlog.md`, ni un PRD, ni une issue, ni les refs, l'index, l'arbre de travail ou les worktrees, ne prend aucun verrou d'index, et n'ajoute aucun appel Git. Son coût est borné par le nombre de besoins et de PRD examinés (RG-04, RG-05) et croît linéairement avec eux.
- **RG-14 (rétrocompatibilité)** Sur un dépôt dont le dossier `docs/prd/` est absent ou ne contient aucun PRD examiné, et dont aucune cellule « PRD » ne désigne un PRD examiné, toutes les sorties (`statuts.sh` : stdout, stderr, code ; `dashboard.sh` hors horodatage) sont identiques octet pour octet à celles d'avant. `etat-issues.sh`, `fin-issue.sh`, `couverture-prd.sh` et `criteres-sans-test.sh` ne changent pas (la ligne de tête n'est pas un critère : `couverture-prd.sh` ne la lit pas comme tel).

### 2.6 Rattrapage, documentation, version
- **RG-15 (rattrapage)** Une issue à part ajoute la ligne de tête à tous les PRD examinés de `docs/prd/` qui ne l'ont pas au moment de sa livraison (38 au 2026-12-11 : 001 à 036, 038 et 039), avec les valeurs du tableau de la section 1 (pour un PRD absent du tableau : les besoins dont la colonne « PRD » du backlog le liste), placée sur la troisième ligne du fichier (après le titre et une ligne vide), suivie d'une ligne vide. Seules des lignes sont ajoutées : aucun autre octet d'aucun PRD ne change, aucun autre fichier n'est touché (hors la fiche d'issue de la livraison). Après le rattrapage, `statuts.sh` ne signale aucun A20, A21 ni A22 sur le dépôt.
- **RG-16 (nouveaux PRD)** Le prompt du `spec-writer` (`factory/prompts/spec-writer.md`) dit d'écrire la ligne `besoin:` dans la tête du PRD (titre, ligne vide, ligne `besoin:`) ; le modèle de PRD livré aux projets (`factory/templates/docs/prd/README.md`) et `docs/prd/README.md` décrivent la convention (forme scalaire et liste, place, avis A20 à A22). Le PRD 037 donne l'exemple.
- **RG-17 (documentation)** `factory/README.md` : catalogue (A20, A21, A22 avec leur texte exact de la section 4) et section du contrôle ; l'en-tête de `scripts/statuts.sh` ; les plages de codes citées (`AGENTS.md`, `factory/templates/AGENTS.md`, README : « avis A01 à A19 » devient « A01 à A22 »). Le catalogue du PRD 004 (RG-23) est amendé comme l'ont fait les PRD 005, 007, 011, 016 (amendement répercuté par la session, signalé ici).
- **RG-18 (version)** Version mineure : la suivante libre au moment de la livraison de l'issue 037-04, sans numéro écrit dans ce PRD (la dernière livrée est 1.39.0 ; une autre issue vise 1.40.0, les numéros se tiennent dans l'ordre de livraison) : `factory/VERSION`, `factory/CHANGELOG.md` (le contrôle, les trois avis, le rattrapage, la convention du prompt), `factory/UPGRADE.md` (remplacer `factory/` ; un projet existant voit un A20 par PRD jusqu'à ce qu'il ajoute la ligne de tête ; aucune migration automatique, aucun fichier du projet n'est modifié par la mise à jour). Q-04.

## 3. Modèle de données (point de vue métier)
- **PRD** : chemin `docs/prd/<NNN>-<nom>.md`, **besoins nommés** : 0 à 64 identifiants (liste ordonnée sans doublon), ou « ligne absente » / « ligne vide » / « fichier illisible ».
- **Besoin** (PRD 004) : colonne « PRD » = 0 à 64 chemins ; un besoin nommé par un PRD est *connu* (il est une ligne du tableau) ou *inconnu*.
- **Lien** : un besoin et un PRD sont liés quand la colonne « PRD » du besoin liste le PRD ; le lien est *cohérent* quand le PRD nomme aussi le besoin (seul ce sens est contrôlé). Un PRD peut nommer plusieurs besoins ; un besoin peut lister plusieurs PRD (PRD 004 RG-19).

## 4. Contrats externes et messages
- `scripts/statuts.sh` : options, usage et codes de sortie inchangés ; trois codes de plus. Texte exact (`<…>` = valeur neutralisée) :

| Code | Gravité | Objet | Texte |
|---|---|---|---|
| A20 | avis | `fichier <chemin>` | `ligne « besoin: » absente` \| `ligne « besoin: » vide` \| `ligne « besoin: » : plus de 64 identifiants` \| `fichier illisible (lien symbolique)` \| `fichier illisible (lecture impossible)` |
| A21 | avis | `fichier <chemin>` | `besoin « <identifiant> » inconnu du backlog` |
| A22 | avis | `besoin <id>` | `PRD <chemin> ne nomme pas ce besoin (ligne « besoin: » : <liste>)` |

- Convention d'écriture d'un PRD : `besoin: F-16` ou `besoin: [F-13, F-24]`, en minuscules, au début d'une ligne parmi les 10 premières.
- Sources lues : les 10 premières lignes (64 Kio au plus) des PRD examinés, le tableau des besoins de `backlog.md` (colonnes `ID`, `Statut`, `PRD`), rien d'autre ; aucun appel Git.

## 5. Cas limites
- `besoin: F-16` et `besoin: [F-16]` : équivalents (mêmes sorties).
- Fichier CRLF : `besoin: F-16` suivi d'un retour chariot est lu comme `F-16`.
- Fichier sans fin de ligne finale, fichier vide, fichier de moins de 10 lignes, ligne de 1 Mio sans saut de ligne : pas de crash ; fichier vide ou sans ligne = A20 absente.
- Octet NUL dans la ligne : la ligne est coupée au NUL (comme le backlog) ; les caractères de séparation interne 0x1E et 0x1F ne peuvent pas désigner un besoin (traités comme des identifiants inconnus, A21 avec la valeur neutralisée).
- Un identifiant qui en contient un autre (`F-2` et `F-28`, `F-28 ` et `F-28`) : seul l'identifiant égal octet pour octet à une ligne du backlog est connu.
- Un besoin dont la cellule « PRD » liste un PRD qui le nomme et un autre qui ne le nomme pas : A22 pour le second seulement.
- PRD en double dans la cellule : un seul A22 (chemin répété compté une fois).
- Cellule « PRD » contenant `docs/prd/../etc/x.md`, un chemin absolu, `docs/prd/a/b.md` ou un nom hors liste blanche : aucun chemin retenu (règle de PRD 004 RG-04), donc ni lecture ni A22.
- Un PRD nommé par le backlog dont le nom n'est pas numéroté (`docs/prd/README.md`) : pas examiné, pas de A22.
- Dépôt sans `backlog.md` (E01) ou sans tableau (E02) : seuls des A20 sont émis (la ligne de tête ne dépend pas du backlog) ; ni A21 ni A22.
- Même besoin nommé par deux PRD (024 et 032 pour F-50) : sans effet tant que la colonne du besoin liste les PRD qui doivent le nommer (seul A22 est contrôlé, Q-02).
- Besoin Abandonnée ou À faire avec une colonne « PRD » remplie : contrôlé comme les autres (Q-06).
- Windows (Git Bash) et WSL : `core.autocrlf` peut produire du CRLF (traité) ; la création de liens symboliques peut être impossible : le test de CA-07 se saute avec un message `SAUTÉ`, jamais un échec.

## 6. Critères d'acceptation

Pour tous les critères : dépôt Git jetable (copie des scripts, `git init`, `backlog.md` de fixture, PRD de fixture, `GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM` et `HOME` isolés), aucun service externe, aucun réseau, bash 3.2 et bash 5. Un test porte l'identifiant du critère (`ca01_…`). Dans les fixtures, `F-01` et `F-02` sont des besoins du backlog avec PRD `docs/prd/001-a.md` et `docs/prd/002-b.md`, sauf mention contraire. `<chemin>` = chemin du fichier.

### Ligne de tête et A20 (issue 037-01)
- **CA-01** Given un PRD examiné dont la troisième ligne est `besoin: F-01`, puis `besoin: F-01` en 10e ligne, puis `besoin: "F-01"` et `besoin: F-01` suivi d'un retour chariot When `statuts.sh` s'exécute Then aucun A20 ni A21 pour ce fichier dans les quatre cas ; Given la même ligne en 11e position Then `AVIS A20 fichier <chemin> : ligne « besoin: » absente`.
- **CA-02** Given `besoin: [F-01, F-02]`, `besoin: [F-01, F-01, , F-02]`, `besoin: ['F-01', "F-02"]` et `besoin: [F-01]` face à `besoin: F-01` When `statuts.sh` s'exécute Then les trois premières donnent la même sortie que `besoin: [F-01, F-02]` (aucun A20 ni A21), et `[F-01]` donne exactement la sortie de `F-01` (stdout, stderr, code) ; Given deux lignes `besoin:` dans les 10 premières lignes, `besoin: F-01` puis `besoin: F-99`, Then seule la première est lue (aucun A21).
- **CA-03** Given un PRD sans aucune ligne `besoin:` et des PRD dont la seule ligne est `Besoin : F-01 (`backlog.md`)`, `besoin : F-01`, `BESOIN: F-01`, ` besoin: F-01` (retrait) et `- besoin: F-01` When `statuts.sh` s'exécute Then pour chacun, `AVIS A20 fichier <chemin> : ligne « besoin: » absente` ; un PRD vide ou dont la ligne est coupée sans saut de ligne final suit la même règle sans erreur de shell.
- **CA-04** Given `besoin:`, `besoin: []`, `besoin: [ , ]`, `besoin: ""` When `statuts.sh` s'exécute Then `AVIS A20 fichier <chemin> : ligne « besoin: » vide`, et aucun A21 ni A22 pour ce fichier.
- **CA-05** Given une ligne de 65 identifiants distincts dont les 64 premiers sont connus et le 65e inconnu, puis une ligne de 64 identifiants connus When `statuts.sh` s'exécute Then pour 65 : `AVIS A20 fichier <chemin> : ligne « besoin: » : plus de 64 identifiants`, aucun A21 pour le 65e (non examiné) ; pour 64 : aucun A20 ; Given un des 64 premiers inconnu Then son A21 est émis.
- **CA-06** Given `docs/prd/` contenant `001-a.md`, `README.md`, `12-x.md`, `0123-x.md`, `001-x.txt`, `001 a.md`, un sous-dossier `docs/prd/s/003-c.md` et un dossier nommé `005-d.md`, tous sans ligne de tête When `statuts.sh` s'exécute Then seul `docs/prd/001-a.md` reçoit A20 ; Given 2 001 PRD numérotés sans ligne de tête Then 2 000 A20 (les 2 000 premiers par ordre d'octets du nom) et aucun message d'erreur de shell ; Given un dossier `docs/prd/` absent Then aucun avis de ce chef.
- **CA-07** Given un PRD qui est un lien symbolique vers un fichier hors dépôt contenant `besoin: F-01`, et un PRD de mode 000 When `statuts.sh` s'exécute Then `AVIS A20 fichier <chemin> : fichier illisible (lien symbolique)` et `… fichier illisible (lecture impossible)`, le contenu du fichier ciblé n'apparaît nulle part, aucun A21 ni A22 pour ces fichiers, le contrôle continue sur les autres PRD ; le cas de mode 000 est sauté (`SAUTÉ`) quand l'utilisateur du test peut lire malgré tout (administrateur) et le cas du lien symbolique quand la plateforme ne sait pas en créer.

### A21, A22 (issue 037-02)
- **CA-08** Given `besoin: F-99` (absent du backlog), `besoin: [F-98, F-99]`, `besoin: F-1` face à un seul besoin `F-10`, `besoin: f-01`, `besoin: F-01, F-02` (scalaire avec virgule) et `besoin: [F-01, F-02` (crochet non fermé) When `statuts.sh` s'exécute Then `AVIS A21 fichier <chemin> : besoin « F-99 » inconnu du backlog` ; deux lignes A21 dans l'ordre F-98 puis F-99 ; `besoin « F-1 »` ; `besoin « f-01 »` ; `besoin « F-01, F-02 »` ; `besoin « [F-01, F-02 »` ; Given un besoin Abandonnée, ou dont la ligne est en E03, E04 ou E05, nommé par un PRD Then aucun A21 (le besoin existe) ; Given un backlog sans tableau (E02) Then aucun A21.
- **CA-09** Given un besoin F-06 de statut `Fait` dont la colonne « PRD » est `docs/prd/007-x.md` et ce PRD nomme `F-07` When `statuts.sh` s'exécute Then exactement `AVIS A22 besoin F-06 : PRD docs/prd/007-x.md ne nomme pas ce besoin (ligne « besoin: » : F-07)` ; Given le PRD nomme `[F-07, F-06]` ou `F-06` Then aucun A22 ; Given une liste de 12 identifiants sans F-06 Then la liste citée est tronquée à 10 identifiants suivis de `, …`.
- **CA-10** Given un besoin dont la colonne « PRD » liste deux PRD, l'un qui le nomme et l'autre non When `statuts.sh` s'exécute Then un seul A22, pour le second ; Given deux PRD qui ne le nomment pas Then deux A22 dans l'ordre de la cellule ; Given le même chemin répété dans la cellule Then un seul A22 ; Given un PRD qui nomme un besoin que la colonne « PRD » de ce besoin ne liste pas (sens inverse) Then aucun avis (Q-02).
- **CA-11** Given la colonne « PRD » d'un besoin qui désigne un PRD sans ligne de tête (ou vide, ou illisible), un PRD absent du dépôt, `docs/prd/README.md`, `docs/prd/../x.md`, `/etc/hostname`, un nom hors liste blanche When `statuts.sh` s'exécute Then A20 seul pour le PRD sans ligne (aucun A22 en double), E06 ou A14 comme avant pour le fichier absent, et aucun A22 ni lecture pour les autres cas.
- **CA-12** Given un besoin dont la ligne du backlog est illisible (E03), à identifiant en double (E04) ou à statut inconnu (E05) et dont la colonne « PRD » désigne un PRD qui ne le nomme pas When `statuts.sh` s'exécute Then seul le code propre à la ligne est émis, aucun A22 ; Given des besoins `À faire`, `En clarification`, `Spécifié`, `En cours`, `En revue`, `Fait` et `Abandonnée` avec un PRD qui ne les nomme pas Then un A22 par besoin (le statut n'a pas d'effet, Q-06).

### Rattrapage (issue 037-03)
- **CA-13** Given le dépôt après l'issue de rattrapage When on lit la tête de tous les PRD rattrapés (38 au 2026-12-11 : 001 à 036, 038 et 039) Then chacun porte, sur sa troisième ligne, `besoin:` suivi de la valeur du tableau de la section 1 (38 valeurs, dont 7 listes de plusieurs besoins), une ligne vide suit, et chaque valeur est égale à l'ensemble des besoins dont la colonne « PRD » du backlog liste ce PRD, complété pour 024 par F-50 et pour 032 par F-52 (les deux écarts de la section 1, nommés dans l'issue) ; aucun PRD examiné de `docs/prd/` ne reste sans ligne de tête (RG-15).
- **CA-14** Given les PRD rattrapés avant et après When on compare chaque fichier Then la seule différence est l'ajout de la ligne de tête et d'une ligne vide (2 lignes ajoutées, aucune supprimée ni modifiée), tous les critères `- **CA-xx**` et `- **CS-xx**` sont inchangés (`scripts/couverture-prd.sh` rend les mêmes lignes de sortie pour chaque PRD qu'avant), et `git diff --stat` ne montre que `docs/prd/` et la fiche d'issue de la livraison.
- **CA-15** Given le dépôt réel après le rattrapage (tous les PRD de `docs/prd/`, backlog courant) When `scripts/statuts.sh` s'exécute Then il n'émet aucun A20, A21 ni A22 ; le nombre d'erreurs est celui d'avant le rattrapage ; la sortie est consignée dans l'issue (nombre de PRD examinés : au moins 39, soit les 38 rattrapés au 2026-12-11 plus 037 ; 0 avis de ces codes).

### Gravité, forme, non-régression, documentation, version (issue 037-04)
- **CA-16** Given un dépôt qui n'a que des avis A20, A21 et A22 When `statuts.sh` s'exécute Then le code de sortie est 0 et le récapitulatif les compte dans les avis ; Given un dépôt qui a une erreur et ces avis Then le code est 1 ; Given une branche qui ajoute seulement des PRD sans ligne de tête ou un besoin nommé inconnu When `scripts/controle-fusion.sh` contrôle sa fusion dans `develop` Then la fusion n'est pas refusée.
- **CA-17** Given des constats de plusieurs natures, dont A20 et A21 sur deux fichiers (`002-b.md` avant `010-j.md`, ordre d'octets), A22 sur deux besoins, et un A19 When `statuts.sh` s'exécute Then les lignes ont la forme `AVIS A2x <objet> : <texte>`, les erreurs précèdent les avis, A20 précède A21 pour un même fichier, A22 suit l'ordre du tableau des besoins puis des chemins de la cellule, A19 est la dernière ligne avant le récapitulatif, et le récapitulatif compte chaque avis une fois.
- **CA-18** Given `backlog.md` absent (E01), puis sans tableau des besoins (E02), avec des PRD sans ligne de tête et d'autres qui en ont une When `statuts.sh` s'exécute Then A20 est émis pour les PRD sans ligne (E01 seul ou E02 seul pour le backlog), aucun A21 ni A22, et aucun message d'erreur de shell.
- **CA-19** Given un dépôt sans dossier `docs/prd/` (puis avec un dossier sans PRD numéroté, sans cellule « PRD » qui en désigne un) When on compare `statuts.sh`, le dashboard (hors horodatage) et `etat-issues.sh`, `fin-issue.sh`, `couverture-prd.sh`, `criteres-sans-test.sh` avant et après ce besoin Then les sorties et codes sont identiques octet pour octet, et les cas existants de `factory/scripts/tests/` passent sans modification de ligne à une exception : les cas dont un dépôt de fixtures contient un PRD numéroté voient leur sortie attendue complétée de leurs A20 (liste fournie par l'issue, aucun autre changement).
- **CA-20** Given un dépôt de fixtures riche (PRD sans ligne, vides, illisibles, besoins inconnus, A22) When `statuts.sh` (avec et sans `--table`) puis le dashboard s'exécutent Then `backlog.md`, les PRD, les issues, les refs, l'index, l'arbre de travail et la liste des worktrees sont identiques avant et après, sans `index.lock` ; Given un `git` de comptage en tête de `PATH` et des dépôts de 3, 12 puis 50 PRD Then le nombre d'appels Git est identique avec et sans ligne de tête.
- **CA-21** Given le dépôt livré When on lit `factory/prompts/spec-writer.md`, `docs/prd/README.md`, `factory/templates/docs/prd/README.md`, `factory/README.md` (catalogue, section du contrôle), l'en-tête de `scripts/statuts.sh`, `AGENTS.md` et `factory/templates/AGENTS.md` Then ils décrivent la ligne `besoin:` (clé, place, formes scalaire et liste), les trois avis avec leur texte exact (section 4), la plage « A01 à A22 », et le prompt dit d'écrire la ligne ; `backlog.md` n'est pas modifié par la livraison.
- **CA-22** Given le dépôt livré When on lit `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` Then la version est la mineure suivante libre, supérieure à toute version déjà livrée (donc à 1.39.0 et à toute version déjà fixée par une autre issue livrée avant), le CHANGELOG décrit le contrôle, les trois avis, la convention, le rattrapage et l'absence d'erreur nouvelle, UPGRADE dit « remplacer `factory/` », qu'un projet existant voit un A20 par PRD sans ligne et qu'aucune donnée n'est migrée automatiquement.

## 7. Sécurité

### Modèle de menaces succinct
- **Actifs** : intégrité de ce que l'utilisateur lit (un faux « lien sain », un faux avis) ; intégrité du poste (la page du dashboard peut tourner en boucle sans surveillance) ; aucun secret, aucune donnée hors dépôt.
- **Acteurs** : une PR ou un collaborateur qui écrit une ligne `besoin:` hostile dans un PRD, ou une cellule « PRD » hostile dans le backlog ; un agent qui édite un PRD.
- **Points d'entrée** : la ligne de tête des PRD (donnée non fiable), la cellule « PRD » et la colonne `ID` du backlog (déjà non fiables, PRD 004), le nom et le type des fichiers de `docs/prd/`.

### OWASP
- **A01 Contrôle d'accès / traversée** : lecture seule ; les seuls fichiers lus sont des `docs/prd/<NNN>-<nom>.md` réguliers du dépôt (liste blanche de nom, RG-04), jamais suivis par lien symbolique (CA-07) ; aucun chemin n'est dérivé d'un identifiant de la ligne de tête ; les chemins de la cellule « PRD » restent ceux de la liste blanche de PRD 004 RG-04 (CA-11). Pas d'utilisateurs applicatifs.
- **A02, A07, A10** : non applicables (aucun secret, aucune identité, aucune requête sortante).
- **A03 Injection** : chaque identifiant est une clé de comparaison de texte : jamais évalué (`eval`, substitution de commande), jamais motif (expression régulière, glob), option, chemin ni commande (CS-01) ; valeurs neutralisées dans les messages (CS-02) et échappées en HTML dans la page (CS-03).
- **A04 Conception** : échec sûr : ligne absente, vide ou illisible = avis A20 sans jugement de A22 (pas de double signalement) ; ligne douteuse du backlog = pas de A22 ; jamais une erreur (pas de blocage d'une fusion sur un avis) ; bornes de lecture et de nombre (RG-03, RG-04, RG-05, CS-04).
- **A05 Configuration** : aucun réglage ajouté ; aucun chemin interne ni trace dans les messages.
- **A06, A08** : aucune dépendance ajoutée, aucune désérialisation ; le contrôle reste un indicateur (un PRD modifié à la main peut tromper le contrôle ; la relecture et la fusion par l'utilisateur sont le filet).
- **A09** : pas de journal ; valeurs neutralisées et tronquées.
- **Disponibilité** : 64 identifiants, 10 lignes, 64 Kio par fichier, 2 000 fichiers au plus.

### Validation des entrées
| Entrée | Règle | Refus |
|---|---|---|
| Ligne de tête | première ligne `besoin:` des 10 premières ; scalaire ou liste de 64 identifiants distincts au plus | A20 (absente, vide, plus de 64) |
| Identifiant nommé | égal octet pour octet à l'identifiant d'une ligne du tableau | A21 |
| Fichier de `docs/prd/` | régulier, nom `NNN-[A-Za-z0-9._-]+.md`, non lien symbolique, lisible | non examiné / A20 illisible |
| Chemin de la cellule « PRD » | `docs/prd/<[A-Za-z0-9._-]+>.md` (PRD 004 RG-04) et examiné | ignoré |
| Valeur insérée dans un message ou une carte | contrôles neutralisés, 120 caractères au plus, échappée en HTML | tronquée |

### Critères d'acceptation de sécurité
- **CS-01** (issue 037-01) Given des lignes `besoin: $(touch marque)`, ``besoin: `touch marque` ``, `besoin: F-*`, `besoin: .*`, `besoin: [F-01;rm, --help]`, `besoin: -rf`, `besoin: __proto__` When `statuts.sh` s'exécute Then le fichier `marque` n'existe pas, aucune valeur n'est évaluée ni prise pour un motif, une option ou un chemin (`F-*` ne désigne pas F-01 ; `[a-z]` n'est pas une classe), chacune est signalée A21 (valeur neutralisée), et les valeurs voisines valides sont contrôlées normalement.
- **CS-02** (issue 037-02) Given une ligne dont un élément contient un retour chariot, un ESC (`ESC[31m`), un 0x1E, un 0x1F, un octet NUL, 10 000 caractères, ou un texte imitant un constat (`F-99 ERREUR E15 besoin F-01 : …`) When `statuts.sh` s'exécute Then chaque constat tient sur une ligne, sans caractère de contrôle (hors saut de ligne final), aucune ligne ne contrefait un constat, la valeur est tronquée à 120 caractères au plus avec `…`, l'élément contenant 0x1E ou 0x1F est inconnu (A21) ; la liste citée par A22 est neutralisée de même.
- **CS-03** (issue 037-02) Given des valeurs `<img src=x onerror=alert(1)>`, `"><script>alert(1)</script>`, `&amp;'` dans une ligne de tête, dans un chemin de PRD et dans la colonne « PRD » When le dashboard est généré Then la section « Contrôle des statuts » ne contient ces textes qu'échappés (`&lt;`, `&gt;`, `&quot;`, `&#39;`, `&amp;`), jamais en balise ni attribut, et le code de sortie du dashboard reste 0.
- **CS-04** (issue 037-02) Given 2 000 PRD (ligne de tête valide de 64 identifiants), puis des PRD dont la première ligne fait 1 Mio sans saut de ligne, puis un backlog de 5 000 besoins dont chacun liste 64 PRD When `statuts.sh` s'exécute Then il termine sans erreur de mémoire dans la borne du test de volume existant de `statuts.sh` (120 s), la ligne de 1 Mio n'est lue que sur 64 Kio, et, mesurées comme PRD 011 CS-04 (meilleur de plusieurs temps, 500 PRD puis 2 000, quatre fois plus), le rapport des temps reste sous le seuil d'un contrôle linéaire ; le test consigne les temps et le rapport ; aucun appel Git de plus.
- **CS-05** (issue 037-03) Given le diff de l'issue de rattrapage When on le lit Then il ne contient que des lignes de tête de PRD et la fiche d'issue de la livraison : aucun script, aucun prompt, aucun fichier de configuration, aucune donnée sensible ni personnelle, aucun octet d'un PRD autre que les lignes ajoutées.

## 8. Décisions et réponses

### Choix de spécification (à numéroter D-xx par la session)
- **Trois codes** (A20 forme du PRD, A21 identifiant inconnu, A22 colonne du backlog) plutôt qu'un avis unique : chacun a une cause et une correction différentes.
- **Avis, jamais erreur** : un PRD hors liste ne doit pas bloquer la fusion (le contrôle de fusion ne refuse que les nouvelles erreurs, PRD 018) ; le rattrapage est une issue à part, sans effet sur le code.
- **Même forme que le champ `besoin:` des issues** (PRD 023) : un seul vocabulaire pour les en-têtes d'issue et de PRD.
- **La prose `Besoin : …` existante reste** : la ligne de tête est le seul lien contrôlé.

### Réponses aux questions
| Q | Question | Réponse | Effet |
|---|---|---|---|
| Q-01 | Place de la ligne | (a) n'importe où dans les 10 premières lignes (recommandation adoptée) | RG-01, CA-01 |
| Q-02 | Sens inverse (un PRD nomme un besoin dont la colonne ne le liste pas) | (a) non, pas d'avis A23 (choisie par l'utilisateur) | RG-09 bis, hors périmètre, CA-10 |
| Q-03 | Forme pour plusieurs besoins | (a) liste entre crochets comme les issues (recommandation adoptée) | RG-02, CA-02 |
| Q-04 | Version | (a) mineure suivante libre au moment de 037-04, sans numéro écrit (1.39.0 livrée, une autre issue vise 1.40.0) (recommandation adoptée) | RG-18, CA-22 |
| Q-05 | Besoin qui liste plusieurs PRD | (a) chaque PRD listé doit le nommer, un A22 par PRD fautif (recommandation adoptée) | RG-08, CA-10 |
| Q-06 | Statuts concernés par A22 | (a) tout statut (recommandation adoptée) | RG-08, CA-12 |

## 9. Découpage prévisible (indicatif, à valider par l'utilisateur)
Chaque critère CA/CS (CA-01 à CA-22, CS-01 à CS-05, soit 27 critères) figure dans exactement une issue ; aucune ne dépasse 8 critères.

| Issue | Contenu | Critères | Nombre | Dépend de |
|---|---|---|---|---|
| 037-01 | Lecture de la ligne de tête (formes scalaire et liste, fenêtre de 10 lignes, bornes), fichiers examinés, avis A20, sûreté de la lecture | CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CS-01 | 8 | aucune |
| 037-02 | Avis A21 et A22, échec sûr (pas de double signalement, lignes douteuses), neutralisation, échappement HTML, volume borné | CA-08, CA-09, CA-10, CA-11, CA-12, CS-02, CS-03, CS-04 | 8 | 037-01 |
| 037-03 | Rattrapage de tous les PRD sans ligne de tête (lignes de tête seulement) et preuve sur le dépôt réel | CA-13, CA-14, CA-15, CS-05 | 4 | 037-02 |
| 037-04 | Gravité (avis seulement, fusion), forme et tri, sans backlog, non-régression, lecture seule, documentation (prompt spec-writer, README de PRD, catalogue, plages de codes), version, CHANGELOG, UPGRADE | CA-16, CA-17, CA-18, CA-19, CA-20, CA-21, CA-22 | 7 | 037-02, 037-03 |

Total : 8 + 8 + 4 + 7 = 27, chaque critère une seule fois.

Seams de test : `factory/scripts/tests/statuts.sh` (dépôts jetables, fixtures de PRD comme les cas existants, `git` de comptage en tête de `PATH`) ; contrôle de fusion : `factory/scripts/tests/controle-fusion.sh` ; dashboard : `factory/scripts/tests/dashboard.sh` ; documentation et version : fichiers `doc-*.sh` existants ; CA-13 à CA-15 : `git diff` et `statuts.sh` sur le dépôt réel, vérifiés par la session (preuve consignée dans l'issue 037-03). Rappel de procédure : jamais deux suites en même temps.

## QUESTIONS : aucune
