---
id: 030-01
titre: Liste blanche des outils d'un rôle de revue
prd: docs/prd/030-relecteurs-liste-blanche-et-code-duplique.md
besoin: F-22
statut: À faire
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CS-01, CS-02]
branche: feat/030-01-liste-blanche-outils-revue
commits: []
revue:
---

## Objectif
Un rôle de revue ne peut déclarer dans `roles.conf` que `Read`, `Glob`, `Grep`, `Bash` et l'outil de suivi ; tout autre outil est refusé (code 64, ligne citée, valeur non recopiée) au lieu d'être retiré en silence, sans rien écrire.

## Périmètre
- Dans : RG-01 à RG-06 : liste blanche définie une seule fois, refus et message de RG-02, ordre des contrôles, rôles non concernés inchangés, outil de suivi présent une seule fois, aucune clé de configuration ; validation de toute la table avant la première écriture.
- Hors : refus de `claude` par `Bash` et documentation de F-22 (030-02) ; F-40 (030-03 à 030-05).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 030 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca02_…`, `cs01_…`).

## Preuve attendue
Un test par critère dans le fichier de tests de `sync-claude.sh`, RED constaté puis GREEN ; liste de `.claude/agents` identique avant et après un refus (CA-02, CS-02) ; `scripts/criteres-sans-test.sh 030-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : sujet sensible (autorisation des agents) : liste blanche fixe, casse exacte, refus plutôt que retrait (Q-01, Q-02) ; décision de l'utilisateur à reconfirmer à la validation.
- 2026-12-08 : changement de comportement livré (`Read, Glob, Grep, Bash, Write` devient refusé, CA-07) ; l'entrée d'`UPGRADE.md` et la version sont dans 030-02.
