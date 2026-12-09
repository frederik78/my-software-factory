---
id: 030-05
titre: Valeur par stack, CI et documentation du contrôle du code dupliqué
prd: docs/prd/030-relecteurs-liste-blanche-et-code-duplique.md
besoin: F-40
statut: À faire
depend_de: [030-03]
criteres: [CA-22, CA-23, CA-24]
branche: feat/030-05-initialisation-ci-documentation-f40
commits: []
revue:
---

## Objectif
`scripts/init-projet.sh` écrit la valeur du contrôle proposée par la stack, la CI des stacks concernées lance le contrôle avec un outil à version épinglée, et la documentation décrit les deux clés.

## Périmètre
- Dans : RG-20 à RG-22 (partie F-40) : valeur par stack définie une fois dans le dossier de chaque stack, `.factory.conf` existant jamais modifié, pas de CI pour les stacks à `none`, `factory/README.md`, READMEs de stack, `factory/templates/.factory.conf`, `factory/START-A-PROJECT.md`, `AGENTS.md`, `factory/CHANGELOG.md`, `factory/UPGRADE.md`, `factory/VERSION`.
- Hors : clés et commande autonome (030-03) ; intégration à `verify-clean.sh` (030-04) ; documentation de F-22 (030-02).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 030 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca22_…`, `ca24_…`).

## Preuve attendue
Tests de `init-projet.sh` sur dépôts jetables (quatre stacks, `.factory.conf` existant, second lancement) et tests documentaires sur les `ci.yml` et les textes, RED puis GREEN ; `scripts/criteres-sans-test.sh 030-05` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : sujets sensibles (dépendance et licence, CI) : outil installé en CI à une version épinglée par empreinte ou numéro exact (Q-05, Q-08), valeurs `node` → `jscpd`, `java-maven` → `pmd`, `python` et `aucune` → `none` (Q-07) ; décisions de l'utilisateur à reconfirmer à la validation.
- 2026-12-08 : la version de la factory est mineure ; l'entrée d'`UPGRADE.md` de cette issue complète celle de 030-02 sans la réécrire.
