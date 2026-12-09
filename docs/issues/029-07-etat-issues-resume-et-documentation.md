---
id: 029-07
titre: etat-issues.sh --resume et documentation F-43
prd: docs/prd/029-moins-de-redaction-et-changelog-par-fragments.md
besoin: F-43
statut: À faire
depend_de: [029-04, 029-05, 029-06]
criteres: [CA-43, CA-44, CA-45, CA-46, CA-47, CA-48, CS-10]
branche: feat/029-07-etat-issues-resume-et-documentation
commits: []
revue:
---

## Objectif
`scripts/etat-issues.sh --resume` donne l'avancement en un tableau de texte (statut, tour de revue, suite, fusion) ; la documentation et `init-projet.sh` connaissent les trois nouveaux scripts de F-43.

## Périmètre
- Dans : RG-23, RG-24 et RG-39 : option `--resume` (tableau, comptes, colonnes Revue, Suite, Fusion, usage avec `--statut` ou `--prochaine`, sorties inchangées sans l'option), coût en appels Git, `AGENTS.md` et son modèle, skill `deliver`, `factory/README.md`, liens de `init-projet.sh` ; volumes et fichier de revue de plus de 1 Mio (CS-10).
- Hors : `brief.sh` (029-04, 029-05) ; `point-de-reprise.sh` (029-06) ; documentation et mise en service des fragments (029-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 029 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca43_…`, `cs10_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN (`factory/scripts/tests/etat-issues.sh`) ; CA-46 : comparaison octet pour octet avec les sorties d'avant ; CA-48 et CS-10 : nombre d'appels Git avec un Git de substitution qui compte, et durées mesurées avec leur commande, comme le cas `cs04_volumes` du PRD 004 ; `scripts/criteres-sans-test.sh 029-07` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : issue livrée au fragment (RG-25) ; dernière issue du PRD, elle suit RG-40 (fragment) sauf transition décidée par Q-04.
