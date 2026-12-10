---
id: 035-05
titre: suite-conteneur.sh, seconde partie , ressources et durée, repli et avis, verdict propagé, nettoyage et interruptions, options de sécurité du conteneur
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: Fait
depend_de: [035-04]
criteres: [CA-14, CA-16, CA-17, CA-18, CS-04]
branche: feat/035-05-suite-conteneur-ressources-repli-verdict
commits: [6594c56, 80b0e39, 58165d1, 1560b64, 1445a61, 98b2841, 8b67452, e4ef562, 1d5e5ba, 7daff61, d1f205c, 6aea807, 8a2a7b7, 36cf313, 920c9e7, 971b3a8, fd6b4a3]
revue: docs/reviews/035-05.md
---

## Objectif
suite-conteneur.sh, seconde partie , ressources et durée, repli et avis, verdict propagé, nettoyage et interruptions, options de sécurité du conteneur.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-05` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-10, décision de l'utilisateur (D-164), à inscrire au PRD 035 à la clôture : message `SUITE ECHEC : code 0 sans ligne de succès` ; repli seulement sans repère de démarrage et avec un code 1 à 127 ; 20 s au plus pour `info`, `image inspect`, `ps`, `rm` ; `--pids-limit 4096` ; copies et conteneurs restés supprimés selon leur propre échéance.
- 2026-12-10 : RG-15 cite « image de la factory sans l'outillage de ce projet », la section 4 « projet autre que la factory » (retenue) ; à corriger au PRD.
- 2026-12-10 : limite : si tout le groupe de processus est tué ou la machine redémarre, le conteneur n'est arrêté qu'au lancement suivant.
- 2026-12-10, à prouver avec 035-07 : format des étiquettes de `ps` sous Docker et Podman réels, repère de démarrage, suffisance de 4096 processus.
- 2026-12-10, correctifs de la revue 1 (1d5e5ba, 7daff61, d1f205c) : section `suite-conteneur.sh` 184 → 195 vérifications ; RED puis GREEN pour les constats 3 et 4 (2 échecs, puis 0) ; 6 mutations toutes tuées.
- 2026-12-10, revue 2 APPROUVÉ, mineurs laissés : constat 7 (le test du processus fils est aveugle sous bash 3.2, correction proposée dans la revue) ; constat 5 (restes non cherchés quand l'image est absente, en-tête à préciser). À traiter avec 035-06.
- 2026-12-10 : FIN-ISSUE OK 035-05 fd6b4a3 : 7352 tests, 0 échec, 0 ignoré
