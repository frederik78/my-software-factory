---
id: 006-07
titre: Documentation, version, tests réunis et non-régression
prd: docs/prd/006-revue-parallele.md
besoin: F-02
statut: Fait
depend_de: [006-01, 006-02, 006-03, 006-04, 006-05, 006-06, 006-08, 006-09]
criteres: [CA-25, CA-26, CA-27, CA-28, CA-29, CA-30, CA-31, CA-32, CA-33, CA-50]
branche: feat/006-07-documentation-version-non-regression
commits: [08bcaeb, ba9818c, 2bcc102, 9cf5e34, 79cf29c, 7e79c88, 80b022e, a1bd0cb, c834d47, bb90190, 1e666a6, 84134b7]
revue: docs/reviews/006-07.md
---

## Objectif
La documentation, la version et le CHANGELOG décrivent la revue parallèle ; la suite regroupe les cas de CA-01 à CA-41 et le mode `unique` reproduit l'ancien comportement.

## Périmètre
- Dans : `AGENTS.md` et son modèle (renvoi, sans recopie), READMEs, `.factory.conf`, version suivante libre et CHANGELOG / UPGRADE, tests regroupés dans `run.sh`, non-régression du mode `unique`.
- Hors : tout nouveau comportement (006-01 à 006-06).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, `scripts/criteres-sans-test.sh 006-07` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-04 : CA-32, cas de lecture de texte réécrits et justifiés : `factory/scripts/tests/dashboard.sh`, cas `ca09_changelog` et `ca09_upgrade` de 017-01 (deux lignes `kn_cl_v` et `kn_up_v`) lisaient la section de la version courante (1.36.0) alors qu'ils décrivent la livraison 1.35.0 ; ils lisent `kn_livree=1.35.0`. `suite.sh` : une ligne ajoutée à `d22_fichiers`, aucune retirée.
- 2026-12-04 : décisions en attente de l'utilisateur : noms de clés français conservés (`MODE_REVUE`, six clés `AGENT_*`), recommandation : les garder, la migration vers les noms anglais relève de 020-02 et 020-03 ; les cas d'historique de CA-31 à CA-33 ne s'exécutent qu'avec l'historique Git (avant la fusion).
- 2026-12-04 : verify-clean.sh : TESTS OK, 5861 vérifications, VERIFY OK.
- 2026-12-04 : FIN-ISSUE OK 006-07 84134b7 : 5861 tests, 0 échec, 0 ignoré
