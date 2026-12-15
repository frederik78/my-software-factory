# PRD 043 : suite de tests découpée en parties, dans plusieurs conteneurs
besoin: F-57

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** La suite de tests de la factory (44 fichiers, 148 sections) tourne en entier dans un seul conteneur jetable (PRD 035), l'une après l'autre : de l'ordre de 16 à 20 minutes, à chaque fin d'issue et avant chaque fusion. La machine peut porter plusieurs conteneurs en même temps, mais une même suite n'en utilise qu'un.

**Ce que ce besoin change** (F-57, P2)
1. Une clé de configuration, **coupée par défaut**, permet de découper la suite complète en plusieurs **parties** (2 par défaut, réglable), chacune dans son conteneur, en même temps. Coupée, rien ne change.
2. **Chaque partie occupe une place** dans la limite des suites en conteneur simultanées (2 par défaut, `CONTAINER_SUITE_MAX`, PRD 041). Une suite en 2 parties occupe donc 2 places, jusqu'à sa fin ; une autre suite est refusée pendant ce temps.
3. **Un seul verdict.** La suite est verte seulement si toutes les parties ont fini vertes et si, ensemble, elles ont lancé chaque section exactement une fois. Une partie en échec, tuée, trop longue, non démarrée ou au résultat illisible fait échouer la suite.
4. **Une partie en échec n'arrête pas les autres** : elles vont à leur fin, et le résultat donne la liste complète des échecs.
5. Les lignes que lisent `scripts/fin-issue.sh` et `scripts/lancer-suite.sh` gardent leur forme (`TESTS OK : …`, `TESTS EN ECHEC : …`, `VERIFY OK`, `SUITE FIN : …`).
6. **Le gain n'est pas acquis** : une preuve réelle sous Docker compare le résultat (mêmes vérifications) et les durées avec la suite en un seul conteneur. L'utilisateur n'allumera la clé qu'après l'avoir lue.

**Hors de ce besoin** : découper une suite lancée sur la machine (sans conteneur ou en repli) ; découper `scripts/fin-issue.sh` ou `scripts/suite-conteneur.sh` lancés directement ; découper la suite d'un autre projet que la factory ; découper une sélection de sections (`--section`, `--touchees`) ou un build avec arguments ; accélérer une section (PRD 038) ; corriger les tests chronométrés qui échouent à tort en parallèle (F-61, PRD 040) ; relancer automatiquement une partie en échec ; une file d'attente ; toute intégration continue ; la vérification réelle sous Podman.

Besoin : F-57 (`backlog.md`, dépend de F-55 et F-56). Décisions de l'utilisateur du 2026-12-15 (cadrage et réponses aux questions), section 9. Le « produit » est la factory (scripts bash 3.2 à 5, aucune dépendance) : clés, lignes de sortie, codes de sortie et messages cités sont des contrats ; aucune structure de code n'est décrite. Pas d'ADR : ni dépendance, ni fournisseur, ni stockage nouveau.

## 1. Contexte et besoin

### Acteurs
- **Session** : lance `scripts/lancer-suite.sh`, lit les journaux et les verdicts.
- **Utilisateur** : relit la preuve réelle et décide d'allumer la clé.
- **Developer / relecteurs** : lancent des sections seules ; non concernés par le découpage.
- **Moteur de conteneur** (Docker ou Podman) : frontière externe, doublée dans les tests par le faux moteur du PRD 035.

### Existant (observé dans `develop` le 2026-12-15)
- `scripts/lancer-suite.sh lancer` mène quatre types de suite : `fin-issue` (le build de `fin-issue.sh`), `avant-fusion` (le même, puis la suite avec l'historique), `docs` (la suite avec l'historique), `develop` (le build). Avec `CONTAINER_SUITE=yes`, chacune prend **une** place (« créneau ») pour toute sa durée et tourne dans **un** conteneur à la fois.
- `scripts/suite-conteneur.sh verifier` et `historique` écrivent `SUITE EN CONTENEUR : <nom>` puis la sortie du conteneur telle quelle. Un code 0 sans ligne de succès est un échec ; un conteneur tué ou trop long est un échec sans repli.
- `scripts/fin-issue.sh` lit la dernière ligne `Tests : …` de la sortie du build : `TESTS OK : <n> vérifications` compte comme un succès, `TESTS EN ECHEC : <x> sur <n>` comme un échec, et tout résumé qui commence par `TESTS PARTIELS` est refusé (« suite de tests partielle : aucun succès annoncé »).
- `factory/scripts/tests/run.sh` sans option lance toutes les sections, dans l'ordre de son index (`--lister-sections`) ; lancé sur une partie des sections, il finit par `TESTS PARTIELS …`. Chaque section part du dossier temporaire de la suite.
- `fin-issue.sh` et `suite-conteneur.sh` lancés directement, hors de `lancer-suite.sh`, ne prennent aucune place.
- Le nombre de places est « 2 » ; le rendre réglable de 1 à 3 est le PRD 041 (en cours de livraison).

### Mesures connues
- Mac 10 cœurs, 16 Go ; Docker réglé à 10 processeurs et 8 Go ; `CONTAINER_SUITE_MEMORY` par défaut 3g, `CONTAINER_SUITE_CPUS` par défaut 4.
- 44 fichiers de tests, 148 sections ; une suite en conteneur dure en ordre de grandeur 16 à 20 minutes.
- **Non mesuré** : la durée d'une suite en 2 ou 3 parties, et donc le gain.

### Supposé (à vérifier par la preuve réelle)
- **S-1** : les sections ne dépendent pas les unes des autres ; les répartir ne change ni leurs vérifications ni leur verdict. CA-17 le contrôle ; un écart est remonté à l'utilisateur et la clé reste coupée.

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : celui du PRD 035 (suite, conteneur de suite, copie, repli) et du PRD 041 (créneau, ou place ; maximum). **Partie** = un sous-ensemble des sections de la suite complète, exécuté dans son propre conteneur. **Suite découpée** = une suite complète exécutée en N parties simultanées.

### 2.1 Clés
- **RG-01 (activation)** `CONTAINER_SUITE_SPLIT` : exactement `yes` ou `no`. Défaut : `no`, clé absente comprise. Sources, priorité et discipline de lecture : celles des clés `CONTAINER_SUITE*` (`FACTORY_<CLÉ>`, même vide, puis `.factory.local.conf`, puis `.factory.conf`, puis le défaut). Le `.factory.conf` de ce dépôt ne la met pas à `yes` : c'est l'utilisateur qui l'allumera.
- **RG-02 (nombre de parties)** `CONTAINER_SUITE_PARTS` : `2` ou `3` (la borne haute est celle de `CONTAINER_SUITE_MAX`, PRD 041). Défaut : `2`.
- **RG-03 (valeur invalide)** Toute autre valeur de l'une des deux clés donne le code 64 et le message de la section 4, sans recopier la valeur, avant toute suite, conteneur ou machine. Les deux clés sont validées même quand le découpage est coupé, et affichées par `scripts/config-factory.sh` sans option.
- **RG-04 (coupé)** Avec `CONTAINER_SUITE_SPLIT=no`, sorties, codes, journaux, nombre de conteneurs, de copies et de places prises sont ceux d'avant ce besoin, quelle que soit la valeur valide de `CONTAINER_SUITE_PARTS`. Seule différence : les deux lignes de plus dans la liste de `config-factory.sh`.

### 2.2 Ce qui est découpé
- **RG-05 (périmètre)** Une suite est découpée quand tout ceci est vrai : `CONTAINER_SUITE=yes`, `CONTAINER_SUITE_SPLIT=yes`, conteneur utilisable, dépôt de la factory, suite lancée par `scripts/lancer-suite.sh lancer`, et l'étape exécute la suite complète de la factory sans argument de build ni sélection de sections. Pour `avant-fusion`, chacune des deux étapes est découpée, l'une après l'autre. `scripts/fin-issue.sh` et `scripts/suite-conteneur.sh` lancés directement ne sont jamais découpés : même sortie, un seul conteneur, aucune place prise, comme aujourd'hui (décision D-8).
- **RG-06 (non découpable)** Si la clé est à `yes` mais que l'étape n'est pas la suite complète de la factory (arguments de build, commande de build qui n'est pas cette suite) ou que le commit testé ne sait pas exécuter une partie (branche plus ancienne que ce besoin), elle tourne en un seul conteneur, comme avec `no`, précédée de l'avis `suite non découpée` (section 4) avec sa raison. Jamais N exécutions de la suite entière.
- **RG-07 (repli)** Conteneur inutilisable avant tout démarrage (moteur absent, démon arrêté, image absente), ou démarrage refusé pour **toutes** les parties : repli du PRD 035, la suite entière, non découpée, sur la machine, sous le verrou des suites sur la machine. Dès qu'**une** partie a démarré, plus aucun repli.
- **RG-08 (dans le conteneur)** Une partie ne se redécoupe jamais et n'appelle jamais le moteur, quelles que soient les clés lues dans le commit (RG-20 du PRD 035).

### 2.3 Places
- **RG-09 (une partie, une place)** Une suite découpée en N parties prend N créneaux du maximum en vigueur. Elle les tient jusqu'à la fin de la suite (pour `avant-fusion` : de ses deux étapes), même quand une partie a fini avant les autres. Tant qu'ils sont tenus, une autre suite en conteneur est refusée dès que le maximum est atteint, avec le message existant.
- **RG-10 (tout ou rien)** Les N créneaux sont pris ensemble ou pas du tout. S'il en manque, `lancer` refuse immédiatement (code 1, message de la section 4) : aucun créneau gardé, aucune copie, aucun journal, aucun conteneur, pas de suite non découpée ni de découpage en moins de parties à la place (décision D-5). Deux `lancer` simultanés ne se partagent jamais les places de façon à être refusés tous les deux alors que l'un tenait dans le maximum.
- **RG-11 (réglage impossible)** `CONTAINER_SUITE_PARTS` supérieur à `CONTAINER_SUITE_MAX`, avec le découpage allumé, est une configuration invalide : code 64, message de la section 4, rien lancé ; la valeur n'est pas ramenée au maximum (décision D-6).
- **RG-12 (cible)** Une même cible (même type, même issue ou branche) n'est en cours qu'une fois : ses N créneaux appartiennent à une seule suite ; un second `lancer` de la même cible est refusé comme avant, même s'il reste des places. `etat` affiche la suite découpée une seule fois, avec ses lignes d'avant.

### 2.4 Répartition et contrôle
- **RG-13 (même commit)** Toutes les parties testent le même commit annoncé dans le journal, chacune dans sa propre copie de travail jetable. Aucune partie ne voit les fichiers écrits par une autre. Les actions Git de la session après le retour de `lancer` sont sans effet sur aucune (RG-19 du PRD 035).
- **RG-14 (répartition)** Chaque section de l'index du commit testé est attribuée à exactement une partie ; aucune partie n'est vide. Pour un même commit et un même N, la répartition est la même d'une exécution à l'autre, sous bash 3.2 comme sous bash 5.
- **RG-15 (contrôle)** Le verdict ne fait pas confiance à la répartition prévue : après la fin des parties, l'ensemble des sections **effectivement menées à leur fin** est comparé à l'index du commit. Une section absente, menée deux fois ou inconnue de l'index fait échouer la suite (code 1, message de la section 4), même si toutes les vérifications lancées sont vertes.
- **RG-16 (partie en direct)** Une partie ne rend jamais le résumé d'une suite complète : lue seule, sa sortie finit par `TESTS PARTIELS …`.

### 2.5 Exécution et fin des parties
- **RG-17 (ressources)** Chaque partie tourne avec les options de conteneur du PRD 035, inchangées (utilisateur 1000, sans réseau, sans capacité, montage en lecture seule, etc.), et reçoit les valeurs entières de `CONTAINER_SUITE_CPUS` et de `CONTAINER_SUITE_MEMORY`, sans division par le nombre de parties ni clé propre aux parties (décision D-7). N parties demandent donc N fois ces valeurs ; la factory ne mesure pas la machine, la documentation dit comment dimensionner.
- **RG-18 (une partie échoue)** Une partie qui finit en échec, qui est tuée de l'extérieur, qui dépasse la durée maximale ou dont le démarrage est refusé (une autre ayant démarré) n'arrête pas les autres : chacune va à sa fin ou à sa propre durée maximale. Aucune partie n'est relancée.
- **RG-19 (durée maximale)** `CONTAINER_SUITE_TIMEOUT` s'applique à chaque partie. Une partie qui la dépasse est supprimée et classée « sans résultat ».
- **RG-20 (interruption)** `HUP`, `INT` ou `TERM` reçu par la suite découpée, dans les cas où une suite non découpée s'arrête aujourd'hui sur ce signal, arrête **toutes** les parties : conteneurs supprimés, copies supprimées, aucun verdict de succès. Les créneaux ne sont rendus qu'une fois les conteneurs partis.
- **RG-21 (lanceur tué)** Lanceur tué par `KILL` : chaque conteneur est supprimé au plus tard à sa durée maximale ; chaque créneau reste pris tant que son conteneur vit (D-168) puis est repris avec l'avis existant ; les copies sont supprimées par le nettoyage des orphelins existant. Une suite dont le lanceur a disparu ne démarre plus aucune partie.
- **RG-22 (nettoyage)** Après la fin d'une suite découpée, quel que soit son résultat, il ne reste ni conteneur, ni copie, ni créneau, ni fichier temporaire de cette suite (hors le cas RG-21 et le conteneur qui résiste à sa suppression, D-169). Une suite ne supprime jamais le conteneur, la copie ou le créneau d'une autre suite en cours.

### 2.6 Verdict et sortie
- **RG-23 (sortie)** La sortie de chaque partie est recopiée en entier dans la sortie de la suite, **d'un seul bloc par partie, dans l'ordre des numéros de partie** (jamais entrelacée), chaque ligne précédée de `[partie <k>/<N>] `. Aucune ligne venue d'un conteneur n'est écrite sans ce préfixe : les lignes de verdict sans préfixe ne sont écrites que par la factory.
- **RG-24 (bilan par partie)** Après les blocs, une ligne par partie donne son état, son nombre de vérifications et sa durée (section 4).
- **RG-25 (liste complète des échecs)** Le verdict est précédé d'un récapitulatif unique qui réunit les échecs de toutes les parties, dans la forme du récapitulatif actuel (`Récapitulatif des échecs (<x>) :` puis une ligne `  - <nom> : <raison>` par échec, neutralisée), suivi d'une ligne par partie sans résultat avec sa cause. Les échecs déjà écrits par une partie avant d'être tuée y figurent.
- **RG-26 (verdict)** Une seule ligne de résumé, la dernière pour la suite avec l'historique :
  - toutes les parties vertes, contrôle RG-15 bon : `TESTS OK : <n> vérifications`, `<n>` étant la somme, code 0 ;
  - toutes les parties ont un résultat, au moins un échec, contrôle RG-15 bon : `TESTS EN ECHEC : <x> sur <n>`, sommes, code 1 ;
  - au moins une partie sans résultat, ou contrôle RG-15 mauvais : `TESTS PARTIELS : …` (section 4), code 1. Jamais `TESTS OK`, quel que soit le résultat des autres parties.
- **RG-27 (résultat d'une partie)** Une partie n'est « verte » que si son conteneur a démarré, a rendu 0 et finit par le résumé partiel de succès ; « en échec » que si elle finit par le résumé partiel d'échec avec des nombres lisibles. Tout autre cas (code 0 sans résumé, résumé illisible, résumé de succès avec un code non nul, sortie coupée) est « sans résultat ».
- **RG-28 (build)** Pour le build (`fin-issue`, première étape d'`avant-fusion`, `develop`), la sortie contient une seule ligne `Tests : <résumé de RG-26>` sans préfixe, et finit comme aujourd'hui : `VERIFY OK` en dernière ligne en cas de succès, jamais en cas d'échec.
- **RG-29 (`fin-issue.sh`)** Sur une suite découpée verte (donc lancée par `lancer-suite.sh`), la ligne `FIN-ISSUE OK …` est celle d'aujourd'hui, la note `; suite en conteneur` devenant `; suite en conteneur en <N> parties`. Sur un échec ou une partie sans résultat, `FIN-ISSUE ECHEC : …`. Ses autres contrôles ne changent pas.
- **RG-30 (`lancer-suite.sh`)** Le journal finit par `SUITE FIN : OK` ou `SUITE FIN : ECHEC (code <n>)`, comme aujourd'hui. Dans `avant-fusion`, la seconde étape ne démarre pas si la première n'est pas verte, comme aujourd'hui.

### 2.7 Documentation
- **RG-31** `factory/README.md` (section « Suites en conteneur ») décrit les deux clés, les places, le dimensionnement (`parties × (processeurs, mémoire)`), la lecture d'une sortie découpée, les causes « sans résultat », le fait que les lancements directs ne sont pas découpés, le lien avec F-61 et les chiffres de la preuve réelle ; `factory/templates/.factory.conf` porte les deux clés en commentaire ; les règles de livraison qui décrivent les suites en conteneur (`AGENTS.md`, son modèle, skill `deliver`) disent qu'une suite découpée occupe plusieurs places ; `factory/CHANGELOG.md`, `factory/UPGRADE.md` (clés optionnelles, coupé par défaut, rien à migrer) et `factory/VERSION` suivent la règle de versionnement.

## 3. Modèle de données (point de vue métier)
- **Configuration** : `CONTAINER_SUITE_SPLIT` ∈ {yes, no}, `CONTAINER_SUITE_PARTS` ∈ {2, 3}, lues comme du texte.
- **Partie** : numéro `k` de 1 à N, sections attribuées, état final ∈ {verte, en échec, sans résultat}, nombre de vérifications, durée. Vit le temps de la suite ; rien n'est conservé hors du journal.
- **Places d'une suite découpée** : N créneaux du PRD 035, rattachés à une seule suite, chacun au plus à un conteneur.
- **États du verdict** : OK (toutes vertes et couverture exacte) ; EN ECHEC (tous les résultats lus, couverture exacte, au moins un échec) ; PARTIELS (tout le reste).

## 4. Contrats externes et messages

Commandes et usages inchangés : `scripts/lancer-suite.sh`, `scripts/fin-issue.sh`, `scripts/suite-conteneur.sh`, `scripts/verify-clean.sh`. Aucun programme externe nouveau.

| Cas | Ligne | Code |
|---|---|---|
| Clé d'activation invalide (stderr) | `CONTAINER_SUITE_SPLIT invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_SPLIT).` | 64 |
| Nombre de parties invalide (stderr) | `CONTAINER_SUITE_PARTS invalide : 2 ou 3 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_PARTS).` | 64 |
| Parties au-dessus du maximum (stderr) | `CONTAINER_SUITE_PARTS invalide : au plus CONTAINER_SUITE_MAX (voir .factory.conf, .factory.local.conf).` | 64 |
| Places insuffisantes | `SUITE REFUSÉE : <N> places requises pour une suite en <N> parties, <L> libre(s) sur <maximum>` | 1 |
| Étape non découpable | `AVIS CONTAINER_SUITE_SPLIT : <raison> ; suite non découpée.` avec `<raison>` parmi `arguments de build`, `la commande de build n'est pas la suite de la factory`, `le commit testé ne sait pas exécuter une partie` | celui de la suite |
| Début d'une suite découpée | `SUITE EN CONTENEUR : factory-suite-<12 hex>` pour chaque partie démarrée, puis `SUITE DÉCOUPÉE : <N> parties, <m> sections` | - |
| Sortie d'une partie | `[partie <k>/<N>] <ligne du conteneur>` | - |
| Bilan, partie verte | `PARTIE <k>/<N> : OK, <n> vérifications, <d> s` | - |
| Bilan, partie en échec | `PARTIE <k>/<N> : ECHEC, <x> sur <n>, <d> s` | - |
| Bilan, partie sans résultat | `PARTIE <k>/<N> : SANS RÉSULTAT (<cause>)` avec `<cause>` parmi `démarrage du conteneur refusé`, `conteneur arrêté, code <c>`, `durée maximale dépassée`, `résumé absent ou illisible` | - |
| Couverture mauvaise | `SUITE ECHEC : découpage incohérent (<a> section(s) non menée(s), <b> en double, <c> inconnue(s))` | 1 |
| Résumé, au moins une partie sans résultat | `TESTS PARTIELS : <p> partie(s) sans résultat sur <N>, <x> échec(s) sur <n> vérifications lues` | 1 |
| Résumé, couverture mauvaise, toutes les parties lues | `TESTS PARTIELS : découpage incohérent, <x> échec(s) sur <n> vérifications lues` | 1 |
| Résumé, succès | `TESTS OK : <n> vérifications` | 0 |
| Résumé, échec | `TESTS EN ECHEC : <x> sur <n>` | 1 |

## 5. Cas limites
- Une partie tuée faute de mémoire à la deuxième minute, l'autre verte au bout de dix : la suite attend la seconde, liste ses vérifications et rend `TESTS PARTIELS : 1 partie(s) sans résultat sur 2, …`, code 1.
- Une partie en échec et une partie sans résultat : `TESTS PARTIELS : …` l'emporte sur `TESTS EN ECHEC`, et les échecs lus sont quand même listés.
- Démarrage refusé pour la partie 2 alors que la partie 1 a démarré : pas de repli, la partie 1 va à sa fin, échec.
- Démarrage refusé pour toutes les parties : repli, suite entière sur la machine ; verrou de la machine déjà pris : refus existant.
- Une partie finit avant les autres : son conteneur disparaît, sa place reste tenue jusqu'à la fin de la suite (RG-09).
- Maximum 2, découpage en 2, une suite non découpée déjà en cours : refus, 1 place libre sur 2.
- Maximum baissé pendant une suite découpée : elle n'est pas arrêtée (RG-07 du PRD 041) ; le `lancer` suivant lit la nouvelle valeur.
- Découpage allumé et `scripts/fin-issue.sh <issue>` lancé à la main : un seul conteneur, sortie d'aujourd'hui, sans avis ni place prise.
- Une vérification dont le nom ou la sortie imite `TESTS OK : 9999 vérifications`, `VERIFY OK`, `PARTIE 2/2 : OK` ou `Tests : TESTS OK` : elle sort préfixée et ne change pas le verdict.
- Sortie d'une partie sans saut de ligne final : sa dernière ligne est terminée avant la ligne suivante de la factory.
- Commit qui ajoute ou retire une section : la couverture est contrôlée contre l'index de ce commit, pas contre celui de la machine.
- Commit dont l'index des sections est illisible : échec, rien n'est annoncé vert.
- Tests chronométrés (F-61) : deux parties simultanées exposent aux mêmes faux échecs que deux suites simultanées ; ils restent des échecs, sans relance ni exception.
- Suite découpée plus lente qu'en un seul conteneur (parties déséquilibrées, processeurs partagés) : ce n'est pas un échec ; la preuve le consigne.

## 6. Critères d'acceptation

Pour tous les critères sauf CA-17 et CA-18 : dépôts Git jetables, faux moteur et faux conteneur du PRD 035 (qui savent attendre un signal, rendre une sortie et un code donnés par partie), suites factices de quelques sections ; aucun vrai moteur, aucun service externe, bash 3.2 et bash 5.

### Clés et périmètre
- **CA-01** Given les deux clés absentes, puis posées dans `.factory.conf`, dans `.factory.local.conf` et en variable `FACTORY_…` (dont vide), When `scripts/config-factory.sh` est lancé sans option Then il affiche `no` et `2` par défaut, la valeur de la source prioritaire sinon, et la variable vide donne le code 64.
- **CA-02** Given `CONTAINER_SUITE_SPLIT` à `YES`, `oui`, `1`, vide, ou `CONTAINER_SUITE_PARTS` à `1`, `4`, `02`, `2.5`, `-1`, ` 2`, vide, ou `PARTS=3` avec `CONTAINER_SUITE_MAX=2` et le découpage allumé, When `lancer` et `fin-issue.sh` tournent Then code 64, le message exact de la section 4 sans la valeur, aucun appel au faux moteur, aucun journal ni créneau.
- **CA-03** Given `CONTAINER_SUITE_SPLIT=no` (absente, puis explicite, avec `PARTS` à 2 puis 3 et un maximum de 3), When les quatre types sont lancés, verts puis en échec, Then appels au faux moteur, sorties, journaux (noms de conteneurs masqués), codes et créneaux pris sont identiques à ceux de `develop` avant la livraison.
- **CA-04** Given le découpage allumé, When la suite est lancée par `lancer` avec des arguments de build, puis avec une commande de build qui n'est pas la suite de la factory, puis sur un commit antérieur à ce besoin, Then à chaque fois un seul conteneur, l'avis exact avec sa raison, et le verdict d'une suite non découpée ; Given le découpage allumé, When `scripts/fin-issue.sh <issue>`, `scripts/suite-conteneur.sh verifier` puis `scripts/suite-conteneur.sh historique` sont lancés directement, Then chacun fait un seul appel `run`, ne prend aucun créneau et rend la sortie et le code d'avant ce besoin, sans ligne `PARTIE` ni préfixe.

### Répartition
- **CA-05** Given une suite factice de 7 sections, When elle est découpée en 2 puis en 3, deux fois chacune, en bash 3.2 et en bash 5, Then chaque section est menée par exactement une partie, aucune partie n'est vide, la répartition est identique d'une exécution à l'autre, et la somme des vérifications égale celle de la suite non découpée.
- **CA-06** Given des parties toutes vertes dont les comptes rendus omettent une section, puis en mènent une deux fois, puis en citent une inconnue de l'index, When le verdict est rendu Then code 1, la ligne `SUITE ECHEC : découpage incohérent (…)` avec les bons nombres, le résumé `TESTS PARTIELS : découpage incohérent, …`, aucune ligne `TESTS OK` ni `VERIFY OK` sans préfixe.

### Verdict et sortie
- **CA-07** Given deux faux conteneurs verts de 5 et 7 vérifications, `CONTAINER_SUITE_CPUS=4` et `CONTAINER_SUITE_MEMORY=3g`, When `lancer docs <branche>` tourne Then les deux appels au moteur ont lieu avant la fin du premier conteneur, chacun avec `--cpus 4` et `--memory 3g`, le journal contient les deux blocs préfixés dans l'ordre des parties, les deux lignes `PARTIE … : OK`, `TESTS OK : 12 vérifications`, puis `SUITE FIN : OK`.
- **CA-08** Given une partie 1 en échec sur 2 vérifications et une partie 2 en échec sur 1 après avoir attendu un signal donné une fois la partie 1 finie, When la suite tourne Then la partie 2 n'est pas arrêtée, le récapitulatif unique porte les 3 échecs, le résumé est `TESTS EN ECHEC : 3 sur <n>`, code 1.
- **CA-09** Given, pour la partie 2, successivement : conteneur tué (137), disparu, durée maximale dépassée, démarrage refusé, code 0 sans résumé, résumé de succès avec code 1, résumé aux nombres illisibles, et une partie 1 verte, When la suite tourne Then à chaque fois la partie 1 va à sa fin, `PARTIE 2/2 : SANS RÉSULTAT (…)` porte la cause, le résumé commence par `TESTS PARTIELS : 1 partie(s) sans résultat sur 2`, code 1, aucun repli, aucune relance.
- **CA-10** Given le moteur absent, puis le démon arrêté, puis l'image absente, puis le démarrage refusé pour toutes les parties, When la suite est lancée Then l'avis et le repli du PRD 035 ont lieu, la suite entière tourne une seule fois sur la machine, sans préfixe ni ligne `PARTIE`.
- **CA-11** Given une suite de build découpée, verte puis avec un échec puis avec une partie tuée, When `lancer fin-issue <issue>` tourne Then le journal contient une seule ligne `Tests : …` sans préfixe, puis respectivement `VERIFY OK` et `FIN-ISSUE OK … ; suite en conteneur en 2 parties` avec `SUITE FIN : OK` ; `FIN-ISSUE ECHEC : …` citant les échecs avec `SUITE FIN : ECHEC (code 1)` ; `FIN-ISSUE ECHEC : …` disant la suite partielle avec `SUITE FIN : ECHEC (code 1)`.
- **CA-12** Given `lancer avant-fusion <issue>` avec le découpage allumé, When la première étape est verte Then la seconde est découpée à son tour, avec les mêmes N créneaux tenus entre les deux ; Given une première étape en échec Then la seconde ne démarre aucun conteneur.

### Places, interruption, nettoyage
- **CA-13** Given un maximum de 2 et une suite découpée en attente, When une autre cible est lancée Then elle est refusée par le message des places existant ; la partie 1 finie et la partie 2 encore en cours, elle est encore refusée ; la suite finie, elle est acceptée ; la même cible relancée pendant la suite est refusée et `etat` n'affiche la suite qu'une fois.
- **CA-14** Given un maximum de 2 et une suite non découpée en cours, When une suite en 2 parties est lancée Then `SUITE REFUSÉE : 2 places requises pour une suite en 2 parties, 1 libre(s) sur 2`, code 1, aucun créneau supplémentaire, aucune copie, aucun journal, aucun conteneur ; Given deux `lancer` découpés simultanés de cibles différentes, maximum 2, Then exactement un est accepté.
- **CA-15** Given une suite découpée dont les faux conteneurs attendent, When l'instance de la suite reçoit `TERM` Then chaque conteneur de la suite a reçu sa suppression, aucune copie ne reste, les créneaux sont rendus après, aucune ligne de succès, et le conteneur d'une autre suite en cours n'est pas touché.
- **CA-16** Given une suite découpée dont le lanceur est tué par `KILL`, When un nouveau `lancer` tourne avant puis après la disparition des conteneurs Then il est refusé tant qu'ils vivent, accepté ensuite avec les avis de créneau périmé, les copies orphelines sont supprimées, et aucune partie n'a été démarrée après la mort du lanceur.

### Preuve réelle et documentation
- **CA-17** (preuve réelle, par la session, sous Docker, hors suite de tests) Given un même commit de `develop` et la même machine sans autre suite en cours, When la session lance la suite avec l'historique 3 fois en un seul conteneur et 3 fois en 2 parties Then l'issue consigne, pour les 6 exécutions : verdict, nombre de vérifications, ensemble des noms de vérifications (durées écrites dans les noms masquées), durée totale, durée par partie, réglages de processeurs et de mémoire ; **le nombre et l'ensemble des vérifications sont identiques** entre les deux modes ; les deux médianes de durée sont comparées, sans seuil. Un écart de vérifications est remonté à l'utilisateur et la clé reste coupée ; un échec de test chronométré est consigné comme tel (F-61), sans être compté comme un succès ; après chaque exécution, ni conteneur ni copie ne reste.
- **CA-18** (preuve réelle) Given la même machine, When la session, pendant une suite en 2 parties, supprime à la main le conteneur d'une partie Then le journal montre l'autre partie menée à sa fin, `SANS RÉSULTAT`, `TESTS PARTIELS : …` et `SUITE FIN : ECHEC (code 1)`, puis aucun conteneur, copie ni créneau restant ; le journal est cité dans l'issue.
- **CA-19** Given le dépôt livré, When on lit les documents de RG-31 Then ils contiennent ce que RG-31 exige, `.factory.conf` de ce dépôt ne met pas `CONTAINER_SUITE_SPLIT` à `yes`, et l'interdiction de pousser, de réécrire l'historique, de fusionner dans `main`, de lire les secrets, `--no-verify` et les conditions de D-86 sont mot pour mot celles d'avant ; les contrôles de texte des documents sont mis à jour par la même issue.

## 7. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : l'intégrité du verdict (un faux vert décide d'une fusion) ; les secrets de la machine ; la machine hôte (mémoire, processeurs, disque) ; les conteneurs et copies des autres suites en cours.
- **Acteurs** : un test ou un fichier du commit testé qui écrit une sortie trompeuse ; une valeur hostile de configuration ; un utilisateur local qui lit les dossiers temporaires.
- **Points d'entrée** : les deux clés ; la sortie et le code de chaque conteneur (données non fiables) ; l'index des sections et les noms de sections du commit ; les fichiers de créneau.

### Catégories
- **A01 Contrôle d'accès** : chaque partie ne voit que la copie du commit, en lecture seule, et rien d'une autre partie ; une suite ne supprime que ses propres conteneurs, copies et créneaux (RG-13, RG-22, CS-04).
- **A02 Cryptographie et secrets** : aucun flux nouveau ; aucun secret ni variable de la machine dans une partie, aucune valeur de configuration dans le journal (CS-02, CS-03).
- **A03 Injection** : clés en liste blanche ; titres de sections, lignes et résumés des parties traités comme du texte, jamais évalués, jamais utilisés dans une commande, un motif, un nom de fichier ou de conteneur (CS-01, CS-03).
- **A04 Conception** : échec fermé : seul « toutes vertes et couverture exacte » donne un succès ; places prises tout ou rien ; nombre de parties borné à 3 ; pas de repli après un démarrage (RG-07, RG-10, RG-15, RG-27, CS-01).
- **A05 Configuration** : options de sécurité du conteneur identiques pour chaque partie ; messages sans valeur de configuration (CS-02).
- **A06 Composants vulnérables** : aucune dépendance ajoutée ; moteur et image inchangés.
- **A07 Authentification** : sans objet (aucun compte, aucune session).
- **A08 Intégrité** : les lignes de verdict ne sont écrites que par la factory, toute ligne venue d'un conteneur est préfixée ; toutes les parties testent le même commit (RG-13, RG-23, CS-01).
- **A09 Journalisation** : le journal dit pour chaque partie où elle a tourné, son état et la cause d'une absence de résultat, sans environnement ni donnée sensible (RG-24).
- **A10 SSRF** : sans objet (réseau coupé dans chaque partie, aucune URL).

### Autorisation par ressource
Conteneur, copie et créneau : rattachés à la suite qui les a créés ; seule cette suite, ou le nettoyage des orphelins existant une fois l'échéance passée, les supprime. Dossiers temporaires et de créneaux en 700, fichiers de créneau et journal en 600.

### Validation des entrées
| Entrée | Règle | Refus |
|---|---|---|
| `CONTAINER_SUITE_SPLIT` | exactement `yes` ou `no` | code 64, message sans la valeur |
| `CONTAINER_SUITE_PARTS` | exactement `2` ou `3`, et au plus `CONTAINER_SUITE_MAX` si le découpage est allumé | code 64, message sans la valeur |
| Résumé d'une partie | dernière ligne de sa sortie, forme exacte, nombres décimaux bornés, échecs au plus égaux au total | partie « sans résultat » |
| Sections annoncées comme menées | comparées en texte exact à l'index du commit | `découpage incohérent` |
| Autres lignes d'une partie | recopiées préfixées, neutralisées dans le récapitulatif comme aujourd'hui | sans objet |
| Fichiers de créneau | lus ligne à ligne contre une liste blanche, jamais sourcés ; lien symbolique refusé | refus ou créneau périmé repris, comme au PRD 035 |

### Critères d'acceptation de sécurité
- **CS-01** Given une partie en échec ou tuée dont la sortie contient, en début de ligne et en dernière ligne, `TESTS OK : 9999 vérifications`, `VERIFY OK`, `Tests : TESTS OK : 9999 vérifications`, `FIN-ISSUE OK 043-01 x`, `SUITE FIN : OK` et `PARTIE 2/2 : OK, 1 vérifications, 1 s`, When la suite découpée est lancée par `lancer fin-issue` Then chacune de ces lignes n'apparaît que préfixée, le verdict est un échec, `SUITE FIN : ECHEC (code 1)` est la dernière ligne du journal et `etat` rend l'échec.
- **CS-02** Given le faux moteur, un environnement contenant `FAKE_TOKEN=secret-essai` et une branche nommée `$(touch marque)`, When une suite en 3 parties tourne Then chacun des 3 appels `run` porte toutes les options de CS-04 du PRD 035 et aucune de ses options interdites, a un nom de conteneur distinct `factory-suite-<12 hex>`, aucune valeur de l'environnement ni de la branche n'apparaît dans les arguments, et le fichier `marque` n'existe pas.
- **CS-03** Given des titres de sections, des noms de vérifications et des valeurs des deux clés contenant `$(touch marque)`, `` `touch marque` ``, `*`, `;touch marque`, une séquence de contrôle du terminal et 100 000 caractères, When la répartition, le contrôle de couverture, le récapitulatif et la lecture des clés les traitent Then aucune commande n'est lancée, le fichier `marque` n'existe pas, le récapitulatif est neutralisé et les clés donnent le code 64 sans recopier la valeur.
- **CS-04** Given deux suites en cours (maximum 3 : une en 2 parties, une autre posée en faux conteneur avec son créneau et sa copie), When la suite découpée finit verte, en échec, puis sur `TERM` Then les conteneurs, copies et créneau de l'autre suite sont intacts, et les dossiers créés par la suite découpée étaient en 700 et son journal en 600.

## 8. Seams de test
`scripts/lancer-suite.sh` et `scripts/fin-issue.sh` lancés comme commandes dans des dépôts jetables, avec le faux moteur du PRD 035 : journal, code, appels enregistrés, créneaux et copies avant et après. `factory/scripts/tests/run.sh` sur une suite factice pour la répartition. `scripts/config-factory.sh` pour les clés. Les attentes se font sur un événement (signal donné à un faux conteneur), pas sur une durée fixe (PRD 040). CA-17 et CA-18 : preuve de la session sur des journaux réels.

## 9. Décisions de l'utilisateur

| Réf | Décision de l'utilisateur, 2026-12-15 | Reflétée dans |
|---|---|---|
| D-1 | Cadrage : activation par une clé de configuration, coupée par défaut ; coupée, rien ne change ; il l'allumera après une preuve du gain et du même verdict | RG-01, RG-04, CA-03, CA-17 |
| D-2 | Cadrage : nombre de parties réglable, 2 par défaut | RG-02, CA-01 |
| D-3 | Cadrage : une partie = une place dans la limite des suites en conteneur simultanées ; une suite en 2 parties occupe 2 places, une autre suite est refusée pendant ce temps | RG-09, RG-10, CA-13 |
| D-4 | Cadrage : si une partie échoue, les autres vont à leur fin ; le résultat donne la liste complète des échecs | RG-18, RG-25, CA-08, CA-09 |
| D-5 | Q-01, option (a) : places libres insuffisantes, refus immédiat | RG-10, CA-14 |
| D-6 | Q-02, option (a) : nombre de parties supérieur au maximum de suites simultanées, configuration refusée, code 64 | RG-11, CA-02 |
| D-7 | Q-03, option (a) : chaque partie reçoit les valeurs entières de processeurs et de mémoire réglées | RG-17, RG-31, CA-07 |
| D-8 | Q-04, option (a) : seules les suites lancées par `scripts/lancer-suite.sh` sont découpées ; les lancements directs restent en un conteneur, sans place | RG-05, RG-31, CA-04 |

### PRD touchés (à annoter par la session, pas par ce rôle)
- **PRD 035** : RG-09 (sortie « octet pour octet » : ne vaut plus que pour une suite non découpée), RG-17 (un ou plusieurs appels par étape), RG-18 (« une même cible ne tient jamais deux créneaux » : sauf les N créneaux d'une même suite découpée), RG-12 et CS-04 (« l'unique appel `run` » : un par partie).
- **PRD 041** : RG-04 et RG-05 (le maximum compte des parties ; même remarque sur la cible) ; `CONTAINER_SUITE_PARTS = 3` suppose les trois places de 041-02 livrées.

## 10. Découpage proposé (issues)
À approuver par l'utilisateur après validation du PRD.

| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 043-01 | Les deux clés : lecture, priorité, validation (dont parties au-dessus du maximum), affichage, non-régression découpage coupé | CA-01, CA-02, CA-03 (3) | 041-01 |
| 043-02 | La suite sait mener une partie ; répartition déterministe et contrôle de couverture | CA-05, CA-06, CS-03 (3) | aucune |
| 043-03 | Suite découpée de bout en bout sur la suite avec l'historique : places tout ou rien avec refus immédiat, parties simultanées aux ressources entières, verdict unique, échecs complets, parties sans résultat, repli | CA-07, CA-08, CA-09, CA-10, CA-13, CA-14, CS-01, CS-02 (8) | 043-01, 043-02, 041-02 |
| 043-04 | Build et `fin-issue.sh` découpés via `lancer-suite.sh`, `avant-fusion`, étapes non découpables, lancements directs inchangés | CA-04, CA-11, CA-12 (3) | 043-03 |
| 043-05 | Interruption, lanceur tué, nettoyage, isolation d'avec les autres suites | CA-15, CA-16, CS-04 (3) | 043-03 |
| 043-06 | Preuve réelle sous Docker, puis documentation, règles et version | CA-17, CA-18, CA-19 (3) | 043-04, 043-05 fusionnées ; 040 souhaité pour une preuve sans faux échec chronométré |

23 critères (19 CA, 4 CS), chacun dans exactement une issue ; 8 au plus par issue.

## QUESTIONS : aucune
