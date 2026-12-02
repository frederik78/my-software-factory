---
id: 019-01
titre: Clé VERSION_FILE et commande release-en-attente.sh
prd: docs/prd/019-rappel-de-release.md
besoin: F-39
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CA-08, CS-02, CS-04, CS-05]
criteres_justification: la configuration, le calcul et la validation des entrées se testent sur les mêmes dépôts jetables (PRD 019, section 9)
branche: feat/019-01-commande-release-en-attente
commits: [5040fed, 7a82296, 597eb90]
revue: docs/reviews/019-01.md
---

## Objectif
`scripts/release-en-attente.sh`, en lecture seule et sans réseau, dit si la version de `develop` (fichier désigné par la clé `VERSION_FILE`, vide par défaut) a un tag local et, sinon, écrit le rappel exact : version sans tag, dernier tag local et commits depuis, commandes de fusion et de tag pour l'utilisateur (PRD 019, RG-01 à RG-05, RG-13, RG-14, sections 2.3 et 4).

## Périmètre
- Dans : clé `VERSION_FILE` (ordre de priorité habituel, affichée par `scripts/config-factory.sh`, vide et commentée dans le modèle `.factory.conf`, réglée à `factory/VERSION` dans le `.factory.conf` de ce dépôt) ; validation du chemin et de la version ; tags locaux, dernier tag par plus grande version, commits depuis ; textes exacts et codes 0, 1, 64 ; lien `scripts/release-en-attente.sh`.
- Hors : carte du dashboard, absence de réseau mesurée, tags hostiles, lecture seule mesurée (019-02) ; règle 10, refus de `git tag`, documentation et version (019-03).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs02_…`). Texte du PRD :
- **CA-01** Given `develop` en `1.29.0` et les tags `v1.20.1` et `v1.9.0`, avec 3 commits sur `develop` depuis `v1.20.1`, When on lance `scripts/release-en-attente.sh`, Then la sortie est exactement les lignes de la section 2.3 avec `<v>` = `1.29.0`, `<t>` = `1.20.1`, `<n>` = 3, et le code 0.
- **CA-02** Given le tag `v1.29.0` présent, When on lance la commande, Then la seule ligne est `AUCUNE RELEASE EN ATTENTE : v1.29.0 est taguée` et le code 0.
- **CA-03** Given les tags `v1.9.0`, `v1.10.0`, `v1.2`, `v1.20.0-rc1` et `release-1`, When on lance la commande, Then le dernier tag est `v1.10.0`.
- **CA-04** Given une release faite selon le modèle (fusion `--no-ff` de `develop` dans `main`, tag sur le commit de fusion de `main`, non ancêtre de `develop`) puis 2 commits sur `develop`, When on lance la commande, Then le nombre est 2.
- **CA-05** Given aucun tag de version et 7 commits sur `develop`, When on lance la commande, Then la deuxième ligne est `Aucun tag local vX.Y.Z (7 commit(s) sur develop)`.
- **CA-06** Given un dossier de travail sur une autre branche dont le fichier de version vaut `9.9.9` (et une modification non commitée sur `develop`), When on lance la commande, Then elle lit la version du dernier commit de `develop`.
- **CA-07** Given tour à tour : aucune branche `develop`, un fichier de version absent de `develop`, puis les versions `1.2`, `01.2.3x`, `1.2.3` suivi d'une deuxième ligne, et un nombre de 10 chiffres, When on lance la commande, Then elle écrit `RELEASE : calcul impossible (<motif>)` avec le motif exact et rend 1 ; et Given un argument, Then code 64 et la ligne d'usage.
- **CA-08** Given `VERSION_FILE` absente, puis vide, puis `factory/VERSION`, puis réglée par `FACTORY_VERSION_FILE` par-dessus un `.factory.conf` qui la laisse vide, When on lance la commande, Then elle écrit `RELEASE : aucun fichier de version configuré` (code 0) dans les deux premiers cas et le calcul des CA-01 à CA-07 dans les deux derniers ; `scripts/config-factory.sh` affiche la valeur effective ; le modèle `.factory.conf` la présente vide et le `.factory.conf` de ce dépôt la règle à `factory/VERSION`.
- **CS-02** Given un fichier de version de `develop` qui vaut `<img src=x onerror=alert(1)>` puis `$(touch pwned)`, When on lance la commande puis la génération de la page, Then la commande rend `calcul impossible (version illisible dans develop)`, aucun fichier `pwned` n'est créé et la page n'a pas de section « Release en attente ».
- **CS-04** Given la clé `VERSION_FILE` qui vaut `../VERSION`, puis `/etc/hosts`, puis un chemin de plus de 255 caractères, puis un lien symbolique suivi dans `develop` vers un fichier hors du dépôt, When on lance la commande, Then elle rend `calcul impossible (fichier de version hors du dépôt)` sans lire le fichier visé.
- **CS-05** Given toute sortie `RELEASE EN ATTENTE` de CA-01 à CA-11, When on lit ses deux lignes de commande, Then elles sont exactement `  git merge --no-ff develop` et `  git tag v<a>.<b>.<c>` (chiffres seulement), sans autre caractère.

Note : la partie « page » de CS-02 se vérifie ici sur la page générée par la version courante du dashboard (aucune section « Release en attente » n'existe encore) ; 019-02 la garde vraie une fois la carte ajoutée.

## Preuve attendue
Un test par critère sur dépôts jetables isolés, RED avant (commande absente) puis GREEN ; sortie de CA-01 recopiée dans la PR ; `scripts/criteres-sans-test.sh 019-01` répond OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : PRD 019 validé par l'utilisateur ; Q-02 réponse (b) : clé `VERSION_FILE`, vide par défaut, `factory/VERSION` dans ce dépôt.
- 2026-12-02 : FIN-ISSUE OK 019-01 392667a : 4496 tests, 0 échec, 0 ignoré ; revue APPROUVÉE (itération 2).
- 2026-12-02 : choix du developer entérinés par l'utilisateur : formes non canoniques du chemin (./d/VERSION, d//VERSION) refusées, tout nom contenant « .. » refusé, lien symbolique intermédiaire refusé, dossier ou sous-module « absent de develop », limite de 255 en octets.
