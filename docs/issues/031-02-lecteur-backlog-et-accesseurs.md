---
id: 031-02
titre: Lecteur unique du backlog, refus du backlog et accesseurs
prd: docs/prd/031-lecteurs-uniques-et-suite-au-dashboard.md
besoin: F-46
statut: À faire
depend_de: [031-01]
criteres: [CA-06, CA-07, CA-08, CA-09, CA-10, CA-11, CS-02, CS-04]
branche: feat/031-02-lecteur-backlog-et-accesseurs
commits: []
revue:
---

## Objectif
Le dashboard lit `backlog.md` par le lecteur commun (tolérance du dashboard conservée en option), un backlog refusé donne `Backlog illisible (<motif>)`, et plus aucun script ne lit directement les tableaux internes de lecture groupée : des accesseurs les cachent, une garde automatique le vérifie.

## Périmètre
- Dans : RG-06 à RG-10, RG-12, RG-27 (partie F-46) ; libellé et priorité ajoutés au lecteur ; refus du backlog (Q-02, lecture retenue) ; accesseurs et contrôle par lecture du texte des scripts, garde vérifiée par mutation ; non-régression de `statuts.sh`, `consigner.sh`, `etat-issues.sh`, `fin-issue.sh` ; mesure de coût CS-04 comme le cas de volume du PRD 016 ; en-tête de `scripts/dashboard.sh`, `factory/README.md`, `AGENTS.md`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` (refus alignés : changement de comportement).
- Hors : lecteur des en-têtes d'issue du dashboard (031-01) ; ligne de suite et sa documentation (031-03, 031-04).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 031 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca06_…`, `cs02_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; mutation de la garde de CA-09 (une lecture directe ajoutée dans une copie fait échouer le contrôle) ; chiffres de CS-04 (durée, appels Git, processus à 30 et 300 issues) avec leur commande ; `scripts/criteres-sans-test.sh 031-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : Q-03 (c) : seul le dashboard change de lecteur d'en-tête ; les autres scripts qui lisent par `issue_champ` restent hors périmètre.
