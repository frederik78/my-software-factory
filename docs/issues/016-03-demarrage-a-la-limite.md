---
id: 016-03
titre: Pas de démarrage à la limite : --prochaine, prochaine issue prête et règle 5
prd: docs/prd/016-kanban-pilotage.md
besoin: F-33
statut: Fait
depend_de: [016-01]
criteres: [CA-11, CA-12, CA-13, CA-14]
branche: feat/016-03-demarrage-a-la-limite
commits: [f45dbfc, 3084bab, 13e9101, 3cd1838, 562feae, 9999d5f, 75caacd]
revue: docs/reviews/016-03.md
---

## Objectif
Quand la limite des issues `En cours` est atteinte, `scripts/etat-issues.sh --prochaine` ne désigne aucune issue et le dit (code 1). Le dashboard affiche la même chose. La règle 5 de l'orchestrateur interdit alors tout démarrage, sauf demande explicite de l'utilisateur (RG-12 à RG-15).

## Périmètre
- Dans :
  - `--prochaine` à la limite (RG-12) et la mention « prochaine issue prête » du dashboard (RG-13) ;
  - le texte de la règle 5 dans la skill `deliver` (après son découpage par F-30), dans `AGENTS.md` et dans `factory/templates/AGENTS.md` (RG-14) ;
  - le coût de `--prochaine` (RG-15).
- Hors :
  - la validation de la clé `WIP_LIMIT_ISSUES_IN_PROGRESS` : 016-01 ;
  - les titres de colonne : 016-02 ;
  - la documentation du README, la version, CHANGELOG et UPGRADE : 016-05.

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca11_…`). Texte du PRD :
- **CA-11** Given `WIP_LIMIT_ISSUES_IN_PROGRESS=2` et une issue prête, When 1 issue est `En cours`, Then `--prochaine` écrit l'identifiant, code 0 (sortie identique à celle d'avant ce besoin) ; When 2 issues sont `En cours` (l'une sur sa seule branche), Then rien sur la sortie standard, la ligne exacte de RG-12 sur la sortie d'erreur, code 1 ; Given la limite à 0 et 10 issues `En cours`, Then sortie et code d'avant ce besoin.
- **CA-12** Given la limite des issues `En cours` atteinte, When on génère le dashboard, Then la mention de la prochaine issue prête est `Prochaine issue prête : aucune : limite de travail en cours atteinte (<compte>/<limite>)` (le préfixe est celui de la forme d'avant, D-144) ; en dessous, elle est celle d'avant ce besoin.
- **CA-13** Given la skill `deliver`, `AGENTS.md` et `factory/templates/AGENTS.md` livrés, When on les lit, Then la règle 5 contient chacun des éléments de RG-14 (aucun démarrage de sa propre initiative à la limite quelle que soit `DEMARRAGE_AUTO` ; la limite dite avec `non` ; démarrage au-delà seulement sur demande explicite de l'utilisateur qui nomme l'issue, après rappel du compte et de la limite, jamais étendue à une autre issue ; code 64 : rien démarré et clé nommée sans sa valeur ; limites des besoins `En cours` et des issues `En revue` sans effet sur le démarrage ; `WIP_LIMIT_ISSUES_IN_PROGRESS` ; `--prochaine`), la phrase « 2 ou 3 issues simultanées au plus » de « Issues en parallèle » est inchangée, et la ligne de la règle 5 des deux `AGENTS.md` est identique entre eux et contient « sauf demande explicite de l'utilisateur ».
- **CA-14** Given des dépôts jetables de 3, 12 puis 50 issues, limite à 3 atteinte puis non atteinte, When on compte les appels Git de `--prochaine`, Then il fait au plus un appel de plus qu'avant ce besoin, le même nombre pour les trois tailles ; avec la limite à 0, aucun de plus.

## Preuve attendue
Un test par critère, RED constaté puis GREEN.
- La sortie de `--prochaine` (sortie standard, sortie d'erreur, code) est montrée sous et à la limite.
- Le compte des appels Git est comparé avant et après la livraison.
- `scripts/criteres-sans-test.sh 016-03` doit répondre OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : livrée après les issues P1 (014, 015-01, 013) ; après 013-03 et 015-01 (mêmes fichiers).
- 2026-12-02 : D-144 : `--prochaine` et le dashboard comptent les cartes (erreurs comprises, RG-05 amendé) ; quand un nom de branche est refusé, `--prochaine` revient à la lecture Git issue par issue : coût non borné pour ces seuls cas, accepté par l'utilisateur.
- 2026-12-02 : FIN-ISSUE OK 016-03 2b27555 : 4602 tests, 0 échec, 0 ignoré (2e passage : le premier a échoué sur le garde-fou d'écriture des fonctions d'aide des tests) ; revue APPROUVÉE (itération 2) ; RG-05 et CA-12 amendés (D-144).
