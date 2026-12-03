---
id: 020-01
titre: Noms de clés en anglais, lecture des anciens noms avec avertissement, affichage par config-factory.sh
prd: docs/prd/020-parametres-en-anglais.md
besoin: F-41
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-06, CA-07, CA-09, CS-01, CS-02, CS-04]
branche: feat/020-01-noms-anglais-et-transition
commits: [8310281, 3ca52b1, 1c98b82, 987c21c, 1133449, 1ec6a72, 54f4a88, 2b26b21, c481b66, df12dee, 67f849b, be9d79b]
revue: docs/reviews/020-01.md
---

## Objectif
Toutes les clés de configuration se lisent sous leur nom anglais (table de RG-01), au même ordre de priorité ; un ancien nom reste lu avec un avertissement d'une ligne sur la sortie d'erreur ; `scripts/config-factory.sh` affiche les nouveaux noms et la correspondance (`--correspondance`) (PRD 020, RG-01, RG-03 à RG-07).

## Périmètre
- Dans : table de correspondance définie une fois ; lecture nouveau nom puis ancien nom à chaque niveau (`FACTORY_<CLÉ>`, `.factory.local.conf`, `.factory.conf`, variable sans préfixe `DOSSIER_TESTS` / `TESTS_DIR`) ; avertissements de RG-05 ; messages de refus au nouveau nom ; `config-factory.sh` (affichage, `--correspondance`, options existantes) ; `couverture-prd.sh` (seuil) ; reconnaissance exacte des noms ; valeurs jamais évaluées ni recopiées.
- Hors : autres lecteurs (notification, fin d'issue, dashboard, critères, enveloppes d'agents) et valeurs anglaises (020-02) ; `.factory.conf` du dépôt et modèle (020-02) ; commande de migration (020-03) ; documentation, gardes de texte, version (020-04) ; amendements des PRD non livrés (PRD 020, section 2.6, hors issues).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs01_…`). Texte du PRD :
- **CA-01** Given la factory livrée, When on lance `scripts/config-factory.sh --correspondance`, Then la sortie est exactement les 21 lignes `<ANCIEN> <NOUVEAU>` des clés renommées de RG-01, dans l'ordre de la table, et le code 0.
- **CA-02** Given un `.factory.conf` qui donne à chaque clé, sous son nouveau nom, une valeur valide différente du défaut, When on lance `scripts/config-factory.sh` sans argument, Then chaque ligne est `NOUVEAU=valeur` avec cette valeur, dans l'ordre de la table, aucun ancien nom n'apparaît, et la sortie d'erreur est vide.
- **CA-03** Given tour à tour `MAX_REVIEW_ITERATIONS=7`, `MAX_CRITERIA_PER_ISSUE=4`, `REVIEW_MODE=single`, et `yes` pour chacune des clés `CLEANUP_AFTER_MERGE`, `AUTO_CLOSE_NEED`, `AUTO_START`, When on lance l'option correspondante de `config-factory.sh` et `couverture-prd.sh` sur une issue de 5 critères, Then la valeur est celle réglée et `couverture-prd.sh` avertit au-delà de 4.
- **CA-06** Given chaque clé renommée réglée sous son seul ancien nom, tour à tour dans `.factory.conf`, `.factory.local.conf` et `FACTORY_<ANCIEN>` (et la variable `DOSSIER_TESTS`), When on lance `scripts/config-factory.sh`, Then la sortie standard et le code sont identiques à ceux du même réglage sous le nouveau nom, et la sortie d'erreur contient exactement une ligne `AVERTISSEMENT : clé <ANCIEN> obsolète (<source>) …` de RG-05 avec la bonne source.
- **CA-07** Given `MAX_REVIEW_ITERATIONS=3` dans `.factory.conf` et `MAX_ITERATIONS_REVUE=7` dans `.factory.local.conf`, puis `FACTORY_MAX_ITERATIONS_REVUE=9` avec `FACTORY_MAX_REVIEW_ITERATIONS` absente, puis `MAX_ITERATIONS_REVUE=7` et `MAX_REVIEW_ITERATIONS=5` dans le même fichier, puis `MAX_REVIEW_ITERATIONS=5` dans `.factory.local.conf` et `MAX_ITERATIONS_REVUE=7` dans `.factory.conf`, When on lance `--max-iterations`, Then il rend 7, 9, 5 (avec la ligne « ignorée »), puis 5 sans aucun avertissement.
- **CA-09** Given `MAX_ITERATIONS_REVUE=0`, `MODE_REVUE=Unique` et `DEMARRAGE_AUTO=peut-être` sous les anciens noms, When on lance les options correspondantes, Then chacune rend 64 avec le message de refus qui nomme le nouveau nom et `FACTORY_<NOUVEAU>`, sans recopier la valeur, et la sortie standard est vide.
- **CS-01** Given `MAX_ITERATIONS_REVUE=$(touch pwned)`, `NOTIFICATION_COMMANDE=sh -c 'touch pwned2'` et `TESTS_BASH_FONCTIONS=a;touch pwned3`, puis les mêmes valeurs sous les nouveaux noms et en variables `FACTORY_*`, When on lance `config-factory.sh`, ses options et `criteres-sans-test.sh`, Then aucun fichier `pwned*` n'est créé, les valeurs numériques et de fonctions sont refusées (code 64) et `config-factory.sh` affiche la valeur telle quelle.
- **CS-02** Given `NOTIFICATION_DESTINATAIRE=jeton-factice-123@example.com` et `NOTIFICATION_COMMANDE=envoi-factice-456` sous les anciens noms, et `MODE_REVUE=valeur-factice-789`, When on lance `config-factory.sh --mode-revue`, `notifier.sh --test` et `migrer-config.sh`, Then aucune de ces trois valeurs n'apparaît sur la sortie d'erreur ni dans les lignes de migration.
- **CS-04** Given les lignes `XMAX_ITERATIONS_REVUE=9`, `MAX_ITERATIONS_REVUE_X=9`, `max_iterations_revue=9`, `MAX_REVIEW_ITERATIONSX=9` et la variable `FACTORY_MAX_ITERATIONS_REVUEX=9`, When on lance `--max-iterations`, Then il rend le défaut 3 sans avertissement.

## Preuve attendue
Avant : sur `develop`, `MAX_REVIEW_ITERATIONS=7` est ignoré (`--max-iterations` rend 3) ; après : 7, et `MAX_ITERATIONS_REVUE=7` rend 7 avec l'avertissement ; un test par critère RED puis GREEN ; `scripts/criteres-sans-test.sh 020-01` répond OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- CS-02 cite `migrer-config.sh`, livrée en 020-03 : dans cette issue, le cas couvre `config-factory.sh` et `notifier.sh` ; la partie migration est vérifiée par 020-03 sur le même cas (à compléter dans `run.sh` à la livraison de 020-03).
- Zone partagée : bibliothèque de configuration (PRD 013, 016, 019, F-40) : ne part pas en même temps qu'une issue qui y ajoute une clé.
- 2026-12-03 : FIN-ISSUE OK 020-01 be9d79b : 5521 tests, 0 échec, 0 ignoré
