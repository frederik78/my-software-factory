---
id: 042-03
titre: Non-régression de worktree-issue.sh creer, documentation, version et périmètre des fichiers
prd: docs/prd/042-base-exacte-worktree-creer.md
besoin: F-60
statut: À faire
depend_de: [042-02]
criteres: [CA-10, CA-11, CS-03]
branche: feat/042-03-non-regression-et-documentation
commits: []
revue:
---

## Objectif
Sans étiquette ni variante de casse, `creer` se comporte et sort exactement comme avant ; la documentation et la version sont à jour et seuls les fichiers prévus sont modifiés.

## Périmètre
- Dans : non-régression (sortie identique pour `develop`), README, CHANGELOG, UPGRADE, version, contrôle de la liste des fichiers modifiés sur le besoin (CS-03).
- Hors : tout nouveau comportement de `creer` (042-01 et 042-02).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 042. Chaque critère doit être couvert par au moins un test
dont le nom ou le `@DisplayName` contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Sortie avant / après comparée sur un dépôt sans étiquette ni variante ; liste des fichiers modifiés ; `scripts/criteres-sans-test.sh 042-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
