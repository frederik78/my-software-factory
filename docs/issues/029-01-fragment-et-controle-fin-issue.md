---
id: 029-01
titre: Notes de version par fragment : forme et contrôle de fin-issue.sh
prd: docs/prd/029-moins-de-redaction-et-changelog-par-fragments.md
besoin: F-25
statut: À faire
depend_de: [021-07]
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CA-08, CS-01, CS-02]
branche: feat/029-01-fragment-et-controle-fin-issue
commits: []
revue:
---

## Objectif
Une issue qui touche `factory/` dépose sa note de version dans un fragment à son nom ; `fin-issue.sh` vérifie ce fragment et refuse qu'une issue modifie un fichier de version, de sorte que deux branches en parallèle ne se heurtent plus sur le numéro de version.

## Périmètre
- Dans : RG-25 à RG-30 : fragment `docs/changelog/<issue>.md` (forme, niveau), exemption par la ligne `- Fragment : aucun (<raison>)` des Notes, contrôle de la plage par `fin-issue.sh` (fragment absent ou invalide, fichier de version modifié, suffixe `; fragment : …` de la ligne OK), absence de conflit entre deux fragments ; sécurité du contrôle (CS-01, CS-02, RG-01, RG-02).
- Hors : assemblage de la release, `assembler-release.sh` (029-02) ; documentation, gabarit d'issue, prompts, `release-en-attente.sh`, `init-projet.sh` (029-03) ; tout ce qui concerne `brief.sh`, `point-de-reprise.sh` et `--resume` (029-04 à 029-07).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 029 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN, sur des dépôts jetables (`factory/scripts/tests/fin-issue.sh`) ; CA-08 : comparaison octet pour octet de la ligne finale avec celle de la version précédente ; `scripts/criteres-sans-test.sh 029-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : décision de l'utilisateur (PRD 029, Q-04) : 029-01 se livre à l'ancienne (elle écrit encore `factory/VERSION`, `CHANGELOG.md` et `UPGRADE.md` si elle touche `factory/`, sa montée de version n'étant pas encore contrôlée par elle-même) ; toute issue fusionnée après elle passe au fragment ; la session convertit à la main les montées de version en vol et amende le PRD 021.
- 2026-12-08 : dépendance posée sur 021-07 (base de l'issue lue par `relancer-revue.sh`) ; le PRD dit « dépend de 021 », à confirmer à la relecture du découpage.
