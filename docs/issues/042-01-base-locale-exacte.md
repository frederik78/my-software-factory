---
id: 042-01
titre: Base locale exacte de worktree-issue.sh creer : étiquettes, variantes de casse, --base
prd: docs/prd/042-base-exacte-worktree-creer.md
besoin: F-60
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CS-01]
branche: feat/042-01-base-locale-exacte
commits: [04bfd35, 86c702f, 91996a1, a354ff5, 83c5606, 1358596, d305cc7, 88a6fa7, 92b055b, d0b837a, abe2a85, 6beea50, 80ffda3, a17a6bc, 6687276, 0ce87b3, efcb516, 2c8689a]
revue: docs/reviews/042-01.md
---

## Objectif
`scripts/worktree-issue.sh creer` lit sa base par son nom complet et exact : jamais une étiquette ni une variante de casse locale à la place de la branche voulue.

## Périmètre
- Dans : base par défaut, `--base <nom>` (la branche l'emporte sur une étiquette de même nom, Q-01), variantes de casse locales, valeurs hostiles dont une valeur commençant par `-` (code 64) ; reproduction en RED du cas des étiquettes (supposé, S-1 à S-3).
- Hors : la base distante `origin/<n>` et l'avertissement de retard (042-02) ; documentation et version (042-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 042. Chaque critère doit être couvert par au moins un test
dont le nom ou le `@DisplayName` contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Test RED qui reproduit chaque cas (ou le marque réfuté, gardé en non-régression) puis réussit ; sous Linux le cas équivalent à la casse est vérifié, jamais ignoré ; `scripts/criteres-sans-test.sh 042-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-15 : S-1 précisé (git 2.54) : avec une étiquette homonyme, `develop` n'est pas lue en silence, `git worktree add` échoue (« Nom d'objet ambigu », code 1) ; S-2 confirmé sous macOS.
- 2026-12-15 : `base_par_defaut` (partagée, hors périmètre CS-03) n'est pas modifiée ; `creer` résout sa chaîne par nom complet dans `worktree-issue.sh`. Les expressions (`develop^`) restent lues par git, variante de casse comprise.
- 2026-12-15, revue 2 (APPROUVÉ), mineurs laissés ouverts : `branch.autoSetupMerge` à `no` ou `simple` non respecté quand le suivi `origin/<n>` est masqué (worktree-issue.sh:351) ; sous macOS, une branche locale `head` fait refuser `--base HEAD~1` (:238) ; refus de `@{…}` sur base masquée sans test dédié (:236).
- 2026-12-15 : FIN-ISSUE OK 042-01 2c8689a : 8458 tests, 0 échec, 0 ignoré ; suite en conteneur
