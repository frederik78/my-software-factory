---
id: 034-01
titre: Validateur, rapport de relecteur
prd: docs/prd/034-rapports-lisibles-par-machine.md
besoin: F-53
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CS-01, CS-02, CS-03, CS-05]
branche: feat/034-01-validateur-rapport-relecteur
commits: [e5a0c01, 651fd3a, b3f310f, 2831e09, 9566700, 8ad84a7, 6f11924, d98467f, bd84e1f, 8dc64f1, 956c934, 0764160, 56cbc1a, 91f61bc]
revue: docs/reviews/034-01.md
---

## Objectif
`scripts/valider-rapport.sh relecteur <fichier>` vérifie le bloc lisible par machine d'un rapport de relecteur (délimiteurs, genres, lignes VERDICT et CONSTAT, caractères, chemins) et refuse tout rapport mal formé ou sans bloc, sans jamais évaluer une ligne ni recopier le rapport.

## Périmètre
- Dans : le validateur pour le rôle `relecteur` : RG-01 à RG-06, RG-10, RG-11 ; rapport sans bloc (B01), bloc cité, une seule occurrence, caractères interdits, chemin de CONSTAT lu comme une chaîne ; tests dans `factory/scripts/tests/valider-rapport.sh`, lien sous `scripts/`.
- Hors : rôle `developer`, bornes de taille, codes et messages complets, avis V01 et `--depot` (034-02) ; lecture du bloc par `consigner.sh` (034-03) ; prompts, documentation, version (034-04).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 034. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs02_…`).

## Preuve attendue
Un test par critère, RED constaté (script absent, code 127) puis GREEN ; `scripts/criteres-sans-test.sh 034-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-10, revue 2 APPROUVÉ, mineurs non corrigés : la première ligne du rapport est plus stricte que `lib-verdict.sh` (aucun faux APPROUVÉ, à trancher) ; branche `-*) usage` redondante ; commentaire d'ordre des lignes du bloc à corriger ; un rapport passé par lien symbolique est lu.
- 2026-12-10, à rattacher à 034-02 (CA-10) : signaler B12 même s'il y a d'autres erreurs ; comparer les messages par égalité exacte. Une partie du périmètre de 034-02 (bornes, avis V01, usage 64) est déjà livrée ici.
- 2026-12-10 : mutations de la revue 2 non exécutées (commande refusée par les permissions, non contournée).
- 2026-12-10 : FIN-ISSUE OK 034-01 91f61bc : 7511 tests, 0 échec, 0 ignoré
