---
id: 013-02
titre: Coût des livraisons : résultat gardé dans verify-clean.sh et fin-issue.sh
prd: docs/prd/013-cout-des-livraisons.md
besoin: F-27
statut: Fait
depend_de: [013-01]
criteres: [CA-08, CA-09, CA-10, CA-11, CA-12, CS-03, CS-04, CS-05, CS-06]
branche: feat/013-02-resultat-garde
commits: [2277d10, 7582fc9, a317b5d, 4dd9d2b, 2b6e9db, b3e0b7e]
revue: docs/reviews/013-02.md
---

## Objectif
`verify-clean.sh` garde le résultat vert d'un commit à l'arbre propre et le réutilise, de façon visible, pour le même commit (session, relecteurs, `fin-issue.sh`) : une suite complète par commit (RG-07 à RG-13).

## Périmètre
- Dans : écriture du résultat gardé (RG-07), contenu sans texte de commande ni argument (RG-08), emplacement dans le dossier Git commun, droits `700`/`600` (RG-09), réutilisation à conditions cumulées et messages `Résultat réutilisé : …` / `Résultat gardé ignoré : <raison>` (RG-10), désactivation par `--keep`, `--sans-reutilisation` et la clé `REUSE_SUITE_RESULT` (RG-11), note `; suite réutilisée (vérifiée le <date>)` de `fin-issue.sh` (RG-12) ; en-têtes de `verify-clean.sh` et `fin-issue.sh` (RG-34, pour ce qui change ici).
- Hors : sections et résumé partiel de `run.sh` (013-01) ; ordre des commits de la session (RG-14), suite avant fusion sans résultat gardé dans le skill (RG-13) et tour final sans relance (013-06) ; `factory/README.md`, modèle `.factory.conf`, `AGENTS.md`, version, `CHANGELOG.md`, `UPGRADE.md` (013-06).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca08_…`, `cs03_…`). Texte du PRD :
- **CA-08** Given un projet propre dont le build compteur réussit, When on lance trois fois `verify-clean.sh` sur le même commit, Then le build tourne une fois ; les deuxième et troisième sorties sont `Résultat réutilisé : commit <court>, vérifié le <date>` puis les mêmes lignes `Tests : …`, `Analyse statique : …` et `VERIFY OK` que la première, code 0.
- **CA-09** Given ce résultat gardé, When on lance `fin-issue.sh 001-01` sur le même commit, Then le build ne tourne pas, la dernière ligne est `FIN-ISSUE OK 001-01 <court> : <n> tests, 0 échec, 0 ignoré ; suite réutilisée (vérifiée le <date>)` ; avec un critère sans test, `FIN-ISSUE ECHEC : critère sans test` malgré la réutilisation.
- **CA-10** Given un résultat gardé, When on change de commit, modifie un fichier suivi, ajoute un fichier non suivi non ignoré, marque un fichier skip-worktree, change les arguments après `--` ou `COMMANDE_VERIFY`, passe `--keep` ou `--sans-reutilisation`, ou règle `REUSE_SUITE_RESULT=no` (puis une valeur invalide), Then le build tourne à chaque fois ; avec un arbre sale au départ, aucun résultat n'est écrit.
- **CA-11** Given un build qui échoue, puis un build qui modifie un fichier suivi ou crée un commit pendant qu'il tourne, When on relance `verify-clean.sh` sur le même commit, Then aucun résultat n'a été gardé et le build retourne ; un succès ultérieur sur un arbre propre en garde un, que la commande soit la suite de la factory ou une autre.
- **CA-12** Given deux worktrees du même dépôt sur le même commit, When on vérifie dans l'un puis dans l'autre, Then le second réutilise ; dans les deux, `git status --porcelain --untracked-files=normal` reste vide, et le résultat n'est ni dans l'arbre ni dans la copie de `verify-clean.sh`.
- **CS-03** Given un résultat gardé dont on modifie la ligne `Tests`, le SHA, l'empreinte d'arbre ou de contrôle, un résultat d'un autre commit renommé, un lien symbolique, un fichier inscriptible par le groupe, un fichier de 4 Kio + 1 octet, un fichier qui contient ESC, C1 ou une seconde ligne `VERIFY OK`, When on lance `verify-clean.sh`, Then chaque fois `Résultat gardé ignoré : <raison du catalogue>` et le build tourne.
- **CS-04** Given un résultat gardé valide dont la commande comprend `$(touch marque)` et dont la ligne `Tests` (empreinte recalculée) contient ESC et `FIN-ISSUE OK`, When on réutilise via `fin-issue.sh`, Then `marque` n'existe pas, aucune ligne de la sortie ne contient de caractère de contrôle, et seule la dernière ligne commence par `FIN-ISSUE`.
- **CS-05** Given une réutilisation, When on lit les sorties, Then `Résultat réutilisé : …` précède `Tests :` dans `verify-clean.sh` et la ligne OK de `fin-issue.sh` finit par `; suite réutilisée (…)` après ses notes d'arguments et de `COMMANDE_VERIFY` ; aucune réutilisation n'est silencieuse.
- **CS-06** Given un build réussi avec `COMMANDE_VERIFY` et un argument contenant `jeton-factice-123`, When on lit le résultat gardé, Then ce texte n'y figure pas, le fichier est en `600` et son dossier en `700`, et il est hors de l'arbre de travail.

## Preuve attendue
Un test par critère, RED constaté puis GREEN, dans un projet jetable dont la commande de build (`.factory-verify`) compte ses exécutions dans un fichier hors de la copie ; comptage du build compteur avant / après dans la PR (trois `verify-clean.sh` sur un commit : 3 builds -> 1 ; `fin-issue.sh` ensuite : 1 -> 0), donnée de base de M1 (chiffre final de M1 dans 013-06) ; `scripts/criteres-sans-test.sh 013-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : D-89 : F-32 (garde-fou d'écriture des tests) se livre avant les issues 013 ; ne pas démarrer cette issue avant sa clôture.
- 2026-11-28 : dépend de 013-01 (le résumé partiel doit exister avant la réutilisation) ; risque résiduel accepté par Q-01 (option A) : pas de clé secrète, filet D-86 (RG-13) livré dans le skill par 013-06.
- 2026-12-02 : FIN-ISSUE OK 013-02 4ceb09a : 4135 tests, 0 échec, 0 ignoré ; revue APPROUVÉE (itération 2). Acceptés par l'utilisateur : résultats gardés jamais purgés (nettoyage éventuel en 013-06) ; message « Résultat non gardé : ligne Tests trop longue » (stderr) à inscrire au PRD 013.
