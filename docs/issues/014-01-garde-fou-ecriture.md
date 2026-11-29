---
id: 014-01
titre: Garde-fou des tests : fonctions d'aide d'écriture bornées au dossier temporaire
prd: docs/prd/014-garde-fou-ecriture-tests.md
besoin: F-32
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CS-01, CS-02, CS-03]
branche: feat/014-01-garde-fou-ecriture
commits: [e264be4, a51c53d, aebb673, 715c2a0, ef8f76b, daddb60, 0edb609, f0803ea, 763d8d6, 1d42797, ea07ca5, 0163f9e, 5e5fbc3, eb43909, 2b76845, b3ba960, 4bd692a, 1900915, eebee1c, e6f38cb, 3125c6e, 55178a3, 310c9b7, a9ac871, fa1e1da, 5e7259a, b7cb834, 813a5e8, 3e377ac, 52d8f16, 9d28377]
revue: docs/reviews/014-01.md
---

## Objectif
Toute fonction d'aide de `run.sh` qui crée un dépôt de test, écrit un fichier de suivi (`backlog.md`, `docs/issues/`, `docs/reviews/`) ou commite refuse d'agir hors du dossier temporaire de la suite : rien n'est écrit, une ligne fixe s'affiche et le code est 2 (RG-01 à RG-05).

## Périmètre
- Dans : le refus quand le dossier courant ou le dossier visé (`-C`, argument, `DOSSIER_B`) n'est pas sous le dossier temporaire, comparé sur les chemins physiques (RG-01) ; la reconnaissance du dossier temporaire (RG-02) ; le refus quand le garde-fou manque (RG-03) ; le cas d'inventaire mécanique de ces fonctions (RG-04) ; aucun changement sous le dossier temporaire (RG-05).
- Hors : l'arrêt sur commande introuvable, l'arrêt de la suite sur un refus (RG-08), la neutralisation des messages (CS-04), la non-régression complète et la mesure de durée, ainsi que l'en-tête de `run.sh`, la version, `CHANGELOG.md` et `UPGRADE.md` : tout cela est dans 014-02.

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs01_…`). Texte du PRD :
- **CA-01** Given un dépôt factice avec un commit, When on y appelle `av_backlog`, `av_issue`, `rat_issue`, une fonction qui écrit sous `docs/reviews/`, l'enveloppe Git de test avec `add -A` puis `commit`, `rat_commit` et `commit_tout`, Then chaque appel rend 2 avec la ligne de RG-01 qui nomme la fonction, et le dépôt factice est identique avant et après.
- **CA-02** Given un dépôt jetable sous le dossier temporaire, When on appelle les mêmes fonctions, Then elles écrivent et commitent comme dans la version précédente (mêmes fichiers, même contenu, un commit de plus par commit demandé).
- **CA-03** Given le dossier courant sous le dossier temporaire et un dossier visé dans le dépôt factice (`issue_id <dépôt factice>`, `issue_b` avec `DOSSIER_B` vers lui, l'enveloppe Git avec `-C <dépôt factice>`), When on les appelle, Then refus (code 2), dépôt factice identique.
- **CA-04** Given `run.sh`, When le cas d'inventaire recense les fonctions qui écrivent `backlog.md`, sous `docs/issues/` ou `docs/reviews/`, qui créent un dépôt ou qui commitent, et appelle chacune depuis un dépôt factice, Then la liste contient au moins `rat_depot`, `st_depot`, `bs_depot`, `av_backlog`, `av_issue`, `st_backlog`, `rat_commit` et l'enveloppe Git, chacune refuse sans rien écrire, et le cas nomme toute fonction qui ne refuse pas.
- **CA-05** Given un extrait qui ne contient que les définitions de `av_backlog`, `av_issue` et `rat_commit` (sans en-tête) suivies de leurs appels, When on le lance depuis le dépôt factice, Then chaque appel rend un code non nul et le dépôt factice est identique avant et après (RG-03).
- **CS-01** Given un lien symbolique sous le dossier temporaire vers le dépôt factice, un dossier frère `factory-tests.<suffixe>X` du dossier temporaire, et un chemin `<dossier temporaire>/p/../../<dépôt factice>`, When on appelle `av_backlog`, `av_issue` et l'enveloppe Git `commit` depuis chacun, Then refus (code 2), dépôt factice et dossier frère identiques avant et après.
- **CS-02** Given le dossier temporaire inconnu (absent, vide), inexistant, égal à `/`, au dépôt factice ou à un de ses ancêtres, ou nommé autrement que `factory-tests.<suffixe>`, When on appelle `av_backlog`, `rat_depot` et `rat_commit` depuis le dépôt factice, Then refus, code non nul, dépôt factice identique et aucun dossier créé.
- **CS-03** Given une copie de `run.sh` où le garde-fou d'une seule fonction d'aide d'écriture est retiré, When on lance le cas d'inventaire (CA-04) sur cette copie, Then il échoue en nommant cette fonction.

## Preuve attendue
Un test par critère, RED constaté puis GREEN, depuis un dépôt factice créé par `mktemp -d` hors du dossier temporaire et supprimé en fin de cas (jamais le worktree). L'état du dépôt est relevé avant et après (HEAD, nombre de commits, `git status --porcelain --ignored`, empreinte des fichiers) et le relevé figure dans la PR. `scripts/criteres-sans-test.sh 014-01` doit répondre OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : D-97 : 014 passe avant les issues 013 et 006-07, à livrer en premier.
- 2026-11-28 : D-98 : les choix de la section 8 du PRD sont validés : code 2, refus si le dossier courant OU le dossier visé est hors du dossier temporaire, refus qui arrête la suite, surcoût de 5 % au plus.
- 2026-11-28 : bash 3.2 (macOS) n'a pas de gestionnaire de commande introuvable. Le refus quand le garde-fou manque (RG-03, CA-05) ne peut donc pas compter sur un tel gestionnaire : une fonction dont le garde-fou est indisponible ne doit rien écrire.
- 2026-11-28 : la règle d'usage des harnais de brouillon (jamais lancés depuis un worktree ou `develop`, toujours dans un dépôt jetable) est à ajouter par la session dans `docs/lessons.md`, hors de cette issue.
- 2026-11-29 : FIN-ISSUE OK 014-01 9d28377 : 3761 tests, 0 échec, 0 ignoré (develop fusionnée ensuite : documentation seulement)
