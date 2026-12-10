# PRD 038 : durée des sections de la suite et accélération des plus lentes

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** La suite de tests de la factory dure environ 44 minutes sur macOS et 15 minutes 31 dans un conteneur Linux (mesures du 2026-12-10), et elle ne dit pas où passe ce temps.

**Ce que ce besoin change** (besoin F-56)
1. **Afficher.** Chaque section de la suite écrit sa durée, et la suite finit par la liste des 10 plus lentes. Le verdict, le résumé et les codes de sortie ne changent pas.
2. **Accélérer.** Les 10 sections les plus lentes (56 % du temps mesuré) sont accélérées une par une, d'après la mesure, avec un objectif d'au moins 20 % de moins sur leur total. On peut agir sur le code des tests et aussi sur les scripts testés (par exemple le dashboard ou le contrôle des statuts), à condition que leur comportement reste identique.

**Points à ne pas manquer**
- Aucune vérification n'est retirée ni affaiblie, et chaque test garde son propre projet et son propre dépôt.
- Une génération du dashboard d'environ 60 s, qui ne servait qu'à noter une durée de comparaison avec une ancienne version, est retirée (un critère du PRD 016 est amendé, section 2.4).
- Les scripts optimisés sont ceux que les projets utilisent : des sorties de référence enregistrées avant l'optimisation prouvent qu'ils répondent comme avant.

**Hors de ce besoin** : l'exécution en parallèle ou le découpage entre conteneurs (F-57) ; toute modification de ce que la suite vérifie ; tout changement de comportement d'un script, correction de défaut comprise.

Besoin : F-56 (`backlog.md`, demande de l'utilisateur du 2026-12-10 ; réponses de l'utilisateur en section 9). Décisions en vigueur : la suite avant fusion tourne dans Docker (D-160) ; plusieurs suites peuvent tourner en même temps (D-161). Le « produit » est la factory (bash 3.2 à 5, aucune dépendance nouvelle) : les lignes de sortie et codes cités sont des contrats. Pas d'ADR : aucune décision structurante.

## 1. Contexte et mesures

### Observé (2026-12-10, conteneur Linux, 4 processeurs, 3 Go, 141 sections, 939 s)
| Rang | Section (titre abrégé) | Durée |
|---|---|---|
| 1 | dashboard : Pilotage et volume (016-05) | 182 s |
| 2 | consigner.sh | 64 s |
| 3 | statuts : avis A18 (011-02) | 58 s |
| 4 | statuts : sûreté et coût (004-04) | 49 s |
| 5 | dashboard `--boucle` : erreurs et signaux (008-02) | 46 s |
| 6 | lancer-suite.sh | 33 s |
| 7 | dashboard `--boucle` : une génération par tour (008-01) | 26 s |
| 8 | fusionner-issue : préparation | 25 s |
| 9 | dashboard : âge des cartes (016-04) | 25 s |
| 10 | run.sh : garde-fou d'écriture (014-01) | 19 s |

- Total des 10 : 527 s, soit 56 % ; 20 sections : 70 % ; 30 sections : 79 %.
- Même suite sur macOS : environ 44 min. Lancer 2 000 processus : 5,2 s sur macOS, 0,8 s en conteneur ; créer 200 petits dépôts Git : 8,9 s contre 1,7 s.
- Lu dans le journal horodaté d'une exécution : section 1, le cas de volume (`cs04_volume`) prend environ 175 s, avec trois générations mesurées de 41 s, 72 s et 60 s ; la troisième utilise les scripts d'une ancienne version et ne donne lieu à aucune vérification (sa durée est seulement écrite). Sections 3 et 4 : des cas de volume où `statuts.sh` travaille de 11 à 22 s par cas, certains joués deux fois (deux interpréteurs bash).
- **Supposé, non mesuré** : la part de préparation de projets et d'attentes fixes dans les sections 2 et 5 à 10.

### Existant à préserver
- Dernière ligne de la suite : `TESTS OK : <n> vérifications`, `TESTS EN ECHEC : <x> sur <n>` ou `TESTS PARTIELS …` ; lue par `verify-clean.sh` et `fin-issue.sh`.
- Le récapitulatif des échecs précède immédiatement cette ligne (PRD 012) ; `verify-clean.sh` l'y lit.
- Des vérifications comparent la sortie entière d'une petite suite d'essai (PRD 012, 013, 022).
- Chaque section tourne seule (PRD 013) ; la suite n'écrit que dans son dossier temporaire (PRD 014).

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **section lancée** = section de la suite qui tourne dans cette exécution ; **durée d'une section** = temps écoulé entre son ouverture et celle de la section lancée suivante (ou la fin des sections), préparation comprise ; **section visée** = une des 10 du tableau de la section 1 ; **donnée préparée** = projet, dépôt ou fichier fabriqué une fois puis copié pour plusieurs tests ; **script optimisé** = script de la factory, ou partie commune à plusieurs scripts, modifié pour aller plus vite ; **version précédente** = les scripts tels qu'ils sont avant la première optimisation.

### 2.1 Affichage des durées
- **RG-01** Après la dernière ligne d'une section lancée, la suite écrit une seule ligne de durée, en secondes entières (section 4).
- **RG-02** Après la dernière section, la suite écrit la liste des sections les plus lentes : 10 au plus (toutes s'il y en a moins), de la plus lente à la moins lente, à durée égale dans l'ordre d'exécution. Aucune option ni clé ne change ce nombre.
- **RG-03** La liste précède le récapitulatif des échecs et la ligne de résumé : le résumé reste la dernière ligne, le récapitulatif la précède immédiatement.
- **RG-04** L'affichage a lieu toujours, sans option, pour la suite complète comme pour une exécution partielle (`--section`, `--touchees`, fichier de tests lancé seul). `--lister-sections`, un refus d'usage et une sélection vide n'affichent ni durée ni liste.
- **RG-05** Les durées sont une information : elles ne changent ni le verdict, ni le nombre de vérifications, ni les codes de sortie. Aucune durée de section n'est un seuil d'échec.
- **RG-06** Les durées sont visibles seulement dans la sortie de la suite lancée directement (dont la suite avant fusion). `verify-clean.sh` et `fin-issue.sh` ne les recopient pas sur un succès, et leur affichage ne change pas.

### 2.2 Accélération des sections visées
- **RG-07** Chaque section visée reçoit un diagnostic mesuré avant d'être modifiée : part de la préparation, des attentes fixes et de l'exécution du script testé. Une section sans gain possible reste en l'état, avec la raison écrite dans l'issue.
- **RG-08** Aucune vérification n'est retirée, fusionnée, sautée ou affaiblie : mêmes noms, mêmes codes et sorties attendus, mêmes volumes de données, mêmes bornes de temps, mêmes interpréteurs, sur macOS comme sous Linux. La génération de comparaison de la section 2.4 n'est pas une vérification.
- **RG-09** Chaque test garde son propre projet et son propre dépôt. Une donnée préparée n'est jamais le dossier de travail d'un test ; la copie reçue par un test est indépendante (une écriture dans l'une, historique Git compris, n'est visible ni dans la donnée préparée ni dans une autre copie).
- **RG-10** Une donnée préparée est fabriquée par l'exécution qui s'en sert, dans son dossier temporaire, et supprimée avec lui. Rien n'est conservé d'une exécution à l'autre ni partagé entre deux suites simultanées (D-161). Une section lancée seule fabrique ce dont elle a besoin.
- **RG-11** Une attente fixe peut devenir une attente de l'événement attendu, avec un délai maximal au moins égal à l'attente remplacée. Une attente qui prouve qu'il ne se passe rien pendant un temps donné garde sa durée.

### 2.3 Optimisation des scripts testés
- **RG-12** Les scripts de la factory exécutés par les sections visées (dont `dashboard.sh` et `statuts.sh`) peuvent être optimisés quand le diagnostic montre que le temps est le leur, **à comportement identique** : pour les mêmes entrées (dépôt, arguments, configuration, environnement), mêmes sortie standard, sortie d'erreur et code, mêmes fichiers produits, au même contenu, et même état du dépôt ensuite (commits, références, index, worktrees).
- **RG-13** Seules différences admises : la durée, et ce qui varie déjà d'une exécution à l'autre (date de génération, âges calculés depuis cette date, identifiants de commits créés).
- **RG-14** Un script optimisé ne garde aucun résultat d'une exécution à l'autre : aucun cache, aucun fichier ni service nouveau. Un script en lecture seule le reste. Les fichiers temporaires restent hors du dépôt et sont supprimés.
- **RG-15** Un script optimisé garde ses refus (arguments, valeurs de configuration, liens symboliques, chemins hors du dépôt), la neutralisation et l'échappement de ce qu'il recopie, ses bornes (longueurs, volumes lus), et ne demande aucun programme de plus, en bash 3.2 comme en bash 5.
- **RG-16** Un défaut découvert pendant l'optimisation n'est pas corrigé ici : le comportement reste, le défaut est signalé à l'utilisateur.

### 2.4 Amendement du critère CS-04 du PRD 016
- **RG-17** Le cas de volume du dashboard ne génère plus la page avec les scripts d'une ancienne version. Le critère CS-04 du PRD 016 (`docs/prd/016-kanban-pilotage.md`, non modifié) est amendé sur sa fin : « et la durée de génération et son surcoût par rapport à la version précédente sont mesurés et consignés par le test » devient « et la durée de génération est mesurée et consignée par le test ». Le reste du critère est inchangé : mêmes volumes, mêmes générations à 100 et 5 000 commits, mêmes vérifications.

### 2.5 Mesure
- **RG-18** Référence « avant » : suite complète avec l'affichage des durées, avant toute accélération. Mesure « après » : mêmes conditions (conteneur Linux, 4 processeurs, 3 Go, même image, une seule suite à la fois sur la machine). Médiane de 3 exécutions de chaque côté, par section et au total.
- **RG-19** Objectif : la somme des 10 sections visées baisse d'au moins 20 % par rapport à la référence (sur les mesures du 2026-12-10 : de 527 s à 421 s au plus). Un objectif non atteint est remonté à l'utilisateur avec les diagnostics ; il ne se rattrape jamais en retirant une vérification.
- **RG-20** macOS : une exécution avant et une après, chiffres consignés, sans seuil.

## 3. Modèle de données (métier)
Une durée de section : titre de la section (tel qu'affiché à son ouverture) et nombre entier de secondes, 0 ou plus. Rien n'est enregistré dans un fichier du dépôt.

## 4. Contrats d'interface

| Sortie | Forme | Quand |
|---|---|---|
| Durée d'une section | `  durée de la section : <s> s` | après chaque section lancée (RG-01) |
| En-tête de la liste | `Sections les plus lentes (<k> sur <m> lancée(s), <t> s au total) :` | une fois, après la dernière section |
| Ligne de la liste | `  <rang>. <s> s : <titre>` | `<k>` fois |

`<t>` est la somme des durées de toutes les sections lancées. Tout le reste de la sortie de la suite, ses options, son message d'usage et ses codes (0, 1, 2, 64) sont inchangés. Ce contrat amende, pour ces seules lignes, les exigences « sortie inchangée » des PRD 012, 013 et 022.

Les contrats des scripts optimisés (options, sorties, codes, fichiers) ne changent pas (RG-12).

## 5. Cas limites
- Suite arrêtée par un garde-fou, une interruption ou un chargement incomplet : les durées des sections terminées restent affichées ; ni liste ni résumé.
- Section de moins d'une seconde : `0 s`.
- Horloge de la machine reculée pendant une section : la durée affichée est `0 s`, jamais négative.
- Plusieurs suites en même temps : les durées reflètent la machine chargée ; chaque suite n'affiche que les siennes.
- Résultat vert réutilisé par `verify-clean.sh` : aucune suite ne tourne, aucune durée.
- Une section qui lance une petite suite d'essai : les durées de celle-ci restent dans la sortie capturée par le test et n'entrent pas dans la liste de la suite principale.
- Script optimisé et entrées limites : dépôt sans commit, `backlog.md` ou dossier d'issues absent, fichier sans saut de ligne final, fins de ligne CRLF, caractères non ASCII, très grands volumes : comportement de la version précédente (RG-12).
- Script optimisé interrompu (signal) : mêmes effets que la version précédente ; aucune page ni écriture partielle nouvelle.

## 6. Sécurité

### Modèle de menaces
Acteurs : l'utilisateur et les agents qui lancent la suite et les scripts ; un contenu du dépôt écrit par un agent ou un tiers (backlog, en-têtes d'issue, revues, noms de branche et de fichier, titres de section, noms de test, fichiers de configuration). Actifs : le verdict de la suite et des contrôles (statuts, fusion), le dépôt, la page du dashboard, le dossier personnel de la machine. Points d'entrée : ces contenus, les arguments, les variables d'environnement, les données préparées.

| Catégorie | Mesure ou non-applicabilité |
|---|---|
| A01 Contrôle d'accès | Aucun compte ni ressource d'un tiers. Les écritures de la suite restent dans son dossier temporaire ; les scripts optimisés ne lisent ni n'écrivent rien de plus qu'avant (RG-10, RG-14, CS-03, CS-05). |
| A02 Cryptographie | Non applicable : ni secret ni donnée sensible ; aucune donnée préparée ne vient d'un fichier de secrets (CS-03). |
| A03 Injection | Titres neutralisés, durées faites de chiffres seuls ; une optimisation n'évalue aucune valeur lue (ni commande, ni motif, ni calcul) et garde neutralisation et échappement HTML (CS-01, CS-02, CS-04). |
| A04 Conception | Menaces principales : un faux vert de la suite et un contrôle des statuts devenu plus permissif (RG-08, RG-12, CA-11, CA-12, CA-19, CA-20, CS-01). |
| A05 Configuration | Aucune clé ni option nouvelle ; refus des valeurs invalides inchangés ; environnement Git isolé de la suite inchangé (CA-21, CS-03). |
| A06 Composants | Aucune dépendance ajoutée (CA-09, CA-22). |
| A07 Authentification | Non applicable : aucune. |
| A08 Intégrité | Ni donnée préparée ni résultat réutilisé d'une exécution à l'autre ou partagé (RG-10, RG-14, CA-14, CS-05). |
| A09 Journalisation | La sortie n'ajoute que des titres et des nombres, sans chemin personnel ni variable d'environnement ; les messages des scripts sont inchangés (CS-02, CA-19). |
| A10 SSRF | Non applicable : aucune requête réseau, avant comme après (CS-05). |

Autorisation par ressource : sans objet. Validation des entrées : aucun champ d'entrée nouveau ; les titres de section gardent les règles du PRD 013 ; les champs lus par les scripts optimisés gardent les formes, bornes et refus de leurs PRD (RG-15).

## 7. Critères d'acceptation

### Affichage
- **CA-01** Given une suite d'essai à plusieurs sections, When on la lance sans option, Then chaque section est suivie d'exactement une ligne de durée, après sa dernière vérification et avant le titre suivant.
- **CA-02** Given une suite d'essai de 12 sections dont une attend 3 s et une autre 2 s, When elle finit, Then la liste a 10 lignes, ces deux sections aux rangs 1 et 2 avec au moins 3 s et 2 s, les durées ne croissent jamais d'un rang au suivant, les égalités suivent l'ordre d'exécution et `<t>` est la somme des lignes de durée.
- **CA-03** Given moins de 10 sections lancées (suite courte, `--section`, `--touchees`, fichier de tests lancé seul), When l'exécution finit, Then la liste ne contient que les sections lancées, `<k>` égale `<m>`, et la ligne `TESTS PARTIELS …` reste la dernière quand l'exécution est partielle.
- **CA-04** Given `--lister-sections`, une option refusée ou une sélection vide, When on lance la suite, Then ni durée ni liste n'apparaît et la sortie et le code sont ceux de la version précédente.
- **CA-05** Given une suite d'essai avec des échecs, When on la lance directement puis par `verify-clean.sh`, Then la liste précède le récapitulatif, le récapitulatif précède immédiatement le résumé, et le bloc des tests en échec, la ligne `Tests :` et les codes sont ceux de la version précédente.
- **CA-06** Given la même suite d'essai, verte puis en échec, When on retire de sa sortie les lignes de la section 4, Then la sortie et le code sont identiques à ceux de la version précédente.
- **CA-07** Given une suite arrêtée par un garde-fou dans sa deuxième section, When on la lance, Then la durée de la première section est affichée, aucune liste ni résumé, code 2.
- **CA-08** Given une section pendant laquelle l'horloge recule, When elle finit, Then sa durée affichée est `0 s`.
- **CA-09** Given bash 3.2 et bash 5, When on lance la suite d'essai, Then les lignes ont la même forme, sans programme requis en plus de ceux de la version précédente.
- **CA-10** Given la version livrée, When on lit la documentation, Then README de la factory, `AGENTS.md`, CHANGELOG et UPGRADE décrivent l'affichage, disent qu'il ne se voit pas dans un succès de `verify-clean.sh` ni de `fin-issue.sh`, CHANGELOG et UPGRADE nomment les scripts optimisés et disent que leur comportement est inchangé, et la version de la factory est augmentée.

### Accélération
- **CA-11** Given la suite complète avant et après les accélérations, sur Linux et sur macOS, When on compare les titres de section et les lignes `ok` (durées mesurées écrites dans les noms mises de côté), Then ils sont identiques, dans le même ordre, en même nombre, et les deux suites sont vertes ; les seuls écarts admis sont les vérifications ajoutées par ce PRD, listées dans l'issue.
- **CA-12** Given les sections modifiées, When on compare leur code à la version précédente, Then aucun code attendu, sortie attendue, volume de données, borne de temps ni interpréteur n'a changé ; et pour chaque section modifiée, casser volontairement un comportement qu'elle vérifie la fait échouer comme avant.
- **CA-13** Given une donnée préparée, When un test modifie sa copie (fichiers, commits, branches), Then la donnée préparée est identique à son état initial à la fin de la section et la copie suivante ne contient rien de cette modification.
- **CA-14** Given deux suites lancées en même temps, When elles finissent, Then les deux sont vertes, aucune n'a lu ni écrit dans le dossier temporaire de l'autre, et il ne reste aucune donnée préparée.
- **CA-15** Given chaque section visée, When on la lance seule, Then elle est verte.
- **CA-16** Given les 10 sections visées, When l'issue est livrée, Then elle contient pour chacune le diagnostic (préparation, attentes, script testé), la durée avant, la durée après, et la raison pour chaque section laissée en l'état.
- **CA-17** Given les mesures de RG-18, When on compare, Then la somme des 10 sections visées est inférieure ou égale à 80 % de la référence et la durée totale de la suite est inférieure à la référence.
- **CA-18** Given macOS, When l'issue est livrée, Then une durée totale et les durées des 10 sections visées, avant et après, y sont consignées.
- **CA-23** Given le cas de volume du dashboard (CS-04 du PRD 016 amendé, RG-17), When il tourne, Then la page est générée à 100 et à 5 000 commits et jamais avec les scripts d'une ancienne version, les durées de ces deux générations sont écrites, et toutes les vérifications du cas sont conservées.

### Scripts optimisés
- **CA-19** Given des sorties de référence enregistrées avec la version précédente, avant toute optimisation, sur des dépôts jetables qui couvrent pour chaque script optimisé son succès, chacune de ses erreurs et chacun de ses avis, les cas limites de la section 5 et ses options, When la suite rejoue ces cas avec la version livrée, en bash 3.2 et en bash 5, Then sortie standard, sortie d'erreur et code sont identiques octet pour octet (différences de RG-13 mises de côté).
- **CA-20** Given les mêmes dépôts, When un script optimisé qui produit ou modifie quelque chose s'exécute (page du dashboard, fichiers d'issue, de revue et de backlog, commits, fusions, journaux), Then les fichiers produits, leur contenu et leurs droits, et l'état du dépôt (messages et contenu des commits, références, index, worktrees) sont ceux de la version précédente, sans fichier ni verrou en plus ; un script en lecture seule laisse le dépôt identique.
- **CA-21** Given chaque argument refusé, valeur de configuration invalide et refus d'écriture ou de fusion couvert par un script optimisé, When on le rejoue, Then le refus, son message, son code et l'absence d'écriture sont ceux de la version précédente.
- **CA-22** Given une machine qui n'a que les programmes requis par la version précédente, en bash 3.2 et en bash 5, When on lance chaque script optimisé, Then il fonctionne, sans programme ni dépendance de plus.

### Sécurité
- **CS-01** Given un nom ou une raison de test imitant une ligne de durée, l'en-tête de la liste ou `TESTS OK : 999 vérifications`, When la suite tourne, Then ni le verdict, ni la liste, ni les durées, ni le résumé lu par `verify-clean.sh` ne changent.
- **CS-02** Given des variables d'environnement au contenu hostile (dont celles qui touchent à la mesure du temps), When la suite tourne, Then les lignes de la section 4 ne contiennent que des chiffres, les textes fixes du contrat et les titres de section, sans chemin ni valeur d'environnement.
- **CS-03** Given une suite verte puis une suite interrompue, When elles finissent, Then toute donnée préparée était dans le dossier temporaire de l'exécution et a disparu avec lui, aucune n'a été tirée du dossier personnel, de la configuration Git de l'utilisateur ni d'un fichier de secrets, et une fabrication hors du dossier temporaire est refusée par le garde-fou d'écriture.
- **CS-04** Given des valeurs hostiles dans le backlog, les en-têtes d'issue, les revues, les noms de branche et de fichier, la configuration et les arguments (substitution de commande, expression de calcul avec indice, motif, `<script>`, caractères de contrôle et C1, valeur de 1 Mio), When chaque script optimisé les lit, Then aucune n'est exécutée ni évaluée (aucun fichier témoin créé), et la neutralisation, l'échappement HTML, les troncatures et les sorties sont ceux de la version précédente.
- **CS-05** Given un script optimisé lancé deux fois avec, entre les deux, une modification du dépôt, et des liens symboliques ou chemins qui sortent du dépôt, When il s'exécute, Then le second résultat reflète la modification (rien de gardé), rien hors du dépôt n'est lu ni écrit en plus de la version précédente, aucun fichier temporaire ne reste et aucun accès réseau n'a lieu.

## 8. Seams de test
- **Affichage** : suite d'essai fabriquée dans un dossier temporaire à partir de la vraie suite, lancée comme un programme ; on compare sa sortie et son code (niveau le plus haut).
- **Chaîne de livraison** : la même suite d'essai lancée par `verify-clean.sh` (CA-05).
- **Scripts optimisés** : chaque script lancé comme un programme sur des dépôts jetables déterministes, comparé aux sorties de référence versionnées (CA-19 à CA-21, CS-04, CS-05). Les références sont commitées avant la première optimisation et ne sont pas régénérées ensuite. Ces cas ajoutés restent courts : ils comptent dans la durée totale (CA-17).
- **Non-régression des accélérations** : comparaison des sorties de la suite complète avant et après (CA-11), mutations ciblées (CA-12).
- **Mesures** (CA-16 à CA-18) : ce ne sont pas des tests chronométrés ; la preuve est consignée dans l'issue, et le test qui porte l'identifiant du critère vérifie la présence des chiffres.

## 9. Décisions de l'utilisateur (2026-12-10)

| Question | Décision | Effet |
|---|---|---|
| Q-01 | Les durées sont toujours affichées (valeur par défaut annoncée, non contestée) | RG-04 |
| Q-02 | Durées visibles seulement dans la suite lancée directement (valeur par défaut annoncée, non contestée) | RG-06 |
| Q-03 | Au moins 20 % de moins sur la somme des 10 sections visées | RG-19, CA-17 |
| Q-04 | Les scripts testés peuvent être optimisés dans ce besoin, à comportement identique | RG-12 à RG-16, CA-19 à CA-22, CS-04, CS-05 |
| Q-05 | La génération de comparaison est retirée et le critère CS-04 du PRD 016 amendé | RG-17, CA-23 |
| Q-06 | Médiane de 3 exécutions avant et après en conteneur, une avant et une après sur macOS | RG-18, RG-20 |
