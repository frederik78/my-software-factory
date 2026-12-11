---
id: 039-03
titre: Refus de liens vus par creer et init-projet.sh, non-régression, documentation, version
prd: docs/prd/039-synchronisation-sans-ecriture-a-travers-un-lien.md
besoin: F-58
statut: À faire
depend_de: [039-02, 027-02]
criteres: [CA-11, CA-12, CA-13, CA-14, CS-03]
branche: feat/039-03-creer-init-projet-documentation-et-version
commits: []
revue:
---

## Objectif
`scripts/worktree-issue.sh creer` et `factory/init-projet.sh` rendent visibles les refus sans s'interrompre à mi-chemin ; sans lien symbolique rien ne change ; le comportement est documenté et versionné.

## Périmètre
- Dans : RG-16 à RG-20 du PRD 039 : `creer` (dossier et branche gardés, informations affichées, code 1), `init-projet.sh` (résumé puis code 1), non-régression, portabilité, en-têtes, `factory/README.md`, VERSION, CHANGELOG, UPGRADE, liste des fichiers modifiés.
- Hors : les refus dans `sync-claude.sh` (039-01) et `sync.sh` (039-02) ; les contrôles propres à `init-projet.sh` (PRD 027, 027-02, inchangés) ; les limites de 2.9.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 039. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca11_…`, `cs03_…`), aucun ignoré.

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; comparaison des sorties et des fichiers avec `develop` avant la livraison (CA-13) ; liste des fichiers modifiés (CS-03) ; `scripts/criteres-sans-test.sh 039-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-11 : PRD 039 et découpage validés par l'utilisateur. Dépendance 027-02 : déjà `Fait`.
