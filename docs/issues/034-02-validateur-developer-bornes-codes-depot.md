---
id: 034-02
titre: Validateur, developer, bornes, codes, --depot
prd: docs/prd/034-rapports-lisibles-par-machine.md
besoin: F-53
statut: À faire
depend_de: [034-01]
criteres: [CA-07, CA-08, CA-09, CA-10, CA-11, CA-12, CS-06]
branche: feat/034-02-validateur-developer-bornes-codes-depot
commits: []
revue:
---

## Objectif
Le validateur accepte et refuse le bloc du rapport du developer (commits, commandes avec nombres, questions), applique les bornes et les codes de sortie et d'erreur, signale l'avis V01, et recoupe les commits avec `--depot` en lecture seule.

## Périmètre
- Dans : rôle `developer` (RG-07), bornes (RG-08, RG-09), commande, sortie et codes (RG-11, RG-12), cohérence verdict et constats (RG-13), `--depot` (RG-14), codes B01 à B21 ; tests dans `factory/scripts/tests/valider-rapport.sh`.
- Hors : le validateur du rôle `relecteur` et ses tests (034-01) ; `consigner.sh` (034-03) ; prompts, documentation, version, preuve de la suite (034-04).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 034. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca07_…`, `cs06_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 034-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
