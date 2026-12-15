---
id: 021-07
titre: Procédures de deliver en scripts : bit exécutable dans fin-issue.sh et relancer-revue.sh
prd: docs/prd/021-procedures-deliver-en-scripts.md
besoin: F-42
statut: Fait
depend_de: [013-06]
criteres: [CA-27, CA-28, CA-29, CA-30, CA-31, CA-32, CA-33, CA-34, CS-10, CS-11]
criteres_justification: le contrôle du bit exécutable et relancer-revue.sh se testent sur les mêmes dépôts jetables et partagent leur documentation ; 10 critères, à la limite indicative
branche: feat/021-07-bit-executable-et-relancer-revue
commits: [cad06d2, 6a3e426, bd37196, 1023c82, d3d4bb7, 07f645c, 46e03cd, 4091e2f, 34c8671, 82f3fdf, 9c4db87, c1626aa, 86aa1c6, 2a0f2d8, 3b748b3, 94ed273, a05e7c4, 766a931, 70a8e6f, f2ea2de, 5fe2c04, 315378a, b6f2bc4, ecd81ee, da62708, d5a2c1d, 46846b9, 4ce4fa8, ac056ee, 3f23616, b5b93bd, 4104ad7, d961700, 1e08e8b, 175136f, f054319, 50af156, 9ee45b9]
revue: docs/reviews/021-07.md
---

## Objectif
`fin-issue.sh` échoue, avec un message qui dit quoi faire, quand un fichier suivi a perdu ou gagné le bit exécutable sur la plage de l'issue, sauf changement listé dans les Notes (`- Mode autorisé : …`) ; `scripts/relancer-revue.sh <issue>` dit, sans lancer d'agent, quel tour de revue vient, sur quelle plage et avec quels relecteurs, d'après le fichier de revue et la configuration (RG-33 à RG-39 ; D-127).

## Périmètre
- Dans : relevé des `mode change` de `git diff --summary <base>..HEAD`, base par défaut de `worktree-issue.sh`, raisons d'échec et note de la ligne OK (RG-33) ; autorisation par ligne exacte des Notes lues dans `HEAD` (RG-34) ; `relancer-revue.sh` : base et `--base` (RG-35), tour suivant, plage et repli, limite et tour final de D-55 (RG-36), relecteurs selon le mode, la revue réduite (`taille-revue.sh`) et les verdicts retenus, abaissés compris (RG-37), sortie et lecture du fichier de revue comme donnée, dans `HEAD` (RG-38) ; ligne de la skill, ligne de commande d'`AGENTS.md` et de son modèle, README, en-têtes de `fin-issue.sh` et `relancer-revue.sh`, lien `scripts/relancer-revue.sh` (RG-39).
- Hors : règles de plage et de tour final elles-mêmes (PRD 013, RG-32 et RG-33, livrées par 013-06 sous forme de texte : ce script les applique, ne les change pas) ; lancement des relecteurs (session) ; version, CHANGELOG, UPGRADE (021-06) ; autres modes de fichier que le bit exécutable d'un fichier ordinaire.

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca27_…`, `cs10_…`). Texte exact : PRD 021, section 5 (CA-27 à CA-34) et section 6 (CS-10, CS-11).

## Preuve attendue
Un test par critère, RED constaté puis GREEN : dépôts jetables avec changements de mode (`git update-index --chmod`), Notes commitées ou non, et fichiers de revue fabriqués (itérations, `Commit relu :`, sections de relecteurs, notes d'abaissement, rapports recopiés hostiles) ; avant / après : sur `develop`, `fin-issue.sh` passe une branche qui retire le bit exécutable d'un script, après il échoue avec le message ; `git status --porcelain` et `git for-each-ref` identiques avant et après chaque `relancer-revue.sh` ; `scripts/criteres-sans-test.sh 021-07` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-29 : D-127 (amendement demandé par l'utilisateur) ; vérifié : 013-06 écrit RG-32 et RG-33 du PRD 013 dans le noyau et les briefs seulement (CA-36 du PRD 013), sans script de calcul : pas de doublon.
- 2026-11-29 : zones partagées : `fin-issue.sh` (013-02), skill et `AGENTS.md` (021-06, 015-01, 018-04, 019-03, 020-04) : ne pas partir en même temps. Peut partir en parallèle de 021-01 à 021-05 (fichiers distincts), suites complètes une à la fois.
- 2026-12-08 : developer : `fin-issue.sh` lit `git diff --raw -z` (mêmes modes et chemins que les lignes « mode change » de `--summary`, sans dé-échapper les noms) ; `base_par_defaut` déplacée de `worktree-issue.sh` dans `lib-issues.sh` ; `relancer-revue.sh` écrit les libellés `unique`/`parallele` du PRD alors que `config-factory.sh --mode-revue` rend `single`/`parallel` depuis le PRD 020 (traduction dans le script) ; fixture de `cs02_fin_issue` (suite.sh) : branche `develop` ajoutée, `fin-issue.sh` refusant désormais un dépôt sans base.
- 2026-12-08 : developer : reste à livrer pour CA-34 (zones partagées, hors brief) : ligne RG-39 dans le noyau de la skill `deliver`, ligne de commande de `relancer-revue.sh` dans `AGENTS.md` et `factory/templates/AGENTS.md`, et la garde de texte (D-85) avec ses deux mutations.
- 2026-12-15 : developer (reprise) : `develop` fusionné dans la branche (conflits gardés des deux côtés : fin-issue.sh, README, run.sh, suite.sh, tests de fin-issue et de statuts ; nombre de scripts du README porté à trente-six, groupe de contrôle à 22) ; ligne RG-39 ajoutée à la fin de l'étape 4 du noyau ; plafond du noyau (CA-15, 60 % de 43 236 octets) tenu en déplaçant « Risque de sécurité reporté » et « Revue de branche finale » dans `reprise-tours.md` ; golden de CA-12 régénéré.
- 2026-12-15 : FIN-ISSUE OK 021-07 9ee45b9 : 8049 tests, 0 échec, 0 ignoré ; suite en conteneur
