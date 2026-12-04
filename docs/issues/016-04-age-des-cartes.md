---
id: 016-04
titre: Âge des cartes : historique borné, carte trop vieille, données hostiles
prd: docs/prd/016-kanban-pilotage.md
besoin: F-34
statut: Fait
depend_de: [016-02]
criteres: [CA-15, CA-16, CA-17, CA-18, CA-19, CA-20, CS-02, CS-03, CS-05]
branche: feat/016-04-age-des-cartes
commits: [7a3aac0, d600290, d0daecc, d7aa61f, 41e684e, 0f408d7, 1293868, 0220fcc, 2749324, fa0ac93, bd93060, 6046b80]
revue: docs/reviews/016-04.md
---

## Objectif
Chaque carte du dashboard affiche depuis combien de jours elle est dans sa colonne, d'après le dernier commit qui a changé son statut. Une carte d'une colonne à seuil qui dépasse ce seuil porte la mention `trop vieille`. Le tout ajoute au plus un appel Git, lit un historique borné et réglable, et sans aucune exécution de valeur lue (RG-16 à RG-20, RG-26, RG-27).

## Périmètre
- Dans :
  - les clés `MAX_AGE_…`, `HISTORY_DAYS` et `HISTORY_COMMITS` (lecture et refus par le dashboard, RG-01, RG-02) ;
  - le changement de statut et l'âge, avec leurs cas limites (RG-16 à RG-18) ;
  - la carte trop vieille ; les besoins `En cours` et `En revue` sans seuil (RG-19) ;
  - la lecture bornée de l'historique (RG-20) ;
  - le coût d'un appel Git (RG-26) ;
  - l'échappement HTML et la neutralisation des pilotes de diff (RG-27).
- Hors :
  - la section « Pilotage » (temps de cycle, débit), qui réutilise la même lecture : 016-05 ;
  - le test de volume CS-04 : 016-05 ;
  - les titres de colonne : 016-02.

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca15_…`, `cs02_…`). Texte du PRD :
- **CA-15** Given les trois clés `MAX_AGE_…` à `0`, `999`, puis aux valeurs refusées de CA-02, et `HISTORY_DAYS` à `1`, `3650`, puis à `0`, `3651`, et `HISTORY_COMMITS` à `1`, `100000`, puis à `0`, `100001`, When on lance le dashboard, Then les bornes sont acceptées ; chaque autre valeur : code 64, ligne de RG-02 avec les bornes de la clé, aucune page.
- **CA-16** Given une issue passée `En cours` il y a 3 jours puis dont un autre champ (`commits`, texte) a été modifié hier, et un besoin passé `Spécifié` il y a 10 jours dont la cellule « Décisions » a changé hier, When on génère le dashboard, Then leurs cartes affichent `âge : 3 j` et `âge : 10 j` ; Given un changement il y a 5 heures, Then `âge : < 1 j` ; Given les colonnes du backlog dans un autre ordre, Then le résultat est le même.
- **CA-17** Given une issue `À faire` dans le dossier courant et passée `En cours` il y a 2 jours et demi sur sa branche retenue (déduite), When on génère le dashboard, Then sa carte `En cours` affiche `âge : 2 j` lu sur la branche ; Given la même transition copiée sur une seconde branche plus récente non retenue, Then elle n'est pas lue ; Given un commit de fusion qui seul ferait apparaître le changement, Then il est ignoré.
- **CA-18** Given des issues `En cours` d'âge 1 j et 3 j, `En revue` d'âge exactement 1 j (86 400 s) et 1 j et 1 h, un besoin `Spécifié` de 15 j, un besoin `En cours` de 30 j, un besoin `En revue` de 10 j et une issue `À faire` de 60 j, seuils par défaut, When on génère le dashboard, Then seules l'issue `En cours` de 3 j, l'issue `En revue` de 1 j et 1 h et le besoin `Spécifié` portent `trop vieille (seuil <s> j)` et la classe de signal ; les besoins `En cours` et `En revue` affichent `âge : 30 j` et `âge : 10 j` sans signal ; Given le seuil à 0, Then aucun signal dans sa colonne.
- **CA-19** Given un statut modifié dans le dossier courant sans commit, un fichier d'issue jamais commité, une issue dont le dernier changement date de 120 jours, un dépôt sans commit et un commit daté dans le futur, When on génère le dashboard aux bornes par défaut, Then les cartes affichent respectivement `âge : < 1 j (statut non commité)`, `âge inconnu`, `âge inconnu`, `âge inconnu` et `âge : < 1 j`, aucune n'est signalée trop vieille, et le code est 0.
- **CA-20** Given des dépôts jetables de 3, 12 puis 50 issues et 20 puis 200 besoins, avec 0, 3 puis 10 branches retenues, et 50 puis 2 000 commits dans la fenêtre, When on compte les appels Git d'une génération, Then l'âge et les mesures ajoutent exactement un appel par rapport à la génération d'avant ce besoin, le même pour toutes les tailles ; Given des changements de statut datés de 100 jours et placés au-delà du 1 000e commit récent, Then aux bornes par défaut ils ne sont pas lus (`âge inconnu`, sans signal) ; Given `HISTORY_DAYS=120` puis `HISTORY_COMMITS=5000`, Then chacun redevient lisible et donne son âge ; Given `HISTORY_DAYS=7`, Then un changement de 10 jours donne `âge inconnu`.
- **CS-02** Given des valeurs `<img src=x onerror=alert(1)>`, `"><script>alert(1)</script>`, `&amp;'` et `x" class="signal` dans un identifiant d'issue et de besoin, une cellule « Statut » d'une version ancienne de `backlog.md`, un champ `statut` d'une version ancienne d'une issue et un nom de branche retenue valide, When on génère le dashboard, Then aucune balise ni attribut issu d'une valeur n'apparaît brut dans les cartes, les titres de colonne, la section « Pilotage » ni la section « Contrôle des statuts », les cinq caractères sont échappés partout, et aucune classe ni couleur ne vient d'une valeur lue.
- **CS-03** Given un dépôt dont la configuration locale définit un pilote de diff externe et un `textconv` qui créent un fichier `marque`, appliqués par `.gitattributes` à `backlog.md` et `docs/issues/*`, des versions d'issue contenant `statut: $(touch marque)`, un caractère NUL, une ligne de 1 Mio et un en-tête non fermé, des messages de commit imitant une ligne d'historique, et des dates de commit à l'an 2100 et illisibles, When on génère le dashboard, Then `marque` n'existe pas, la génération réussit (code 0), les versions illisibles ne produisent aucun changement de statut, aucune ligne de message n'est prise pour un changement, et la date de l'an 2100 donne `âge : < 1 j`.
- **CS-05** Given `HISTORY_DAYS` puis `HISTORY_COMMITS` à `$(touch marque)`, `` `touch marque` ``, `90;touch marque`, `--all`, `-1`, `+90`, `1e9`, `0x5A`, `090`, `９０`, `99999999999999999999` (dépassement arithmétique), `100001`, `3651`, ` 90 1`, `90` suivi d'un retour chariot, et vide, dans `.factory.conf`, `.factory.local.conf` et `FACTORY_<CLÉ>`, When on lance le dashboard (une génération et `--boucle`), Then code 64, la ligne exacte de RG-02 avec les bornes de la clé, sans la valeur ni caractère de contrôle, aucune page, le fichier `marque` n'existe pas, et le `git` de comptage n'est jamais appelé avec une option ou un argument tiré de la valeur ; `statuts.sh` et `etat-issues.sh --prochaine` ne lisent pas ces clés (sortie et code inchangés).

## Preuve attendue
Un test par critère, RED constaté puis GREEN.
- Les dates des commits sont fixées par `GIT_COMMITTER_DATE`, relativement à maintenant.
- Le compte des appels Git se fait par un `git` de comptage, avant et après la livraison.
- La PR montre un extrait de carte avec son âge et le signal `trop vieille`.
- `scripts/criteres-sans-test.sh 016-04` doit répondre OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : livrée après les issues P1 (014, 015-01, 013).
- 2026-11-28 : Q-01 (b), réponse de l'utilisateur : la borne de l'historique est réglable (`HISTORY_DAYS`, `HISTORY_COMMITS`), et au-delà la carte affiche « âge inconnu », sans signal. Q-02 (a) : pas de seuil pour les besoins `En cours` et `En revue`.
- 2026-11-28 : CA-20 compte un seul appel pour l'âge et les mesures. La lecture livrée ici doit donc déjà fournir ce dont 016-05 aura besoin : dates de fin et passage à `En cours`.
- 2026-12-02 : lecture de l'historique en un seul appel `git log -p` (contexte illimité, `--no-merges`, `--no-ext-diff`, `--no-textconv`, `--since`, `--max-count`) sur `HEAD` et les branches retenues (`historique_lire`, `historique_chercher`, `factory/scripts/lib-besoins.sh`) ; il fournit déjà, par élément, la date du dernier changement et celles du plus ancien passage à `En cours` et au dernier statut du cycle (016-05). L'âge est celui du dernier changement lu sur l'ensemble des références lues (une branche retenue d'une autre issue qui porterait le fichier est lue aussi : une seule lecture ne dit pas par quelle référence chaque commit a été atteint).
- 2026-12-02 : un changement n'est lu que si la version nouvelle est lisible (en-tête fermé, sans NUL) et, quand le fichier existait, si l'ancienne l'est aussi ; un commit à la date hors de 1 à l'an 9999 est ignoré ; un statut courant différent de celui du dernier changement lu donne « statut non commité » (RG-18), y compris quand seul un commit de fusion l'a posé.
- 2026-12-02 : écart de texte : CS-05 refuse « 90 » suivi d'un retour chariot dans les trois sources, CS-01 le tolère dans les fichiers (D-141) ; la validation de 016-01 est réutilisée telle quelle (refusé dans `FACTORY_<CLÉ>`, toléré dans `.factory.conf` et `.factory.local.conf`).
- 2026-12-02 : RG-26, mesure sur le dépôt de la factory (526 commits lus sur 90 jours, 9,4 Mo de diff, `git` 0,11 s, le reste en awk) : génération de 13,7 s (develop) à 16,1 s (+2,4 s) ; appels Git avant -> après : 3 issues, 20 besoins, 0 branche, 50 commits 10 -> 11 ; 12 issues, 20 besoins, 3 branches, 50 commits 40 -> 41 ; 50 issues, 200 besoins, 10 branches, 2 000 commits 127 -> 128.
- 2026-12-02 : D-145, décisions de l'utilisateur : un seul appel Git sur `HEAD` et toutes les branches retenues (RG-17 amendé) ; `--max-count` borne les commits qui touchent les chemins lus (RG-20 amendé) ; un fichier d'issue renommé repart à `âge : < 1 j`, gardé tel quel.
- 2026-12-02 : FIN-ISSUE OK 016-04 6046b80 : 4813 tests, 0 échec, 0 ignoré
