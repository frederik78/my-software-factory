---
id: 030-04
titre: Contrôle du code dupliqué dans verify-clean, résultat gardé et fin d'issue
prd: docs/prd/030-relecteurs-liste-blanche-et-code-duplique.md
besoin: F-40
statut: À faire
depend_de: [030-03]
criteres: [CA-10, CA-19, CA-20, CA-21, CS-05, CS-06, CS-07, CS-08, CS-09]
branche: feat/030-04-verification-resultat-garde-code-duplique
commits: []
revue:
---

## Objectif
`scripts/verify-clean.sh` lance le contrôle après un build réussi et échoue s'il dépasse le seuil ; le résultat gardé en tient compte ; `scripts/fin-issue.sh` en hérite ; avec `none` ou sans clé, rien ne change octet pour octet.

## Périmètre
- Dans : RG-17 à RG-19 et la sécurité du contrôle intégré : non-régression sans clé, ordre des lignes, empreinte du résultat gardé, noms de fichiers hostiles, rapport hostile et borné, réglages d'outil du dépôt ignorés, absence d'installation et de réseau, rapport trop gros ou outil qui ne se termine pas.
- Hors : clés, mesure et commande autonome (030-03) ; initialisation, CI, documentation (030-05).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 030 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs06_…`). Outils doublés en tête du `PATH`, jamais jscpd ni PMD réels.

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; comparaison avant / après de CA-10 (sortie, code, fichiers écrits) sur la version précédente ; `scripts/criteres-sans-test.sh 030-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : sujet sensible (CI) : la CI lance `scripts/code-duplique.sh` et non `verify-clean.sh` (Q-08, traité en 030-05) ; décision de l'utilisateur à reconfirmer à la validation.
- 2026-12-08 : sujet sensible (dépendance) : réglages propres à l'outil dans le dépôt ignorés (Q-09, CS-07) ; à reconfirmer à la validation.
- 2026-12-08 : 9 critères, pas de regroupement avec 030-05 (3 critères) : les deux zones de fichiers diffèrent.
