---
id: 006-09
titre: Prompt code-reviewer autonome et filtre élargi des rôles de revue
prd: docs/prd/006-revue-parallele.md
besoin: F-02
statut: Fait
depend_de: [006-08]
criteres: [CA-12, CA-47, CA-51, CS-13]
branche: refactor/006-09-code-reviewer-autonome-et-filtre-revue
commits: [293dde1, f74a663, 2241a2e, 9af6aec, 5f0a604, ad50db3, 16f4f20, 0a851c1, 73aacdb]
revue: APPROUVÉ (itération 2, docs/reviews/006-09.md)
---

## Objectif
Le prompt du mode `unique` (`factory/prompts/code-reviewer.md`) se suffit à lui-même : il reprend les consignes de RG-38 (D-69) sans changer son format ni le fichier de revue du mode `unique`. Le filtre des rôles de revue retire aussi `Agent` et `Task`, et s'applique à `code-reviewer` (D-70).

## Périmètre
- Dans : `factory/prompts/code-reviewer.md`, filtre de `factory/sync-claude.sh`, tests dans `factory/scripts/tests/run.sh` (dont le remplacement des empreintes figées de `code-reviewer.md` de CA-10 et CA-12).
- Hors : documentation, version, CHANGELOG (006-07) ; prompts des trois relecteurs.

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, fichier de revue du mode `unique` identique octet pour octet, `scripts/criteres-sans-test.sh 006-09` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-25 : cas de lecture de texte réécrits (CA-32) : les empreintes figées de `code-reviewer.md` (`ca10_prompt_code_reviewer_est_inchange…` de 006-02, `ca12_prompt_code_reviewer_est_inchange…` de 006-03, empreinte du corps dans `ca44_…corps_du_prompt_inchange…` de 006-08, `ca09_prompt_code_reviewer_n_a_aucune_ligne_modifiee…` de 010-02) sont remplacées par un contrôle de lignes gardées : chaque ligne de la version d'avant D-69 (`factory/scripts/tests/golden/code-reviewer-avant-d69.md`, figée par l'empreinte `eb5951…` d'avant) reste à l'identique et dans l'ordre ; D-69 n'ajoute donc que des lignes (aucune ligne « complétée », plus strict que RG-38).
- 2026-11-25 : CA-09 de PRD 010 (`ca09_` de 010-02 : « les commits du besoin F-13 ne modifient pas `code-reviewer.md` ») était vérifié par l'empreinte de l'état courant ; il devient le contrôle de lignes gardées, qui reste vrai pour F-13 et laisse passer les ajouts de D-69.
- 2026-11-25 : message de refus d'un rôle de revue sans outil restant : « outils invalides pour un rôle de revue (aucun outil hors Write, Edit, MultiEdit, NotebookEdit, Agent et Task). » (texte non fixé par le PRD) ; le cas `cs02_roles_conf_relecteur_sans_autre_outil_que_l_ecriture_64_rien_ecrit` de 006-08 suit ce message.
- 2026-11-25 : `Agent` et `Task` comparés au nom entier : `TaskList`, `Agents`, `mcp__x__Task` restent (cas `ca47_code_reviewer_garde_les_outils_dont_le_nom_contient_seulement_agent_ou_task`).
- 2026-11-25 (itération 2, D-76) : la ligne « Conclus par la ligne `VERDICT:` et la section `## Verdict`, de même valeur. » de `code-reviewer.md` devient « La section `## Verdict` reprend la valeur de la première ligne `VERDICT:`. » (début de ligne gardé) ; le contrôle des lignes gardées (`cr_lignes_gardees`) exclut cette seule ligne de la référence ; cas de lecture de texte réécrit (CA-32) : `ca12_code_reviewer_derniere_phrase_alignee` (PRD 001, RG-17) lisait l'ancienne phrase, il lit la phrase corrigée.
- 2026-11-25 (itération 2) : les deux cas `ca44_code-reviewer_…` (empreinte de la référence, corps sans ligne modifiée) deviennent `ca51_…` (CA-44 précisé par D-76 : ce corps relève de CA-51).
- FIN-ISSUE OK 006-09 4aff7d9 : 3306 tests, 0 échec, 0 ignoré
