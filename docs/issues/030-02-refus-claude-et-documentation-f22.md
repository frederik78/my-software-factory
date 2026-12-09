---
id: 030-02
titre: Refus de claude par Bash dans les rôles de revue et documentation de F-22
prd: docs/prd/030-relecteurs-liste-blanche-et-code-duplique.md
besoin: F-22
statut: À faire
depend_de: [030-01]
criteres: [CA-08, CA-09, CS-03]
branche: feat/030-02-refus-claude-et-documentation-f22
commits: []
revue:
---

## Objectif
L'enveloppe de chacun des quatre rôles de revue déclare le refus d'un `Bash` qui lance `claude`, et la documentation dit la liste blanche, ce refus et sa limite (un `Bash` peut encore écrire).

## Périmètre
- Dans : RG-07 à RG-09 et la partie F-22 de RG-22 : champ de refus de l'enveloppe (nom confirmé dans la documentation de l'outil hôte avant tout code), motifs retenus, fichier de référence des enveloppes (`golden/`) mis à jour par une ligne justifiée, `factory/README.md`, en-têtes de `roles.conf` et de `sync-claude.sh`, `factory/CHANGELOG.md`, `factory/UPGRADE.md`, `factory/VERSION` ; preuve manuelle de CS-03.
- Hors : liste blanche et son refus (030-01) ; texte de D-76 et PRD 006 (amendés par la session, non modifiés ici) ; documentation de F-40 (030-05).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 030 (sections 6 et 7). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca08_…`, `cs03_…`). CS-03 n'est pas testable par script : sa preuve est manuelle (RG-09).

## Preuve attendue
Tests de CA-08 et CA-09 (enveloppes lues, tests documentaires comme les cas `doc-*`), RED puis GREEN ; pour CS-03, capture ou sortie d'une session où un relecteur tente `claude -p …` et se voit refuser, avec ce qui n'est pas prouvé (lancement hors motif) ; `scripts/criteres-sans-test.sh 030-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : sujet sensible (autorisation des agents) : déclaration dans l'enveloppe, sans toucher `settings.json` (Q-03), motifs de Q-04 ; décision de l'utilisateur à reconfirmer à la validation.
- 2026-12-08 : le nom du champ (`disallowedTools` en lecture retenue) n'est pas vérifié par le rédacteur du PRD : à confirmer dans la documentation de l'outil hôte avant d'écrire du code.
