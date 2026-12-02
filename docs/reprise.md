# Document de reprise (2026-12-02)

À lire en premier dans une nouvelle session. La session n'a aucun agent actif et aucun contrôle en cours quand ce document est écrit.

## 1. État de `develop`

- Fusionnées aujourd'hui : 022-01, 022-02 (F-45 Fait), 016-01, 016-02, 016-03 (F-33 Fait), 013-02 (F-27 Fait), 013-03 (F-30 Fait), 019-01, 019-02.
- `develop` est en avance sur `origin/develop` (dernier poussé : e9061d2). **À pousser par l'utilisateur** : `git push origin develop`. Les branches de travail restantes sur GitHub sont toutes fusionnées dans `develop` : leurs PR ouvertes se ferment sans fusion.
- `factory/claude/roles.conf` reste modifié et **non commité, à la demande de l'utilisateur** : ne pas le commiter ni le restaurer.
- Worktrees : seul `develop/` existe. Branches non liées aux issues, non examinées : `agent/009-03-regles-a-cle-et-protection`, `build/retro-environnement`, `worktree-agent-af4afa5b56adb62d1`, `wt-classique`.
- Contrôle des statuts : 0 erreur, 3 avis connus (A18 sur F-38 et F-39 ; A19 : plus de besoins En cours que la limite de 3).

## 2. Décisions de l'utilisateur prises aujourd'hui (backlog)

- D-140 : 022-02, RG-02 et RG-21 acceptés comme écarts.
- D-141 : CS-01 amendé, un retour chariot final est toléré dans `.factory.conf` et `.factory.local.conf` (refusé dans `FACTORY_<CLÉ>`).
- D-142 : 016-02, RG-10 amendé (le titre d'une colonne compte les éléments en erreur, A19 les exclut) et CA-27 amendé (lignes de la feuille de style du signal exclues de la comparaison).
- D-143 : 019-02, CA-09 amendé (texte de la carte hors titre de la section).
- D-144 : 016-03, RG-05 amendé (`--prochaine` et le dashboard comptent les cartes), préfixe « Prochaine issue prête : » gardé, coût non borné du repli accepté pour un nom de branche refusé.
- 013-03, CA-15 : option A. Noyau de `SKILL.md` ≤ 60 % de 43 236 octets (25 941), plafond de 15 000 octets abandonné, six annexes au lieu de trois (écart à RG-15, noté dans l'issue et le PRD 013).
- 019-01 : entérinés le refus des formes non canoniques du chemin, des noms contenant `..`, du lien intermédiaire, « dossier ou sous-module absent de develop », la limite de 255 octets.
- 013-02 : les résultats gardés ne sont jamais purgés (nettoyage éventuel en 013-06).
- F-47 ajouté au backlog (P2, À faire) : une issue ne passe pas à Fait si `statuts.sh` émet pour elle A03, A04, A05 ou A16 ; à cadrer (PRD, issues).

## 3. Issues restantes, ordre conseillé

Démarrables maintenant (dépendances Fait) : **013-04** (consignation par `consigner.sh`), **013-05** (`taille-revue.sh`), **016-04** (âge des cartes), **015-01**, **020-01**, **018-03**, **012-02**.
Ensuite : 013-07 (après 013-04), 013-06, 016-05 (après 016-04), 017-01, 019-03 (après 015-01, 018-03, 018-04), 018-04, 020-02 à 020-04, 021-01 à 021-07 (après 013-06 et 013-07), 006-07 à refaire, F-46 (lecteurs du backlog), F-47.
Point à surveiller : le noyau de `SKILL.md` n'a que **438 octets de marge** (25 503 pour 25 941). 013-04, 013-05 et 013-07 le modifient : déplacer leur texte dans une annexe de `factory/skills/deliver/`, sinon le test `ca15` échoue ; ou demander à l'utilisateur de réviser le plafond.

## 4. Comment la session travaille (rappels)

- La session orchestre et ne code pas. Un worktree par issue (`scripts/worktree-issue.sh creer <id>`), brief dans `briefs/brief-<id>.md` (dérivé du brief le plus proche, `brief-016-03.md` est le plus à jour), un developer, une revue par un seul relecteur, `fin-issue.sh` par la session seule.
- Verdict : écrire le rapport du relecteur dans un fichier `mktemp` et lire `scripts/verdict-revue.sh`. Le rapport d'un sous-agent est dans l'appel `SubagentHandback` (champ `input.message`) du fichier de sortie, pas dans les blocs de texte. Toujours lancer le script avant d'écrire `docs/reviews/<id>.md`.
- Fusion dans `develop` après APPROUVÉ + `FIN-ISSUE OK` (D-86) ; fusion des branches `docs/` par la session (commandes séparées) ; clôture d'un besoin quand ses issues sont fusionnées (`BESOIN_FAIT_AUTO=oui`).
- Agents : toujours `effort: "medium"` ; **deux en parallèle au plus** (quatre ont épuisé le quota de 5 h).
- **Une seule suite à la fois**, jamais pendant un relecteur ou un developer qui lance des tests : les cas chronométrés (`cs04_volumes`, borne de 40 s) échouent sous charge (479 s mesurés un jour de charge 14 à 20) ; vérifier la charge machine (`uptime`, `ps`) avant `fin-issue.sh`. Lancer par `perl -MPOSIX -e 'setsid(); exec @ARGV' scripts/fin-issue.sh <id>` avec la sortie dans un fichier du scratchpad.
- Les briefs des developers interdisent `fin-issue.sh`, `verify-clean.sh`, `run.sh` sans option et `--touchees` (qui lance la suite entière dès que `lib/communs.sh` change).
- Défauts récurrents des developers, à répéter dans chaque brief : (1) l'index d'une section de tests doit déclarer **tous** les chemins qu'elle cite (`run.sh --section "run.sh : sections, options et résumé partiel"` et `"run.sh : fichiers de tests, bibliothèque"` avant le rapport) ; (2) toute fonction d'aide de tests qui écrit doit commencer par `garde_git <nom> || return $?` ; (3) aucun test n'appelle `git` hors d'un dépôt jetable (la copie de `fin-issue.sh` n'a pas de `.git`) ; (4) le garde-fou `ca36` de `statuts.sh` interdit les mots réseau (`curl`, `wget`, `ssh`, `nc`, `git fetch/pull/push/clone/ls-remote`) dans le texte des sections de tests qui précèdent celle de l'issue 004-05 : les écrire par concaténation ; (5) un nouveau script : liste de chargement de `run.sh` et nombre de scripts du README à jour.

## 5. Mesures en attente

- **RG-21** (durée de la suite, issue 022-02) : première mesure +12,4 % (1039 s avant, 1168 s après), non concluante car la machine était chargée. Refaire sur machine calme : `scratchpad/rg21b/mesure.sh` (copies `avant` et `apres` déjà prêtes) ; consigner les chiffres dans les Notes de 022-02 par une branche `docs/`. La planification de 3 h a été annulée à la demande de l'utilisateur (option A).
- **Durée par section de la suite** : script `scratchpad/rg21b/profil.sh` (lance chaque section seule dans la copie `apres`) ; résultat dans `profil-trie.txt` ; objectif : repérer les sections lentes et proposer une issue d'optimisation. La suite dure environ 20 minutes ; une grande partie du temps vient des processus (shell, Git), de l'antivirus et de l'indexation.
- **013-03** : tokens du developer de 013-03 à comparer à la référence 022-01 (developer 160 k, corrections 98 k, relectures 135 k et 54 k) : tokens relevés aujourd'hui pour 013-03 : 178 k + 207 k (developer, deux reprises), 49 k (relecteur) ; à présenter à l'utilisateur sous forme de tableau.

## 6. Questions encore ouvertes pour l'utilisateur

- Limite A19 : 7 besoins En cours pour une limite de 3 (`WIP_LIMIT_NEEDS_IN_PROGRESS`) : relever la limite ou laisser l'avis servir de signal ?
- Message « Résultat non gardé : ligne Tests trop longue » (stderr, 013-02) : à inscrire au PRD 013 si retenu.
- Branches `agent/…`, `build/retro-environnement`, `worktree-agent-…`, `wt-classique` : à examiner avant suppression.
- Document de reprise : à supprimer ou mettre à jour par la prochaine session quand il est périmé.
