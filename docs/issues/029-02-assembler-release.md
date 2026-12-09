---
id: 029-02
titre: Assemblage de la release à partir des fragments
prd: docs/prd/029-moins-de-redaction-et-changelog-par-fragments.md
besoin: F-25
statut: À faire
depend_de: [029-01]
criteres: [CA-09, CA-10, CA-11, CA-12, CA-13, CA-14, CA-15, CA-16, CS-03, CS-04]
branche: feat/029-02-assembler-release
commits: []
revue:
---

## Objectif
La session propose le prochain numéro de version d'après les fragments en attente, puis assemble `CHANGELOG.md`, `UPGRADE.md` et `factory/VERSION` en un seul geste, sans commiter, sans taguer et sans pousser.

## Périmètre
- Dans : RG-31 à RG-37 : `scripts/assembler-release.sh [<version>]` (proposition en lecture seule, assemblage, refus de version, tout ou rien, préconditions, cas sans fragment, limites), conservation octet pour octet de l'historique publié, intégrité face à des puces hostiles (CS-03, CS-04).
- Hors : forme du fragment et contrôle de `fin-issue.sh` (029-01) ; documentation, gabarit, prompts, rappel de release, `init-projet.sh` (029-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 029 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca09_…`, `cs03_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN, sur des dépôts jetables (`factory/scripts/tests/assembler-release.sh`) ; CA-16 : `git diff` ne montre que des lignes ajoutées ; CS-03 : le script ne contient aucune des commandes interdites (recherche textuelle) ; CS-04 : mesure du cas à 10 000 caractères avec sa commande ; `scripts/criteres-sans-test.sh 029-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : issue livrée au fragment (RG-40 et décision Q-04 : seule 029-01 se livre à l'ancienne).
