---
id: 041-03
titre: Preuve réelle à trois suites, limite haute consignée, documentation et règles
prd: docs/prd/041-nombre-de-suites-en-conteneur.md
besoin: F-59
statut: À faire
depend_de: [041-02]
criteres: [CA-11, CA-12, CA-13]
branche: feat/041-03-preuve-trois-suites-et-documentation
commits: []
revue:
---

## Objectif
Trois suites en conteneur tournent en même temps sous Docker avec durées et pic de mémoire consignés, la limite haute de 3 est prouvée, et la documentation et les règles décrivent la clé.

## Périmètre
- Dans : preuve réelle (une fois) avec les journaux, limite haute consignée, README, modèle `.factory.conf`, CHANGELOG, UPGRADE, version, `AGENTS.md`, son modèle et la skill `deliver` ; marquage « modifié par le PRD 041 » des passages du PRD 035 listés en section 9 du PRD.
- Hors : tout changement de code de `lancer-suite.sh` (041-01 et 041-02) ; une limite supérieure à ce qui est prouvé.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 041. Chaque critère doit être couvert par au moins un test
dont le nom ou le `@DisplayName` contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Commandes, verdicts, durées et pic de mémoire des trois suites dans « Notes », un faux échec chronométré dû à F-61 consigné comme tel (D-172) ; tests de texte de la documentation ; `scripts/criteres-sans-test.sh 041-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
