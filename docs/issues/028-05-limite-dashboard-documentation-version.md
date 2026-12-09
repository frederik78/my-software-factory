---
id: 028-05
titre: Limite En test, dashboard, dépendances, documentation et version
prd: docs/prd/028-statuts-issue-preuves-et-en-test.md
besoin: F-51
statut: À faire
depend_de: [028-02, 028-04]
criteres: [CA-26, CA-27, CA-28, CA-29, CA-30]
branche: feat/028-05-limite-dashboard-documentation-version
commits: []
revue:
---

## Objectif
La colonne `En test` a sa limite de travail en cours, son affichage dans le dashboard et sa règle de dépendance ; la documentation décrit le nouveau cycle et la factory passe à la version 1.37.0.

## Périmètre
- Dans : RG-16, RG-19 et RG-30 à RG-33 : clé `WIP_LIMIT_ISSUES_IN_TEST` (défaut 1, 0 à 999, code 64 sinon, listée par `config-factory.sh`, A19), colonne et avancement du besoin dans le dashboard sans état de suite, dépendance `En test` suffisante pour démarrer (`etat-issues.sh --prochaine`, A11 inchangé), documentation (catalogue de `factory/README.md`, skill `deliver` et `apres-fusion.md`, `AGENTS.md`, `docs/issues/_template.md`, en-têtes de `statuts.sh` et `consigner.sh`), `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md`.
- Hors : table et contrôles (028-02) ; étapes de `consigner.sh` (028-03, 028-04) ; affichage de l'état de la suite sur la carte (besoin F-49, indépendant).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 028 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca26_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; pour CA-29 et CA-30, test de lecture des fichiers cités ; `scripts/criteres-sans-test.sh 028-05` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
