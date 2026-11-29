---
id: 020-03
titre: Commande scripts/migrer-config.sh (anciens noms et valeurs renommés dans les fichiers de configuration)
prd: docs/prd/020-parametres-en-anglais.md
besoin: F-41
statut: À faire
depend_de: [020-02]
criteres: [CA-12, CA-13, CA-14, CS-03, CS-06]
branche: feat/020-03-commande-migrer-config
commits: []
revue:
---

## Objectif
`scripts/migrer-config.sh` liste, sans rien modifier, les anciens noms et valeurs de `.factory.conf` et `.factory.local.conf` (et les variables `FACTORY_<ANCIEN>` définies) ; avec `--appliquer`, il les renomme en conservant tout le reste à l'octet près (PRD 020, RG-10 à RG-13).

## Périmètre
- Dans : commande et son lien sous `scripts/` (`factory/init-projet.sh`) ; mode lecture seule ; `--appliquer` (noms et anciennes valeurs des lignes de clé seulement, droits conservés, remplacement atomique, idempotence) ; refus (deux noms dans un fichier, lien symbolique, argument inconnu) ; aucune variable d'environnement modifiée ; valeurs jamais interprétées ; partie migration du cas CS-02 (020-01).
- Hors : lecture des clés (020-01, 020-02) ; documentation de la migration dans `factory/README.md` et `factory/UPGRADE.md` (020-04).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca12_…`, `cs03_…`). Texte du PRD :
- **CA-12** Given un `.factory.conf` et un `.factory.local.conf` avec des anciens noms, d'anciennes valeurs et des commentaires qui citent des anciens noms, et `FACTORY_BESOIN_FAIT_AUTO` définie, When on lance `scripts/migrer-config.sh`, Then la sortie est exactement les lignes de RG-11 (fichier, ligne, ancien et nouveau nom ou valeur, variable non modifiée) puis `MIGRATION : <n> changement(s) à faire`, le code 0, et les deux fichiers sont identiques à l'octet près avant et après.
- **CA-13** Given les fichiers de CA-12 (dont une ligne indentée, des espaces autour de `=`, des fins de ligne `\r\n`, un fichier sans fin de ligne finale et des droits `600`), When on lance `scripts/migrer-config.sh --appliquer`, Then seuls les noms et les anciennes valeurs des lignes de clé ont changé, tout le reste est identique à l'octet près (commentaires compris), les droits sont conservés, `scripts/config-factory.sh` donne ensuite la même sortie standard qu'avant sans aucun avertissement de fichier, et une deuxième exécution écrit `MIGRATION : 0 changement(s) faits`.
- **CA-14** Given un fichier qui contient `MODE_REVUE` et `REVIEW_MODE`, puis une option inconnue, puis aucun des deux fichiers, When on lance `scripts/migrer-config.sh --appliquer`, Then le premier cas rend 1 avec la ligne de RG-13 et aucun des deux fichiers n'est modifié, le deuxième rend 64 avec la ligne d'usage, le troisième rend 0 avec `MIGRATION : 0 changement(s) faits`.
- **CS-03** Given `.factory.local.conf` lien symbolique vers un fichier hors du projet, When on lance `migrer-config.sh --appliquer`, Then la commande rend 1 avec la ligne de RG-13, la cible et `.factory.conf` sont inchangés ; et Given un dossier de projet non inscriptible, Then chaque fichier est intact et aucun fichier temporaire ne reste.
- **CS-06** Given des lignes de clé dont la valeur vaut `$(touch pwned)`, `` `id` `` et `${HOME}`, et des lignes non reconnues, When on lance `migrer-config.sh --appliquer`, Then ces valeurs et lignes sont recopiées à l'octet près, aucun fichier `pwned` n'est créé, et aucun fichier hors de `.factory.conf` et `.factory.local.conf` n'est écrit (liste des fichiers du dossier identique hors ces deux-là).

## Preuve attendue
Avant : la commande n'existe pas ; après : sortie de la lecture seule et diff octet par octet (`cmp`, `od -c`) des fichiers avant / après `--appliquer` dans la PR ; un test par critère RED puis GREEN ; `scripts/criteres-sans-test.sh 020-03` répond OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Compléter le cas `cs02_…` de 020-01 avec la sortie de `migrer-config.sh` (aucune valeur recopiée).
