---
id: 037-04
titre: Avis A20 à A22 , gravité, tri, non-régression, lecture seule, documentation, version
prd: docs/prd/037-lien-prd-vers-besoin.md
besoin: F-16
statut: À faire
depend_de: [037-02, 037-03]
criteres: [CA-16, CA-17, CA-18, CA-19, CA-20, CA-21, CA-22]
branche: feat/037-04-gravite-documentation-et-version
commits: []
revue:
---

## Objectif
Les trois avis ne bloquent aucune fusion, sont triés comme les autres, n'écrivent rien, et sont documentés avec la convention d'écriture des PRD et une nouvelle version.

## Périmètre
- Dans : RG-10 à RG-14 et RG-16 à RG-18 du PRD 037 : code de sortie, contrôle de fusion, forme et tri, backlog absent, rétrocompatibilité, lecture seule et appels Git, prompt `spec-writer`, README des PRD et leur modèle, catalogue, plages de codes, version, CHANGELOG, UPGRADE.
- Hors : lecture de la ligne et règles des avis (037-01, 037-02) ; rattrapage des PRD (037-03) ; `backlog.md` (non modifié).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 037. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca16_…`, `ca22_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN (pour la non-régression : sorties comparées avant / après) ; liste des cas existants complétés de leurs A20 (CA-19) ; `scripts/criteres-sans-test.sh 037-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-11 : PRD 037 et découpage validés par l'utilisateur. Version : la mineure suivante libre au moment de la livraison (RG-18).
