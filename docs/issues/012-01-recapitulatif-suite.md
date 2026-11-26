---
id: 012-01
titre: Échecs identifiables : récapitulatif de la suite
prd: docs/prd/012-echecs-identifiables.md
besoin: F-17
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CS-01]
branche: feat/012-01-recapitulatif-suite
commits: [d9e2e73, 8d3c75b, c74f342, 64d4277, f88bfad]
revue: APPROUVÉ (itération 2, docs/reviews/012-01.md)
---

## Objectif
Récapitulatif des tests en échec à la fin de la suite de la factory, neutralisé ; sortie inchangée sans échec.

## Périmètre
- Dans : Récapitulatif des tests en échec à la fin de la suite de la factory, neutralisé ; sortie inchangée sans échec.
- Hors : les autres issues du PRD 012 (voir le découpage de sa section 9).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, `scripts/criteres-sans-test.sh 012-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-26 : une raison vide après neutralisation (par exemple faite seulement de caractères de contrôle) donne aussi « (raison non précisée) » : le PRD (RG-02) ne fixe que la raison vide ; choix le plus sûr, aucune ligne ne finit par « : ».
- 2026-11-26 : seam des tests : suite factice construite à partir de run.sh lui-même (en-tête jusqu'à « # Vérifications de documentation sur ce dépôt », cas factices, fin à partir de la ligne « # Fin de la suite : »), lancée dans un projet jetable sans FACTORY_TESTS_EN_COURS hérité ; aucun test existant modifié.
- 2026-11-26 : D-80 : RG-02 fixe désormais la raison vide une fois neutralisée et la raison faite seulement d'espaces une fois neutralisée (« (raison non précisée) ») ; CS-01 amendé en conséquence (second échec à raison faite de blancs et de BEL). Critères de l'issue inchangés ; les caractères C1 et la neutralisation des lignes « ECHEC » au fil de l'eau relèvent de 012-02.
- 2026-11-26 (itération 2) : la note sur la suite factice disait « aucun test existant modifié » ; le test de CS-01 a depuis été étendu pour D-80 (raison faite seulement de blancs ou de BEL).
- FIN-ISSUE OK 012-01 6c98749 : 3313 tests, 0 échec, 0 ignoré
