---
id: 035-04
titre: suite-conteneur.sh, première partie , image et construire, copie du commit, moteur Docker ou Podman (faux moteurs), secrets et noms
prd: docs/prd/035-independance-os-et-suites-en-conteneur.md
besoin: F-55
statut: Fait
depend_de: [035-03, 035-01]
criteres: [CA-13, CA-15, CA-34, CS-05]
branche: feat/035-04-suite-conteneur-image-copie-moteur
commits: [df1ab9c, 7e00a39, 8f3dcb8, ddd11c9, 72bc76d, 0427850, 13fb80e, 0311d98, b34c410, 35da57e, 995de60, 3e93666, efaf3c0, e4a2557, 508f2b1, 9160c3c, 9cbc762, 9146638, 388800b, 6f9359e]
revue: docs/reviews/035-04.md
---

## Objectif
suite-conteneur.sh, première partie , image et construire, copie du commit, moteur Docker ou Podman (faux moteurs), secrets et noms.

## Périmètre
- Dans : les règles de gestion et critères listés dans l'en-tête, tels que décrits dans le découpage du PRD 035 (section 9).
- Hors : ce que portent les autres issues du PRD 035.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 035. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 035-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).

- 2026-12-10 : décision de l'utilisateur : le conteneur reçoit les variables de proxy vides (`--env NOM=`) pour neutraliser `~/.docker/config.json` ; écart de lettre avec RG-12 et CS-05 (« seule FACTORY_EN_CONTENEUR=1 »), PRD à ajuster à la clôture du besoin. `construire` peut employer les proxys de la machine. Preuve sous un vrai moteur : 035-07.
- 2026-12-10 : décision de l'utilisateur : la copie reçoit les étiquettes `vX.Y.Z` (et les commits qu'elles atteignent), aucune autre étiquette ni branche.
- 2026-12-10 : choix du developer : copie en HEAD détaché sans branche ; noms de branche de CS-05 écrits avec `${IFS}` (Git refuse l'espace) ; suite en lien symbolique refusée ; image `factory-suite:local` ; liste d'outils de RG-10 non réduite.
- 2026-12-10 : reste à 035-05 : `--rm`, `--cap-drop ALL`, `no-new-privileges`, `--pids-limit`, `--cpus`, `--memory`, durée maximale, repli complet.
- 2026-12-10 : premier `fin-issue.sh` rouge (2 sur 7170) : script absent de `factory/README.md`, corrigé (9146638). Mineurs non corrigés : commentaire de `suite-conteneur.sh` sur les références créées par `fetch` ; refus « liste des étiquettes illisible » sans test ; répartition par groupe des scripts du guide décalée d'un (antérieure, à voir en 035-08).
- 2026-12-10 : FIN-ISSUE OK 035-04 6f9359e : 7170 tests, 0 échec, 0 ignoré
- 2026-12-10 : après la clôture, la suite sous Linux (conteneur, D-160) échoue sur 1 vérification sur 7198 (`ca13_repli`, locale `fr_FR.UTF-8` absente) ; corrigé en test seul (1bf7ceb), relu et APPROUVÉ par le code-reviewer (non consigné dans le fichier de revue : `consigner.sh revue` refuse une issue `Fait`) ; suite Docker et `fin-issue.sh` relancés avant la fusion.
