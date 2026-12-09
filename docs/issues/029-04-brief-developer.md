---
id: 029-04
titre: brief.sh : brief du developer
prd: docs/prd/029-moins-de-redaction-et-changelog-par-fragments.md
besoin: F-43
statut: À faire
depend_de: [021-07, 029-03]
criteres: [CA-22, CA-23, CA-24, CA-25, CA-26, CA-27, CA-28, CA-29, CS-05, CS-06]
branche: feat/029-04-brief-developer
commits: []
revue:
---

## Objectif
`scripts/brief.sh <issue> developer` assemble le brief du developer à partir de l'issue, du PRD et du modèle : champs déduits remplis, critères et règles citées recopiés exactement, champs de jugement laissés en marqueurs `[À COMPLÉTER : …]`.

## Périmètre
- Dans : RG-01 à RG-13 pour le rôle `developer` : identifiants et lecture seule, champs déduits, champs de jugement, critères exacts, extrait du PRD et son plafond, revue précédente, ligne de résultat et refus ; sécurité de la recopie (CS-05, CS-06).
- Hors : briefs des relecteurs et du reviewer, plage, tour de revue, résultat vert gardé (029-05) ; `point-de-reprise.sh` (029-06) ; `--resume` et documentation F-43 (029-07).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 029 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca22_…`, `cs05_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN, sur des dépôts jetables (`factory/scripts/tests/brief.sh`) avec un dépôt de référence du developer (comparaison octet pour octet des champs déduits) ; CA-28 : deux sorties identiques et dépôt inchangé ; `scripts/criteres-sans-test.sh 029-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : issue livrée au fragment (RG-25) ; la dépendance à 029-03 garantit que le fragment est documenté et contrôlé avant elle.
