---
id: 040-01
titre: Attentes de lancer-suite.sh sans durée serrée, test du KILL fiabilisé, réécriture des PRD 021 et 033
prd: docs/prd/040-tests-sans-faux-echec.md
besoin: F-61
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-15, CS-01]
branche: feat/040-01-attentes-lancer-suite
commits: [a42d9d4, 1270728, adb60be, adac0b5, 0eaa2e3, 220b99c, a4479f9]
revue: docs/reviews/040-01.md
---

## Objectif
Les tests de `lancer-suite.sh` concluent sur l'ordre des événements et non sur une durée : ils ne donnent plus de faux échec quand la machine est chargée, et ils échouent encore quand on casse ce qu'ils protègent.

## Périmètre
- Dans : tests et doubles de `lancer-suite.sh` sous `factory/scripts/tests/` : T-01 à T-03, le test intermittent `ca21` de la suite tuée par `KILL` (PRD, 1.4), I-01, les attentes bornées (I-02) et pauses fixes (I-03) de ce fichier ; règles RG-01 à RG-06 ; garde sur le numéro de processus avant tout signal (CS-01).
- Dans : relecture complète des fichiers touchés et inventaire complété (RG-12) ; titres qui annoncent une durée disparue corrigés.
- Dans, réécriture des anciens PRD (PRD 040, section 10) : PRD 021 (RG-10, CA-01 à CA-03) et PRD 033 (RG-06, CA-07) : durées remplacées par « sans attendre la fin de la suite » (CA-03 du PRD 021 : « de la suite en cours »), suite factice « qui attend un feu vert », limite de sécurité d'au moins 120 s ; 033 CA-07 n'exige plus que le cas CA-02 du PRD 021 passe sans modification.
- Hors : modification de `lancer-suite.sh` ou d'un autre script (RG-11 : un défaut établi, dont H1 ou H4, est d'abord remonté à l'utilisateur avec la preuve) ; `suite-conteneur.sh`, hook et dashboard (040-02) ; coûts (040-03) ; version, CHANGELOG et preuve réelle (040-04).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 040. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`). Aucune vérification supprimée, ignorée ni relancée jusqu'au succès (RG-13).

## Preuve attendue
Pour chaque test modifié : réussite sur le code juste (`--section`) ; T-01 à T-03, un retard injecté plus long que l'ancienne limite fait échouer le test sur `develop` et le laisse réussir après (si non injectable, le dire) ; défaut injecté de chaque critère (copie jetable, jamais commité) qui fait échouer le test ; CA-15 : extraits avant / après des PRD 021 et 033 ; `scripts/criteres-sans-test.sh 040-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-15 : FIN-ISSUE OK 040-01 a4479f9 : 7920 tests, 0 échec, 0 ignoré ; suite en conteneur
