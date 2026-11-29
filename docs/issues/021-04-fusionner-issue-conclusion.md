---
id: 021-04
titre: Procédures de deliver en scripts : fusionner-issue.sh, conclusion (clôture, fusion contrôlée, nettoyage, besoin)
prd: docs/prd/021-procedures-deliver-en-scripts.md
besoin: F-42
statut: À faire
depend_de: [021-03, 018-02]
criteres: [CA-15, CA-16, CA-17, CA-18, CA-19, CA-20, CS-05]
branche: feat/021-04-fusionner-issue-conclusion
commits: []
revue:
---

## Objectif
Quand la suite `avant-fusion` est verte sur le `HEAD`, `scripts/fusionner-issue.sh` clôt l'issue par `consigner.sh cloturer`, la fusionne dans `develop` par une fusion contrôlée (`merge --no-ff --no-commit`, `controle-fusion.sh` explicite, puis commit), lance la vérification de `develop`, nettoie selon `NETTOYAGE_APRES_FUSION` et clôt le besoin selon `BESOIN_FAIT_AUTO` (branche `docs/<besoin>-fait` fusionnée aussitôt), ou le propose (RG-19 à RG-22 ; D-86, D-125, D-126).

## Périmètre
- Dans : clôture et reprise après une clôture déjà faite (RG-19) ; `develop` qui a avancé, fusion contrôlée, abandon sur erreur nouvelle de statut ou refus du hook (RG-20) ; vérification de develop, nettoyage, clôture du besoin ou proposition, clé invalide (RG-21) ; verrou de fusion (RG-22) ; actions interdites jamais employées (RG-03) ; en-tête du script (partie conclusion).
- Hors : préparation (021-03) ; `fusionner-docs.sh` en ligne de commande (021-05 ; la fusion de la branche de clôture du besoin suit ici les mêmes règles de fusion contrôlée) ; skill, `AGENTS.md` (étape 6, ligne INTERDIT) et documentation (021-06) ; rappel de release (règle 10, PRD 019).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca15_…`, `cs05_…`). Texte exact : PRD 021, section 5 (CA-15 à CA-20) et section 6 (CS-05).

## Preuve attendue
Un test par critère, RED constaté puis GREEN, dans des dépôts jetables en structure bare, avec et sans les hooks de PRD 018, double de `git` qui journalise ses sous-commandes ; parents des commits de fusion, référence de `main` et état de `develop` relevés avant et après ; `scripts/criteres-sans-test.sh 021-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-29 : D-126 (Q-04 : branche de clôture du besoin fusionnée aussitôt ; Q-06 : fusion `--no-commit`, contrôle explicite, puis commit) ; D-125 (2) : nettoyage et clôture selon les clés, sinon proposition.
- 2026-11-29 : CS-05 couvre ici les scénarios de `fusionner-issue.sh` (CA-11 à CA-20) ; 021-05 étend le même test aux scénarios de `fusionner-docs.sh` (CA-21, CA-22, CA-26).
