---
id: 036-03
titre: ISSUE_ORDER , .factory.conf et modèle, portabilité, documentation, version
prd: docs/prd/036-ordre-prochaine-issue.md
besoin: F-44
statut: À faire
depend_de: [036-02]
criteres: [CA-06, CA-13, CA-14, CA-15, CS-06]
branche: feat/036-03-modele-documentation-et-version
commits: []
revue:
---

## Objectif
La clé et le nouvel ordre sont présents dans les fichiers de configuration et la documentation, vérifiés sous les deux versions de bash et les deux plateformes, et livrés avec une version qui annonce le changement de comportement sans réglage.

## Périmètre
- Dans : RG-07, RG-14 à RG-16 du PRD 036 : `.factory.conf` et `factory/templates/.factory.conf`, `factory/README.md`, `AGENTS.md` et son modèle, skill `deliver`, en-têtes des scripts, gardes de texte, portabilité, version, CHANGELOG, UPGRADE, aucun droit nouveau.
- Hors : lecture de la clé (036-01) et ordre de choix (036-02).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 036. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca06_…`, `cs06_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; résultats identiques sous bash 3.2 et bash 5 (nombres de tests et commandes) ; diff des textes limité aux lignes prévues (CS-06) ; `scripts/criteres-sans-test.sh 036-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-11 : PRD 036 et découpage validés par l'utilisateur. Zones partagées (`AGENTS.md`, skill `deliver`, `factory/README.md`) : ne pas démarrer en même temps qu'un besoin qui les modifie (PRD 036, section 9). Version : voir RG-16 (fragment si le PRD 029 est livré avant).
