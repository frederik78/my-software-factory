---
id: 016-01
titre: Limites de travail en cours : clés de configuration, compte des colonnes et avis A19
prd: docs/prd/016-kanban-pilotage.md
besoin: F-33
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CS-01]
branche: feat/016-01-limites-avis-a19
commits: [d41a6c4, b8c647c, a9bf1bf, b021f15, bbb4df8, e8bb331, 22f6903, 2f38ab8, 06bf51e]
revue: docs/reviews/016-01.md
---

## Objectif
Les trois limites de travail en cours (issues `En cours`, issues `En revue`, besoins `En cours`) se règlent dans `.factory.conf`, et une valeur invalide est refusée (code 64). `scripts/statuts.sh` émet l'avis A19 pour toute colonne qui dépasse sa limite, sans appel Git de plus et en lecture seule (RG-01 à RG-08).

## Périmètre
- Dans :
  - les huit clés de RG-01 dans `scripts/config-factory.sh` (liste sans argument) et dans le modèle `factory/templates/.factory.conf` ;
  - la validation des trois clés `WIP_LIMIT_…` par `statuts.sh` et `etat-issues.sh --prochaine` (RG-02, RG-03) ; `--prochaine` lit et valide la clé, mais ne l'applique pas encore ;
  - le compte des colonnes limitées (RG-04, RG-05) ;
  - l'avis A19, l'objet `colonne` et le tri des constats (RG-06, RG-07) ;
  - le coût et la lecture seule de `statuts.sh` (RG-08).
- Hors :
  - l'affichage des colonnes au dashboard et la clé refusée au dashboard : 016-02 ;
  - l'arrêt de `--prochaine` à la limite et la règle 5 : 016-03 ;
  - la validation des clés `MAX_AGE_…` et `HISTORY_…` par le dashboard : 016-04 ;
  - la documentation, la version, CHANGELOG et UPGRADE : 016-05.

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs01_…`). Texte du PRD :
- **CA-01** Given un `.factory.conf` sans les huit clés, When on lance `config-factory.sh`, `statuts.sh` et le dashboard, Then les valeurs effectives sont 3, 3, 3, 2, 1, 14, 90, 1000 (RG-01) et `config-factory.sh` liste les huit clés `CLÉ=valeur` ; Given une valeur dans `.factory.conf`, une autre dans `.factory.local.conf` puis dans `FACTORY_<CLÉ>`, Then l'ordre de priorité habituel s'applique ; Given le modèle `factory/templates/.factory.conf`, Then il contient les huit clés à leur défaut, commentées.
- **CA-02** Given chaque clé `WIP_LIMIT_…` à `0`, `999`, puis à vide, `-1`, `03`, `1000`, `3.5`, `1e3`, `0x10`, `３`, `trois`, When on lance `statuts.sh` et `etat-issues.sh --prochaine`, Then `0` et `999` sont acceptés ; chaque autre valeur donne le code 64, la ligne exacte de RG-02 qui nomme la clé et ses bornes sans la valeur, rien sur la sortie standard ; `statuts.sh --table` et `etat-issues.sh` sans option ne lisent pas la clé (même sortie, code 0, avec une valeur refusée).
- **CA-03** Given 4 issues `En cours` (dont une `En cours` sur sa seule branche retenue, `À faire` dans le dossier courant), 4 issues `En revue` et 4 besoins `En cours`, limites à 3, When on lance `statuts.sh`, Then trois lignes `AVIS A19 colonne issues En cours : 4 issues pour une limite de 3`, `… colonne issues En revue : …`, `… colonne besoins En cours : 4 besoins pour une limite de 3`, dans cet ordre, après tous les autres avis ; le récapitulatif les compte ; le code est 0 s'il n'y a pas d'erreur.
- **CA-04** Given un compte égal à la limite, une limite à 0 avec 10 éléments, une colonne non limitée (issues `À faire`, besoins `Spécifié`) avec 10 éléments, Then aucun A19 ; Given une issue en E10, E11 ou E14 et un besoin en E03, E04 ou E05 au statut d'une colonne limitée, et des `Abandonnée`, Then ils ne sont pas comptés.
- **CA-05** Given une copie jetable de la table où le statut issue `En revue` est renommé, Then `WIP_LIMIT_ISSUES_IN_REVIEW` est sans effet (aucun A19 de ce chef, aucune erreur) et le garde-fou des listes de statuts du PRD 004 (CA-38, CA-39) reste vert.
- **CA-06** Given des dépôts jetables de 3, 12 puis 50 issues avec et sans dépassement, When on compte les appels Git de `statuts.sh`, Then ils sont identiques à ceux d'avant ce besoin ; Given un dépôt de fixtures riche, Then `backlog.md`, `docs/`, les refs, l'index, l'arbre de travail et la liste des worktrees sont identiques avant et après, sans `index.lock`.
- **CS-01** Given chacune des six clés de limite et de seuil à `$(touch marque)`, `` `touch marque` ``, `3;touch marque`, `999999999999999999999`, `-0`, `+3`, ` 3 4`, `3` suivi d'un retour chariot, dans `FACTORY_<CLÉ>` (dans `.factory.conf` et `.factory.local.conf`, un retour chariot final est toléré : la ligne `K=3` en fin de ligne CRLF vaut `3`, D-141), dans `.factory.conf`, `.factory.local.conf` et `FACTORY_<CLÉ>` pour les autres valeurs, When on lance `statuts.sh`, `etat-issues.sh --prochaine` et le dashboard, Then code 64, ligne exacte de RG-02 sans la valeur ni caractère de contrôle, aucune page, le fichier `marque` n'existe pas, et aucun dépassement arithmétique ne fait accepter la valeur.

## Preuve attendue
Un test par critère, RED constaté puis GREEN, dans des dépôts jetables isolés.
- Le compte des appels Git se fait avec un `git` de comptage, avant et après la livraison.
- La sortie exacte de `statuts.sh` (lignes A19 et récapitulatif) est collée dans la PR.
- `scripts/criteres-sans-test.sh 016-01` doit répondre OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : livrée après les issues P1 (014, 015-01, 013).
- 2026-11-28 : à faire répercuter par la session dans le PRD 004 : A19 entre au catalogue RG-23, et l'objet `colonne` dans la forme RG-20. A19 est à revérifier libre avant la livraison.
- 2026-11-28 : CA-01 et CS-01 lancent aussi le dashboard. S'il ne lit pas encore les clés à ce stade, le test le dit, et le dashboard est couvert pleinement par 016-02 (CA-09) et 016-04 (CA-15).
- 2026-12-02 : FIN-ISSUE OK 016-01 06bf51e : 4337 tests, 0 échec, 0 ignoré ; revue APPROUVÉE (itération 1) ; CS-01 amendé par D-141 (retour chariot final toléré dans les fichiers).
