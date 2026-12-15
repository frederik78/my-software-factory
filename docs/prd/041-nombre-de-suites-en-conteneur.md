# PRD 041 : nombre de suites en conteneur réglable
besoin: F-59

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Quand la factory lance ses suites de tests dans des conteneurs jetables (PRD 035, clé `CONTAINER_SUITE`), elle en accepte **deux au plus en même temps** par dépôt ; une troisième est refusée. Ce « deux » a été posé par prudence (décision de l'utilisateur du 2026-12-09), avant toute mesure. Or un essai du 2026-12-10 montre qu'une machine peut en porter davantage : trois suites simultanées, chacune à 2 processeurs et 2 Go, ont fini sans aucun échec (3 fois 7910 vérifications, de 20 min 23 s à 20 min 38 s), avec un pic de mémoire d'environ 1,8 Go chacune, cache compris. Une suite seule consomme environ 1 processeur et 1,4 Go au plus, pour 4 processeurs et 3 Go réservés par défaut.

**Ce que ce besoin change** (F-59, P2)
1. Une nouvelle clé de configuration, `CONTAINER_SUITE_MAX`, règle le nombre de suites en conteneur menées en même temps. **Défaut : 2** : sans la clé, rien ne change.
2. La clé est bornée : de 1 à une limite haute **choisie sur les mesures** (3, Q-01 tranchée le 2026-12-15 par l'utilisateur), jamais au-delà de ce qui a été vu tenir. Une valeur hors bornes est refusée (code 64), jamais corrigée en silence.
3. Le message de refus dit le nombre réglé (« 3 suites en conteneur déjà en cours » avec 3), et reste identique à aujourd'hui avec 2.
4. Les suites sur la machine (sans conteneur, ou repli) gardent leur verrou unique : une seule à la fois, hors de ce nombre.
5. La limite haute est tenue par une **preuve réelle sous Docker** (trois suites en parallèle sur une vraie machine), consignée avec les durées et la mémoire ; la documentation dit que la machine doit disposer de `nombre × (processeurs, mémoire)` réglés.

**Ce que ce besoin ne change pas.** Le conteneur lui-même (image, options de sécurité, réseau coupé, copie du commit), le choix du moteur, les autres clés `CONTAINER_SUITE*`, le verrou des suites sur la machine, et la correction des tests chronométrés qui échouent à tort quand plusieurs suites tournent (besoin F-61, PRD 040).

**Points à ne pas manquer**
- Plus de suites en parallèle ne rend pas la machine plus grosse : à `CONTAINER_SUITE_MAX` suites de 4 processeurs et 3 Go chacune, il faut `4 × MAX` processeurs et `3 × MAX` Go de libres, sinon un conteneur peut être arrêté (cas déjà prévu par le PRD 035 : échec, jamais repli).
- Abaisser la valeur pendant que des suites tournent ne les arrête pas : seules les nouvelles sont refusées tant que le nombre en cours n'est pas repassé sous la limite.
- Les tests de ce PRD n'ont besoin d'aucun vrai moteur (faux moteur du PRD 035) ; seule la preuve réelle (CA-12, CA-13) se fait sous Docker, hors suite de tests.

Besoin : F-59 (`backlog.md`). Décisions liées : D-160, D-161 (plusieurs suites permises, la règle « jamais deux suites en même temps » de D-91 ne vaut plus qu'hors conteneur), D-165 (tous les contrôles d'une issue en conteneur). Le « produit » est la factory (scripts bash 3.2 à 5, aucune dépendance) : clés, codes de sortie et messages cités sont des contrats ; aucune structure de code n'est décrite. Pas d'ADR : aucune décision structurante, aucune dépendance ajoutée.

## 1. Contexte et besoin

### Acteurs
- **Session** : lance `scripts/fin-issue.sh` et `scripts/lancer-suite.sh` ; règle la clé ; lit les refus.
- **Utilisateur** : choisit la valeur selon sa machine ; relit la preuve réelle ; décide de la limite haute (Q-01).
- **Developer / relecteurs** : ne lancent pas de suite complète ; non concernés.

### Existant observé (PRD 035, issues 035-03 à 035-06 livrées)
- **Limite fixe** : `scripts/lancer-suite.sh lancer` accepte au plus 2 suites en conteneur par dépôt (deux créneaux, RG-18 du PRD 035) et refuse la troisième par `SUITE REFUSÉE : 2 suites en conteneur déjà en cours` (code 1, rien lancé ni écrit). Une même cible ne tient jamais deux créneaux. Un créneau dont le processus a disparu est repris avec un avis. Le conteneur tient son créneau tant qu'il vit.
- **Clés** : `CONTAINER_SUITE`, `CONTAINER_SUITE_CPUS` (1 à 64, défaut 4), `CONTAINER_SUITE_MEMORY` (512m à 256g, défaut `3g`), `CONTAINER_SUITE_TIMEOUT` (1 à 720 minutes, défaut 60), `CONTAINER_SUITE_ENGINE` (RG-06 à RG-08, RG-25). Ordre de priorité, identique pour toute clé de la factory : variable `FACTORY_<CLÉ>` (même vide) > `.factory.local.conf` > `.factory.conf` > défaut ; la dernière occurrence d'une clé dans un fichier l'emporte ; fichiers jamais exécutés ; une valeur invalide donne le code 64, message sans recopier la valeur. `scripts/config-factory.sh --suite-conteneur` et `--moteur-conteneur` valident les clés `CONTAINER_SUITE*` ; la liste sans option les affiche.
- **Documentation** (035-08, pas encore livrée) : README, CHANGELOG, UPGRADE, `AGENTS.md`, son modèle et la skill `deliver` décrivent « 2 conteneurs au plus » ; ils doivent être écrits avec la nouvelle clé (section 9 du présent PRD : liste des passages du PRD 035 touchés).
- **Preuve réelle de l'essai à trois** (2026-12-10, donnée de l'utilisateur, non relancée ici) : trois suites simultanées, 2 processeurs et 2 Go chacune ; 3 fois 7910 vérifications, 0 échec ; 20 min 23 s à 20 min 38 s ; pic de mémoire d'environ 1,8 Go chacune, cache compris. **Mesure d'une suite seule** : environ 1 processeur, 1,4 Go au plus, pour 4 processeurs et 3 Go réservés. **Observé** : trois suites tiennent à 2 processeurs et 2 Go. **Non observé** : quatre suites ou plus, trois suites aux réglages par défaut (4 processeurs, 3 Go), une autre machine que celle de l'essai.
- **Limite connue** (D-172) : les tests chronométrés peuvent échouer à tort quand plusieurs suites tournent ; traité par F-61 (PRD 040), CA-26 du PRD 035 reste non atteint d'ici là. Ce besoin n'y touche pas ; il ne doit pas la masquer (CA-13).

### Besoin
Rendre réglable le nombre de suites en conteneur menées en même temps, 2 par défaut, avec une limite haute choisie sur les mesures et prouvée.

## 2. Exigences et règles de gestion

Vocabulaire : celui du PRD 035 (suite, moteur, conteneur de suite, copie, repli) ; **créneau** = une place de suite en conteneur simultanée ; **maximum** = la valeur de `CONTAINER_SUITE_MAX`.

- **RG-01 (clé)** `CONTAINER_SUITE_MAX` : entier décimal en chiffres, sans signe, sans zéro initial, de **1** à **3** (limite haute décidée le 2026-12-15, Q-01 : 3), lu comme du texte. Défaut : **2**, clé absente comprise. Ordre de priorité des sources, discipline de lecture et nom de variable : ceux de toute clé `CONTAINER_SUITE*` (voir « Existant »). Elle n'a pas d'ancien nom (convention du PRD 020 : nom anglais). Le `.factory.conf` de ce dépôt ne la fixe pas (défaut) tant que l'utilisateur n'en décide pas autrement ; le modèle livré aux projets la porte en commentaire, avec son défaut et sa borne.
- **RG-02 (valeur invalide)** Toute autre valeur (vide, `0`, `4`, `02`, `2.5`, `-1`, `+2`, `2 `, ` 2`, `deux`, `2;touch marque`, valeur multi-mots, saut de ligne, valeur de 100 000 caractères) donne le code 64 et `CONTAINER_SUITE_MAX invalide : entier de 1 à 3 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_MAX).` sur la sortie d'erreur, **sans recopier la valeur** ; elle n'est jamais lue comme une valeur valide ni comme le défaut. `scripts/fin-issue.sh` et `scripts/lancer-suite.sh lancer` refusent alors (code 64) **avant** toute suite, conteneur ou machine, comme pour `CONTAINER_SUITE` invalide (RG-07 du PRD 035). Le nombre « 3 » du message est la limite haute en vigueur.
- **RG-03 (lecture)** `scripts/config-factory.sh --suite-conteneur` et `--moteur-conteneur` valident aussi `CONTAINER_SUITE_MAX` (une valeur invalide : code 64, aucun appel au moteur) ; la liste de `scripts/config-factory.sh` sans option l'affiche avec les cinq autres clés `CONTAINER_SUITE*`, avec la valeur lue (le défaut quand elle est absente). Aucune nouvelle option de lecture n'est ajoutée.
- **RG-04 (nombre de créneaux)** Avec `CONTAINER_SUITE=yes` et un conteneur utilisable, `lancer` accepte au plus **maximum** suites en conteneur simultanées par dépôt ; la suivante est refusée : `SUITE REFUSÉE : <maximum> suites en conteneur déjà en cours` (code 1, rien lancé ni écrit). Avec la valeur par défaut (2), la phrase, le code et le comportement sont ceux d'aujourd'hui, octet pour octet. Avec 1, le message dit `1 suites en conteneur déjà en cours` (forme inchangée, pas d'accord au singulier).
- **RG-05 (inchangé)** Restent comme avant, quel que soit le maximum : une même cible ne tient jamais deux créneaux ; un créneau se libère à la fin de sa suite (succès, échec, interruption, processus disparu) et tant que son conteneur vit ; un créneau périmé est repris avec un avis ; les créneaux sont des données lues ligne à ligne contre une liste blanche, jamais exécutées ; un lien symbolique à la place d'un créneau ou de leur dossier est refusé (`SUITE REFUSÉE : emplacement du créneau non sûr`) ; aucune règle d'ordre entre cibles, aucune file d'attente ; le conteneur, ses options, son nom et son nettoyage ne changent pas.
- **RG-06 (suites sur la machine)** Les suites sur la machine (`CONTAINER_SUITE=no` ou repli) gardent le verrou unique de la 021 (D-125) : une seule à la fois, sans file, hors des créneaux ; elles ne comptent pas dans le maximum et le maximum ne les concerne pas.
- **RG-07 (changement de valeur en cours de route)** La valeur est lue à chaque `lancer`. Les suites déjà lancées ne sont ni arrêtées ni refusées quand le maximum baisse (de 3 à 2 avec 3 en cours) : tant que le nombre de suites en conteneur en cours est supérieur ou égal au maximum, un nouveau `lancer` est refusé ; il est accepté dès que ce nombre repasse sous le maximum. Quand le maximum augmente, les créneaux supplémentaires sont disponibles au `lancer` suivant.
- **RG-08 (ressources, sans contrôle de la machine)** Le maximum ne change ni `CONTAINER_SUITE_CPUS` ni `CONTAINER_SUITE_MEMORY` : chaque conteneur reçoit les mêmes réglages. La factory **ne mesure pas la machine** et ne refuse pas un maximum que la machine ne porte pas (à voir : Q-02) ; un conteneur arrêté faute de mémoire ou de processeurs reste un échec, sans repli (RG-14 du PRD 035). La documentation dit comment choisir la valeur (RG-09).
- **RG-09 (documentation)** `factory/README.md` (section « Suites en conteneur ») : la clé, son défaut, ses bornes et pourquoi la borne haute est celle-là (mesures de l'essai du 2026-12-10 et de la preuve réelle de ce besoin, avec leurs réglages et leurs limites : une machine, un moment) ; la règle de dimensionnement `maximum × (processeurs, mémoire)` avec l'exemple des deux jeux de réglages mesurés ; le refus et son message ; RG-07 ; le lien avec F-61 (tests chronométrés). `factory/templates/.factory.conf` : la clé en commentaire. `factory/CHANGELOG.md`, `factory/UPGRADE.md` (clé optionnelle, rien à migrer, défaut inchangé), `factory/VERSION` : version supérieure à toute version déjà livrée. `AGENTS.md`, son modèle et la skill `deliver` : « deux créneaux » devient « au plus `CONTAINER_SUITE_MAX` créneaux (2 par défaut) » partout où la règle est répétée ; seuls les passages sur le nombre de suites changent (même discipline que CS-09 du PRD 035).

## 3. Modèle de données (point de vue métier)
- **Configuration** : (`CONTAINER_SUITE_MAX`, entier de 1 à 3), lue comme du texte ; aucune donnée persistante nouvelle.
- **Créneau** : défini au PRD 035 ; le nombre de créneaux possibles est le maximum.

## 4. Contrats externes et messages
- `scripts/config-factory.sh` (sans option) : une ligne de plus pour `CONTAINER_SUITE_MAX`. Options inchangées.
- `scripts/lancer-suite.sh lancer …` : message de refus `SUITE REFUSÉE : <maximum> suites en conteneur déjà en cours` (code 1) ; `CONTAINER_SUITE_MAX invalide : entier de 1 à 3 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_MAX).` (code 64, sortie d'erreur).
- `scripts/fin-issue.sh`, `scripts/suite-conteneur.sh`, `scripts/verify-clean.sh` : usage inchangé ; `fin-issue.sh` refuse (64) sur une clé invalide.
- Aucun programme externe nouveau : le moteur reste `docker` ou `podman`, en client (PRD 035).

## 5. Cas limites
- Maximum 1 : une seule suite en conteneur à la fois ; une seconde, de n'importe quelle cible, est refusée ; le verrou des suites sur la machine reste distinct.
- Maximum 3 et trois cibles différentes : trois suites en cours ; la quatrième est refusée ; la même cible lancée deux fois est refusée dès la seconde.
- Maximum baissé en cours de route (RG-07) : les suites en cours finissent, le refus dure jusqu'à retomber sous la limite.
- Maximum augmenté en cours de route : pris en compte au `lancer` suivant, sans redémarrer quoi que ce soit.
- Variable `FACTORY_CONTAINER_SUITE_MAX` présente mais vide : code 64 (comme toute clé de la factory).
- Fichiers de créneau en nombre supérieur au maximum (maximum baissé ; fichiers laissés par une version antérieure) : lus comme des données, comptés pour ce qu'ils sont ; jamais exécutés ; aucun n'est supprimé tant que son processus ou son conteneur vit.
- Clé valide mais `CONTAINER_SUITE=no` : sans effet (aucun conteneur) ; la clé reste validée (une valeur invalide reste refusée, comme les autres clés `CONTAINER_SUITE*`).
- Moteur absent, démon arrêté, image absente : repli sur la machine (verrou unique), le maximum ne s'applique pas.
- Machine trop petite pour `maximum × réglages` : un conteneur est arrêté, échec sans repli (PRD 035) ; ce besoin ne l'empêche pas (Q-02).
- Tests chronométrés (F-61) : avec plus de deux suites, le risque de faux échec de ces tests augmente tant que PRD 040 n'est pas livré ; la preuve réelle (CA-13) le consigne, sans le corriger.

## 6. Critères d'acceptation

Pour tous les critères sauf CA-12 et CA-13 : dépôts Git jetables, aucun service externe, aucun vrai moteur, faux moteur du PRD 035 (faux conteneur qui attend un fichier signal), bash 3.2 et bash 5. CA-12 et CA-13 : preuve réelle de la session sous **Docker**, hors suite de tests.

- **CA-01** Given un dépôt sans la clé, puis `CONTAINER_SUITE_MAX=1`, `2`, `3` dans `.factory.conf` When `scripts/config-factory.sh` est lancé sans option Then la ligne `CONTAINER_SUITE_MAX` affiche `2`, `1`, `2`, `3` ; les cinq autres clés `CONTAINER_SUITE*` s'affichent comme avant.
- **CA-02** Given la clé à `3` dans `.factory.conf`, `1` dans `.factory.local.conf`, `FACTORY_CONTAINER_SUITE_MAX=2` dans l'environnement, puis cette variable vide, puis deux lignes de la même clé dans un fichier When la valeur est lue Then l'ordre de priorité est celui de RG-01 (variable, puis local, puis conf, puis défaut), une variable présente et vide donne le code 64, la dernière ligne d'un fichier l'emporte.
- **CA-03** Given `CONTAINER_SUITE_MAX` à `0`, `4`, `02`, `2.5`, `-1`, `+2`, `2 `, ` 2`, `deux`, vide, une valeur sur deux lignes et une valeur de 100 000 caractères When `scripts/config-factory.sh` (sans option, puis `--suite-conteneur`, puis `--moteur-conteneur`) la lit Then code 64, la ligne de RG-02 sans la valeur, aucun appel au faux moteur ; and Given `1`, `2`, `3` Then la lecture réussit.
- **CA-04** Given une valeur invalide de la clé (celles de CA-03) et `CONTAINER_SUITE=yes` When `scripts/fin-issue.sh <issue>` et `scripts/lancer-suite.sh lancer <type> …` (les quatre types) tournent Then code 64, message de RG-02, aucune suite lancée (ni conteneur ni machine), le faux moteur n'est pas appelé, aucun journal ni créneau n'est écrit ; and Given `CONTAINER_SUITE=no` et la même valeur invalide Then le même refus (la clé est validée, RG-03).
- **CA-05** Given `CONTAINER_SUITE=yes`, la clé absente (puis `2`), le faux moteur et un faux conteneur qui attend un signal When trois `lancer` de cibles différentes se suivent Then les deux premiers rendent la main (`SUITE LANCÉE`), le troisième rend `SUITE REFUSÉE : 2 suites en conteneur déjà en cours`, code 1, rien écrit : sortie, code et fichiers identiques, octet pour octet, à ceux du cas CA-21 du PRD 035 d'avant ce besoin.
- **CA-06** Given `CONTAINER_SUITE_MAX=3` et le faux conteneur en attente When quatre `lancer` de cibles différentes se suivent Then les trois premiers rendent la main, le quatrième rend `SUITE REFUSÉE : 3 suites en conteneur déjà en cours`, code 1, rien lancé ni écrit ; le signal donné à un faux conteneur libère son créneau et un nouveau `lancer` est accepté ; une même cible lancée deux fois : la seconde est refusée même s'il reste un créneau.
- **CA-07** Given `CONTAINER_SUITE_MAX=1` et un faux conteneur en attente When un second `lancer` (autre cible) tourne Then `SUITE REFUSÉE : 1 suites en conteneur déjà en cours`, code 1 ; après la fin du premier, un `lancer` est accepté.
- **CA-08** Given `CONTAINER_SUITE_MAX=3` et trois faux conteneurs en attente, puis la clé passée à `2`, puis à `1` When un nouveau `lancer` tourne à chaque étape, puis qu'on libère un faux conteneur à la fois Then les trois suites en cours ne sont ni arrêtées ni modifiées (aucun `rm` du faux moteur), chaque nouveau `lancer` est refusé avec le nombre réglé tant que le nombre en cours est supérieur ou égal au maximum, et accepté dès qu'il est inférieur ; puis la clé repassée à `3` donne un créneau de plus au `lancer` suivant.
- **CA-09** Given `CONTAINER_SUITE=no` (puis le moteur absent, puis le démon arrêté), et `CONTAINER_SUITE_MAX=3` When deux `lancer` se suivent Then le second est refusé comme avant (verrou unique, D-125) ; la clé n'ouvre aucun créneau pour les suites sur la machine ; et un repli sur la machine pendant que des suites en conteneur tiennent leurs créneaux est permis comme avant (autre verrou), sans entrer dans le décompte.
- **CA-10** Given des créneaux hostiles (ligne `$(touch marque)`, nom de processus non numérique, ligne de 100 000 caractères, liens symboliques à la place du fichier ou du dossier, plus de fichiers de créneau que le maximum) avec le maximum à `3`, puis à `1` When `lancer` les lit Then ils sont lus comme du texte, un créneau illisible est repris avec un avis, un lien symbolique est refusé (`SUITE REFUSÉE : emplacement du créneau non sûr`, code 1), le fichier `marque` n'existe pas, jamais plus de suites acceptées que le maximum.
- **CA-11** Given le dépôt livré When on lit `factory/README.md`, `factory/templates/.factory.conf`, `factory/CHANGELOG.md`, `factory/UPGRADE.md`, `factory/VERSION`, `AGENTS.md`, `factory/templates/AGENTS.md` et les textes de la skill `deliver` qui répètent la règle Then la clé est décrite (défaut 2, bornes, dimensionnement, message de refus, RG-07, lien avec F-61 et PRD 040), UPGRADE dit : clé optionnelle, rien à migrer, défaut inchangé ; la version est supérieure à toute version déjà livrée ; les textes de règles disent « au plus `CONTAINER_SUITE_MAX` suites en conteneur (2 par défaut) » là où ils disaient deux ; l'interdiction de pousser, de réécrire l'historique, de fusionner dans `main`, de lire les secrets, `--no-verify` et les autres conditions de D-86 sont mot pour mot ceux d'avant ; les contrôles de texte des documents sont mis à jour par la même issue.
- **CA-12** (preuve réelle, sous Docker, par la session) Given l'image construite, un vrai Docker et `CONTAINER_SUITE_MAX=3` When trois suites en conteneur de cibles différentes tournent ensemble, aux réglages 2 processeurs et 2 Go (réglages de l'essai du 2026-12-10), puis, si la machine le permet, aux réglages par défaut (4 processeurs, 3 Go) Then les trois journaux finissent par `SUITE FIN : OK`, **0 échec**, la durée de chacune, le nombre de vérifications et le pic de mémoire (par `docker stats` ou équivalent, cache compris) sont consignés dans l'issue et comparés à ceux de l'essai (3 fois 7910, 20 min 23 s à 20 min 38 s, environ 1,8 Go) ; un quatrième `lancer` est refusé par le message de RG-04 avec 3 ; aucun conteneur ni copie ne reste (`docker ps -a`, dossier temporaire). Un échec de test chronométré attribuable à F-61 est consigné comme tel (D-172), sans valider ni réfuter la limite ; tout autre échec bloque la limite haute à 3 et est remonté à l'utilisateur.
- **CA-13** (preuve réelle, limite haute) Given les mesures de CA-12 et celles de l'essai de 2026-12-10 When la session les rapproche de la limite haute fixée (Q-01) Then l'issue consigne, pour la machine utilisée, le pic mesuré par suite, la marge de la machine, et dit si un maximum supérieur à la limite a été essayé : **aucune limite plus haute que ce qui a été prouvé tenir** n'est livrée ; si l'utilisateur décide d'une limite plus haute (Q-01), la preuve de cette valeur précède sa livraison.

## 7. Sécurité (owasp-check)

### Modèle de menaces
- **Actifs** : la machine hôte (processeurs, mémoire, disque) contre l'épuisement ; l'intégrité du verdict d'une suite ; les secrets (aucun nouveau flux).
- **Acteurs** : une valeur hostile de la clé (variable d'environnement, fichier de configuration d'un projet cloné) ; des fichiers de créneau hostiles ; un utilisateur local qui lit des dossiers temporaires.
- **Points d'entrée** : la clé `CONTAINER_SUITE_MAX` (cinq sources de lecture identiques aux autres clés), les fichiers de créneau.

### Catégories
- **A01** : sans objet nouveau (pas de ressource par utilisateur) ; dossiers 700 et fichiers 600 des créneaux inchangés (CA-10).
- **A02** : aucun secret ; la valeur de la clé n'est jamais recopiée dans un message d'erreur ni dans le journal (CA-03).
- **A03** : la valeur est lue comme du texte contre une liste blanche (entier de 1 à la limite), jamais évaluée, jamais utilisée dans une commande ni un nom (CS-01). Les fichiers de créneau, données non fiables, sont lus ligne à ligne contre une liste blanche (CA-10).
- **A04** : borne haute choisie sur des mesures et prouvée (CA-12, CA-13) ; échec fermé (clé invalide : 64, avant toute suite) ; une valeur invalide n'est jamais ramenée au défaut ; le maximum ne crée pas de file d'attente ni de nouveau repli ; abaisser le maximum n'arrête pas de suite (RG-07) ; limite : la factory ne mesure pas la machine (RG-08, Q-02) : le risque de déni de service local par une valeur trop haute est borné par la limite haute et documenté.
- **A05** : aucune option de conteneur ne change ; ressources par conteneur bornées comme avant ; limite haute explicite.
- **A06** : aucune dépendance ajoutée ; le moteur reste facultatif et externe, validé par l'utilisateur au PRD 035.
- **A07** : sans objet.
- **A08** : le verdict reste propagé octet pour octet ; un code 0 sans ligne de succès reste un échec ; un créneau laissé par une version antérieure est lu comme une donnée.
- **A09** : chaque refus affiche le nombre réglé ; chaque créneau périmé repris est signalé ; aucune donnée sensible.
- **A10** : aucun accès réseau pendant la suite (inchangé), aucune URL.

### Validation des entrées
| Entrée | Règle | Refus |
|---|---|---|
| `CONTAINER_SUITE_MAX` | entier décimal de 1 à 3, sans signe ni zéro initial, rien d'autre | code 64, message sans la valeur |
| Fichiers de créneau | lus ligne à ligne contre une liste blanche, jamais sourcés | créneau périmé repris avec avis ; lien symbolique refusé |

### Critères d'acceptation de sécurité
- **CS-01** Given pour la clé les valeurs `2;touch marque`, `$(touch marque)`, `` `touch marque` ``, `*`, `--help`, `3 3`, vide, une valeur sur deux lignes et une valeur de 100 000 caractères When `config-factory.sh`, `fin-issue.sh` et `lancer-suite.sh lancer` la lisent Then code 64, message sans la valeur, le fichier `marque` n'existe pas, aucune suite n'est lancée, le faux moteur n'est pas appelé, la valeur n'est jamais lue comme valide ni comme le défaut.
- **CS-02** Given les cas de sécurité existants du PRD 035 (CS-04 à CS-07 : options du conteneur, environnement non transmis, créneaux hostiles, cas de `lancer-suite.sh` et de `fin-issue.sh`) When la suite de tests tourne avec le maximum à `1`, `2` puis `3` Then ils passent sans modification, droits du journal 600 et des dossiers 700 inclus, et l'appel `run` du faux moteur est le même (mêmes options) quel que soit le maximum.

## 8. Décisions du cadrage

| Réf | Décision |
|---|---|
| D-160, D-161, D-165 | Plusieurs suites peuvent tourner en même temps, en conteneur ; « jamais deux suites en même temps » ne vaut qu'hors conteneur (D-161) ; ce PRD en règle le nombre. |
| D-e (PRD 035, 2026-12-09) | « 2 conteneurs au plus » : posé avant mesure ; ce PRD en fait le défaut d'un réglage. |
| Mesure du 2026-12-10 | Trois suites en parallèle à 2 processeurs et 2 Go : 0 échec, 20 min 23 s à 20 min 38 s, environ 1,8 Go chacune ; une suite seule : environ 1 processeur, 1,4 Go. |
| D-172 | Faux échec des tests chronométrés avec plusieurs suites : F-61, hors de ce besoin. |
| Convention du PRD 020 | Clé en anglais, majuscules, pas d'ancien nom ; valeur invalide : code 64. |

### Questions (voir la fin du document)
Q-01 limite haute ; Q-02 contrôle de la machine.

## 9. PRD touchés par ce besoin (à modifier par l'orchestrateur, jamais par ce rôle)
- **PRD 035** (`docs/prd/035-independance-os-et-suites-en-conteneur.md`), à marquer « modifié par le PRD 041 » aux passages qui fixent « deux » : en clair (point 2 du groupe 2 : « Deux conteneurs au plus »), RG-18 (titre et corps : « 2 suites en conteneur » devient le maximum réglé, 2 par défaut), RG-22 (ressources « 2 × 4 processeurs et 2 × 3 Go »), RG-23 (« jusqu'à 2 suites en conteneur »), CA-21, CA-26 (« deux suites » : D-172), CA-31 (« les deux créneaux »), CS-06 (« jamais plus de deux créneaux »), section 5 (cas limites « deux conteneurs »), section 8 (D-e) ; les critères de nombre (CA-11 « cinq clés », CA-12, CS-03 : lecture des cinq clés) ne valent que pour ces cinq clés, la sixième est au PRD 041 (CA-01 à CA-04, CS-01). Les issues 035-03 et 035-06 sont livrées : la modification se fait par les issues de ce PRD, pas en rouvrant celles-là.
- **Issue 035-08** (documentation, à faire) : elle écrit « deux créneaux » ; deux voies, à choisir par l'orchestrateur : (a) 035-08 écrit tout de suite la formule « au plus `CONTAINER_SUITE_MAX` (2 par défaut) » et la clé est livrée avant ; (b) 035-08 s'écrit avec « deux » et l'issue 041-03 corrige. Recommandation : (a), en faisant dépendre 035-08 de 041-01.
- **PRD 040** (tests sans faux échec) : aucune modification ; CA-13 s'y réfère.
- `backlog.md` : statut de F-59 et décision de la limite haute (Q-01), par l'utilisateur ; aucune modification ici.

## 10. Découpage prévisible (indicatif, à valider par l'utilisateur)
3 issues ; chaque critère CA/CS dans exactement une issue (15 critères : 13 CA et 2 CS).

| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 041-01 | Clé `CONTAINER_SUITE_MAX` : lecture, priorité, validation, `config-factory.sh`, refus avant toute suite | CA-01, CA-02, CA-03, CA-04, CS-01 | aucune |
| 041-02 | Nombre de créneaux réglable dans `lancer-suite.sh` : refus avec le nombre réglé, changement de valeur en cours de route, verrou de la machine, créneaux hostiles, non-régression des cas de sécurité | CA-05, CA-06, CA-07, CA-08, CA-09, CA-10, CS-02 | 041-01 |
| 041-03 | Preuve réelle sous Docker (trois suites, mémoire et durées), limite haute consignée, puis documentation et règles (README, modèle, CHANGELOG, UPGRADE, version, `AGENTS.md`, modèle, skill) | CA-11, CA-12, CA-13 | 041-02 livrée (fusionnée dans `develop`) ; 040 livré pour une preuve sans faux échec chronométré ; 035-07 si les preuves partagent une session |

Tableau critère -> issue (vérifié par `scripts/couverture-prd.sh docs/prd/041-nombre-de-suites-en-conteneur.md` à la publication) :

| Critères | Issue |
|---|---|
| CA-01 à CA-04, CS-01 | 041-01 |
| CA-05 à CA-10, CS-02 | 041-02 |
| CA-11 à CA-13 | 041-03 |

Seams de test : `config-factory.sh`, `lancer-suite.sh`, `fin-issue.sh` (dépôts jetables, faux moteur et faux conteneur du PRD 035) ; tests de texte dans les fichiers `doc-*.sh` existants ; jamais deux suites de la factory sur la machine en même temps hors conteneur ; CA-12 et CA-13 : preuve de la session sur des journaux réels.

## QUESTIONS

- **Q-01** [RÉSOLUE 2026-12-15, (a) : 3] (F-59, RG-01, RG-02, CA-03, CA-12, CA-13) Quelle limite haute pour `CONTAINER_SUITE_MAX` ? Décision : 3 (seul nombre mesuré : 3 suites, 0 échec).
  - (a) **3** : tout ce qui est livré est prouvé tenir ; passer à 4 demande une nouvelle mesure et un nouveau besoin. **Recommandation.**
  - (b) 4, à mesurer dans la preuve réelle (CA-12 étendue à quatre suites) avant livraison : ajoute une mesure à l'issue 041-03 et du risque sur les tests chronométrés (F-61) ; la limite ne vaut que si elle est prouvée.
  - (c) Pas de limite haute (seulement entier de 1 à 64, comme les processeurs) : contredit « limite choisie sur des mesures » ; non recommandé.
- **Q-02** [RÉSOLUE 2026-12-15, (a) : documentation seule] (F-59, RG-08) La factory doit-elle contrôler que la machine porte `maximum × réglages` (processeurs et mémoire du moteur) avant d'accepter un `lancer` ?
  - (a) **Non**, documentation seule : pas de nouvelle commande ni de lecture du moteur ; le conteneur arrêté faute de mémoire reste un échec clair (PRD 035). **Recommandation.**
  - (b) Avis seulement (ligne `AVIS` sans refus) quand `maximum × mémoire` dépasse la mémoire du moteur : demande une lecture supplémentaire du moteur, à doubler dans les tests.
  - (c) Refus (code 1) : risque de faux refus (moteur qui n'annonce pas ses ressources) ; non recommandé.
