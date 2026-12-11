---
id: 027-03
titre: Test du fetch MASTER, documentation, version et preuve de la suite
prd: docs/prd/027-worktree-issue-branche-exacte.md
besoin: F-20
statut: Fait
depend_de: [027-01]
criteres: [CA-09, CA-10, CS-04]
branche: feat/027-03-test-fetch-master-doc-version
commits: [4b4adb2, 55615cd, 9683092, 8d9261a, 494c605, 4a026bc, b52280b, 6b12405, 2fe6f1c, c9e9123, 1070d5a, 09ba268, becc287, d049269, dd76dfe, 1bd02b0, 140b2ec, f83afc2, ef65925]
revue: docs/reviews/027-03.md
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
- 2026-12-10 : FIN-ISSUE OK 027-03 f83afc2 : 7736 tests, 0 échec, 0 ignoré
