---
id: 010-03
titre: Constats récurrents : écriture par la session, documentation, version et non-régression
prd: docs/prd/010-constats-recurrents.md
besoin: F-13
statut: En cours
depend_de: [010-01, 010-02]
criteres: [CA-11, CA-12, CA-13, CA-14, CA-16, CA-17, CA-18, CA-19, CA-20, CS-04]
branche: feat/010-03-ecriture-documentation-version
commits: []
revue: CHANGEMENTS DEMANDÉS (itération 2, docs/reviews/010-03.md)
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
- 2026-11-26 : les « commits de F-13 » de CA-18 et CA-19 sont ceux dont le sujet nomme `010-0x` ; les fichiers de suivi de la session (`docs/issues/`, `docs/reviews/`) sont hors de la liste de RG-16.
- 2026-11-26 (D-78, décision de l'utilisateur) : recueil absent créé à partir du modèle ; version 1.26.0, fusionnée avant 011-03 (1.27.0).
