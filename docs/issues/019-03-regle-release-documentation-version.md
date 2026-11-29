---
id: 019-03
titre: Règle 10 (rappel de release), refus de git tag, documentation et version
prd: docs/prd/019-rappel-de-release.md
besoin: F-39
statut: À faire
depend_de: [019-02, 015-01, 018-03, 018-04]
criteres: [CA-12, CA-13, CA-14, CS-06]
branche: feat/019-03-regle-release-documentation-version
commits: []
revue:
---

## Objectif
La règle 10 (rappel de release après une fusion dans `develop` qui change la version ; jamais de fusion dans `main` ni de tag par la session) est écrite à l'identique dans `AGENTS.md`, son modèle et la skill `deliver`, gardée par des tests de texte ; `.claude/settings.json` et son modèle refusent `git tag` ; la documentation et la version suivent (PRD 019, RG-06 à RG-09, RG-12).

## Périmètre
- Dans : ligne de la règle 10 après la règle 9 dans `AGENTS.md` et le modèle ; les quatre lignes de la skill `deliver` à la fin de « Après une fusion demandée » ; gardes et mutations (D-85) ; `Bash(git tag *)` dans `.claude/settings.json` et `factory/templates/.claude/settings.json`, règles existantes inchangées ; `factory/README.md`, commande dans la liste de `AGENTS.md` et du modèle, `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` ; inventaire des critères de 019-01 à 019-03.
- Hors : la commande et la carte (019-01, 019-02) ; faire une release.

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca12_…`, `cs06_…`). Texte du PRD :
- **CA-12** Given `AGENTS.md`, le modèle et la skill `deliver` livrés, When on les lit, Then la ligne de la règle 10 figure à l'identique, une fois, juste après la règle 9, égale octet pour octet dans les deux fichiers, et les quatre lignes de la skill figurent à l'identique à la fin de la section « Après une fusion demandée » ; et Given chacune des mutations suivantes, Then la garde échoue : règle 10 retirée ; « ne tague jamais » retiré ; « elle ne fusionne jamais dans `main` » en « elle fusionne dans `main` » ; « recopie ses lignes telles quelles » en « résume ses lignes » ; « et dit si `develop` a bougé depuis » retiré ; « Tu ne lances pas de suite pour ce rappel. » retiré ; ligne « Tu ne lances jamais … » retirée.
- **CA-13** Given le dépôt livré, When on lit `factory/README.md`, `AGENTS.md`, son modèle, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then ils contiennent ce que RG-12 décrit, la ligne de commande est identique dans `AGENTS.md` et son modèle, et la version suit celle de `develop` avant la livraison.
- **CA-14** Given `run.sh`, When on le lance, Then CA-01 à CA-13 et CS-01 à CS-06 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour les issues 019-01 à 019-03, et la suite ne modifie aucun fichier du dépôt de travail ni ses tags.
- **CS-06** Given `.claude/settings.json` et `factory/templates/.claude/settings.json` livrés, When on lit leurs règles de refus, Then `Bash(git tag *)` y figure à l'identique dans les deux fichiers, les règles d'avant la livraison (dont celles de PRD 018 si elles sont livrées) sont présentes et inchangées, et chaque fichier reste un JSON valide.

## Preuve attendue
Gardes RED avant (règle 10 et refus absents) puis GREEN ; tableau des mutations et de leur résultat dans la PR ; `git status --porcelain` et tags identiques avant et après la suite ; `scripts/criteres-sans-test.sh 019-03` répond OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : Q-01 réponse (a) (dernière vérification vue par la session) et Q-03 réponse (b) (refus de `git tag`).
- Ordre imposé : zone `.claude/settings.json` et son modèle, après 018-03 ; zone `AGENTS.md`, modèle et skill `deliver`, après 015-01 et 018-04 (ordre 015-01, 018-04, 019-03) ; ces issues ne partent jamais en même temps.
