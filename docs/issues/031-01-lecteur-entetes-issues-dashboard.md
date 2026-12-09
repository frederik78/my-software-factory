---
id: 031-01
titre: Dashboard : lecteur unique des en-têtes d'issue et refus alignés
prd: docs/prd/031-lecteurs-uniques-et-suite-au-dashboard.md
besoin: F-46
statut: À faire
depend_de: [023-03]
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CS-01, CS-03]
branche: feat/031-01-lecteur-entetes-issues-dashboard
commits: []
revue:
---

## Objectif
Le dashboard lit les en-têtes d'issue par le lecteur commun (un seul passage, mêmes refus que `statuts.sh`, même coupe au NUL, mêmes séparateurs neutralisés) au lieu de ses lecteurs propres ; la page reste identique octet pour octet sur un dépôt sans fichier refusé.

## Périmètre
- Dans : RG-01 à RG-05, RG-11 (côté issues), RG-13 ; ajout du titre et de l'objectif au lecteur d'en-tête ; fichier d'issue refusé : aucune carte, E14 inchangé dans « Contrôle des statuts » (Q-01, lecture retenue) ; statut `" Fait "` lu comme `statuts.sh` (Q-04) ; échappement HTML de toute valeur écrite.
- Hors : lecteur du backlog, refus du backlog, accesseurs, coût et documentation de F-46 (031-02) ; ligne de suite (031-03 et 031-04).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 031 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; page de référence (`golden/`) construite sur la version précédente pour CA-01 ; `scripts/criteres-sans-test.sh 031-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : dépend de 023-03 (Q-12 a, 031 après 023-03 qui touche le même code du dashboard).
