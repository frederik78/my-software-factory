---
id: 016-05
titre: Section Pilotage (temps de cycle, débit), documentation, version et non-régression
prd: docs/prd/016-kanban-pilotage.md
besoin: F-34
statut: Fait
depend_de: [016-03, 016-04]
criteres: [CA-21, CA-22, CA-23, CA-24, CA-25, CA-26, CA-27, CA-28, CS-04]
branche: feat/016-05-pilotage-documentation-version
commits: [25151c6, 1a31e7a, 33bdd6e, ed4b3cb, 24954e7, 6ce7d13, 1fdd8a0, f1d8950, 3ca9076, 682a714, 6927efa, 065507e, 505bcdf, 0e46edb, 543b89f, 1a19b08]
revue: docs/reviews/016-05.md
---

## Objectif
Le dashboard donne, dans une section « Pilotage », le temps de cycle moyen et médian des issues et le débit hebdomadaire sur les 4 dernières semaines (RG-21 à RG-24). Le besoin est clos par la lecture seule globale, le volume borné, la documentation, la version, CHANGELOG, UPGRADE et la non-régression (RG-25, RG-26, RG-28, RG-29).

## Périmètre
- Dans :
  - la période, la date de fin, le temps de cycle, le débit et la place de la section (RG-21 à RG-24) ;
  - la lecture seule de bout en bout (RG-25) et le test de volume (RG-26, CS-04) ;
  - la documentation de RG-28 : README, en-têtes des quatre scripts, plages de codes jusqu'à A19 ;
  - la version suivante libre, CHANGELOG et UPGRADE, dont le changement de comportement de `--prochaine` (RG-29) ;
  - la non-régression et les tests regroupés.
- Hors :
  - la lecture de l'historique et l'âge : 016-04 ;
  - le texte de la règle 5 : 016-03 ;
  - `backlog.md` (propriété de l'utilisateur) ;
  - l'amendement du PRD 004, que la session répercute elle-même.

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca21_…`, `cs04_…`). Texte du PRD :
- **CA-21** Given 5 issues passées `En cours` puis `Fait` dans la période avec des durées de cycle de 1,0 j, 2,0 j, 2,5 j, 4,0 j et 10,0 j, When on génère le dashboard, Then la section « Pilotage » affiche `Temps de cycle (4 semaines) : moyen 3,9 j, médian 2,5 j, sur 5 issue(s)` ; Given 4 issues de 1, 2, 3 et 5 jours, Then `moyen 2,8 j, médian 2,5 j` ; Given 2 issues de 2,2 j et 2,3 j (moyenne 2,25 j), Then `moyen 2,3 j` (demi arrondi vers le haut).
- **CA-22** Given une issue `Fait` il y a 29 jours, une issue `Fait` sans changement vers `En cours` lu, une issue `Abandonnée`, une issue `Fait` sur sa branche non fusionnée et une issue passée `Fait` puis réécrite sur une autre branche lue, When on génère le dashboard, Then la première n'est pas comptée, la deuxième est comptée dans le débit et exclue du temps de cycle, la troisième n'est pas comptée, la quatrième est comptée, la cinquième une seule fois (date de fin = plus ancienne) ; Given aucune issue terminée dans la période, Then `aucune issue terminée` et un débit `0 · 0 · 0 · 0 (total 0)`.
- **CA-23** Given des issues terminées il y a 27, 20, 15, 8 jours, 7 jours moins une minute, 3 jours et 1 heure, When on génère le dashboard, Then le débit est `1 · 2 · 1 · 3 (total 7)` (semaine la plus ancienne d'abord, bornes de RG-21) ; Given une issue terminée à maintenant − 28 j plus une minute, Then elle compte en S1 ; à maintenant − 21 j plus une minute, en S2 ; à maintenant − 21 j moins une minute, en S1.
- **CA-24** Given un dépôt de fixtures riche (dépassements, cartes vieilles, mesures, branches retenues, worktrees), When on génère le dashboard puis lance `statuts.sh` et `etat-issues.sh --prochaine`, Then `backlog.md`, `docs/`, les refs, l'index, l'arbre de travail, la liste des worktrees et les journaux de références sont identiques avant et après, sans `index.lock`, la seule écriture étant la page.
- **CA-25** Given la documentation livrée (RG-28), When on la lit, Then `factory/README.md` donne les huit clés, leurs défauts, bornes et valeurs refusées, A19 avec son texte exact, l'âge, `trop vieille`, la borne de l'historique, la section « Pilotage » et la limite de `--prochaine` ; les en-têtes des quatre scripts aussi ; les plages de codes citées incluent A19 ; aucun fichier de propriété de l'utilisateur (`backlog.md`) n'est modifié par la livraison.
- **CA-26** Given le dépôt livré, When on lit `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then la version est la suivante libre (supérieure à toute version déjà livrée), le CHANGELOG décrit F-33 et F-34, et l'UPGRADE donne la migration « remplacer `factory/` », les huit clés facultatives, le changement de comportement de `--prochaine` avec le défaut 3 et le moyen de retrouver l'ancien (0), et l'absence de migration de données.
- **CA-27** Given des dépôts aux limites et seuils à 0 et sans historique de statut, When on lance la suite existante de `run.sh`, `statuts.sh`, `etat-issues.sh` (sans option et `--prochaine`), `dashboard.sh` (hors lignes d'âge, section « Pilotage », date, durées et lignes de la feuille de style du signal de dépassement : variables `--limite-depassee-*`, règles `.colonne h3.limite-depassee` et `.limite`, D-142) et `fin-issue.sh` sur une issue, Then sorties et codes sont ceux d'avant ce besoin ; `scripts/fin-issue.sh` n'a aucune ligne modifiée.
- **CA-28** Given `factory/scripts/tests/run.sh`, When on le lance, Then CA-01 à CA-28 et CS-01 à CS-05 y figurent, nommés par leur identifiant, dans des dépôts jetables isolés (`GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM`, `HOME`), sans réseau, et `scripts/criteres-sans-test.sh` répond OK pour les cinq issues.
- **CS-04** Given un dépôt de 300 issues, 200 besoins et 5 000 commits dans la fenêtre touchant `backlog.md` et `docs/issues/`, When on génère le dashboard aux bornes par défaut, Then il termine sans échec de mémoire, seuls 1 000 commits sont lus (un changement placé dans le 1 001e donne `âge inconnu`), le nombre d'appels Git est le même qu'avec 100 commits, et la durée de génération et son surcoût par rapport à la version précédente sont mesurés et consignés par le test.

## Preuve attendue
Un test par critère, RED constaté puis GREEN.
- La PR montre l'extrait de la section « Pilotage ».
- La durée de génération et son surcoût, mesurés par CS-04, sont consignés dans les Notes.
- `scripts/criteres-sans-test.sh` doit répondre OK pour 016-01 à 016-05.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : livrée après les issues P1 (014, 015-01, 013).
- 2026-11-28 : la version est la suivante libre au moment de la livraison, ou un fragment de note si F-25 est livré avant (RG-29).
- 2026-12-02 : mesure CS-04 (cas `cs04_volume`, 300 issues, 200 besoins, 5 000 commits dans la fenêtre, bornes par défaut, machine de développement) : génération 63,6 s avec 5 000 commits et 69,9 s avec 100 commits (le temps est dominé par les appels Git par issue d'avant ce besoin, F-10 et F-21) ; version d'avant F-33 et F-34 sur le même dépôt : 62,9 s ; surcoût mesuré : environ +0,8 s et +1 appel Git (308 contre 307), le même nombre d'appels avec 100 et 5 000 commits. Dépôt de la factory (016-04) : +2,4 s.
- 2026-12-02 : écart du texte de CA-23 : les six dates citées (27, 20, 15, 8 jours, 7 jours moins une minute, 3 jours et 1 heure) donnent `1 · 2 · 1 · 2 (total 6)` d'après RG-21, pas `1 · 2 · 1 · 3 (total 7)` ; le cas `ca23_quatre_semaines` ajoute une septième issue terminée il y a 1 jour pour obtenir le résultat du PRD. À corriger dans le PRD.
- 2026-12-02 : version 1.32.0 (la suivante libre : `develop` et la branche de 013-07 sont à 1.31.0).
- 2026-12-03 : FIN-ISSUE OK 016-05 0e46edb : 5057 tests, 0 échec, 0 ignoré
