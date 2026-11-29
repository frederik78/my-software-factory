# PRD 016 : le dashboard devient un kanban de pilotage (limites de travail en cours, âge des cartes, temps de cycle, débit)

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Le dashboard (`scripts/dashboard.sh`) montre où en sont les besoins et les issues, mais il ne sert pas à piloter : rien n'y dit qu'une colonne est trop chargée, qu'une carte stagne, ni à quel rythme le travail se termine. La seule limite de travail en cours est celle de l'orchestrateur (« 2 ou 3 issues simultanées au plus », règle 5 de la skill `deliver`), écrite en prose et invisible sur la page.

**Ce que ce besoin change**
1. **Limites de travail en cours (F-33)** : trois limites réglables dans `.factory.conf` (issues `En cours`, issues `En revue`, besoins `En cours`, 3 par défaut, 0 = sans limite). Le titre de la colonne affiche « n/limite » ; une colonne qui dépasse sa limite est signalée en couleur et par un texte ; `scripts/statuts.sh` en fait un avis A19. Un dépassement est un signal, jamais une erreur.
2. **Pas de démarrage à la limite (F-33, D-102)** : tant que la limite des issues `En cours` est atteinte, `scripts/etat-issues.sh --prochaine` ne désigne aucune issue et l'orchestrateur n'en démarre pas (règle 5), sauf demande explicite de l'utilisateur.
3. **Âge des cartes (F-34)** : chaque carte affiche depuis combien de jours elle est dans sa colonne (dernier commit qui a changé son statut) ; une carte plus vieille que le seuil de sa colonne (issues `En cours` 2 jours, `En revue` 1 jour, besoins `Spécifié` 14 jours, réglables) est signalée.
4. **Mesures (F-34)** : la page donne le temps de cycle moyen et médian des issues (de `En cours` à `Fait`) et le débit hebdomadaire, sur les 4 dernières semaines, lus dans l'historique Git.
5. **Sûr et sobre** : le dashboard reste en lecture seule ; tout ce qui est lu dans Git ou le backlog est une donnée, échappée en HTML ; le coût ajouté est d'au plus un appel Git par génération, quel que soit le nombre d'issues, de besoins, de branches ou de commits ; l'historique lu est borné (90 jours et 1 000 commits par défaut, réglables).

**Hors de ce besoin** : bloquer ou refuser un changement de statut (la limite est un signal) ; un avis de `statuts.sh` sur l'âge d'une carte ; des mesures sur les besoins ; la réduction des appels Git existants (F-10) et le coût du dashboard sur un très grand backlog (F-21) ; le verdict de revue sur la carte (F-03) ; le regroupement `Abandonnée` (F-04) ; un graphique ou du JavaScript (la page reste statique, sans script).

**Comment lire la suite** : section 2, les règles (RG-xx) ; section 4, les contrats et messages ; section 5, 28 critères CA ; section 6, 5 critères CS ; section 7, les décisions ; section 8, les décisions du cadrage (Q-01 à Q-04) ; section 9, le découpage en 5 issues.

Besoins : F-33 et F-34 (`backlog.md`). Décision de cadrage reprise telle quelle : D-102 (limites ≤ 3 sur issues `En cours`, issues `En revue`, besoins `En cours`, réglables, 0 = sans limite, autres colonnes sans limite ; dépassement = signal (couleur, avis), pas une erreur ; l'orchestrateur ne démarre pas d'issue tant que la limite est atteinte ; âge depuis le dernier commit qui a changé le statut ; seuils `En cours` 2 jours, `En revue` 1 jour, `Spécifié` 14 jours, réglables ; temps de cycle moyen et médian des issues et débit hebdomadaire sur 4 semaines, lus dans Git). Ce PRD ne la rouvre pas. Réponses de l'utilisateur aux questions Q-01 à Q-04 : section 8.
Préalables : PRD 003 (statut effectif, branche retenue, coût RG-21), PRD 004 (table des statuts, `scripts/statuts.sh`, forme RG-20, neutralisation RG-21, catalogue RG-23, lecture seule RG-24, section « Contrôle des statuts » RG-26), PRD 008 (boucle du dashboard, D-45), PRD 009 (règle 5, clés `.factory.conf`), PRD 011 (A18, colonnes du backlog lues par leur nom). Le « produit » est la factory elle-même (scripts bash, Markdown) : noms de clés, de commandes, codes et messages sont des contrats ; aucune structure de code n'est décrite. Contraintes : bash 3.2 de macOS, aucune dépendance ajoutée, aucun JavaScript. Pas d'ADR (D-102 ne prend aucune décision structurante : lecture de l'historique Git par un script existant).

**Amendement du PRD 004 (à signaler)** : ce PRD ajoute au catalogue **RG-23** l'avis **A19** (texte en RG-06) et à la forme **RG-20** un type d'objet `colonne <issues|besoins> <statut>`, trié après les autres objets (RG-07) ; le code 64 de `scripts/statuts.sh` couvre aussi une clé de limite refusée (RG-02). L'amendement est répercuté dans le PRD 004 par la session, pas par ce PRD. A19 est libre à la date de rédaction (aucun PRD ne le réserve ; à revérifier avant la livraison : les codes se tiennent dans l'ordre de livraison).

## 1. Contexte et besoin

### Acteurs
- **Utilisateur** : règle `.factory.conf` (ou `.factory.local.conf`, `FACTORY_<CLÉ>`), lit le dashboard, décide des priorités, peut demander explicitement un démarrage au-delà de la limite.
- **Session orchestrateur** : démarre les issues (règle 5, `DEMARRAGE_AUTO`) d'après `scripts/etat-issues.sh --prochaine` ; lance `scripts/statuts.sh` à chaque changement de statut.
- **Mainteneur de la factory** : tests en bash (`factory/scripts/tests/run.sh`).

### Existant (observé)
- `scripts/dashboard.sh` : une colonne par statut de la table (`factory/scripts/statuts.table`), une carte par besoin et par issue ; statut effectif d'une issue = le plus avancé du dossier courant et de sa branche retenue (PRD 003) ; une lecture `git log -1` par fichier d'issue sert déjà à trier la colonne `Fait` ; clés lues : `AGENTS_SILENCE_MINUTES`, `AGENTS_RETRAIT_MINUTES` (entier refusé : code 64 au démarrage), `DASHBOARD_THEME`.
- `scripts/statuts.sh` : erreurs E01 à E15, avis A01 à A18 ; objets `issue <id>`, `besoin <id>`, `backlog`, `fichier <chemin>` ; codes 0, 1, 64 (usage).
- `scripts/etat-issues.sh --prochaine` : écrit l'identifiant de la première issue prête, code 1 s'il n'y en a aucune.
- Règle 5 de la skill `deliver` : « 2 ou 3 issues simultanées au plus » (section « Issues en parallèle »), sans lien avec une clé.
- `.factory.conf` (modèle `factory/templates/.factory.conf`) : clés `CLÉ=valeur`, jamais exécutées ; priorité `FACTORY_<CLÉ>`, puis `.factory.local.conf`, puis `.factory.conf`, puis défaut ; `scripts/config-factory.sh` sans argument liste les clés connues.
- Version courante : 1.27.0.

### Besoin
Faire du dashboard un kanban de pilotage : voir la charge de chaque colonne contre sa limite, l'âge de chaque carte, le temps de cycle et le débit ; empêcher l'orchestrateur de démarrer une issue de plus quand la limite des issues `En cours` est atteinte.

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **colonne limitée** = issues `En cours`, issues `En revue`, besoins `En cours` (D-102) ; **limite** = valeur de la clé de la colonne ; **compte** = nombre de cartes de la colonne (RG-05) ; **atteinte** = compte ≥ limite ; **dépassement** = compte > limite ; une limite 0 n'est jamais atteinte ni dépassée. **Changement de statut** et **âge** : RG-16, RG-17. **Borne de l'historique** : RG-20. **Maintenant** = l'heure de la génération (ou du lancement de la commande). Les noms de statut viennent de la table unique (PRD 004 RG-01) ; une clé désigne une colonne par le nom de statut qu'elle porte : si la table n'a plus ce statut, la clé est sans effet (aucune colonne à limiter, aucune erreur).

### 2.1 Configuration (F-33, F-34, D-102, Q-01)
- **RG-01 (clés et défauts)** Huit clés de `.factory.conf`, absentes = défaut :

| Clé | Défaut | Valeurs acceptées | Sens |
|---|---|---|---|
| `WIP_LIMIT_ISSUES_IN_PROGRESS` | 3 | 0 à 999 | limite de la colonne issues `En cours` (0 = sans limite) |
| `WIP_LIMIT_ISSUES_IN_REVIEW` | 3 | 0 à 999 | limite de la colonne issues `En revue` (0 = sans limite) |
| `WIP_LIMIT_NEEDS_IN_PROGRESS` | 3 | 0 à 999 | limite de la colonne besoins `En cours` (0 = sans limite) |
| `MAX_AGE_ISSUES_IN_PROGRESS` | 2 | 0 à 999 | seuil d'âge, en jours, d'une issue `En cours` (0 = sans seuil) |
| `MAX_AGE_ISSUES_IN_REVIEW` | 1 | 0 à 999 | seuil d'âge, en jours, d'une issue `En revue` (0 = sans seuil) |
| `MAX_AGE_NEEDS_SPECIFIED` | 14 | 0 à 999 | seuil d'âge, en jours, d'un besoin `Spécifié` (0 = sans seuil) |
| `HISTORY_DAYS` | 90 | 1 à 3650 | profondeur, en jours, de l'historique lu (RG-20) |
| `HISTORY_COMMITS` | 1000 | 1 à 100000 | nombre maximal de commits lus (RG-20) |

  Les autres colonnes n'ont ni limite ni seuil, et aucune clé ne leur en donne. Ordre de priorité habituel (`FACTORY_<CLÉ>`, `.factory.local.conf`, `.factory.conf`, défaut) ; une valeur vide présente l'emporte comme pour les autres clés, et elle est refusée (RG-02).
- **RG-02 (valeurs refusées)** Une valeur valide est un entier décimal compris dans les bornes de RG-01, écrit en chiffres ASCII, sans signe, sans zéro initial (sauf `0` seul), sans espace intérieur. Toute autre valeur, vide comprise (`-1`, `03`, `1000` pour une limite, `0` pour une clé `HISTORY_…`, `3.5`, `1e3`, `0x10`, `３`, `trois`, `$(…)`), est refusée : la commande qui lit la clé écrit sur la sortie d'erreur une seule ligne `<CLÉ> invalide : entier entre <min> et <max> attendu (voir .factory.conf, .factory.local.conf, FACTORY_<CLÉ>).` (bornes de la clé), sans recopier la valeur, n'écrit rien sur la sortie standard, n'écrit aucune page et rend le code 64. Une valeur refusée n'est jamais lue comme 0 ni comme le défaut (échec fermé). Le contrôle des bornes se fait sur le texte avant tout calcul (aucun dépassement arithmétique ne fait accepter une valeur).
- **RG-03 (qui lit quoi)** `scripts/statuts.sh` (contrôle) lit les trois clés `WIP_LIMIT_…` ; `scripts/statuts.sh --table` n'en lit aucune. `scripts/etat-issues.sh --prochaine` lit `WIP_LIMIT_ISSUES_IN_PROGRESS` seule ; son mode tableau n'en lit aucune. `scripts/dashboard.sh` lit les huit, au démarrage (une génération ou `--boucle`). `scripts/config-factory.sh` sans argument liste les huit clés `CLÉ=valeur` comme les autres. Le modèle `factory/templates/.factory.conf` les contient avec leur défaut et un commentaire (sens, bornes, 0 quand il est permis, valeurs refusées, code 64).

### 2.2 Compte d'une colonne (F-33)
- **RG-04 (colonnes)** Seules les trois colonnes limitées ont une limite (D-102).
- **RG-05 (compte)** Issues : nombre d'issues dont le statut effectif (PRD 003) est celui de la colonne, parmi les issues contrôlées (un fichier en E10, E11 ou E14 ne compte pas) ; c'est le nombre de cartes de la colonne au dashboard. Besoins : nombre de lignes du tableau des besoins au statut de la colonne, parmi les lignes contrôlées (une ligne en E03, E04 ou E05 ne compte pas). `Abandonnée` ne compte jamais. Le même compte sert à `statuts.sh`, au dashboard et à `--prochaine` (pour les issues `En cours`).

### 2.3 Avis A19 (F-33)
- **RG-06 (règle)** Pour chaque colonne limitée en dépassement, un avis A19 : `AVIS A19 colonne <issues|besoins> <statut> : <compte> <issues|besoins> pour une limite de <limite>`. Aucun avis si le compte est égal à la limite, ni si la limite est 0. Avis, jamais erreur : le code de sortie n'est pas modifié (0 avec des avis seuls).
- **RG-07 (forme, tri)** Nouveau type d'objet `colonne <issues|besoins> <statut>` (amendement de PRD 004 RG-20) ; les objets `colonne` viennent après tous les autres objets de même gravité, dans l'ordre : issues avant besoins, puis ordre du cycle de la table. Le récapitulatif `STATUTS : <e> erreur(s), <a> avis` compte A19. Les valeurs insérées sont des nombres et des noms de statut de la table, jamais une valeur libre.
- **RG-08 (coût, lecture seule)** A19 n'ajoute aucun appel Git (les statuts effectifs sont déjà calculés) ; lecture seule inchangée (PRD 004 RG-24). Le dashboard affiche A19 dans la section « Contrôle des statuts » comme les autres constats (PRD 004 RG-26).

### 2.4 Colonnes limitées au dashboard (F-33)
- **RG-09 (titre)** Le titre d'une colonne limitée de limite non nulle affiche `<compte>/<limite>` ; en dépassement, la colonne porte en plus une couleur de signal distincte (dans les thèmes clair, sombre et auto, et à l'impression) et le texte `limite dépassée` ; atteinte sans dépassement, le texte `limite atteinte`, sans la couleur de signal. Un signal n'est jamais porté par la seule couleur. Une colonne sans limite, ou de limite 0, garde son titre d'avant ce besoin.
- **RG-10 (cohérence)** Le compte affiché est le nombre de cartes de la colonne et le même que celui de A19 (RG-05).
- **RG-11 (configuration refusée)** Une clé refusée (RG-02) au démarrage : code 64, aucune page (une génération comme `--boucle`). Une clé devenue invalide pendant `--boucle` : la génération est en erreur, la page précédente est gardée, l'erreur va sur la sortie d'erreur et la boucle réessaie au tour suivant (D-45).

### 2.5 Pas de démarrage à la limite (F-33, D-102, Q-03, Q-04)
- **RG-12 (`--prochaine`, Q-03)** Si `WIP_LIMIT_ISSUES_IN_PROGRESS` n'est pas 0 et que le compte des issues `En cours` (RG-05) l'atteint, `scripts/etat-issues.sh --prochaine` n'écrit rien sur la sortie standard, écrit sur la sortie d'erreur la ligne `limite de travail en cours atteinte : <compte> issues En cours pour une limite de <limite>` et rend le code 1 (comme « aucune issue prête »). Sinon sa sortie et son code sont ceux d'avant ce besoin. Clé refusée : code 64 (RG-02).
- **RG-13 (dashboard)** La mention « prochaine issue prête » du dashboard suit la même règle et affiche `aucune : limite de travail en cours atteinte (<compte>/<limite>)` quand la limite est atteinte.
- **RG-14 (règle 5 de l'orchestrateur, Q-04)** Le texte de la règle 5 de la skill `deliver` (à l'endroit où elle se trouve après le découpage de F-30) dit :
  - tant que la limite de travail en cours des issues est atteinte (`WIP_LIMIT_ISSUES_IN_PROGRESS` ; `scripts/etat-issues.sh --prochaine` ne désigne alors aucune issue et le dit sur sa sortie d'erreur), la session ne démarre aucune issue de sa propre initiative, quelle que soit `DEMARRAGE_AUTO` ; avec `DEMARRAGE_AUTO=non`, elle dit que la limite est atteinte au lieu de proposer un démarrage ;
  - seule une demande explicite de l'utilisateur, qui nomme l'issue après avoir été informé de la limite atteinte (compte et limite), fait démarrer une issue au-delà de la limite ; la session rappelle la limite avant d'agir et ne reprend jamais cette demande pour une autre issue ;
  - un code 64 de `--prochaine` ou de `statuts.sh` (clé de limite refusée) : rien n'est démarré de sa propre initiative, la session nomme la clé à corriger et le fichier où la régler, sans recopier la valeur ;
  - la limite des besoins `En cours` et celle des issues `En revue` restent des signaux (RG-06, RG-09) et n'empêchent aucun démarrage.
  La phrase « 2 ou 3 issues simultanées au plus » de la section « Issues en parallèle » (nombre d'agents lancés ensemble) est inchangée. La ligne de la règle 5 de `AGENTS.md` et de `factory/templates/AGENTS.md` ajoute « jamais tant que la limite de travail en cours des issues est atteinte (`WIP_LIMIT_ISSUES_IN_PROGRESS`), sauf demande explicite de l'utilisateur ».
- **RG-15 (coût)** `--prochaine` fait au plus un appel Git de plus qu'avant ce besoin, quel que soit le nombre d'issues et de branches ; aucun si la limite est 0.

### 2.6 Âge des cartes (F-34, D-102, Q-01, Q-02)
- **RG-16 (changement de statut)** Pour une issue d'identifiant X : un commit, hors commit de fusion, où la valeur du champ `statut` du fichier d'issue d'identifiant X diffère de sa valeur au parent (ou où ce fichier, ou ce champ, n'existe pas au parent). Pour un besoin d'identifiant X : un commit, hors commit de fusion, où la cellule « Statut » (colonne lue par son nom, PRD 011) de la ligne d'identifiant X de `backlog.md` diffère de sa valeur au parent (ou où la ligne n'existe pas au parent). Un commit qui change un autre champ ou une autre cellule n'est pas un changement de statut. La date d'un changement est la date de validation du commit (« committer date »).
- **RG-17 (âge)** L'âge d'une carte = maintenant moins la date du plus récent changement de statut vers sa valeur courante, lu sur la référence d'où vient son statut : pour une issue, la branche retenue si son statut effectif vient de la branche, sinon `HEAD` du dossier courant ; pour un besoin, `HEAD` du dossier courant. Chaque carte (issues et besoins, toutes colonnes, `Fait` et « (autre) » compris) affiche `âge : <n> j` (jours entiers, arrondi par défaut), ou `âge : < 1 j` sous un jour.
- **RG-18 (cas limites)** Statut courant du dossier différent de la valeur posée par le dernier changement lu (modification non commitée) : `âge : < 1 j (statut non commité)`. Aucun changement de statut trouvé dans l'historique lu (au-delà de la borne de RG-20, jamais commité, dépôt sans historique) : `âge inconnu`, jamais signalé trop vieux (Q-01). Date de commit dans le futur : `âge : < 1 j`. Une même transition présente sur plusieurs références (branche puis copie réécrite) : la plus récente pour l'âge.
- **RG-19 (carte trop vieille, Q-02)** Une carte d'une colonne à seuil non nul (issues `En cours`, issues `En revue`, besoins `Spécifié`) dont l'âge dépasse strictement le seuil (comparaison en secondes : âge > seuil × 86 400) porte une couleur de signal et le texte `trop vieille (seuil <s> j)`. Âge égal au seuil, seuil 0, colonne sans seuil (dont besoins `En cours` et `En revue`, dont l'âge est affiché sans signal), `âge inconnu` : aucun signal.
- **RG-20 (historique lu, Q-01)** Seuls les commits des `HISTORY_DAYS` derniers jours (date de validation ; 90 par défaut) sont lus, au plus `HISTORY_COMMITS` (1 000 par défaut), du plus récent au plus ancien, sur `HEAD` du dossier courant et les branches retenues des issues (déclarées ou déduites, PRD 003 ; jamais une branche ambiguë), pour les seuls chemins `backlog.md` et `docs/issues/`. Aucun programme configuré n'est exécuté pendant cette lecture (pilote de diff externe, `textconv`, crochet), aucune option tirée d'une valeur lue ; les deux bornes ne sont transmises qu'après validation (RG-02).

### 2.7 Temps de cycle et débit (F-34, D-102)
- **RG-21 (période)** Les 28 jours qui précèdent maintenant, découpés en 4 semaines de 7 jours : S1 = [maintenant − 28 j, maintenant − 21 j[, S2 = [maintenant − 21 j, maintenant − 14 j[, S3 = [maintenant − 14 j, maintenant − 7 j[, S4 = [maintenant − 7 j, maintenant]. La **date de fin** d'une issue est la date du plus ancien changement de statut vers le dernier statut du cycle des issues (`Fait`, selon la table), toutes références lues confondues. Une issue compte si son statut effectif est ce statut et si sa date de fin est dans la période ; une issue (même identifiant) ne compte qu'une fois. `Abandonnée` ne compte jamais. Les mesures ne voient que l'historique lu (RG-20) : une borne de moins de 28 jours les tronque, sans erreur.
- **RG-22 (temps de cycle)** Pour chaque issue comptée : date de fin moins la date du plus ancien changement de statut vers `En cours` (premier statut en travail de la table) lu dans l'historique. Une issue sans tel changement lu (RG-20), ou dont la durée serait négative, est exclue du temps de cycle mais comptée dans le débit. Moyenne arithmétique et médiane (valeur du milieu, ou moyenne des deux valeurs du milieu), en jours, au dixième le plus proche (demi arrondi vers le haut), virgule décimale. Affichage : `Temps de cycle (4 semaines) : moyen <x> j, médian <y> j, sur <n> issue(s)` ; sans issue mesurable : `Temps de cycle (4 semaines) : aucune issue terminée`.
- **RG-23 (débit)** Nombre d'issues comptées dont la date de fin tombe dans chaque semaine : `Débit (issues passées à Fait par semaine, la plus ancienne d'abord) : <S1> · <S2> · <S3> · <S4> (total <t>)`.
- **RG-24 (place)** Temps de cycle et débit forment une section « Pilotage » placée juste avant la section « Contrôle des statuts ». Elle est présente même sans historique (débit à 0, « aucune issue terminée »).

### 2.8 Lecture seule, coût, données non fiables
- **RG-25 (lecture seule)** Le dashboard n'écrit que son fichier de sortie : aucune écriture dans `backlog.md`, une issue, un PRD, les refs, l'index, l'arbre de travail ni les worktrees, aucun verrou d'index (PRD 004 RG-24). `statuts.sh` et `etat-issues.sh` restent en lecture seule.
- **RG-26 (coût, F-10)** L'âge des cartes et les mesures ajoutent ensemble au plus **un** appel Git par génération (lecture de RG-20), quel que soit le nombre d'issues, de besoins, de branches et de commits ; les limites n'en ajoutent aucun au dashboard ni à `statuts.sh` ; `--prochaine` : RG-15. Le volume lu est borné par RG-20 ; le surcoût de durée d'une génération sur le dépôt de la factory, aux bornes par défaut, est mesuré et consigné dans l'issue.
- **RG-27 (données non fiables)** Statuts, identifiants, cellules, noms de branche, dates et messages de commit lus dans Git ou le backlog sont des données : jamais évalués, exécutés, utilisés comme motif ou option ; toute valeur écrite dans la page est échappée en HTML (`&`, `<`, `>`, `"`, `'`) ; une classe CSS ou une couleur ne vient jamais d'une valeur lue (liste fixe). Une date illisible (non numérique, négative, au-delà de l'an 9999) rend le changement ignoré. Une valeur de statut lue dans l'historique qui n'est pas dans la table n'est le statut courant d'aucune carte et ne sert qu'à détecter un changement.

### 2.9 Documentation, version
- **RG-28 (documentation)** `factory/README.md` (huit clés, A19 et son texte exact, section du dashboard : limites, âge, « trop vieille », borne de l'historique, section « Pilotage », coût) ; en-têtes de `scripts/dashboard.sh`, `scripts/statuts.sh` (plage « A01 à A19 »), `scripts/etat-issues.sh` (limite de `--prochaine`) et `scripts/config-factory.sh` ; `factory/templates/.factory.conf` (RG-03) ; `AGENTS.md` et `factory/templates/AGENTS.md` (plages de codes, ligne de la règle 5) ; skill `deliver` (RG-14).
- **RG-29 (version)** Version suivante libre à la livraison (ou fragment de note si F-25 est livré avant), fixée dans la dernière issue ; entrée de `factory/CHANGELOG.md` ; section de `factory/UPGRADE.md` : migration « remplacer `factory/` », huit clés facultatives avec leurs défauts, **changement de comportement** (avec le défaut 3, `--prochaine` et la règle 5 ne démarrent plus d'issue quand 3 issues sont `En cours` : régler `WIP_LIMIT_ISSUES_IN_PROGRESS`, ou 0 pour l'ancien comportement), aucune migration de données.

## 3. Modèle de données (point de vue métier)
- **Limite** : par colonne limitée, entier 0 à 999 (0 = aucune). **Seuil d'âge** : par colonne à seuil, entier de jours 0 à 999 (0 = aucun). **Borne de l'historique** : jours (1 à 3650) et commits (1 à 100 000).
- **Changement de statut** : (élément, commit, date de validation, valeur avant, valeur après), lu dans l'historique borné (RG-20).
- **Âge** d'une carte : durée depuis le dernier changement vers sa valeur courante, ou inconnu.
- **Mesures** : période de 4 semaines ; par issue terminée, date de fin et durée de cycle (ou exclue) ; débit par semaine.
- **Constat A19** : gravité avis, objet `colonne …`, texte RG-06.

## 4. Contrats externes et messages
- `.factory.conf` : huit clés (RG-01, RG-02).
- `scripts/statuts.sh` : A19 (RG-06, RG-07) ; code 64 aussi pour une clé `WIP_LIMIT_…` refusée ; `--table` inchangé.
- `scripts/etat-issues.sh --prochaine` : RG-12 ; mode tableau inchangé.
- `scripts/dashboard.sh` : options inchangées ; code 64 aussi pour une des huit clés refusée ; titres de colonne, âge et signal des cartes, section « Pilotage ».
- `scripts/config-factory.sh` : options inchangées, huit clés de plus dans la liste.

| Texte exact | Où | Code |
|---|---|---|
| `AVIS A19 colonne <issues\|besoins> <statut> : <compte> <issues\|besoins> pour une limite de <limite>` | `statuts.sh`, sortie standard | inchangé (0 si avis seuls) |
| `<CLÉ> invalide : entier entre <min> et <max> attendu (voir .factory.conf, .factory.local.conf, FACTORY_<CLÉ>).` | sortie d'erreur de la commande qui lit la clé | 64 |
| `limite de travail en cours atteinte : <compte> issues En cours pour une limite de <limite>` | `etat-issues.sh --prochaine`, sortie d'erreur | 1 |
| `<compte>/<limite>`, `limite atteinte`, `limite dépassée` | titre de colonne | |
| `âge : <n> j`, `âge : < 1 j`, `âge : < 1 j (statut non commité)`, `âge inconnu`, `trop vieille (seuil <s> j)` | carte | |
| `aucune : limite de travail en cours atteinte (<compte>/<limite>)` | prochaine issue prête | |
| `Temps de cycle (4 semaines) : moyen <x> j, médian <y> j, sur <n> issue(s)` \| `… : aucune issue terminée` ; `Débit (issues passées à Fait par semaine, la plus ancienne d'abord) : <S1> · <S2> · <S3> · <S4> (total <t>)` | section « Pilotage » | |

## 5. Critères d'acceptation
Format `CA-xx` (convention de `scripts/couverture-prd.sh`). Les tests sont dans `run.sh`, nommés `ca01_…`, `cs01_…`, dans des dépôts Git jetables (copie des scripts, `git init`, `backlog.md` et issues de fixtures), `GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM` et `HOME` isolés, sans réseau ; dates de commit fixées par `GIT_COMMITTER_DATE` relativement à maintenant ; un `git` de comptage en tête de `PATH` quand un critère mesure les appels. Seams : sortie de `statuts.sh` et de `etat-issues.sh` ; HTML généré (une génération) ; texte des documents pour la règle 5.

### Configuration et avis A19 (F-33)
- **CA-01** Given un `.factory.conf` sans les huit clés, When on lance `config-factory.sh`, `statuts.sh` et le dashboard, Then les valeurs effectives sont 3, 3, 3, 2, 1, 14, 90, 1000 (RG-01) et `config-factory.sh` liste les huit clés `CLÉ=valeur` ; Given une valeur dans `.factory.conf`, une autre dans `.factory.local.conf` puis dans `FACTORY_<CLÉ>`, Then l'ordre de priorité habituel s'applique ; Given le modèle `factory/templates/.factory.conf`, Then il contient les huit clés à leur défaut, commentées.
- **CA-02** Given chaque clé `WIP_LIMIT_…` à `0`, `999`, puis à vide, `-1`, `03`, `1000`, `3.5`, `1e3`, `0x10`, `３`, `trois`, When on lance `statuts.sh` et `etat-issues.sh --prochaine`, Then `0` et `999` sont acceptés ; chaque autre valeur donne le code 64, la ligne exacte de RG-02 qui nomme la clé et ses bornes sans la valeur, rien sur la sortie standard ; `statuts.sh --table` et `etat-issues.sh` sans option ne lisent pas la clé (même sortie, code 0, avec une valeur refusée).
- **CA-03** Given 4 issues `En cours` (dont une `En cours` sur sa seule branche retenue, `À faire` dans le dossier courant), 4 issues `En revue` et 4 besoins `En cours`, limites à 3, When on lance `statuts.sh`, Then trois lignes `AVIS A19 colonne issues En cours : 4 issues pour une limite de 3`, `… colonne issues En revue : …`, `… colonne besoins En cours : 4 besoins pour une limite de 3`, dans cet ordre, après tous les autres avis ; le récapitulatif les compte ; le code est 0 s'il n'y a pas d'erreur.
- **CA-04** Given un compte égal à la limite, une limite à 0 avec 10 éléments, une colonne non limitée (issues `À faire`, besoins `Spécifié`) avec 10 éléments, Then aucun A19 ; Given une issue en E10, E11 ou E14 et un besoin en E03, E04 ou E05 au statut d'une colonne limitée, et des `Abandonnée`, Then ils ne sont pas comptés.
- **CA-05** Given une copie jetable de la table où le statut issue `En revue` est renommé, Then `WIP_LIMIT_ISSUES_IN_REVIEW` est sans effet (aucun A19 de ce chef, aucune erreur) et le garde-fou des listes de statuts du PRD 004 (CA-38, CA-39) reste vert.
- **CA-06** Given des dépôts jetables de 3, 12 puis 50 issues avec et sans dépassement, When on compte les appels Git de `statuts.sh`, Then ils sont identiques à ceux d'avant ce besoin ; Given un dépôt de fixtures riche, Then `backlog.md`, `docs/`, les refs, l'index, l'arbre de travail et la liste des worktrees sont identiques avant et après, sans `index.lock`.

### Colonnes limitées au dashboard (F-33)
- **CA-07** Given des limites à 3 et 2 issues `En cours`, 3 issues `En revue`, 4 besoins `En cours`, When on génère le dashboard, Then les titres affichent `2/3`, `3/3` avec `limite atteinte` (sans la couleur de signal) et `4/3` avec `limite dépassée` (avec la classe de signal), le compte étant le nombre de cartes de la colonne ; Given une limite à 0 ou une colonne non limitée, Then son titre est identique à celui d'avant ce besoin.
- **CA-08** Given un dépassement, When on génère le dashboard dans les thèmes clair, sombre et auto, Then la colonne porte la classe de signal et le texte `limite dépassée` dans les trois, et la feuille de style lui donne une couleur distincte de celle des autres titres dans chaque palette et à l'impression.
- **CA-09** Given une des huit clés refusée, When on lance le dashboard (une génération, puis `--boucle`), Then code 64, ligne de RG-02 sur la sortie d'erreur, aucune page écrite ; Given `--boucle` lancé avec des clés valides puis une clé rendue invalide, Then la génération suivante est en erreur, la page précédente est gardée intacte, la boucle continue et réussit dès que la clé est corrigée.
- **CA-10** Given un dépassement, When on génère le dashboard, Then la section « Contrôle des statuts » contient la ligne A19 exacte, et le code de sortie du dashboard est 0.

### Pas de démarrage à la limite (F-33)
- **CA-11** Given `WIP_LIMIT_ISSUES_IN_PROGRESS=2` et une issue prête, When 1 issue est `En cours`, Then `--prochaine` écrit l'identifiant, code 0 (sortie identique à celle d'avant ce besoin) ; When 2 issues sont `En cours` (l'une sur sa seule branche), Then rien sur la sortie standard, la ligne exacte de RG-12 sur la sortie d'erreur, code 1 ; Given la limite à 0 et 10 issues `En cours`, Then sortie et code d'avant ce besoin.
- **CA-12** Given la limite des issues `En cours` atteinte, When on génère le dashboard, Then la mention de la prochaine issue prête est `aucune : limite de travail en cours atteinte (<compte>/<limite>)` ; en dessous, elle est celle d'avant ce besoin.
- **CA-13** Given la skill `deliver`, `AGENTS.md` et `factory/templates/AGENTS.md` livrés, When on les lit, Then la règle 5 contient chacun des éléments de RG-14 (aucun démarrage de sa propre initiative à la limite quelle que soit `DEMARRAGE_AUTO` ; la limite dite avec `non` ; démarrage au-delà seulement sur demande explicite de l'utilisateur qui nomme l'issue, après rappel du compte et de la limite, jamais étendue à une autre issue ; code 64 : rien démarré et clé nommée sans sa valeur ; limites des besoins `En cours` et des issues `En revue` sans effet sur le démarrage ; `WIP_LIMIT_ISSUES_IN_PROGRESS` ; `--prochaine`), la phrase « 2 ou 3 issues simultanées au plus » de « Issues en parallèle » est inchangée, et la ligne de la règle 5 des deux `AGENTS.md` est identique entre eux et contient « sauf demande explicite de l'utilisateur ».
- **CA-14** Given des dépôts jetables de 3, 12 puis 50 issues, limite à 3 atteinte puis non atteinte, When on compte les appels Git de `--prochaine`, Then il fait au plus un appel de plus qu'avant ce besoin, le même nombre pour les trois tailles ; avec la limite à 0, aucun de plus.

### Âge des cartes (F-34)
- **CA-15** Given les trois clés `MAX_AGE_…` à `0`, `999`, puis aux valeurs refusées de CA-02, et `HISTORY_DAYS` à `1`, `3650`, puis à `0`, `3651`, et `HISTORY_COMMITS` à `1`, `100000`, puis à `0`, `100001`, When on lance le dashboard, Then les bornes sont acceptées ; chaque autre valeur : code 64, ligne de RG-02 avec les bornes de la clé, aucune page.
- **CA-16** Given une issue passée `En cours` il y a 3 jours puis dont un autre champ (`commits`, texte) a été modifié hier, et un besoin passé `Spécifié` il y a 10 jours dont la cellule « Décisions » a changé hier, When on génère le dashboard, Then leurs cartes affichent `âge : 3 j` et `âge : 10 j` ; Given un changement il y a 5 heures, Then `âge : < 1 j` ; Given les colonnes du backlog dans un autre ordre, Then le résultat est le même.
- **CA-17** Given une issue `À faire` dans le dossier courant et passée `En cours` il y a 2 jours et demi sur sa branche retenue (déduite), When on génère le dashboard, Then sa carte `En cours` affiche `âge : 2 j` lu sur la branche ; Given la même transition copiée sur une seconde branche plus récente non retenue, Then elle n'est pas lue ; Given un commit de fusion qui seul ferait apparaître le changement, Then il est ignoré.
- **CA-18** Given des issues `En cours` d'âge 1 j et 3 j, `En revue` d'âge exactement 1 j (86 400 s) et 1 j et 1 h, un besoin `Spécifié` de 15 j, un besoin `En cours` de 30 j, un besoin `En revue` de 10 j et une issue `À faire` de 60 j, seuils par défaut, When on génère le dashboard, Then seules l'issue `En cours` de 3 j, l'issue `En revue` de 1 j et 1 h et le besoin `Spécifié` portent `trop vieille (seuil <s> j)` et la classe de signal ; les besoins `En cours` et `En revue` affichent `âge : 30 j` et `âge : 10 j` sans signal ; Given le seuil à 0, Then aucun signal dans sa colonne.
- **CA-19** Given un statut modifié dans le dossier courant sans commit, un fichier d'issue jamais commité, une issue dont le dernier changement date de 120 jours, un dépôt sans commit et un commit daté dans le futur, When on génère le dashboard aux bornes par défaut, Then les cartes affichent respectivement `âge : < 1 j (statut non commité)`, `âge inconnu`, `âge inconnu`, `âge inconnu` et `âge : < 1 j`, aucune n'est signalée trop vieille, et le code est 0.
- **CA-20** Given des dépôts jetables de 3, 12 puis 50 issues et 20 puis 200 besoins, avec 0, 3 puis 10 branches retenues, et 50 puis 2 000 commits dans la fenêtre, When on compte les appels Git d'une génération, Then l'âge et les mesures ajoutent exactement un appel par rapport à la génération d'avant ce besoin, le même pour toutes les tailles ; Given des changements de statut datés de 100 jours et placés au-delà du 1 000e commit récent, Then aux bornes par défaut ils ne sont pas lus (`âge inconnu`, sans signal) ; Given `HISTORY_DAYS=120` puis `HISTORY_COMMITS=5000`, Then chacun redevient lisible et donne son âge ; Given `HISTORY_DAYS=7`, Then un changement de 10 jours donne `âge inconnu`.

### Mesures, lecture seule, documentation, version (F-34)
- **CA-21** Given 5 issues passées `En cours` puis `Fait` dans la période avec des durées de cycle de 1,0 j, 2,0 j, 2,5 j, 4,0 j et 10,0 j, When on génère le dashboard, Then la section « Pilotage » affiche `Temps de cycle (4 semaines) : moyen 3,9 j, médian 2,5 j, sur 5 issue(s)` ; Given 4 issues de 1, 2, 3 et 5 jours, Then `moyen 2,8 j, médian 2,5 j` ; Given 2 issues de 2,2 j et 2,3 j (moyenne 2,25 j), Then `moyen 2,3 j` (demi arrondi vers le haut).
- **CA-22** Given une issue `Fait` il y a 29 jours, une issue `Fait` sans changement vers `En cours` lu, une issue `Abandonnée`, une issue `Fait` sur sa branche non fusionnée et une issue passée `Fait` puis réécrite sur une autre branche lue, When on génère le dashboard, Then la première n'est pas comptée, la deuxième est comptée dans le débit et exclue du temps de cycle, la troisième n'est pas comptée, la quatrième est comptée, la cinquième une seule fois (date de fin = plus ancienne) ; Given aucune issue terminée dans la période, Then `aucune issue terminée` et un débit `0 · 0 · 0 · 0 (total 0)`.
- **CA-23** Given des issues terminées il y a 27, 20, 15, 8 jours, 7 jours moins une minute, 3 jours et 1 heure, When on génère le dashboard, Then le débit est `1 · 2 · 1 · 3 (total 7)` (semaine la plus ancienne d'abord, bornes de RG-21) ; Given une issue terminée à maintenant − 28 j plus une minute, Then elle compte en S1 ; à maintenant − 21 j plus une minute, en S2 ; à maintenant − 21 j moins une minute, en S1.
- **CA-24** Given un dépôt de fixtures riche (dépassements, cartes vieilles, mesures, branches retenues, worktrees), When on génère le dashboard puis lance `statuts.sh` et `etat-issues.sh --prochaine`, Then `backlog.md`, `docs/`, les refs, l'index, l'arbre de travail, la liste des worktrees et les journaux de références sont identiques avant et après, sans `index.lock`, la seule écriture étant la page.
- **CA-25** Given la documentation livrée (RG-28), When on la lit, Then `factory/README.md` donne les huit clés, leurs défauts, bornes et valeurs refusées, A19 avec son texte exact, l'âge, `trop vieille`, la borne de l'historique, la section « Pilotage » et la limite de `--prochaine` ; les en-têtes des quatre scripts aussi ; les plages de codes citées incluent A19 ; aucun fichier de propriété de l'utilisateur (`backlog.md`) n'est modifié par la livraison.
- **CA-26** Given le dépôt livré, When on lit `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then la version est la suivante libre (supérieure à toute version déjà livrée), le CHANGELOG décrit F-33 et F-34, et l'UPGRADE donne la migration « remplacer `factory/` », les huit clés facultatives, le changement de comportement de `--prochaine` avec le défaut 3 et le moyen de retrouver l'ancien (0), et l'absence de migration de données.
- **CA-27** Given des dépôts aux limites et seuils à 0 et sans historique de statut, When on lance la suite existante de `run.sh`, `statuts.sh`, `etat-issues.sh` (sans option et `--prochaine`), `dashboard.sh` (hors lignes d'âge, section « Pilotage », date et durées) et `fin-issue.sh` sur une issue, Then sorties et codes sont ceux d'avant ce besoin ; `scripts/fin-issue.sh` n'a aucune ligne modifiée.
- **CA-28** Given `factory/scripts/tests/run.sh`, When on le lance, Then CA-01 à CA-28 et CS-01 à CS-05 y figurent, nommés par leur identifiant, dans des dépôts jetables isolés (`GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM`, `HOME`), sans réseau, et `scripts/criteres-sans-test.sh` répond OK pour les cinq issues.

## 6. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : l'intégrité de ce que l'utilisateur lit pour piloter (une limite, un âge ou une mesure faussés) ; la règle de démarrage de l'orchestrateur (ne pas la rendre inopérante en silence) ; la sûreté du poste (le dashboard tourne en boucle sans surveillance, une borne d'historique démesurée l'épuiserait) ; le dépôt (lecture seule).
- **Acteurs** : une PR ou un collaborateur qui écrit un `backlog.md`, un fichier d'issue, un message, une date ou une configuration Git hostile ; une configuration versionnée (`.factory.conf`) ou d'environnement (`FACTORY_<CLÉ>`) hostile ou fautive ; un agent qui édite ces fichiers.
- **Points d'entrée** : les huit clés ; l'historique Git lu (contenu des versions de `backlog.md` et des issues, dates, noms de branche) ; la configuration du dépôt (`.gitattributes`, pilotes de diff). Tout est **donnée non fiable**.

### Catégories
- **A01 Contrôle d'accès / traversée** : lecture seule (RG-25, CA-24) ; chemins lus fixes (`backlog.md`, `docs/issues/`), aucun chemin ni référence dérivé d'une valeur lue (branches retenues validées comme au PRD 003, préfixées `refs/heads/`, une branche ambiguë n'est jamais lue).
- **A02, A07, A10** : non applicables (aucun secret, aucune identité, aucune requête sortante).
- **A03 Injection** : valeurs lues jamais évaluées, exécutées, ni utilisées comme motif ou option (RG-27) ; échappement HTML de toute valeur, classes et couleurs d'une liste fixe (CS-02) ; aucun programme configuré exécuté pendant la lecture de l'historique (RG-20, CS-03) ; valeurs de configuration validées en liste blanche sur le texte avant tout calcul ou tout passage à Git (CS-01, CS-05).
- **A04 Conception** : échec fermé : une clé refusée n'est jamais lue comme 0 ou comme le défaut (RG-02), et `--prochaine` en code 64 ne fait rien démarrer (RG-14) ; un dépassement reste un signal, jamais un blocage du contrôle ; le démarrage au-delà de la limite exige une demande explicite de l'utilisateur pour une issue nommée ; un âge inconnu n'est pas un signal ; coût borné, bornes de l'historique plafonnées (RG-01, RG-20, RG-26, CS-04, CS-05) ; aucun statut recopié (table unique).
- **A05 Configuration** : défauts sûrs (3, seuils de D-102, 90 jours et 1 000 commits) ; message de refus fixe, sans la valeur ; pas de trace brute dans la page.
- **A06** : aucune dépendance ajoutée.
- **A08 Intégrité** : l'historique Git peut être réécrit et les dates de commit sont déclarées par leur auteur : âge et mesures sont des indicateurs, pas des preuves (risque résiduel accepté, la fusion par l'utilisateur reste le filet) ; aucune donnée lue n'est désérialisée.
- **A09 Journalisation** : pas de journal ajouté ; sortie d'erreur sans valeur lue.

Risque résiduel accepté : une date de commit falsifiée fausse l'âge et les mesures ; une modification non commitée sur une branche d'un autre worktree n'est pas vue par l'âge ; aux bornes maximales (3650 jours, 100 000 commits), la génération est plus lente (choix explicite de l'utilisateur, plafonné).

### Validation des entrées
| Entrée | Règle | Refus |
|---|---|---|
| Limites et seuils (six clés) | entier ASCII 0 à 999, sans zéro initial ni signe ni espace intérieur | code 64, ligne fixe sans la valeur |
| `HISTORY_DAYS` | entier ASCII 1 à 3650, même forme | code 64, ligne fixe sans la valeur |
| `HISTORY_COMMITS` | entier ASCII 1 à 100000, même forme | code 64, ligne fixe sans la valeur |
| Statut lu dans l'historique | comparé comme texte ; statut de la table pour être courant | ignoré comme statut courant |
| Date de commit | entier, de 0 à l'an 9999 | changement ignoré |
| Identifiant, cellule, nom de branche, message | donnée, échappée en HTML, jamais exécutée | échappé |
| Historique | `HISTORY_DAYS` jours, `HISTORY_COMMITS` commits au plus, `backlog.md` et `docs/issues/` seuls | non lu |

### Critères d'acceptation de sécurité
- **CS-01** Given chacune des six clés de limite et de seuil à `$(touch marque)`, `` `touch marque` ``, `3;touch marque`, `999999999999999999999`, `-0`, `+3`, ` 3 4`, `3` suivi d'un retour chariot, dans `.factory.conf`, `.factory.local.conf` et `FACTORY_<CLÉ>`, When on lance `statuts.sh`, `etat-issues.sh --prochaine` et le dashboard, Then code 64, ligne exacte de RG-02 sans la valeur ni caractère de contrôle, aucune page, le fichier `marque` n'existe pas, et aucun dépassement arithmétique ne fait accepter la valeur.
- **CS-02** Given des valeurs `<img src=x onerror=alert(1)>`, `"><script>alert(1)</script>`, `&amp;'` et `x" class="signal` dans un identifiant d'issue et de besoin, une cellule « Statut » d'une version ancienne de `backlog.md`, un champ `statut` d'une version ancienne d'une issue et un nom de branche retenue valide, When on génère le dashboard, Then aucune balise ni attribut issu d'une valeur n'apparaît brut dans les cartes, les titres de colonne, la section « Pilotage » ni la section « Contrôle des statuts », les cinq caractères sont échappés partout, et aucune classe ni couleur ne vient d'une valeur lue.
- **CS-03** Given un dépôt dont la configuration locale définit un pilote de diff externe et un `textconv` qui créent un fichier `marque`, appliqués par `.gitattributes` à `backlog.md` et `docs/issues/*`, des versions d'issue contenant `statut: $(touch marque)`, un caractère NUL, une ligne de 1 Mio et un en-tête non fermé, des messages de commit imitant une ligne d'historique, et des dates de commit à l'an 2100 et illisibles, When on génère le dashboard, Then `marque` n'existe pas, la génération réussit (code 0), les versions illisibles ne produisent aucun changement de statut, aucune ligne de message n'est prise pour un changement, et la date de l'an 2100 donne `âge : < 1 j`.
- **CS-04** Given un dépôt de 300 issues, 200 besoins et 5 000 commits dans la fenêtre touchant `backlog.md` et `docs/issues/`, When on génère le dashboard aux bornes par défaut, Then il termine sans échec de mémoire, seuls 1 000 commits sont lus (un changement placé dans le 1 001e donne `âge inconnu`), le nombre d'appels Git est le même qu'avec 100 commits, et la durée de génération et son surcoût par rapport à la version précédente sont mesurés et consignés par le test.
- **CS-05** Given `HISTORY_DAYS` puis `HISTORY_COMMITS` à `$(touch marque)`, `` `touch marque` ``, `90;touch marque`, `--all`, `-1`, `+90`, `1e9`, `0x5A`, `090`, `９０`, `99999999999999999999` (dépassement arithmétique), `100001`, `3651`, ` 90 1`, `90` suivi d'un retour chariot, et vide, dans `.factory.conf`, `.factory.local.conf` et `FACTORY_<CLÉ>`, When on lance le dashboard (une génération et `--boucle`), Then code 64, la ligne exacte de RG-02 avec les bornes de la clé, sans la valeur ni caractère de contrôle, aucune page, le fichier `marque` n'existe pas, et le `git` de comptage n'est jamais appelé avec une option ou un argument tiré de la valeur ; `statuts.sh` et `etat-issues.sh --prochaine` ne lisent pas ces clés (sortie et code inchangés).

## 7. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| D-102 (2026-11-28) | Limites ≤ 3 sur issues `En cours`, issues `En revue`, besoins `En cours`, réglables (0 = sans limite), autres colonnes sans limite ; dépassement = signal (couleur, avis), pas une erreur ; pas de démarrage tant que la limite est atteinte ; âge depuis le dernier commit qui a changé le statut, seuils 2 j, 1 j, 14 j réglables ; temps de cycle moyen et médian, débit hebdomadaire, 4 semaines, lus dans Git | RG-01 à RG-24, CA-01 à CA-23 |
| Q-01 à Q-04 (2026-11-28) | Réponses de l'utilisateur, section 8 | RG-01, RG-02, RG-12, RG-14, RG-18 à RG-20, CA-13, CA-15, CA-18, CA-20, CS-05 |
| D-17, RG-21 du PRD 003 ; F-10 | coût Git borné, jamais un appel par issue | RG-15, RG-20, RG-26, CA-14, CA-20, CS-04 |
| D-21 (PRD 004) | lecture seule, contrôle de l'état courant | RG-08, RG-25, CA-06, CA-24 |
| D-45 (PRD 008) | génération en erreur pendant la boucle : page précédente gardée | RG-11, CA-09 |
| D-46 (PRD 009) | règle 5 et clés de l'orchestrateur | RG-14, CA-13 |
| D-121 (2026-11-29) | Clé(s) nouvelle(s) nommée(s) en anglais (les huit clés de limite, d’âge et d’historique ; PRD 020, section 2.6) ; clés déjà livrées citées sous leur ancien nom, renommées par le PRD 020 avec transition | noms seulement, critères inchangés |

## 8. Décisions du cadrage
Questions posées à l'utilisateur à la première rédaction, tranchées le 2026-11-28 ; aucune n'est ouverte.
- **Q-01** (F-34, RG-20) Fenêtre de l'historique lu. Réponse : option (b). Bornée par défaut à 90 jours et 1 000 commits, réglable par deux clés de `.factory.conf` (`HISTORY_DAYS`, `HISTORY_COMMITS`), aux valeurs refusées par la même règle que les autres clés (code 64) ; au-delà de la borne, la carte affiche `âge inconnu`, sans signal. Appliquée en RG-01, RG-02, RG-18, RG-20, CA-15, CA-20, CS-05.
- **Q-02** (F-34, RG-19) Seuil d'âge des besoins `En cours` et `En revue`. Réponse : option (a). Aucun seuil : leur âge est affiché, sans signal. Appliquée en RG-19, CA-18.
- **Q-03** (F-33, RG-12) Comment la session sait que la limite est atteinte. Réponse : option (a). `etat-issues.sh --prochaine` ne désigne aucune issue et le dit (code 1, ligne sur la sortie d'erreur). Appliquée en RG-12, RG-13, CA-11, CA-12.
- **Q-04** (F-33, RG-14) Portée de l'arrêt. Réponse : option (a). Seule la limite des issues `En cours` bloque ; l'utilisateur peut faire démarrer une issue en le demandant explicitement. Appliquée en RG-14, CA-13.

## 9. Découpage en issues (indicatif)
Chaque critère est couvert par exactement une issue ; aucune ne dépasse 10 critères.
Dépendances : 016-01, puis 016-02 et 016-03 ; 016-04 après 016-02 (même fichier `dashboard.sh`) ; 016-05 après 016-03 et 016-04 (lecture d'historique partagée, documentation finale). 016-03 touche la skill `deliver` et `AGENTS.md` : après 013-03 (découpage de la skill, F-30) et 015-01 (règle 9), mêmes fichiers.

| Issue | Contenu | Critères |
|---|---|---|
| 016-01 | Clés de limite (défauts, refus code 64), liste des huit clés et modèle `.factory.conf`, compte des colonnes, avis A19, coût et lecture seule de `statuts.sh` | CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CS-01 |
| 016-02 | Titres des colonnes limitées (compte, limite, couleur, textes), clé refusée au dashboard, A19 dans le contrôle | CA-07, CA-08, CA-09, CA-10 |
| 016-03 | `--prochaine` à la limite, prochaine issue prête au dashboard, règle 5 (skill `deliver`, `AGENTS.md` et modèle, demande explicite), coût | CA-11, CA-12, CA-13, CA-14 |
| 016-04 | Clés de seuil et de borne de l'historique, lecture bornée de l'historique, âge des cartes, carte trop vieille, cas limites, coût, données hostiles | CA-15, CA-16, CA-17, CA-18, CA-19, CA-20, CS-02, CS-03, CS-05 |
| 016-05 | Section « Pilotage » (temps de cycle, débit), lecture seule globale, documentation, version, CHANGELOG, UPGRADE, non-régression, tests regroupés, volume | CA-21, CA-22, CA-23, CA-24, CA-25, CA-26, CA-27, CA-28, CS-04 |

## QUESTIONS : aucune
