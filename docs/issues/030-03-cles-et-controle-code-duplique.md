---
id: 030-03
titre: Clés et commande autonome de contrôle du code dupliqué
prd: docs/prd/030-relecteurs-liste-blanche-et-code-duplique.md
besoin: F-40
statut: À faire
depend_de: [020-01]
criteres: [CA-11, CA-12, CA-13, CA-14, CA-15, CA-16, CA-17, CA-18, CS-04]
branche: feat/030-03-cles-et-controle-code-duplique
commits: []
revue:
---

## Objectif
`scripts/code-duplique.sh` mesure la duplication avec `jscpd` ou `pmd` (ou ne fait rien avec `none`), la compare au seuil réglé par `DUPLICATED_CODE_THRESHOLD` et échoue fermé ; les deux clés sont lues et validées comme les autres clés de la factory.

## Périmètre
- Dans : RG-10 à RG-16 : clé `DUPLICATED_CODE_CHECK` (valeurs `jscpd`, `pmd`, `none`, défaut `none`), clé de seuil, connues de `scripts/config-factory.sh`, verdict, sortie, échec fermé, arguments fixes de l'outil, commande autonome.
- Hors : intégration à `verify-clean.sh` et `fin-issue.sh`, résultat gardé, sécurité de bout en bout du contrôle (030-04) ; initialisation, CI, documentation (030-05) ; F-22 (030-01, 030-02).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 030 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca13_…`, `cs04_…`). Les tests ne lancent jamais jscpd ni PMD : exécutables doublés en tête du `PATH`.

## Preuve attendue
Un test par critère avec outils doublés, RED constaté puis GREEN ; journal du double de `PATH` vide pour CA-15 ; `scripts/criteres-sans-test.sh 030-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : sujet sensible (dépendance et licence) : jscpd et PMD CPD, installés sur le poste et en CI, version épinglée, jamais téléchargés par la factory (Q-05) ; décision de l'utilisateur à reconfirmer à la validation.
- 2026-12-08 : nom, unité (pour cent de lignes), défaut 5 du seuil et durée de 600 s provisoires (Q-06, Q-09) ; à reconfirmer à la validation.
- 2026-12-08 : dépend de 020-01 pour le nom des clés ; 020-02 (lecteurs) est déjà fusionnée dans `develop`.
