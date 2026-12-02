---
id: 016-02
titre: Colonnes limitées au dashboard : compte, limite, signal de dépassement
prd: docs/prd/016-kanban-pilotage.md
besoin: F-33
statut: Fait
depend_de: [016-01]
criteres: [CA-07, CA-08, CA-09, CA-10]
branche: feat/016-02-colonnes-limitees-dashboard
commits: [6451a9e, 3a17fe9, 84e8e29, 87f502d, c1727bf, 43ba3ca, acbaff8, afbaa79, 06508fc]
revue: docs/reviews/016-02.md
---

## Objectif
Au dashboard, le titre d'une colonne limitée affiche `<compte>/<limite>`. Une colonne pleine porte en plus le texte `limite atteinte`. Une colonne en dépassement porte le texte `limite dépassée` et une couleur de signal. Une clé refusée arrête le dashboard avec le code 64 (RG-09 à RG-11).

## Périmètre
- Dans :
  - les titres des trois colonnes limitées et leur cohérence avec A19 (RG-09, RG-10) ;
  - la couleur de signal dans les thèmes clair, sombre, auto et à l'impression ;
  - la validation des clés au démarrage et pendant `--boucle` (RG-11, D-45) ;
  - la ligne A19 dans la section « Contrôle des statuts ».
- Hors :
  - la mention « prochaine issue prête » à la limite : 016-03 ;
  - l'âge des cartes et les clés `MAX_AGE_…` et `HISTORY_…` : 016-04 ;
  - la section « Pilotage » et la documentation : 016-05.

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca07_…`). Texte du PRD :
- **CA-07** Given des limites à 3 et 2 issues `En cours`, 3 issues `En revue`, 4 besoins `En cours`, When on génère le dashboard, Then les titres affichent `2/3`, `3/3` avec `limite atteinte` (sans la couleur de signal) et `4/3` avec `limite dépassée` (avec la classe de signal), le compte étant le nombre de cartes de la colonne ; Given une limite à 0 ou une colonne non limitée, Then son titre est identique à celui d'avant ce besoin.
- **CA-08** Given un dépassement, When on génère le dashboard dans les thèmes clair, sombre et auto, Then la colonne porte la classe de signal et le texte `limite dépassée` dans les trois, et la feuille de style lui donne une couleur distincte de celle des autres titres dans chaque palette et à l'impression.
- **CA-09** Given une des huit clés refusée, When on lance le dashboard (une génération, puis `--boucle`), Then code 64, ligne de RG-02 sur la sortie d'erreur, aucune page écrite ; Given `--boucle` lancé avec des clés valides puis une clé rendue invalide, Then la génération suivante est en erreur, la page précédente est gardée intacte, la boucle continue et réussit dès que la clé est corrigée.
- **CA-10** Given un dépassement, When on génère le dashboard, Then la section « Contrôle des statuts » contient la ligne A19 exacte, et le code de sortie du dashboard est 0.

## Preuve attendue
Un test par critère, RED constaté puis GREEN, sur le HTML généré dans des dépôts jetables. La PR montre un extrait du titre des colonnes en dépassement, avant et après.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : livrée après les issues P1 (014, 015-01, 013).
- 2026-11-28 : CA-09 vise les huit clés. Si les clés `MAX_AGE_…` et `HISTORY_…` ne sont pas encore lues par le dashboard, le cas porte sur les clés `WIP_LIMIT_…`, et 016-04 l'étend (CA-15, CS-05).
- 2026-12-02 : FIN-ISSUE OK 016-02 06508fc : 4530 tests, 0 échec, 0 ignoré (3e passage : les deux premiers ont échoué sur l'index des sections puis sur le cas chronométré cs04_volumes, 479 s pour 40 s, machine très chargée) ; revue APPROUVÉE (itération 2) ; RG-10 et CA-27 amendés (D-142).
