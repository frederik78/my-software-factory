---
id: 014-02
titre: Garde-fou des tests : arrêt sur commande introuvable, pas de faux vert, documentation et version
prd: docs/prd/014-garde-fou-ecriture-tests.md
besoin: F-32
statut: Fait
depend_de: [014-01]
criteres: [CA-06, CA-07, CA-08, CA-09, CA-10, CA-11, CA-12, CS-04, CS-05]
branche: feat/014-02-arret-commande-introuvable
commits: [4c4ef0c, 5498c11, e5103e8, 3ab9674, 469f913, ba554dc, 8cc7f12, 2d82b73, 26741a2, 35d30e3, bd3665e, c22ee86, dd5acc8, 285abdc, 23cea15, b8112fd, ca307a1, caa6d0d, 6e7c78a]
revue: docs/reviews/014-02.md
---

## Objectif
La suite, ou un extrait qui reprend son en-tête, s'arrête au premier appel d'une commande introuvable, avec une ligne fixe et le code 2. Un refus du garde-fou dans le shell principal arrête aussi la suite, donc sans faux vert. Les cas existants ne changent pas (RG-06 à RG-10).

## Périmètre
- Dans : l'arrêt sur commande introuvable (RG-06) ; les cas qui ne déclenchent pas l'arrêt, à savoir les conditions et les commandes testées par `verifier`, `verifier_exact` ou `verdict_cas` (RG-07) ; l'arrêt sur refus, avec `VERIFY ECHEC` et `FIN-ISSUE ECHEC` (RG-08) ; les messages neutralisés (CS-04) ; la non-régression et le surcoût de 5 % au plus (RG-09) ; l'en-tête de `run.sh`, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` (RG-10).
- Hors : le garde-fou des fonctions d'aide, la reconnaissance du dossier temporaire et l'inventaire (014-01) ; les écritures faites directement dans le corps de la suite et reprises dans un extrait sans en-tête (risque résiduel accepté par le PRD).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca06_…`, `cs04_…`). Texte du PRD :
- **CA-06** Given un extrait fait de l'en-tête de `run.sh`, des définitions de `av_backlog` et `av_issue`, puis des appels `rat_depot` (non défini), `av_backlog`, `av_issue` et `… add -A; … commit -q -m backlog`, et d'une commande qui crée un fichier marque, When on le lance depuis le dépôt factice, Then il s'arrête sur `rat_depot` avec la dernière ligne de RG-06 et le code 2, le fichier marque n'existe pas, le dépôt factice est identique avant et après, et le dossier temporaire de l'extrait n'existe plus.
- **CA-07** Given une suite factice (en-tête de `run.sh` et cas factices) dont un cas appelle une commande introuvable entre deux vérifications, When on la lance, Then la vérification suivante n'est pas exécutée, la dernière ligne est celle de RG-06 avec le nom et la ligne de la commande, aucune ligne `TESTS …`, code 2.
- **CA-08** Given une suite factice où une commande introuvable est testée dans `if`, après `||`, après `!` et comme commande de `verifier` (code 127 attendu), When on la lance, Then elle va jusqu'au bout, la dernière ligne est `TESTS OK : <n> vérifications`, code 0 (RG-07).
- **CA-09** Given un projet dont la commande de build est une suite factice où une fonction d'aide d'écriture est appelée dans le shell principal hors du dossier temporaire, When on lance `verify-clean.sh` puis `fin-issue.sh`, Then la suite rend 2 sans ligne de résumé, la dernière ligne est `VERIFY ECHEC (code 2)` puis `FIN-ISSUE ECHEC : …`, et rien n'est écrit hors du dossier temporaire (RG-08).
- **CA-10** Given la suite de la version précédente et celle livrée, When on les lance sur le même commit, Then les noms et résultats des cas existants sont identiques et dans le même ordre, seules s'ajoutent les vérifications de ce PRD, et le surcoût de durée mesuré, consigné dans l'issue, est d'au plus 5 % (RG-09).
- **CA-11** Given le dépôt livré, When on lit l'en-tête de `run.sh`, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then ils décrivent le garde-fou, l'arrêt sur commande introuvable et le code 2, à la version suivante (RG-10).
- **CA-12** Given `run.sh`, When on le lance, Then CA-01 à CA-11 et CS-01 à CS-05 y figurent avec leur identifiant, dans des dossiers jetables isolés (`GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM`, `HOME`), sans réseau, et aucun dépôt factice ne subsiste après la suite.
- **CS-04** Given des arguments et un nom de dossier contenant `$(touch marque)`, des backticks, `;`, un saut de ligne et `ESC[31m`, When une fonction refuse, puis un extrait s'arrête sur une commande introuvable dont le nom contient `ESC[31m`, Then la ligne de RG-01 ou RG-06 est exactement celle du catalogue, sans caractère de contrôle (`LC_ALL=C grep '[[:cntrl:]]'`), sans chemin ni argument, et aucun fichier `marque` n'existe.
- **CS-05** Given le dépôt factice avec une branche d'issue et `develop`, When on lance l'extrait de CA-06 puis la suite factice de CA-09 depuis lui, Then aucune branche, aucun tag, aucun commit ni aucune ligne de journal de références (`reflog`) n'est ajouté, et l'auteur `t <t@t>` n'apparaît dans aucun commit du dépôt factice.

## Preuve attendue
Un test par critère, RED constaté puis GREEN. Les extraits et les suites factices sont lancés comme processus séparés depuis un dépôt factice hors du dossier temporaire, avec relevé de l'état du dépôt avant et après. La PR contient la liste des noms et résultats des cas existants avant / après (identiques) et la durée de la suite complète avant / après, mesurée sur la même machine, sans autre suite en parallèle. `scripts/criteres-sans-test.sh 014-02` doit répondre OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : D-97 : 014 passe avant les issues 013 et 006-07 ; cette issue suit 014-01 (l'arrêt sur refus de RG-08 s'appuie sur le refus de RG-01).
- 2026-11-28 : D-98 : les choix de la section 8 du PRD sont validés : code 2, refus si le dossier courant OU le dossier visé est hors du dossier temporaire, refus qui arrête la suite, surcoût de 5 % au plus.
- 2026-11-28 : bash 3.2 (macOS) n'a pas de gestionnaire de commande introuvable : l'arrêt de RG-06 doit être obtenu autrement, avec la portée de RG-07 (conditions et commandes testées non concernées).
- 2026-11-28 : la règle d'usage des harnais de brouillon (jamais lancés depuis un worktree ou `develop`, toujours dans un dépôt jetable) est à ajouter par la session dans `docs/lessons.md`, hors de cette issue.
- 2026-11-29 : arrêt obtenu par le piège `ERR` du shell principal, qui agit sur le code 127 (`garde_introuvable`, en-tête de `run.sh`). `command_not_found_handle` (bash 4 et plus) n'est pas utilisé : absent de bash 3.2, il agirait aussi dans les conditions, contraire à RG-07. `<commande>` = premier mot de la commande, sans chemin, guillemets ni caractère de contrôle.
- 2026-11-29 : portée (sans `set -E`, sinon `verifier` lui-même s'arrêterait sur un 127 attendu, CA-08) : une commande introuvable dans le corps d'une fonction ne l'arrête pas ; une fonction, un sous-shell ou une affectation `p="$(x)"` qui rend 127 au shell principal l'arrête (cas `p="$(nouveau_projet)"; cd "$p"` couvert).
- 2026-11-29 : bash écrit encore sa propre ligne « command not found » (nom brut, chemin du script) sur la sortie d'erreur, juste avant la ligne du catalogue, qui reste la dernière ; impossible à taire en bash 3.2. CS-04 vérifie la ligne du catalogue.
- 2026-11-29 : CA-08, « après `||` » lu comme `[ -n "" ] || cmd || ok` (commande testée) ; `false || cmd` en fin de liste n'est pas testée et arrête la suite.
- 2026-11-29 : RG-08 (CA-09, CS-05) et le refus de CS-04 étaient déjà verts avec 014-01 (`garde_refus` fait `exit 2`) : preuve par mutation (`exit 2` remplacé par `return 2` : 4 cas en échec).
- 2026-11-29 : cas existants : aucun nom ni résultat changé. `gf_factice` et la création de `gf_base` (014-01) notent leur dossier dans `gf-factices.txt`, lu par ca12. Les noms de cas qui citent la version (ca17, ca18, ca20, ca27, ca35) passent de 1.29.0 à 1.30.0.
- 2026-11-29 : CA-10, mesure avant / après de la suite complète non faite par le developer (consigne : pas de suite complète en parallèle de 018-02) ; à consigner ici par la session.
- 2026-11-29 : portée acceptée par l'utilisateur (D-128) : une commande introuvable dans le corps d'une fonction, sans code 127 rendu au shell principal, n'arrête pas la suite ; noté dans le PRD comme limite assumée.
- 2026-11-29 : revue 014-02, constat 1 : un sous-shell `( x )` qui rend 127 au shell principal n'arrête la suite qu'en bash 4 et plus ; bash 3.2 ne déclenche pas le piège `ERR` pour un sous-shell (la note « un sous-shell … l'arrête » ci-dessus ne vaut qu'en bash 4 et plus). Aucun moyen sûr en bash 3.2 sans `set -E` ; à trancher par l'utilisateur.
- 2026-11-29 : D-131 (option A) : sous-shell qui rend 127 : arrêt en bash 4 et plus, poursuite en bash 3.2 ; RG-06, D-128, UPGRADE et CHANGELOG 1.30.0 alignés, test `ca07_sous_shell_qui_rend_127_…` selon la version du bash qui lance l'extrait. `ca36` (004-05) comptait le motif réseau de `ca12` comme commande réseau : motif réécrit (`c[u]rl`…).
- 2026-11-29 : revue 014-02, constats 2 à 6 : RG-06, RG-07, UPGRADE et CHANGELOG 1.30.0 alignés sur D-128 ; nom affiché (affectations en tête, `$(`, commande du pipeline qui rend 127 relue sur la ligne, chemin avec espace, parenthèse d'un sous-shell) ; `verdict_cas` dans CA-08 ; dépôt factice de CS-05 copié une fois ; en-tête de `run.sh` par `entete_run`.

- CA-10 (session, 2026-11-29) : suite complète par verify-clean, develop 973 s (3761 cas) contre branche 896 s (3828 cas) : surcoût nul, cas existants inchangés.
- FIN-ISSUE OK 014-02 6e7c78a : 3829 tests, 0 échec, 0 ignoré (2026-11-29)
