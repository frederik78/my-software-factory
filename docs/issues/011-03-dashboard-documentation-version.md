---
id: 011-03
titre: Dépendances entre besoins : dashboard, documentation, version et non-régression
prd: docs/prd/011-dependances-entre-besoins.md
besoin: F-15
statut: Fait
depend_de: [011-02]
criteres: [CA-15, CA-16, CA-17, CA-18, CA-19, CA-20, CA-21, CA-22, CS-03]
branche: feat/011-03-dashboard-documentation-version
commits: [0792ec2, 4fc0e0c, bc86d72, 91d2218, bf04b8d, 509d662, 538e68b, a51b075, 43a2c57, 8b4f27b, 56b5c3f, 11cf881, 2223660, 1914eea, 4bb2a58, 994f9fb]
revue: docs/reviews/011-03.md
---

## Objectif
Dashboard (lien sur la carte, colonnes lues par leur nom, section de contrôle, échappement), documentation, version, CHANGELOG, tests regroupés, non-régression.

## Périmètre
- Dans : Dashboard (lien sur la carte, colonnes lues par leur nom, section de contrôle, échappement), documentation, version, CHANGELOG, tests regroupés, non-régression.
- Hors : les autres issues du PRD 011 (voir le découpage de sa section 9).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, `scripts/criteres-sans-test.sh 011-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-26 : RED constaté (tests exécutés sur les scripts du commit 368a460, avant 011-03) : CA-15 (2), CA-16, CA-17 (3), CA-18 (2) et CS-03 (2) échouent ; CA-19 et CA-20 (29 vérifications) échouent avant le commit de documentation ; CA-21 : les identifiants ca21 et ca22 manquaient aux sections du PRD 011. Verts dès l'écriture (garde-fous, non-régression) et prouvés par mutation : ligne « dépend de » sans statut de la table, identifiant non échappé, non neutralisé, description lue dans « Dépend de », priorité lue par position, cellule « - » prise pour une dépendance : toutes tuées.
- 2026-11-26 : version 1.26.0 (suivante libre après 1.25.0). 010-03 et 012-01, livrées en parallèle, fixent aussi une version : la première fusionnée garde 1.26.0, les suivantes se renumérotent (à trancher par l'utilisateur à la fusion).
- 2026-11-26 : dashboard, décisions non fixées par le PRD : un nom de colonne absent garde sa position historique (ID, Besoin, Priorité, Statut, PRD) ; sans « Décisions », la description reste la dernière colonne sauf si c'est « Dépend de » (alors aucune) ; un identifiant en double donne le statut de sa première ligne ; les caractères 0x1E et 0x1F d'une cellule deviennent U+FFFD (comme dans statuts.sh).
- 2026-11-26 : la lecture de la cellule « Dépend de » est partagée entre statuts.sh et le dashboard (fonction awk BESOINS_AWK_DEPENDANCES de lib-besoins.sh) ; le dashboard source lib-constats.sh (neutralisation) et lib-besoins.sh.
- 2026-11-26 : cas existants réécrits (texte attendu devenu faux par RG-15 ou par la nouvelle version) : fix_dashboard_colonnes_huit et fix_dashboard_colonnes_sans_pipe_final (la carte porte désormais les lignes « dépend de ») ; ca34 de PRD 004 (plages E01 à E15, A01 à A18 dans AGENTS.md, son modèle et l'en-tête de statuts.sh) ; ca20 de PRD 005 (la section 1.25.0 d'UPGRADE précède 1.24.0 au lieu d'être la première).
- 2026-11-26 : backlog.md non modifié ; proposition à l'utilisateur pour son en-tête : remplacer « lien d'ordre, pas encore contrôlé par la machine à états » par « lien d'ordre, contrôlé par scripts/statuts.sh (E15, A18) ».
- 2026-11-26 : limite de CA-21 : criteres-sans-test.sh 011-03 répond OK même sans les cas ca21 et ca22 du PRD 011 (des cas ca21_ et ca22_ d'autres PRD existent) ; le cas ca21_suite vérifie donc les identifiants dans les sections du PRD 011.
- 2026-11-26 : D-79 : develop fusionnée (010-03 en 1.26.0) ; ce besoin passe en 1.27.0 (VERSION, entrée du CHANGELOG et section d'UPGRADE au-dessus de celles de 1.26.0, mentions du README) ; cas ca20 réécrits (version au moins 1.27.0, entrée et section à leur place par version_a_sa_place, phrases exactes du README, 1.26.0 réservée à « Constats récurrents ») ; cas ca20 de PRD 005 : version de develop (version_a_sa_place 1.25.0) gardée à la fusion, elle couvre l'ordre 1.25.0 puis 1.24.0.
- 2026-11-28 : itération 2 (revue 1). En-tête du tableau des besoins : la première ligne de chaque tableau de la section, lue une seule fois, si elle a une cellule « ID » ; un tableau sans en-tête est lu aux positions historiques, sans « Décisions » (choix non fixé par le PRD : develop gardait l'index « Décisions » du dernier en-tête vu). Un nom repris se lit dans sa dernière colonne, sauf « Dépend de » (la première), comme besoins_lire. Lecteurs du tableau non partagés avec lib-besoins.sh (besoins_lire exige ID, Statut et PRD et ne lit que le premier tableau ; le dashboard lit tous les tableaux de la section, avec repli sur les positions) : renvoyé au besoin F-23. Harnais de brouillon iso.sh (commit 277070e) retiré par un commit.
- 2026-11-28 : itération 3 (revue 2). Une ligne n'est l'en-tête d'un tableau des besoins que si elle a une cellule « ID » et qu'une ligne de séparation (|--|) la suit ; sinon le tableau est lu aux positions historiques (constat 11). Sans « Décisions », la dernière cellule n'est jamais la description si sa colonne s'appelle « Dépend de », même répétée (constat 10). Cas ca17_tableau_sans_en_tete (mutation m3 tuée), ca17_en_tete_avec_separation, ca17_depend_de_repete ; CHANGELOG 1.27.0 nomme le changement de comportement d'un tableau sans en-tête (constat 12).
- 2026-11-28 : FIN-ISSUE OK 011-03 4ad1256 : 3577 tests, 0 échec, 0 ignoré (lancé par la session dans une session de processus isolée, signal HUP par défaut : les cas ca09_HUP échouent sous nohup, et les arrêts en code 137 précédents venaient du même groupe de processus)
- 2026-11-28 : FIN-ISSUE OK 011-03 71d1abf : 3580 tests, 0 échec, 0 ignoré ; revue APPROUVÉ (itération 4)
