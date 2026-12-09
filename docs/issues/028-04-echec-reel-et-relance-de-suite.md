---
id: 028-04
titre: Échec réel et relance d'un test instable
prd: docs/prd/028-statuts-issue-preuves-et-en-test.md
besoin: F-51
statut: À faire
depend_de: [028-03]
criteres: [CA-22, CA-23, CA-24, CA-25, CS-05]
branche: feat/028-04-echec-reel-et-relance-de-suite
commits: []
revue:
---

## Objectif
Une issue `En test` dont la suite échoue pour une raison réelle repasse `En cours` sans toucher à la revue ; un test instable est consigné par une relance, une seule par commit, sans consommer d'itération de revue.

## Périmètre
- Dans : RG-22 à RG-24 : étape `suite <issue> echec <motif>` (de `En test` vers `En cours`, ligne de motif, fichier de revue intact), étape `suite <issue> relance <test>` (statut inchangé, ligne de relance, une par commit de tête), numérotation des itérations de revue inchangée, garde (erreur de `statuts.sh` visant l'issue ou son besoin : tout remis à l'identique), texte écrit neutralisé et borné, journal forgé sans effet sur `fait`.
- Hors : clôture vers `En test` et étape `fait` (028-03) ; table et contrôles (028-02) ; règle de relance dans la skill `deliver` et le reste de la documentation (028-05).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 028 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca22_…`, `cs05_…`).

## Preuve attendue
Un test par critère (dépôts jetables, journal de suite simulé), RED constaté puis GREEN ; octets du fichier de revue comparés avant / après pour CA-22 ; `scripts/criteres-sans-test.sh 028-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
