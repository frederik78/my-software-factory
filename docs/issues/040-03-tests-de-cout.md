---
id: 040-03
titre: Tests de coût à limite large ou en rapport, borne de 120 s, réécriture des PRD 011 et 037
prd: docs/prd/040-tests-sans-faux-echec.md
besoin: F-61
statut: En revue
depend_de: []
criteres: [CA-09, CA-10, CA-17]
branche: feat/040-03-tests-de-cout
commits: []
revue:
---

## Objectif
Les tests de coût C-01 à C-08 ne donnent plus de faux échec quand deux suites tournent, et échouent toujours devant le défaut de coût qu'ils protègent.

## Périmètre
- Dans : C-01 à C-08 (`suite.sh`, `verify-clean.sh`, `statuts.sh` sous `factory/scripts/tests/`) ; règles RG-08 à RG-10 et RG-15 (borne de 120 s pour C-07 et pour le test de 037 CS-04 : s'il existe, il passe à 120 s, sinon il naîtra avec 120 s ; limite de sécurité de ces exécutions strictement supérieure à 120 s) ; vérifier pour C-06 si le titre « 30 s » correspond à une comparaison réelle.
- Dans : relecture complète des fichiers touchés et inventaire complété (RG-12) ; titres qui annoncent une durée disparue ou changée corrigés.
- Dans, réécriture des anciens PRD (PRD 040, section 10) : PRD 011 CS-04 (et sa reprise plus loin dans le document) et PRD 037 CS-04 : borne de 40 s portée à 120 s.
- Hors : toute autre borne écrite dans un PRD sans accord de l'utilisateur (RG-10) ; modification d'un script de la factory (RG-11) ; attentes (040-01, 040-02) ; reste de I-02 et I-03, version, CHANGELOG et preuve réelle (040-04) ; réduire la durée des suites (PRD 038).
- À remonter : si le code juste dépasse 60 s sur un cas à 120 s avec deux suites en cours (RG-15).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 040. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca09_…`, `ca10_…`). Aucune vérification supprimée, ignorée ni relancée jusqu'au succès (RG-13).

## Preuve attendue
Tableau dans « Notes », un cas C-01 à C-08 par ligne : durée ou rapport mesuré sur le code juste seul, sur le code juste avec deux suites, et avec le défaut injecté (copie jetable, jamais commité), avec la commande ; le cas échoue avec le défaut (C-07 : défaut qui dépasse 120 s) ; CA-17 : texte avant / après des PRD 011 et 037 ; `scripts/criteres-sans-test.sh 040-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
