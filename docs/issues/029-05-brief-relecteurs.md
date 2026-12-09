---
id: 029-05
titre: brief.sh : briefs des relecteurs
prd: docs/prd/029-moins-de-redaction-et-changelog-par-fragments.md
besoin: F-43
statut: À faire
depend_de: [029-04]
criteres: [CA-30, CA-31, CA-32, CA-33, CA-34, CA-35, CA-36, CS-07]
branche: feat/029-05-brief-relecteurs
commits: []
revue:
---

## Objectif
`scripts/brief.sh <issue> reviewer|conformite|qualite|securite` produit le brief d'un relecteur d'après le tour que désigne `relancer-revue.sh` : rôle, itération, plage de commits, constats ouverts et résultat vert gardé.

## Périmètre
- Dans : RG-14 à RG-17 : rôles valables selon le mode et le tour, champs déduits du tour (plage, qualification, constats ouverts, commandes lourdes), résultat vert gardé de `conformite`, refus recopiés de `relancer-revue.sh`, extrait trop long (CA-36, RG-10 appliqué aux relecteurs), robustesse face à un fichier de revue forgé (CS-07).
- Hors : brief du developer, champs communs, extrait du PRD (029-04) ; `point-de-reprise.sh` (029-06) ; `--resume` (029-07).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 029 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca30_…`, `cs07_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN, sur des dépôts jetables (`factory/scripts/tests/brief.sh`) avec un dépôt de référence par rôle ; CA-35 : aucun journal créé ; `scripts/criteres-sans-test.sh 029-05` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : issue livrée au fragment (RG-25) ; les règles de plage et de tour restent celles des PRD 013 et 021, lues dans `relancer-revue.sh` sans être recalculées.
