---
id: 006-09
titre: Prompt code-reviewer autonome et filtre élargi des rôles de revue
prd: docs/prd/006-revue-parallele.md
besoin: F-02
statut: En cours
depend_de: [006-08]
criteres: [CA-12, CA-47, CA-51, CS-13]
branche: refactor/006-09-code-reviewer-autonome-et-filtre-revue
commits: []
revue:
---

## Objectif
Le prompt du mode `unique` (`factory/prompts/code-reviewer.md`) se suffit à lui-même : il reprend les consignes de RG-38 (D-69) sans changer son format ni le fichier de revue du mode `unique`. Le filtre des rôles de revue retire aussi `Agent` et `Task`, et s'applique à `code-reviewer` (D-70).

## Périmètre
- Dans : `factory/prompts/code-reviewer.md`, filtre de `factory/sync-claude.sh`, tests dans `factory/scripts/tests/run.sh` (dont le remplacement des empreintes figées de `code-reviewer.md` de CA-10 et CA-12).
- Hors : documentation, version, CHANGELOG (006-07) ; prompts des trois relecteurs.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, fichier de revue du mode `unique` identique octet pour octet, `scripts/criteres-sans-test.sh 006-09` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
