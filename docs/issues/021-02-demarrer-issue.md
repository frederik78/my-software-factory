---
id: 021-02
titre: Procédures de deliver en scripts : demarrer-issue.sh
prd: docs/prd/021-procedures-deliver-en-scripts.md
besoin: F-42
statut: Fait
depend_de: [013-07]
criteres: [CA-08, CA-09, CA-10, CS-03]
branche: feat/021-02-demarrer-issue
commits: [cb920cb, b5a014f, 93bd59c, 57ffb93, a8edfee, de23c42, 38e4d06, 4a1c6ff]
revue: docs/reviews/021-02.md
---

## Objectif
`scripts/demarrer-issue.sh <issue>` refuse une issue non démarrable, crée son dossier de travail par `worktree-issue.sh creer`, consigne son démarrage (et celui du besoin pour la première issue) par `consigner.sh demarrer` en un commit, et donne le dossier, la branche et la base ; un refus rend le dépôt à l'état d'avant (RG-06 à RG-08 ; D-124, D-125).

## Périmètre
- Dans : démarrabilité lue par `etat-issues.sh` (dépendances `Fait` et fusionnées), reprise `DEMARRAGE DÉJÀ FAIT` (RG-06) ; enchaînement `worktree-issue.sh creer` puis `consigner.sh demarrer` dans le dossier créé, retrait du dossier et de la branche sans `--force` sur refus (RG-07) ; lignes de sortie et dernière ligne `DEMARRAGE OK` (RG-08) ; validation de `<issue>` et du champ `branche:` (RG-01) ; lien `scripts/demarrer-issue.sh` ; en-tête du script.
- Hors : issue empilée sur une branche non fusionnée (démarrée à la main par la session, D-125) ; écriture des statuts (faite par `consigner.sh`, 013-04, 013-07) ; skill et documentation (021-06).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca08_…`, `cs03_…`). Texte exact : PRD 021, section 5 (CA-08 à CA-10) et section 6 (CS-03).

## Preuve attendue
Un test par critère, RED constaté puis GREEN, dans des dépôts jetables en structure bare avec `backlog.md`, issues et `develop` ; liste des branches, des dossiers de travail et des commits comparée avant et après chaque refus ; `scripts/criteres-sans-test.sh 021-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-29 : D-125 (3) : une issue dont une dépendance n'est pas `Fait` et fusionnée est refusée.
- 2026-11-29 : peut partir en parallèle de 021-01 (scripts distincts) ; leurs suites complètes ne tournent jamais en même temps.
- 2026-12-04 : FIN-ISSUE OK 021-02 3078e8c : 5722 tests, 0 échec, 0 ignoré (clôture écrite à la main : consigner.sh cloturer refuse après la fusion, develop..HEAD est vide).
