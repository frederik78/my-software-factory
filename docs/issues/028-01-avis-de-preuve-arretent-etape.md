---
id: 028-01
titre: Les avis de preuve arrêtent une étape à preuves
prd: docs/prd/028-statuts-issue-preuves-et-en-test.md
besoin: F-47
statut: À faire
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CS-01, CS-02]
branche: feat/028-01-avis-de-preuve-arretent-etape
commits: []
revue:
---

## Objectif
La clôture d'une issue est refusée, sans rien écrire, quand `statuts.sh` signale pour cette issue une preuve manquante ou un fichier de revue mal formé (A03, A04, A05, A16) ; un test du dépôt échoue si l'un de ces avis vise une issue `Fait`.

## Périmètre
- Dans : RG-01 à RG-05 : refus de l'étape à preuves sur les quatre avis bloquants visant l'issue de l'étape, sortie `CONSIGNATION ECHEC : AVIS <code> issue <id> : <texte>` neutralisée et bornée, A16 sans effet sur la mise en revue et le retour en corrections, avis hors périmètre reportés sans arrêt, test du dépôt (RG-04), mise à jour de la skill `deliver` (section « Contrôle des statuts »), du catalogue de `factory/README.md` et d'`AGENTS.md` si une phrase devient fausse. Les critères s'écrivent sur la clôture actuelle.
- Hors : nouveau statut `En test`, table, textes des avis (028-02) ; clôture vers `En test`, étapes `fait` et `suite` (028-03 conserve CA-01 à CA-04 sur la nouvelle clôture, CA-17) ; documentation propre à `En test` (028-05).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 028 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs02_…`).

## Preuve attendue
Un test par critère (dépôts jetables, `statuts.sh` doublé pour les avis qui ne naissent pas d'un état réel), RED constaté puis GREEN ; `scripts/criteres-sans-test.sh 028-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
