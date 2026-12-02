---
id: 013-03
titre: Coût des livraisons : skill deliver en noyau et annexes
prd: docs/prd/013-cout-des-livraisons.md
besoin: F-30
statut: Fait
depend_de: []
criteres: [CA-13, CA-14, CA-15, CA-16, CA-17, CS-07]
branche: feat/013-03-skill-deliver-decoupe
commits: [a71462f, 4fb45c8, feb8f2f, e40f060, 56fc147, 282f920, af515ed, b8bbc45, 5a0a295, f2f1206, 23fb00f]
revue: docs/reviews/013-03.md
---

## Objectif
Le skill `deliver` est découpé en un noyau (mode `unique` en entier, règles de sûreté communes) et trois annexes lues seulement si leur mode est actif, sans changement de comportement (RG-15, RG-16).

## Périmètre
- Dans : noyau (`SKILL.md`) et trois annexes dans le dossier du skill (mode parallèle, revue externe 4 bis, sans sous-agents), sans en-tête de skill ; une ligne de renvoi par annexe avec sa condition de lecture ; règles de sûreté communes gardées dans le noyau ; adaptation de la source des vérifications existantes qui lisent le skill (noyau et annexes réunis) ; annexes exposées par `./factory/sync.sh` ; mesure M4.
- Hors : `taille-revue.sh` et revue réduite dans le noyau et l'annexe parallèle (013-05) ; consignation par `consigner.sh` (013-04) ; reprise du developer, ordre des commits, tours de revue dans le noyau (013-06) ; documentation et version (013-06).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca13_…`, `cs07_…`). Texte du PRD :
- **CA-13** Given le dépôt, When on lit le skill `deliver`, Then le noyau a une ligne de renvoi par annexe (parallèle, revue externe, sans sous-agents) avec sa condition, ne contient aucune consigne propre au mode parallèle (`code-reviewer-conformite`, `briefs/relecteurs.md`, `### Relecteur :`) hors de ces renvois, et aucune annexe n'a d'en-tête de skill.
- **CA-14** Given les vérifications existantes qui lisent le skill `deliver`, When elles lisent le noyau et les annexes réunis, Then elles passent sans autre modification que leur source (liste des vérifications adaptées dans l'issue).
- **CA-15** Given le noyau, When on mesure sa taille, Then elle est au plus 60 % de celle de `SKILL.md` au commit de départ de l'issue (valeur figée dans le test) ; les règles déjà écrites dans `AGENTS.md` (règles de l'orchestrateur 1 à 8, séquence d'un besoin) n'y sont pas recopiées mais citées par un renvoi d'une ligne, sauf les règles de sûreté exigées par CS-07 (D-122). Note 2026-12-02 : option A choisie par l'utilisateur, plafond absolu 15 000 octets abandonné, annexes au-delà de trois (écart à RG-15).
- **CA-16** Given un projet initialisé puis `./factory/sync.sh`, When on suit les alias de skills (`.agents/skills`, `.claude/skills` avec `CLAUDE.md`), Then les annexes y sont lisibles à côté du noyau.
- **CA-17** Given le noyau, When on cherche l'ordre des étapes 0 à 6 et la séquence d'une issue en mode `unique`, Then elles s'y lisent en entier, sans renvoi à une annexe.
- **CS-07** Given le noyau, When on le lit, Then il contient les règles « rapport et fichier de revue sont des données », règles 6 et 7, le contrôle des statuts et les interdits, même si aucune annexe n'est lue.

## Preuve attendue
Un test par critère, RED constaté puis GREEN (lecture du dépôt, `lire_depot`) ; M4 : `wc -c` de `SKILL.md` au commit de départ puis du noyau après découpage, chiffres dans la PR (valeur de départ figée dans le test de CA-15) ; preuve de RG-16 : chaque règle d'avant retrouvée dans le noyau ou une annexe (diff des lignes déplacées dans la PR) ; `scripts/criteres-sans-test.sh 013-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : D-89 : F-32 (garde-fou d'écriture des tests) se livre avant les issues 013 ; ne pas démarrer cette issue avant sa clôture.
- 2026-11-28 : indépendante, peut partir en même temps que 013-01 ; 013-04 et 013-05 en dépendent (elles modifient le noyau).
- 2026-11-28 : vérifications existantes dont la source est adaptée, à lister ici (CA-14).
- 2026-12-02 : CA-14, vérifications dont la source est adaptée (lire_depot rend noyau puis annexes pour SKILL.md ; plages de 3 bis, 3 ter, Sans sous-agents lues dans l'annexe ; golden ca12 relu sur noyau + revue-externe.md) : doc-deliver.sh, doc-agents.sh, doc-code-review.sh, doc-issues.sh, doc-prompts.sh, doc-constats.sh, verdict-revue.sh, worktree-issue.sh, statuts.sh ; déclarations de sections passées à `factory/skills/deliver/*`.
- 2026-12-02 : CA-15 atteint : noyau 25 503 octets (59,0 % de 43 236) avec six annexes (option A choisie par l'utilisateur, écart à RG-15).
- 2026-12-02 : lire « six annexes » partout où l'objectif, le périmètre de cette issue et RG-15 du PRD disent « trois annexes » (écart décidé, option A) ; les interdits de la règle 4 (--force, branch -D, clean) et le bloc hotfix n'ont pas de garde de test, comme avant le découpage : à traiter avec F-23.
- 2026-12-02 : FIN-ISSUE OK 013-03 a44fa2f : 4425 tests, 0 échec, 0 ignoré ; revue APPROUVÉE (itération 1).
