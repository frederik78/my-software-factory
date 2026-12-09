---
id: 018-04
titre: Contrôle de fusion : documentation, règle --no-verify et version
prd: docs/prd/018-fusion-sans-nouvelle-erreur.md
besoin: F-38
statut: Fait
depend_de: [018-03, 015-01]
criteres: [CA-21, CA-22, CS-05]
branche: feat/018-04-documentation-et-version
commits: [e03396d, ee08442, b685c84, 89dd69a, 54e2062, 60d1a40, 86d60c6, f408f2e, 404bdd6, 05cd7e3, 3c28c2a, 75e7de2, 57ee800]
revue: docs/reviews/018-04.md
---

## Objectif
La documentation dit le contrôle de fusion, ses limites et que `--no-verify` est réservé à l'utilisateur (un refus est remonté sans contournement) ; la version est montée ; l'inventaire des tests de PRD 018 est complet (PRD 018, RG-10, RG-19).

## Périmètre
- Dans : `factory/README.md` (portée, deux hooks, comparaison, messages, limites de RG-11 et RG-20, installation et cas signalés) ; `AGENTS.md` et `factory/templates/AGENTS.md` (commande `scripts/controle-fusion.sh`, règle de RG-10, à l'identique) ; skill `deliver` (refus remonté à l'utilisateur, jamais `--no-verify`) ; garde de texte de la règle (D-85) ; `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` ; inventaire des critères de 018-01 à 018-04 dans `run.sh`.
- Hors : tout comportement de script (018-01 à 018-03).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca21_…`, `cs05_…`). Texte du PRD :
- **CA-21** Given le dépôt livré, When on lit `factory/README.md`, `AGENTS.md`, `factory/templates/AGENTS.md`, la skill `deliver`, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then ils contiennent ce que RG-19 décrit (dont les limites de RG-11 et de RG-20 et la règle de RG-10), la ligne de commande est identique dans `AGENTS.md` et son modèle, et la version suit celle de `develop` avant la livraison.
- **CA-22** Given `run.sh`, When on le lance, Then CA-01 à CA-21 et CS-01 à CS-07 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour les issues 018-01 à 018-04, et la suite ne modifie aucun fichier du dépôt de travail (`git status --porcelain` identique avant et après) ni le dossier de hooks de ce dépôt.
- **CS-05** Given le dépôt livré, When on lit `AGENTS.md`, son modèle et la skill `deliver`, Then la règle « `--no-verify` réservé à l'utilisateur, un refus est remonté sans contournement » y figure à l'identique (garde de texte, D-85), et la mutation qui la retire ou remplace « jamais » par « si nécessaire » fait échouer la garde.

## Preuve attendue
Gardes de texte RED avant (lignes absentes) puis GREEN ; mutations appliquées sur copie, jamais au dépôt, et rejetées ; `git status --porcelain` identique avant et après la suite ; `scripts/criteres-sans-test.sh 018-04` répond OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Ordre imposé (zone `AGENTS.md`, son modèle et skill `deliver`) : 015-01, puis 018-04, puis 019-03 ; elles ne partent jamais en même temps.
- 2026-12-03 : D-148 : la limite écrite de RG-20 (documentation de cette issue) liste les contournements de `--no-verify` que les quatre règles ne couvrent pas : option abrégée (`--no-ver`), option groupée (`-an`), `git -c core.hooksPath=…`, `git config core.hooksPath`, `chmod -x` ou suppression du hook ; aucune règle de permission en plus. Le hook refuse aussi quand `develop` n'a pas `controle-fusion.sh` (RG-08 amendé) : à documenter.
- 2026-12-03 : 013-06 a aligné sur D-86 la règle 4, l'étape 6 (clôture), le noyau du skill deliver et le README, mais pas les trois passages qui disent encore qu'une branche `docs/…` n'est pas fusionnée sans demande de l'utilisateur : étape 6 d'`AGENTS.md` et de son modèle, règle 3 du noyau du skill `deliver`, commentaire de `BESOIN_FAIT_AUTO` (modèle `.factory.conf`) ; D-86 dit « une branche `docs/…` : dès sa relecture ». À aligner dans cette issue (textes figés par des tests : mettre à jour le texte et le test ensemble, sans ouvrir de droit de plus que D-86). Marge du noyau du skill : 26 octets sous le plafond de ca15, tout texte nouveau va dans une annexe.
- 2026-12-09 : version courante passée à 1.37.0 : les 10 cas `ca29_…` de l'issue 006-07 (`doc-revue-parallele.sh`) prenaient `factory/VERSION` pour la version qui a livré le PRD 006 ; correctif identique à celui de 008-03 (commit 6461a4b : version fixée en constante 1.36.0, version courante au moins égale, entrée avant 1.35.0 exigée), même texte pour éviter un conflit à la fusion.
- 2026-12-09 : FIN-ISSUE OK 018-04 57ee800 : 6172 tests, 0 échec, 0 ignoré
