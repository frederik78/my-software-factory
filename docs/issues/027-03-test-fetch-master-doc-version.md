---
id: 027-03
titre: Test du fetch MASTER, documentation, version et preuve de la suite
prd: docs/prd/027-worktree-issue-branche-exacte.md
besoin: F-20
statut: En revue
depend_de: [027-01]
criteres: [CA-09, CA-10, CS-04]
branche: feat/027-03-test-fetch-master-doc-version
commits: []
revue:
---

## Objectif
Un test prouve ou réfute qu'un fetch d'une branche distante MASTER ou maſter écrase origin/master lu par le contrôle de fusion de nettoyer ; corrigé seulement si prouvé ; documentation et version à jour.

## Périmètre
- Dans : test du fetch, correction conditionnelle, documentation, version, CHANGELOG, UPGRADE, preuve de la suite (PRD 027, RG-12 à RG-15).
- Hors : refus de worktree-issue.sh (027-01) et init-projet.sh (027-02).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs02_…`). Texte exact : PRD 027, sections des règles et des critères.

## Preuve attendue
Un test par critère, jamais ignoré ; scripts/criteres-sans-test.sh 027-03 à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Cas hors-ASCII (feat/ſy contre feat/sy) : limite notée, hors périmètre (Q-04).
- 2026-12-10, décisions de l'utilisateur après la revue 1 (à consigner au backlog après la fusion de 035-06) : constat 1 (étiquette du nom de la base) corrigé dans cette issue ; distant injoignable : le refus est gardé et documenté ; base au nom hors ASCII (constat 5) : ne refuser que les imitations de main, master, develop ; `creer` qui lit une base peut-être écrasée : besoin séparé à ajouter au backlog.
