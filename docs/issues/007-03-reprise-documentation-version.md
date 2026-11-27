---
id: 007-03
titre: Reprise des issues existantes, documentation, version et tests réunis
prd: docs/prd/007-champ-branche-renseigne.md
besoin: F-06
statut: En cours
depend_de: [007-01, 007-02]
criteres: [CA-15, CA-16, CA-17, CA-18, CA-19, CS-04]
branche: feat/007-03-reprise-documentation-version
commits: []
revue:
---

## Objectif
Les issues existantes à champ vide sont complétées d'après l'historique, avec preuve ; la documentation, la version et le CHANGELOG décrivent F-06.

## Périmètre
- Dans : Reprise des issues à `branche:` vide (noms vérifiés, nom non vérifié laissé vide), documentation, version suivante libre, CHANGELOG et UPGRADE, tests regroupés dans `run.sh`.
- Hors : tout nouveau comportement (007-01 et 007-02).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, `scripts/criteres-sans-test.sh 007-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-27 : reprise (RG-11) par `factory/scripts/tests/reprise-branches.sh --ecrire` (commit cb845af, une ligne `branche:` par fichier) : `REPRISE : 3 retenu(s), 0 non vérifié(s)` ; aucune issue au nom non vérifié. Preuves lues par `git log --first-parent --merges --format='%h %s' develop` (aucune branche locale 005-0x) :
- 2026-11-27 : reprise : 005-01 branche: feat/005-01-format-consolide-et-retouches ; preuve : fusion dans develop c89764b (Merge branch 'feat/005-01-format-consolide-et-retouches' into develop).
- 2026-11-27 : reprise : 005-02 branche: feat/005-02-avis-a16-revue-mal-formee ; preuve : fusion dans develop f8bb44a (Merge branch 'feat/005-02-avis-a16-revue-mal-formee' into develop).
- 2026-11-27 : reprise : 005-03 branche: feat/005-03-documentation-version-non-regression ; preuve : fusion dans develop 3de854b (Merge branch 'feat/005-03-documentation-version-non-regression' into develop).
