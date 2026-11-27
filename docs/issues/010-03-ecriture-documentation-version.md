---
id: 010-03
titre: Constats récurrents : écriture par la session, documentation, version et non-régression
prd: docs/prd/010-constats-recurrents.md
besoin: F-13
statut: Fait
depend_de: [010-01, 010-02]
criteres: [CA-11, CA-12, CA-13, CA-14, CA-16, CA-17, CA-18, CA-19, CA-20, CS-04]
branche: feat/010-03-ecriture-documentation-version
commits: [292529e, 59e1dd2, caee494, d9e8878, 51f667f, 4e6c01f, 1b90a03, fc3fcf5, b7ae9b9, 3206422, eab5739, 08d96ab, dc6f327, 1325a76, 76c94af, f0dc532, 8900cb1, 26fea15, 4caf386, 8e7d6ed, 886c1ee, f6c43a5, 44e5d09, ae79381, 47aa10b, e064b73, bff95e4, 757c35f, 7f35bde, 37fc95f]
revue: APPROUVÉ (itération 5, docs/reviews/010-03.md)
---

## Objectif
Écriture par la session à la clôture (critère de récurrence, doublons, borne, neutralisation), documentation, version, non-régression, tests regroupés.

## Périmètre
- Dans : Écriture par la session à la clôture (critère de récurrence, doublons, borne, neutralisation), documentation, version, non-régression, tests regroupés.
- Hors : les autres issues du PRD 010 (voir le découpage de sa section 9).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, `scripts/criteres-sans-test.sh 010-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-26 (livraison) : cas existant réécrit et déclaré dans le test : `ca20_factory/UPGRADE.md : la section 1.25.0 est la première des sections de version` (PRD 005) devient « la section 1.25.0 n'est précédée que de sections de versions plus récentes », la section 1.26.0 la précédant désormais.
- 2026-11-26 : les « commits de F-13 » de CA-18 et CA-19 sont ceux dont le sujet nomme `010-0x` ; les fichiers de suivi de la session (`docs/issues/`, `docs/reviews/`, et `backlog.md` depuis D-83) sont hors de la liste de RG-16.
- 2026-11-26 (D-78, décision de l'utilisateur) : recueil absent créé à partir du modèle ; version 1.26.0, fusionnée avant 011-03 (1.27.0).
- FIN-ISSUE OK 010-03 5f0cee1 : 3477 tests, 0 échec, 0 ignoré
