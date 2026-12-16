---
id: 036-02
titre: Ordre de --prochaine et du dashboard , liste d'ordre, priorité du besoin, numéro d'issue
prd: docs/prd/036-ordre-prochaine-issue.md
besoin: F-44
statut: À faire
depend_de: [036-01]
criteres: [CA-07, CA-08, CA-09, CA-10, CA-11, CA-12, CS-03, CS-05]
branche: feat/036-02-ordre-prochaine-et-dashboard
commits: []
revue:
---

## Objectif
Parmi les issues prêtes, `--prochaine` et le dashboard désignent d'abord celles des PRD de `ISSUE_ORDER`, puis les autres par priorité du besoin et numéro d'issue.

## Périmètre
- Dans : RG-08 à RG-13 du PRD 036 : groupes A et B, comparaison numérique des identifiants, priorités inconnues, définition d'une issue prête et codes inchangés, aucun appel Git de plus, tri borné, même résultat au dashboard (dont `--boucle` avec une valeur devenue invalide), cellules et identifiants hostiles.
- Hors : lecture et validation de la clé (036-01) ; ordre d'affichage des cartes et du tableau (inchangé) ; documentation, `.factory.conf` et version (036-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 036. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca07_…`, `cs03_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; preuve avant / après de CA-09 sur ce dépôt (`scripts/etat-issues.sh --prochaine` avant : `008-03` ; après : `012-04`, d'après le PRD ; consigner les sorties réellement constatées au moment de la livraison) ; nombres d'appels Git et temps de tri mesurés ; `scripts/criteres-sans-test.sh 036-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-11 : PRD 036 et découpage validés par l'utilisateur.
