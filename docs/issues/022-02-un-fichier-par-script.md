---
id: 022-02
titre: Découpage de la suite : sections rangées dans un fichier par script testé, documentation et version
prd: docs/prd/022-decoupage-suite-de-tests.md
besoin: F-45
statut: En cours
depend_de: [022-01]
criteres: [CA-08, CA-09, CA-10, CA-11]
branche: feat/022-02-un-fichier-par-script
commits: []
revue:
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
- 2026-11-29 : tableau « section → fichier → rang », lignes exceptées de RG-04 et nombres de lignes, à lister ici.
