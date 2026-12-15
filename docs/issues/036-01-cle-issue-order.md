---
id: 036-01
titre: Clé ISSUE_ORDER , lecture, validation, refus sans la valeur, option --issue-order
prd: docs/prd/036-ordre-prochaine-issue.md
besoin: F-44
statut: À faire
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CS-01, CS-02, CS-04]
branche: feat/036-01-cle-issue-order
commits: []
revue:
---

## Objectif
La clé `ISSUE_ORDER` se règle et se lit comme les autres clés (`scripts/config-factory.sh --issue-order`) ; une valeur invalide ou hostile est refusée en entier (code 64, sans la recopier), y compris par `scripts/etat-issues.sh --prochaine`.

## Périmètre
- Dans : RG-01 à RG-06 du PRD 036 : clé, ordre de priorité des niveaux, validation en liste blanche, PRD existants sans suivre de lien symbolique, ligne de refus, affichage et option de `config-factory.sh`, refus par `--prochaine`, refus de CS-01 et CS-02 par le dashboard (code 64, aucune page).
- Hors : le nouvel ordre de choix et le reste du dashboard (036-02) ; `.factory.conf`, son modèle, la documentation et la version (036-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 036. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN (avant : option `--issue-order` inconnue et valeur hostile sans effet ; après : valeur rendue ou code 64) ; `scripts/criteres-sans-test.sh 036-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-11 : PRD 036 et découpage validés par l'utilisateur. Zone partagée (bibliothèque de configuration) : ne pas démarrer en même temps qu'un besoin qui la modifie (PRD 036, section 9).
