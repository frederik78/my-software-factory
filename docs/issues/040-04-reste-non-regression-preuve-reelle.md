---
id: 040-04
titre: Reste des attentes et pauses fixes, non-régression, version et preuve réelle à deux suites
prd: docs/prd/040-tests-sans-faux-echec.md
besoin: F-61
statut: En cours
depend_de: [040-01, 040-02, 040-03]
criteres: [CA-11, CA-12, CA-13, CA-14, CS-03]
branche: feat/040-04-reste-non-regression-preuve-reelle
commits: []
revue:
---

## Objectif
Plus aucune vérification de la suite ne suppose un état au bout d'une durée choisie, rien n'est perdu par rapport à avant, et deux suites en même temps finissent OK sur la machine comme en conteneur.

## Périmètre
- Dans : reste de I-02 et I-03 (dont `consigner.sh`, `controle-fusion.sh` et `dashboard.sh` sous `factory/scripts/tests/`) ; liste de toutes les entrées de 1.3 et de celles ajoutées par RG-12, corrigées ou gardées avec leur raison ; comparaison avant / après de la suite (l'« avant » est `develop` sans aucune issue 040) ; `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` (RG-14).
- Dans : preuve réelle, faite une fois : deux suites en conteneur de cibles différentes puis un `fin-issue.sh` réel en conteneur (preuve attendue par CA-26 du PRD 035) ; deux suites complètes en même temps directement sur macOS.
- Dans : contrôle de la liste des fichiers modifiés sur l'ensemble du besoin (040-01 à 040-04) (CS-03).
- Hors : modification d'un script de la factory sans accord de l'utilisateur sur preuve (RG-11) ; dépendance ajoutée ; alignement de la règle « jamais deux suites » dans `AGENTS.md` et la skill `deliver` (035-08) ; réduction de la durée des suites (PRD 038) ; réécritures d'anciens PRD (040-01 à 040-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 040. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca11_…`, `cs03_…`). Aucune vérification supprimée, ignorée ni relancée jusqu'au succès (RG-13).

## Preuve attendue
CA-11 : inventaire dans « Notes » et attente expirée qui fait échouer à cet endroit ; CA-12 : identifiants couverts, nombre de vérifications et cas sautés, avant / après ; CA-13 et CA-14 : commandes, verdicts, durées de chaque suite, aucun conteneur ni copie restant, sans relance ni exclusion ; CS-03 : sortie de la liste des fichiers modifiés ; `scripts/criteres-sans-test.sh 040-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
