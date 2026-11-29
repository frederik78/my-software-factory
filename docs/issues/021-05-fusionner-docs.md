---
id: 021-05
titre: Procédures de deliver en scripts : fusionner-docs.sh
prd: docs/prd/021-procedures-deliver-en-scripts.md
besoin: F-42
statut: À faire
depend_de: [021-04]
criteres: [CA-21, CA-22, CA-26, CS-07]
branche: feat/021-05-fusionner-docs
commits: []
revue:
---

## Objectif
`scripts/fusionner-docs.sh <branche>` fusionne une branche `docs/…` relue dans `develop` par une fusion contrôlée ; si elle touche un fichier hors de `docs/`, `backlog.md` et `GLOSSARY.md`, la suite complète passe d'abord (`lancer-suite.sh lancer docs <branche>`) et la fusion n'a lieu que si elle est verte (RG-23 à RG-25 ; D-86, D-126).

## Périmètre
- Dans : préconditions, `FUSION DOCS DÉJÀ FAITE` (RG-23) ; détection des fichiers hors documentation (renommages compris), fusion de `develop` dans la branche, suite `docs`, attente et échec (RG-24) ; fusion contrôlée, conflit et erreur de statut annulés, branche non supprimée (RG-25) ; verrou de fusion partagé avec `fusionner-issue.sh` (RG-22) ; validation du nom de branche (RG-01) ; extension du test `cs05_…` aux scénarios CA-21, CA-22, CA-26 ; lien `scripts/fusionner-docs.sh` ; en-tête du script.
- Hors : vérification de la relecture (jugement de la session, RG-25) ; nettoyage des branches `docs/…` ; skill et documentation (021-06).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca21_…`, `cs07_…`). Texte exact : PRD 021, section 5 (CA-21, CA-22, CA-26) et section 6 (CS-07).

## Preuve attendue
Un test par critère, RED constaté puis GREEN, dans des dépôts jetables en structure bare avec branches `docs/…` (documentation seule, conflit, erreur de statut, fichier de la factory modifié ou renommé) et suite factice ; `develop` comparée avant et après chaque refus ; `scripts/criteres-sans-test.sh 021-05` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-29 : D-126 (Q-03, option c) : branche `docs/…` qui touche autre chose que la documentation, suite complète puis fusion seulement si elle passe.
