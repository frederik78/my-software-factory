---
id: 028-02
titre: Statut En test : table et contrôles de statuts
prd: docs/prd/028-statuts-issue-preuves-et-en-test.md
besoin: F-51
statut: À faire
depend_de: []
criteres: [CA-07, CA-08, CA-09, CA-10, CA-11, CA-12, CA-13, CA-14, CA-15, CS-03]
branche: feat/028-02-statut-en-test-et-controles
commits: []
revue:
---

## Objectif
Le cycle d'une issue compte un statut `En test` entre `En revue` et `Fait`, défini une seule fois dans la table ; `statuts.sh` le contrôle (preuves, branche, fusion d'une issue `Fait`, besoins) sans changer la sortie des dépôts qui n'en ont pas.

## Périmètre
- Dans : RG-10 à RG-15, RG-17 (lecture des besoins) et RG-18 : table (statut, ordre, transitions légales, colonne et classe de titre), avis A01 à A06 pour `En test` et `Fait` avec le statut en tête, A07 réservé à `En revue`, nouvel avis A20, A08 et A17 sur `En test`, E07, E08 et A12 pour les besoins, E10 avec `En test` dans la liste, non-régression octet pour octet, statut inconnu ou forgé en erreur.
- Hors : avis bloquants et refus d'étape (028-01) ; `consigner.sh` (`cloturer`, `fait`, `suite`, écriture du passage `En revue` du besoin) (028-03, 028-04) ; clé de limite A19, dashboard, `etat-issues.sh`, documentation, version (028-05).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 028 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca07_…`, `cs03_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; comparaison avant / après de CA-09 et CA-15 par fichiers de référence construits sur la version précédente ; `scripts/criteres-sans-test.sh 028-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
