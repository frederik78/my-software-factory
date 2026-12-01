---
id: 022-01
titre: Découpage de la suite : en-tête et fin communs, chargement de fichiers de tests, lancement seul
prd: docs/prd/022-decoupage-suite-de-tests.md
besoin: F-45
statut: Fait
depend_de: [013-01]
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CS-01, CS-02, CS-03]
branche: feat/022-01-mecanisme-fichiers-de-tests
commits: [531ba11, 578177e, b05ab84, daa09f4, 7c1a6f4, 4b2e858]
revue: docs/reviews/022-01.md
---

## Objectif
`run.sh` sait charger des fichiers de tests `factory/scripts/tests/<nom>.sh` (liste ordonnée, contrôlée, fermée par défaut) avec un en-tête et une fin écrits une seule fois dans `factory/scripts/tests/lib/` ; chaque fichier de tests se lance seul avec le résumé partiel du PRD 013 ; sections, options, index des chemins, arrêt sur commande introuvable et inventaire du garde-fou fonctionnent à travers les fichiers (RG-01, RG-02, RG-06 à RG-18). Les sections réelles restent dans `run.sh` (liste vide) jusqu'à 022-02.

## Périmètre
- Dans : `lib/entete.sh` et `lib/fin.sh` (RG-02), `run.sh` orchestrateur avec ses deux repères (RG-01) ; liste de chargement, outils déclarés (`reprise-branches.sh`, inchangé, D-137), contrôle de RG-08 et raison `chargement interrompu` (RG-09) ; chargement dans le shell principal et ligne de l'arrêt sur commande introuvable relative au fichier (RG-10) ; lancement seul, initialisation unique, résumé partiel, usage, bibliothèque exécutée (RG-11 à RG-13) ; sections dans les fichiers, options et partie commune (RG-14, RG-15) ; index par fichier (RG-16) ; texte à plat et adaptations des cas qui lisent `run.sh` (RG-17, RG-18, D-137) ; modes (RG-06). Les cas de cette issue vont dans `suite.sh` quand 022-02 range les sections (D-137) ; d'ici là, dans `run.sh`.
- Hors : déplacement des sections réelles, `lib/communs.sh`, preuves de non-régression complète et de durée, outils, documentation, version (022-02).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs01_…`). Texte du PRD :
- **CA-01** Given la suite factice à plusieurs fichiers, When on lance `run.sh` sans option, Then les vérifications de A puis de B et C tournent dans cet ordre, une fonction de la bibliothèque est visible dans `a.sh` et `b.sh`, la dernière ligne est `TESTS OK : <n> vérifications`, code 0 ; avec un échec dans C, le récapitulatif nomme le cas puis `TESTS EN ECHEC : 1 sur <n>`, code 1.
- **CA-02** Given la même suite, When on lance `bash …/b.sh`, puis `…/b.sh x`, puis `run.sh` (qui charge `b.sh`), Then d'abord `Sélection : 2 section(s) sur 3 (2, 3)`, les seules vérifications de B et C, `TESTS PARTIELS OK : <n> vérifications, 2 section(s) sur 3`, code 0 (avec un échec : `TESTS PARTIELS EN ECHEC : 1 sur <n>, 2 section(s) sur 3`, code 1) ; puis la ligne d'usage de RG-13, code 64, aucune vérification ; puis un seul dossier `factory-tests.*` créé pour toute l'exécution et chaque vérification de B comptée une fois.
- **CA-03** Given la même suite et un dépôt jetable, When on lance `--section B`, `--lister-sections`, puis `--touchees <base>` après une modification des seules lignes de B dans `b.sh`, puis d'un fichier de la bibliothèque, puis d'une ligne de `a.sh` avant sa première section, Then seule B (`… 1 section(s) sur 3`) ; trois lignes numérotées 1 (A), 2 (B), 3 (C) ; seule B ; `Sélection : toute la suite (partie commune de run.sh modifiée)` et le résumé complet ; seule A.
- **CA-04** Given une section B de `b.sh` qui cite `docs/b.md` sans le déclarer à la ligne `<k>` de `b.sh`, When on lance le contrôle de l'index sur la suite factice, puis sur la suite réelle, Then `Index des sections : B cite docs/b.md sans le couvrir (ligne <k>)` ; sur la suite réelle, aucun échec.
- **CA-05** Given `b.sh` qui appelle une commande introuvable à sa ligne `<k>`, seule puis comme première commande d'un pipeline, When on lance `run.sh` puis `bash …/b.sh`, avec bash 5 puis `/bin/bash`, Then chaque fois la vérification suivante n'est pas lancée, dernière ligne `GARDE-FOU : commande introuvable (<commande>, ligne <k>) : arrêt de la suite`, code 2, aucune ligne `TESTS …`, dossier temporaire supprimé.
- **CA-06** Given successivement : la liste qui nomme `absent.sh` ; un fichier `x.sh` du dossier non listé ; `b.sh` remplacé par un lien symbolique vers une copie ; un fichier de la bibliothèque retiré ; `a.sh` dont une ligne de premier niveau fait `return` avant sa section, When on lance `run.sh`, `run.sh --lister-sections` et `bash …/b.sh`, Then chaque fois la ligne `GARDE-FOU : fichier de tests …` de la raison attendue avec le nom, code 2, aucune vérification, aucune ligne `TESTS …` ; un projet dont la commande de build est ce `run.sh` finit en `VERIFY ECHEC (code 2)`.
- **CA-07** Given la suite factice où `b.sh` définit une fonction d'aide d'écriture `f_b` avec son garde-fou et déclare `verifier "ca99_…"`, When on lance l'inventaire du garde-fou (PRD 014, CA-04) et la recherche de présence d'un cas `ca99_` sur son texte à plat, puis `entete_run` et `r12_suite` sur le texte à plat de la suite réelle, Then `f_b` est recensée et refuse depuis un dépôt factice, `ca99_` est trouvé, et la suite factice fabriquée depuis l'en-tête et la fin donne `TESTS OK : 1 vérifications` pour un cas vert.
- **CS-01** Given un dépôt factice avec un commit, When on y lance `bash <suite factice>/b.sh` (dont une section appelle une fonction d'aide d'écriture et commite par l'enveloppe Git), puis on exécute directement chaque fichier de la bibliothèque, Then le fichier de tests écrit et commite seulement sous son dossier temporaire (dépôt factice identique avant et après, aucun commit d'auteur `t <t@t>`), et chaque fichier de la bibliothèque rend 64 avec sa ligne de RG-13 sans rien créer.
- **CS-02** Given dans le dossier des tests de la suite factice un fichier non listé `$(touch marque).sh`, un fichier non listé dont le nom contient ESC et un saut de ligne, et un `b.sh` lien symbolique vers un script qui crée `marque`, When on lance `run.sh` puis `bash …/a.sh`, Then arrêt code 2 avec la ligne de RG-08, sans caractère de contrôle (`LC_ALL=C grep '[[:cntrl:]]'`), aucune ligne `TESTS …`, et `marque` n'existe nulle part.
- **CS-03** Given une copie de la suite factice, puis de la suite réelle, où le garde-fou d'une fonction d'aide d'écriture définie dans un fichier de tests (et non dans `run.sh` ni la bibliothèque) est retiré, When on lance le cas d'inventaire (PRD 014, CA-04) sur son texte à plat, Then il échoue en nommant cette fonction.

## Preuve attendue
Un test par critère, RED constaté puis GREEN, sur la suite factice à plusieurs fichiers (et `/bin/bash` 3.2 pour CA-05) ; liste des cas existants dont une ligne de lecture est adaptée (RG-18 : fichier, ligne, avant, après, raison) et des cas ajoutés, dans les Notes ; noms et verdicts de la suite réelle avant / après identiques aux cas ajoutés près (listes triées et `diff` dans la PR) ; `scripts/criteres-sans-test.sh 022-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-29 : D-135 : ne pas démarrer avant la clôture de 013-01.
- 2026-11-29 : D-137 : Q-01 à Q-04 tranchées (options A) ; seules les lectures de `run.sh` passent au texte à plat, adaptations et cas ajoutés listés comme au PRD 014, RG-09 ; `reprise-branches.sh` inchangé.
- 2026-12-01 : cas ajoutés : 58, tous verts : 53 dans la section « PRD 022 » de `run.sh` (ca01 à ca06, cs01, cs02) et 5 dans la section du PRD 014 (3 `ca07_`, 2 `cs03_`). Suite réelle avant / après en copie (`git archive`, en série) : 6b4c4af `TESTS OK : 3959 vérifications`, daa09f4 `TESTS OK : 4017 vérifications` ; listes « verdict nom » triées puis `diff` : 0 retrait, 58 ajouts (plus `cs09_…_accepte_<hash>`, qui ne diffère que par le hash du commit).
- 2026-12-01 : lignes de lecture adaptées (RG-18), toutes dans 4b2e858, fichier `factory/scripts/tests/run.sh`, ligne avant → après. Avant : lecture de `"$ici/run.sh"` ou `lire_depot … run.sh` ; après : `$suite_plat` ou `lire_suite_depot` ; raison commune : texte à plat (RG-17, RG-18).
  - `entete_run` 390→56 ; `suite_factice_ecrire` 424→114 (source par défaut) ;
  - ca19 3171→2861 ; `suite` 3279→2969 ; `suite_prd003` 3848→3538 ; `entete_suite` (ca25) 3855→3545 ; ca36 5619→5309 ; `f7_suite` 6033→5723 ; `rp_suite` 7245→6935 ; `ce_sections` 9410→9100 ; `dd_suite` 9930→9620 ;
  - gf (PRD 014) 10064, 10093, 10249, 10284, 10287, 10295, 10310 ; extrait de fin 10347→10037 ; ca11 10469→10159 ; `ar_cas` 10484→10174 ; s13 11213, 11215, 11216 ;
  - exclusions de recherche (`factory/scripts/tests/run.sh` remplacé par `"${suite_exclus[@]}"`) : 2717→2407, 2729→2419, 2933→2623, 2939→2629.
- 2026-12-01 : RED constaté par neutralisation du code en copie jetable, critère par critère ; CA-05 forme « seule » et `b.sh` seul : pas de RED possible (LINENO déjà relatif au fichier).
- 2026-12-01 : décisions en attente de l'utilisateur : `<nom>` d'une bibliothèque exécutée = `lib/entete.sh` (avec `lib/`, recommandé) ; `run.sh` lancé par un autre nom (lien) traité comme un fichier de tests lancé seul (PRD muet).
- 2026-12-01 : `FIN-ISSUE OK 022-01 bf59e3d : 4021 tests, 0 échec, 0 ignoré` ; revue APPROUVÉ en 2 itérations (8 mutations tuées).
- 2026-12-01 : les deux décisions en attente sont acceptées par l'utilisateur (D-139).
