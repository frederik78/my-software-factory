---
id: 029-06
titre: point-de-reprise.sh : point de reprise en lecture seule
prd: docs/prd/029-moins-de-redaction-et-changelog-par-fragments.md
besoin: F-43
statut: À faire
depend_de: [021-07]
criteres: [CA-37, CA-38, CA-39, CA-40, CA-41, CA-42, CS-08, CS-09]
branche: feat/029-06-point-de-reprise
commits: []
revue:
---

## Objectif
`scripts/point-de-reprise.sh` écrit, en lecture seule, l'état du dépôt, les issues à suivre, les dossiers de travail, les suites en cours et la prochaine étape de chaque issue, pour reprendre une session sans rédiger le point à la main.

## Périmètre
- Dans : RG-18 à RG-22 : cinq rubriques et ligne `REPRISE OK`, dossiers de travail, suites (dernière ligne des journaux seulement), prochaine étape par issue, plafonds ; neutralisation des noms hostiles (CS-08) et absence de fuite du corps des journaux (CS-09, pour ce script).
- Hors : `etat-issues.sh --resume` et sa colonne Suite (029-07, qui porte aussi l'absence de fuite du corps des journaux par `--resume`, sous CS-10) ; `brief.sh` (029-04, 029-05) ; écriture du fichier de mémoire de la session (hors besoin).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 029 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca37_…`, `cs08_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN, sur des dépôts jetables (`factory/scripts/tests/point-de-reprise.sh`) ; CA-41 : deux sorties identiques hors date, `git status` et `.factory/` inchangés ; CA-42 : comptes et longueurs mesurés avec leur commande ; `scripts/criteres-sans-test.sh 029-06` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : issue livrée au fragment (RG-25).
- 2026-12-08 : CS-09 vise `point-de-reprise.sh` seul ; l'absence de fuite par `--resume` est portée par CS-10 (029-07).
