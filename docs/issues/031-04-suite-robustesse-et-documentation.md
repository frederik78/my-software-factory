---
id: 031-04
titre: Ligne de suite : robustesse, durées, identifiants hostiles, documentation et version
prd: docs/prd/031-lecteurs-uniques-et-suite-au-dashboard.md
besoin: F-49
statut: À faire
depend_de: [031-03]
criteres: [CA-19, CA-20, CA-21, CS-06, CS-07]
branche: feat/031-04-suite-robustesse-et-documentation
commits: []
revue:
---

## Objectif
La ligne de suite ne dégrade jamais le dashboard (script absent, sortie inattendue, date illisible, identifiant hostile : aucune ligne, aucune erreur), reste en lecture seule et bornée en appels ; la documentation et la version de F-49 sont à jour.

## Périmètre
- Dans : RG-16 (identifiant `NNN-NN`), RG-17 (durées), RG-19 (échec fermé), RG-24, RG-25, RG-27 (partie F-49) ; page identique octet pour octet sans état de suite ; en-tête de `scripts/dashboard.sh`, `factory/README.md`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` ; ligne de `lancer-suite.sh` dans la liste des commandes d'`AGENTS.md` et phrase de la skill `deliver` si elle devient fausse ; version fixée dans cette dernière issue.
- Hors : lecture des états et textes de la carte (031-03) ; lecteurs uniques et leur documentation (031-02).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 031 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca19_…`, `cs06_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; comparaison de la page avec et sans état de suite (CA-19) ; comparaison des fichiers du dépôt avant et après génération (CS-07) ; `scripts/criteres-sans-test.sh 031-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : Q-10 (a) retenue : script absent ou en échec, silence sur les cartes.
