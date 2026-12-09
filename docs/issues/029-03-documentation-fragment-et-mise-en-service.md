---
id: 029-03
titre: Documentation des fragments et mise en service
prd: docs/prd/029-moins-de-redaction-et-changelog-par-fragments.md
besoin: F-25
statut: À faire
depend_de: [029-02]
criteres: [CA-17, CA-18, CA-19, CA-20, CA-21]
branche: feat/029-03-documentation-fragment-et-mise-en-service
commits: []
revue:
---

## Objectif
Les documents, gabarits et prompts de la factory disent que l'issue dépose un fragment et n'écrit jamais un fichier de version ; le rappel de release signale les fragments en attente ; les projets neufs reçoivent le script et le dossier de fragments.

## Périmètre
- Dans : RG-38 et RG-40 : `AGENTS.md` et son modèle (ligne de commande, règle du fragment, étape 6), gabarit `docs/issues/_template.md` (ligne `Fragment` des Notes), `factory/prompts/developer.md` et briefs du developer, skill `deliver`, `factory/README.md`, `docs/changelog/README.md`, `release-en-attente.sh` (nombre de fragments et version proposée, lecture seule), liens posés par `init-projet.sh` ; la version de cette issue est livrée par un fragment.
- Hors : contrôle de `fin-issue.sh` (029-01) ; assemblage (029-02) ; documentation de `brief.sh`, `point-de-reprise.sh` et `--resume` (029-07).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 029 (section 6). Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca17_…`).

## Preuve attendue
Un test par critère, RED constaté puis GREEN : lecture comparée de `AGENTS.md` et de son modèle (CA-17), recherche des anciennes consignes disparues (CA-18), cas de `release-en-attente.sh` sur dépôt jetable (CA-20), `init-projet.sh` dans un projet neuf (CA-21) ; `scripts/criteres-sans-test.sh 029-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : issue livrée au fragment (RG-40) ; son propre fragment est le premier à être assemblé.
