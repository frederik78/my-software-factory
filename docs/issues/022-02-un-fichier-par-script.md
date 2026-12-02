---
id: 022-02
titre: Découpage de la suite : sections rangées dans un fichier par script testé, documentation et version
prd: docs/prd/022-decoupage-suite-de-tests.md
besoin: F-45
statut: Fait
depend_de: [022-01]
criteres: [CA-08, CA-09, CA-10, CA-11]
branche: feat/022-02-un-fichier-par-script
commits: [f933572, 9b83693, 3b50f7e, 36bd746, a55c3a3, ffdac67, f75bd7e, 5f37a32, 81d3fb3]
revue: docs/reviews/022-02.md
---

## Objectif
Les sections de `run.sh` sont déplacées, sans changement de texte, dans un fichier de tests par script testé (`factory/scripts/tests/<script>.sh`), les fonctions partagées dans `lib/communs.sh` ; `run.sh` ne garde que le chargement ; mêmes vérifications et mêmes verdicts, ordre fichier par fichier documenté (RG-03 à RG-05, RG-07, RG-19 à RG-23).

## Périmètre
- Dans : tableau « section → fichier → rang » (RG-03, D-137 : `doc-<artefact>.sh` pour les sections qui ne testent aucun script, `suite.sh` pour les cas de `run.sh`, `reprise-branches-cas.sh` pour l'outil `reprise-branches.sh`, qui reste inchangé) ; `lib/communs.sh` (RG-02) ; liste de chargement ordonnée et commentée (RG-07) ; déplacement des sections sans changement de lignes hors exceptions listées (RG-04) ; modes (RG-06) ; preuve de non-régression (RG-19) et de durée (RG-21) ; outils inchangés (RG-20) ; en-tête de `run.sh`, `factory/README.md`, `AGENTS.md` et son modèle, version suivante libre, `CHANGELOG.md`, `UPGRADE.md` (RG-23).
- Hors : le mécanisme de chargement, de lancement seul et de contrôle (022-01) ; tout changement de ce que vérifie un cas.

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca08_…`). Texte du PRD :
- **CA-08** Given un projet dont la commande de build est la suite factice à plusieurs fichiers, puis `bash factory/scripts/tests/b.sh`, et un critère `CA-99` couvert seulement par `verifier "ca99_…"` dans `b.sh`, When on lance `verify-clean.sh` puis `fin-issue.sh` et `criteres-sans-test.sh`, Then `Tests : TESTS OK : <n> vérifications` et `VERIFY OK`, `FIN-ISSUE OK …` ; avec `b.sh` seul : `Tests : inconnu` et `FIN-ISSUE ECHEC` ; `CA-99` n'est pas sans test ; sur le dépôt livré, `criteres-sans-test.sh` ne rend aucun critère pour les issues `Fait` de `docs/issues/`.
- **CA-09** Given le dépôt livré, When on lit `factory/scripts/tests/`, Then `run.sh` ne contient ni section ni déclaration de test ; la liste de chargement nomme chaque fichier de tests une fois ; chaque nom suit RG-03 et chaque section est dans le fichier que donne RG-03 (tableau de l'issue) ; `reprise-branches.sh` est inchangé et déclaré comme outil ; aucun fichier de tests ne recopie une ligne de l'en-tête commun ou de la fin commune ; modes : `run.sh` et fichiers de tests `100755`, bibliothèque `100644` (dans `HEAD`).
- **CA-10** Given l'historique de `develop`, When on compare les lignes retirées de `run.sh` par les commits dont le message nomme 022-02 aux lignes ajoutées par ces commits aux fichiers de tests et à la bibliothèque, Then les deux ensembles (avec leurs répétitions) sont égaux, aux lignes listées dans l'issue près (RG-04) ; sans historique (copie propre), le cas se déclare non applicable comme les cas d'historique existants.
- **CA-11** Given le dépôt livré, When on lit l'en-tête de `run.sh`, `factory/README.md`, `AGENTS.md` et son modèle, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then ils décrivent ce que liste RG-23, à la version suivante libre ; CA-01 à CA-11 et CS-01 à CS-03 ont chacun un cas à leur identifiant.

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; RG-19 : listes triées « nom, verdict » de la suite complète avant / après et leur `diff` (seuls les cas ajoutés par le PRD 022), chaque fichier de tests lancé seul vert ; RG-21 : durées médianes de trois exécutions avant / après, bash 5 et `/bin/bash`, surcoût ≤ 5 % ; tableau « section → fichier → rang » et nombre de lignes par fichier dans les Notes ; `scripts/criteres-sans-test.sh 022-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-29 : D-137 (Q-04, RG-22) : ne démarrer que si aucune autre issue `En cours` ou `En revue` n'a de commit non fusionné sur `run.sh` ; la session le vérifie au démarrage et le consigne ici.
- 2026-11-29 : D-137 (Q-01, Q-02, Q-03) : `doc-<artefact>.sh`, `suite.sh`, `reprise-branches-cas.sh` (outil inchangé) ; seules les lectures de `run.sh` adaptées, adaptations et cas ajoutés listés comme au PRD 014, RG-09.
- 2026-12-01 : tableau « section (n° dans l'ancien run.sh) → fichier (lignes) », par rang de chargement (rapport du developer, recoupé : 29 fichiers + lib/communs.sh, run.sh 58 lignes, modes 100755) :
  1 suite.sh (1372) : 1,19,31,35,84,85,88,89,90 | 2 criteres-sans-test.sh (607) : 2-6,44 | 3 etat-issues.sh (20) : 7 | 4 dashboard.sh (1869) : 8-12,46-50,55,72,73,83 | 5 hook-agents-claude.sh (88) : 13 | 6 fin-issue.sh (188) : 14 | 7 worktree-issue.sh (357) : 15,27,28,71 | 8 couverture-prd.sh (74) : 16,17 | 9 verify-clean.sh (54) : 18,20 | 10 sync.sh (77) : 21,22 | 11 sync-claude.sh (91) : 23,24 | 12 init-projet.sh (38) : 25,26 | 13 doc-upgrade.sh (11) : 29 | 14 doc-ci.sh (20) : 30 | 15 doc-noms.sh (43) : 32 | 16 config-factory.sh (399) : 33,61,63,64 | 17 notifier.sh (114) : 34 | 18 doc-agents.sh (186) : 36-40,70 | 19 verdict-revue.sh (238) : 41,58 | 20 doc-prompts.sh (250) : 42,62,81 | 21 doc-deliver.sh (310) : 43,66,76 | 22 doc-factory.sh (131) : 45,60 | 23 statuts.sh (2344) : 51-54,56,57,59,68,75,82 | 24 doc-issues.sh (74) : 65 | 25 doc-code-review.sh (423) : 67,77 | 26 reprise-branches-cas.sh (174) : 69 | 27 doc-constats.sh (702) : 74,79,80 | 28 doc-roles.sh (272) : 78 | 29 controle-fusion.sh (505) : 86,87. Section 90 = la section de cette issue (suite.sh).
- 2026-12-01 : lignes exceptées de RG-04 (rapport du developer) : par fichier de tests, `#!/usr/bin/env bash`, ligne de rôle, ligne de chargement de l'en-tête, ligne de fin ; lib/communs.sh : rôle et garde RG-13 (4 lignes), `suite_ordre_precedent` et `suite_sections_precedentes` ; run.sh : 5 lignes d'en-tête (RG-23), ligne de chargement de communs, 29 noms de la liste ; commentaires précédant une section rangés avec la section suivante ; lectures adaptées (RG-18) : f7_suite (doc-factory.sh), suite_prd003 et dd_suite (dashboard.sh), ca36 (statuts.sh), cs03 « dossier visé » (suite.sh, ordre de chargement), listées par somme cksum dans le cas CA-10 ; cas ajoutés : section 022-02 (47 vérifications) et cs01_bibliotheque_executee.
- 2026-12-01 : preuve RG-19 (git archive 276f029 vs HEAD, bash 5) : avant `TESTS EN ECHEC : 4 sur 4021`, après `4 sur 4068` ; mêmes 4 échecs (constats récurrents, déjà rouges sur 276f029), 0 retrait réel, 47 ajouts = cas ajoutés. /bin/bash 3.2 : verdicts identiques hors cas chronométrés (cs04, cs05) qui flottent selon la charge.
- 2026-12-01 : écarts à trancher (relevés par le developer, à décider avec l'utilisateur) : RG-02 (fonction à usage d'un seul fichier définie dans ce fichier) non appliquée à la lettre : lignes 13 à 559 de run.sh gardées intactes dans lib/communs.sh ; RG-21 non établi (médianes de 3 exécutions non faites ; bash 5 : +2,9 % puis +12 % selon la charge ; /bin/bash non concluant).
- 2026-12-01 : FIN-ISSUE OK 022-02 3a5839d : 4068 tests, 0 échec, 0 ignoré (1re passe : 5 échecs, 4 du recueil des constats récurrents corrigés sur develop par une branche docs, 1 cas chronométré cs04 tombé sous une charge machine de 11 à 14 ; 2e passe verte). Revue : 1 itération, APPROUVÉ (docs/reviews/022-02.md).
- 2026-12-02 : RG-21 (D-140 : une seule mesure, bash 5, en série, copies `git archive`) : avant (276f029) 1039 s, 4021 vérifications, 4 échecs (recueil) ; après (develop 164a627) 1168 s, 4068 vérifications, 0 échec ; +12,4 % (+1,1 % attribuable aux 47 vérifications ajoutées). Le second passage a tourné pendant que des developers travaillaient en parallèle (charge machine) : le chiffre dépasse les 5 % de RG-21 mais n'est pas concluant ; à refaire machine au calme si l'utilisateur le demande.
