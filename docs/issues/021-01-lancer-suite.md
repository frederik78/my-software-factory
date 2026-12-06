---
id: 021-01
titre: Procédures de deliver en scripts : lancer-suite.sh (suite détachée, verrou, journal)
prd: docs/prd/021-procedures-deliver-en-scripts.md
besoin: F-42
statut: Fait
depend_de: [013-06]
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CS-01, CS-02]
branche: feat/021-01-lancer-suite
commits: [de48be1, d3f7beb, c9c0580, d3df512, 4c5bf77, 5c12d8f, 97508ce, dd7c124, ea29d51, c8982f4, 732450f, 52e400c]
revue: docs/reviews/021-01.md
---

## Objectif
`scripts/lancer-suite.sh` lance une suite complète (`fin-issue`, `avant-fusion`, `docs`, `develop`) détachée de la session, refuse tout de suite si une autre tourne en la nommant, écrit son journal dans `.factory/suites/` (non versionné) et dit où en est une suite (RG-09 à RG-14 ; D-124, D-125, D-126).

## Périmètre
- Dans : commande `lancer <type> <cible>` et `etat [<type> <cible>]` (RG-09, RG-13) ; détachement par `setsid` s'il existe, sinon `nohup`, `set -m` et `disown` (RG-10) ; verrou unique par dépôt dans le dossier Git commun, prise atomique, verrou périmé repris (RG-11) ; journal `.factory/suites/<cible>-<sha court>-<type>.log`, dernière ligne `SUITE FIN : …`, droits `700`/`600`, lien refusé (RG-12) ; dossier propre exigé (RG-14) ; suite `avant-fusion` = `fin-issue.sh` puis suite avec l'historique, en série, sans résultat gardé pour la seconde (RG-18) ; `.factory/` dans `.gitignore` de ce dépôt et du modèle d'initialisation, et parmi les artefacts connus de `worktree-issue.sh nettoyer` ; lien `scripts/lancer-suite.sh` ; en-tête du script.
- Hors : `fusionner-issue.sh` (021-03, 021-04) ; `fusionner-docs.sh` (021-05) ; skill, `AGENTS.md`, README, version (021-06) ; verrouillage des suites lancées hors du script (limite écrite du PRD).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs01_…`). Texte exact : PRD 021, section 5 (CA-01 à CA-07) et section 6 (CS-01, CS-02).

## Preuve attendue
Un test par critère, RED constaté puis GREEN, dans des dépôts jetables en structure bare avec une suite factice à durée bornée (signaux envoyés au groupe du lanceur, `PATH` sans `setsid` pour CA-02, deux `lancer` simultanés pour CA-03) ; `scripts/criteres-sans-test.sh 021-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-29 : D-125 (refus immédiat, pas de file ; journal dans `.factory/suites/`, ignoré par Git) et D-126 (Q-01 : `setsid` sinon `nohup` + `set -m` + `disown`, aucune dépendance ; Q-02 : `fin-issue.sh` puis suite avec l'historique, en série sous un même verrou).
- 2026-11-29 : D-123 : ne pas démarrer avant la fin du PRD 013 (013-06).
- 2026-12-05 : revue 1 APPROUVÉ, mineurs non corrigés (proposés à l'utilisateur) : (1) garde-fous sans test : identifiant de la ligne de fin, refus de `..` dans `docs/…`, chemin de journal à caractères de contrôle ; (2) l'en-tête de `lancer-suite.sh` dit que seul KILL laisse des fils, TERM aussi ; (3) course étroite à trois lanceurs sur un verrou périmé ; (4) le `.` de la cible n'est pas échappé dans le motif awk de `dossier_de_cible` (risque de sécurité nul) ; (5) lisibilité (`journal_nom`, deux blocs `case` dupliqués).
- 2026-12-05 : choix du developer confirmés par le relecteur : code 0 sans la ligne attendue = `SUITE FIN : ECHEC (code 0)` ; `etat develop` à un seul argument ; limite écrite sur KILL. verify-clean.sh : TESTS OK, 5957 vérifications (après un premier échec de 4 cas ca07 sans dépôt Git, corrigé par ea29d51).
- 2026-12-05 : FIN-ISSUE OK 021-01 52e400c : 5957 tests, 0 échec, 0 ignoré
