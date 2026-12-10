# PRD 039 : la synchronisation n'écrit jamais à travers un lien symbolique

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** `factory/sync.sh` et `factory/sync-claude.sh` préparent un dossier de travail pour les agents : ils créent des liens vers les skills, écrivent un fichier par rôle d'agent, complètent des réglages locaux et posent deux hooks Git. `scripts/worktree-issue.sh creer` les lance seul dans chaque nouveau dossier. Un lien symbolique est un raccourci : écrire « dedans » modifie le fichier visé, où qu'il soit. Aujourd'hui, si `.claude/agents/developer.md` est un tel raccourci vers un fichier hors du projet, ce fichier est écrasé sans aucun message. Si `.claude`, `.claude/agents` ou `.agents` est un raccourci, tout est écrit ailleurs.

**Ce que ce besoin change** (F-58, P1)
1. Aucun des deux scripts n'écrit, ne remplace ni ne supprime quoi que ce soit à travers un lien symbolique.
2. Chaque refus est affiché sans citer la cible du lien ; le reste est fait ; la commande sort en code 1 avec le nombre de refus.
3. Les deux raccourcis que la factory crée elle-même (`.claude/skills`, `.agents/skills`) continuent de fonctionner.
4. Un dossier Git placé hors du dossier de travail (worktrees, structure bare) reste normal.
5. Sans lien symbolique, la sortie et les effets sont identiques à aujourd'hui.

Besoin : F-58 (`backlog.md`), décision D-163. Modèle : PRD 027, RG-09 à RG-12 (même problème pour `init-projet.sh`), décision D-167. Le « produit » est la factory ; les noms de scripts et les textes de messages sont des contrats. Contraintes : bash 3.2 à 5, macOS, Linux, Windows (Git Bash et WSL), aucune dépendance ajoutée, aucun réseau. Pas d'ADR.

## 1. Contexte et besoin

### 1.1 Inventaire des écritures (observé par lecture du code ; comportements des outils système à confirmer par les tests)

| N° | Script | Écriture | Aujourd'hui, si un lien symbolique est en jeu |
|---|---|---|---|
| E-01 | `sync.sh` | Création du dossier `.agents` | Lien vers un dossier : accepté en silence, la suite écrit chez la cible. Pendant, circulaire ou vers un fichier : erreur système, arrêt avant la partie Claude et les hooks |
| E-02 | `sync.sh` | Création ou remplacement du lien `.agents/skills` | Le lien lui-même, quel qu'il soit, est remplacé sans message ; sa cible n'est pas touchée. Parent `.agents` en lien : une entrée `skills` est créée **ou remplacée (donc supprimée)** hors du projet |
| E-03 | `sync-claude.sh` | Création du dossier `.claude` | Comme E-01 : lien vers un dossier suivi en silence, pour E-04 à E-08 ; sinon arrêt |
| E-04 | `sync-claude.sh` | Création ou remplacement du lien `.claude/skills` | Comme E-02 |
| E-05 | `sync-claude.sh` | Création du dossier `.claude/agents` | Lien vers un dossier : toutes les enveloppes sont écrites hors du projet, sans message. Pendant ou vers un fichier : arrêt après E-04 |
| E-06 | `sync-claude.sh` | Écriture de `.claude/agents/<rôle>.md` (une par rôle) | **Lien vers un fichier : le fichier visé est écrasé sans message** (la faille de F-58). Lien pendant : le fichier visé est créé. Lien circulaire ou vers un dossier : erreur système, arrêt ou poursuite selon la version de bash (supposé). Sur un système insensible à la casse, un lien `Developer.md` est suivi comme `developer.md` |
| E-07 | `sync-claude.sh` | Création de `.claude/settings.local.json` absent | Fichier en lien (même pendant) : pas de création. Parent `.claude` en lien : créé hors du projet |
| E-08 | `sync-claude.sh` | Réécriture de `.claude/settings.local.json` existant (fichier temporaire à côté, droits recopiés, renommage) | Fichier en lien : **déjà protégé**, ni remplacé ni modifié, avertissement, code 0 ; le contenu visé est toutefois lu pour savoir si les hooks y sont. Parent en lien : réécrit hors du projet |
| E-09 | `sync.sh` | Création du dossier de hooks `<dossier Git commun>/hooks` | Dossier `hooks` en lien vers un dossier : suivi en silence (E-10 écrit chez la cible). Pendant : « écriture impossible », code 0 |
| E-10 | `sync.sh` | Pose ou remplacement de `pre-merge-commit` et `pre-commit` (fichier temporaire, droits, renommage, suppression du temporaire) | Hook en lien : **déjà protégé**, conservé et signalé, code 0 (PRD 018). Dossier `hooks` en lien : hooks écrits ou remplacés chez la cible |

Aucune autre écriture ni suppression dans les deux scripts. `.gitignore`, `.git/config` et `factory/` ne sont pas écrits. `sync.sh` ne lance la partie Claude (E-03 à E-08) qu'avec `CLAUDE.md` ou `--claude`.

`worktree-issue.sh creer`, en structure bare, lance le `sync.sh` **du nouveau dossier** (donc celui de la branche de départ), avec sa sortie standard masquée. Un lien versionné dans la branche de départ se retrouve dans le nouveau dossier. Si `sync.sh` échoue, `creer` affiche « factory/sync.sh a échoué dans <dossier>. » et sort en code 1 sans les lignes `dossier :`, `branche :`, `base :`, alors que le dossier et la branche existent.

### 1.2 Quels liens sont normaux

| Lien | Statut |
|---|---|
| `.claude/skills` et `.agents/skills` vers `../factory/skills` | Créés par la factory : doivent continuer à fonctionner |
| Dossier du projet atteint à travers un lien (par exemple `/tmp` sous macOS), dossier Git commun hors du dossier de travail, `.git` lui-même en lien, `factory/` en lien (lu seulement) | Normaux : jamais refusés |
| `scripts/*.sh` créés par `init-projet.sh` | Sans rapport : ces deux scripts n'écrivent pas sous `scripts/` |
| Tout autre lien sur une destination d'écriture ou sur un de ses dossiers parents sous la racine du projet (ou, pour les hooks, sous le dossier Git commun) | Hostile ou accidentel : rien n'est écrit à travers lui |

## 2. Exigences et règles de gestion

### 2.1 Règle générale
- **RG-01** Avant d'écrire, de remplacer ou de supprimer, chaque composant de la destination est contrôlé : au-dessous de la racine du projet pour E-01 à E-08, au-dessous du dossier Git commun (que Git désigne) pour E-09 et E-10. La racine du projet, le dossier Git commun et leurs parents ne sont pas examinés. Un lien est un lien, qu'il vise un fichier, un dossier, l'intérieur ou l'extérieur du projet, rien (pendant) ou lui-même (circulaire).
- **RG-02** La cible d'un lien refusé n'est ni créée, ni modifiée, ni supprimée, ni lue, ni citée dans un message. Le lien lui-même reste tel quel.
- **RG-03** Seul ce qui serait écrit est contrôlé : avec `--sans-claude` (ou sans `CLAUDE.md`), un lien sous `.claude` n'est ni signalé ni compté.

### 2.2 Dossiers et enveloppes
- **RG-04** `.agents` en lien : refusé, `.agents/skills` n'est pas créé ; la partie Claude et les hooks sont traités.
- **RG-05** `.claude` en lien : refusé une seule fois ; ni lien `skills`, ni enveloppes, ni réglages locaux ; rien n'est examiné à travers lui.
- **RG-06** `.claude/agents` en lien : refusé ; `.claude/skills` et les réglages locaux sont traités normalement.
- **RG-07** Une enveloppe `.claude/agents/<rôle>.md` en lien : refusée ; les autres enveloppes sont écrites.
- **RG-08** [À CLARIFIER Q-01] Lecture retenue : comme D-167, **tout** fichier `*.md` en lien sous `.claude/agents` (extension en toute casse), même un agent que la factory n'écrit pas, est signalé `refusé` et compté. Les enveloppes de la factory qui ne sont pas des liens sont tout de même écrites (différence assumée avec `init-projet.sh`, qui ne lance alors aucune configuration Claude).

### 2.3 Liens de la factory
- **RG-09** `.claude/skills` et `.agents/skills` : absent, il est créé ; lien vers `../factory/skills`, le résultat est le même qu'aujourd'hui (relançable, sans message de refus). [À CLARIFIER Q-04] Lecture retenue : un lien qui vise autre chose est remplacé par le lien de la factory, comme aujourd'hui, sans toucher ni citer l'ancienne cible ; ce n'est pas un refus.

### 2.4 Liens déjà protégés aujourd'hui
- **RG-10** [À CLARIFIER Q-02] Lecture retenue : le comportement actuel est gardé pour un hook en lien (conservé, signalé, code 0, PRD 018) et pour `.claude/settings.local.json` en lien (avertissement avec le bloc à ajouter, `agents actifs`, code 0) ; ils ne comptent pas comme des refus. La lecture actuelle du contenu visé par `settings.local.json`, qui n'écrit rien et ne recopie rien, est gardée : c'est la seule exception à RG-02.

### 2.5 Dossier de hooks
- **RG-11** [À CLARIFIER Q-03] Lecture retenue : si `<dossier Git commun>/hooks` est un lien symbolique, aucun hook n'est posé ni remplacé ; une seule ligne `refusé`, un refus compté. `core.hooksPath` réglé et « hors dépôt Git » restent inchangés (rien n'est écrit, code 0) et passent avant ce contrôle.

### 2.6 Sortie et code
- **RG-12** Chaque refus produit sur la sortie standard la ligne `refusé     <chemin> : lien symbolique, rien n'est écrit` (même forme que `init-projet.sh`). `<chemin>` désigne le lien, jamais sa cible ; ses caractères de contrôle sont remplacés par `?`.
- **RG-13** Un refus n'arrête pas le reste. À la fin, s'il y a `n > 0` refus, la dernière ligne de la sortie standard de la commande lancée est `<n> refusé(s) : remplacez les liens symboliques signalés par des fichiers ou des dossiers réels, puis relancez.` et le code est 1. Lancé par `sync.sh`, le total compte les refus des deux scripts, et les hooks sont tout de même traités.
- **RG-14** Aucun message n'annonce comme fait ce qui ne l'est pas : pas de ligne « Alias créés » pour un lien non créé, un rôle refusé n'est pas listé parmi les agents, `agents actifs : non` si les réglages ne sont pas traités.
- **RG-15** Les autres échecs sont inchangés : option inconnue (64), configuration ou `roles.conf` invalide (64 ou 1, avant toute écriture), et `sync.sh` s'arrête alors comme aujourd'hui. Seuls les refus de liens laissent continuer.

### 2.7 Appelants
- **RG-16** (`worktree-issue.sh creer`) [À CLARIFIER Q-05] Lecture retenue : quand la synchronisation refuse un lien, les lignes `refusé` sont visibles de l'appelant ; le dossier et la branche sont gardés ; les lignes `dossier :`, `branche :`, `base :` sont affichées ; un message dit que le dossier est créé mais sa configuration incomplète ; code 1. Tout autre échec de la synchronisation garde le comportement actuel.
- **RG-17** (`init-projet.sh`) Un refus de la synchronisation ne coupe pas `init-projet.sh` : il va jusqu'à son résumé et ses indications, puis sort en code 1. Ses propres contrôles et messages (PRD 027, issue 027-02) sont inchangés.

### 2.8 Non-régression, portabilité, documentation
- **RG-18** Sans lien symbolique autre que les deux liens de la factory : sortie standard, sortie d'erreur, code, fichiers, droits, liens et hooks identiques à ceux d'avant, au premier lancement comme à la relance, directement et par `creer`.
- **RG-19** Bash 3.2 et 5 ; aucun outil nouveau. Sous Git Bash, quand `ln -s` produit une copie et non un lien, cette copie est traitée comme un dossier ordinaire (comportement actuel).
- **RG-20** Les en-têtes des deux scripts et de `worktree-issue.sh` et `factory/README.md` décrivent les refus et les limites ; `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` suivent la règle de versionnement. Aucun prompt n'est modifié.

### 2.9 Hors périmètre et limites
- Les lectures à travers un lien (prompts, `.factory.conf`, `CLAUDE.md`) ; `roles.conf` en lien est déjà refusé.
- Les liens physiques (« hard links »), qui ne sont pas des liens symboliques.
- Un lien posé par un autre processus entre le contrôle et l'écriture.
- Le journal des agents écrit par `factory/hook-agents-claude.sh` et les autres scripts de la factory.
- Une branche de départ dont le `sync.sh` est antérieur à cette livraison, ou modifié de façon hostile : `creer` exécute le code de la branche.
- Les entrées `.claude/skills` ou `.agents/skills` qui sont des dossiers ou des fichiers ordinaires (comportement actuel inchangé).
- Windows : les jonctions NTFS ne sont pas vérifiées (supposé : vues comme des liens par Git Bash) ; aucune promesse au-delà de ce que le shell reconnaît comme lien.

## 3. Modèle de données
Aucune donnée persistante ni clé de configuration nouvelle. Un « refus » est un lien rencontré sur une destination : compté une fois, quel que soit le nombre d'écritures qu'il empêche.

## 4. Messages (contrats)
| Cas | Message | Code |
|---|---|---|
| Lien refusé | `refusé     <chemin> : lien symbolique, rien n'est écrit` (sortie standard) | 1 en fin de commande |
| Total | `<n> refusé(s) : remplacez les liens symboliques signalés par des fichiers ou des dossiers réels, puis relancez.` | 1 |
| `creer` avec refus | `Dossier de travail créé, configuration incomplète : voir les refus ci-dessus, puis relancez factory/sync.sh dans <dossier>.` (sortie d'erreur) | 1 |
| Hook ou réglages en lien | messages actuels (RG-10) | 0 |

`<chemin>` est relatif à la racine du projet (`.claude/agents/developer.md`) ; pour le dossier de hooks, c'est son chemin dans le dossier Git commun, tel que les messages de hooks l'affichent aujourd'hui.

## 5. Cas limites
- Lien qui vise un autre emplacement **du même projet** (`.claude/agents/developer.md` vers `factory/prompts/developer.md`) : refusé comme les autres ; le prompt est intact.
- Lien circulaire : refusé sans boucle ni message système.
- Plusieurs liens : une ligne chacun, total exact ; `.claude` en lien masque ce qu'il contient (un seul refus).
- `.agents` et `.claude` en lien à la fois : deux refus, hooks posés.
- `.claude` vers `.`, `..` ou un dossier jouant la racine du système : refusé.
- Nom de fichier avec espace, `$(…)`, retour à la ligne ou tiret initial : traité comme texte, jamais évalué.
- Relance après correction (liens remplacés par des fichiers ou dossiers réels) : code 0, aucun refus.
- Dossier `.claude/agents` absent ou vide : comportement actuel.

## 6. Critères d'acceptation
Tests dans `factory/scripts/tests/sync-claude.sh`, `sync.sh`, `worktree-issue.sh` et `init-projet.sh` (dépôts jetables ; toute cible « hors projet » est sous le dossier temporaire de la suite), nommés `ca01_…`, `cs01_…`, aucun ignoré. **Preuve avant / après** : sur `develop`, au moins CA-01 à CA-03 et CA-07 échouent (fichier externe écrit) ; après, ils réussissent.

- **CA-01** Given `.claude` en lien vers un dossier hors du projet (puis pendant, vers un fichier, circulaire), When `factory/sync-claude.sh` s'exécute, Then une seule ligne `refusé     .claude : lien symbolique, rien n'est écrit`, la ligne de total avec `1`, code 1, rien créé ni modifié chez la cible.
- **CA-02** Given `.claude/agents` en lien (mêmes quatre formes), When `sync-claude.sh` s'exécute, Then `.claude/agents` est refusé, `.claude/skills` et `settings.local.json` sont traités comme sans lien, aucune enveloppe n'est écrite, code 1.
- **CA-03** Given `.claude/agents/developer.md` en lien vers un fichier hors du projet, puis pendant, circulaire, vers un dossier, vers un prompt du projet, When `sync-claude.sh` s'exécute, Then la cible est inchangée ou toujours absente, les autres enveloppes sont écrites avec leur contenu habituel, `developer` n'est pas annoncé parmi les agents, code 1.
- **CA-04** Given `.claude/agents/perso.md` et `Autre.MD` en liens qui ne correspondent à aucun rôle, When `sync-claude.sh` s'exécute, Then deux refus, toutes les enveloppes des rôles sont écrites, code 1.
- **CA-05** Given `.claude/settings.local.json` en lien (résolu avec ou sans les hooks, puis pendant), When `sync-claude.sh` s'exécute, Then la cible n'est ni créée ni modifiée, le message actuel est affiché, aucune ligne `refusé`, code 0.
- **CA-06** Given `.claude/skills` et `.agents/skills` successivement absents, liens de la factory, liens vers un dossier hors du projet, liens pendants, When `sync.sh --claude` s'exécute, Then chacun vise ensuite `../factory/skills`, les skills sont lisibles à travers lui, l'ancienne cible est intacte, aucun refus, code 0.
- **CA-07** Given `.agents` en lien vers un dossier hors du projet contenant un fichier `skills` (puis pendant, vers un fichier), When `sync.sh --claude` s'exécute, Then `.agents` est refusé, le fichier externe `skills` est intact, la configuration Claude et les deux hooks sont installés, code 1, pas de ligne « Alias créés : .agents/skills ».
- **CA-08** Given un refus sous `.claude` et un sous `.agents`, When `sync.sh --claude` s'exécute, Then les hooks sont installés et la dernière ligne de la sortie standard annonce `2 refusé(s)`, code 1 ; Given `--sans-claude`, Then seul `.agents` est compté ; Given `roles.conf` invalide, Then code et message actuels, sans hook posé.
- **CA-09** Given `<dossier Git commun>/hooks` en lien vers un dossier extérieur (vide, puis contenant d'anciens hooks de la factory), dépôt classique puis structure bare, When `sync.sh` s'exécute, Then une ligne `refusé`, le dossier visé est inchangé, `.agents/skills` est créé, code 1.
- **CA-10** Given un hook en lien dans un dossier `hooks` réel, Then le comportement du PRD 018 est inchangé (code 0) ; Given un dossier Git commun hors du dossier de travail (structure bare), un `.git` en lien et une racine de projet atteinte par un lien, Then les hooks, liens et enveloppes sont installés sans aucun refus, code 0.
- **CA-11** Given une branche de départ qui versionne `.claude/agents/developer.md` en lien vers un fichier hors du dépôt, en structure bare, When `worktree-issue.sh creer <issue>` s'exécute, Then le fichier externe est intact, la ligne `refusé` est visible, le dossier et la branche existent, les lignes `dossier :`, `branche :`, `base :` et le message de configuration incomplète sont affichés, code 1.
- **CA-12** Given un projet où la synchronisation lancée par `init-projet.sh` refuse un lien que `init-projet.sh` n'a pas contrôlé (dossier de hooks en lien), When `init-projet.sh` s'exécute, Then son résumé et ses indications finales sont affichés et son code est 1.
- **CA-13** Given un projet sans lien autre que ceux de la factory, When `sync.sh`, `sync.sh --claude`, `sync.sh --sans-claude`, `sync-claude.sh` et `worktree-issue.sh creer` s'exécutent puis sont relancés (sauf `creer`), Then sorties, codes, arborescence, contenus et droits sont identiques à ceux de `develop` avant la livraison.
- **CA-14** Given la branche livrée, When on lit les en-têtes des trois scripts, `factory/README.md`, `VERSION`, `CHANGELOG.md` et `UPGRADE.md`, Then ils décrivent les refus, le code 1, les limites de 2.9 et le changement de version.

## 7. Sécurité (owasp-check)

### Modèle de menaces
- **Actifs** : les fichiers hors du projet de l'utilisateur (réglages personnels, clés, autres dépôts), ses hooks Git, le contrôle de fusion dans `develop`.
- **Acteurs** : une contribution ou une branche qui versionne un lien ; un agent ou un outil qui en pose un ; un utilisateur qui en a un par commodité.
- **Points d'entrée** : les entrées déjà présentes aux destinations d'écriture ; `creer`, qui synchronise sans intervention.

### Entrées externes
| Entrée | Règle | Refus | Valeur hostile testée |
|---|---|---|---|
| Entrées existantes aux destinations et leurs parents | aucun lien suivi en écriture | ligne `refusé`, code 1 | CA-01 à CA-09, CS-01 |
| Noms des fichiers de `.claude/agents` | texte littéral, caractères de contrôle neutralisés à l'affichage | idem | CS-02 |
| Cibles des liens | jamais affichées ni évaluées | sans objet | CS-01 |
| Options des deux scripts | inchangées | 64 | tests existants |

### Catégories
- **A01** : les scripts ne sortent plus de leurs destinations ; pas d'utilisateurs applicatifs ni de ressource par propriétaire (CS-01).
- **A03** : noms de fichiers et cibles traités comme données (CS-02).
- **A04** : refus par défaut sur toute destination en lien ; les exceptions sont nommées (1.2, RG-09, RG-10).
- **A05** : messages sans cible de lien ; un échec partiel n'est jamais un succès (code 1).
- **A08** : un hook de contrôle n'est pas écrit dans un emplacement détourné ; aucune dépendance (CS-03).
- **A09** : chaque refus est affiché, y compris par `creer` (CA-11).
- **A02, A06, A07, A10** : non applicables (aucun secret, dépendance, identité ni requête sortante).

### Critères d'acceptation de sécurité
- **CS-01** Given un dossier témoin hors du projet et, tour à tour, chaque destination E-01 à E-10 (ou son parent) en lien vers lui, vers `..`, vers un dossier jouant la racine du système, pendant ou circulaire, When les scripts s'exécutent, Then la liste, les contenus et les droits du témoin sont identiques avant et après, et aucune sortie ne contient le chemin d'une cible.
- **CS-02** Given des liens `.claude/agents` nommés avec `$(touch pwned)`, un espace, un retour à la ligne, une séquence d'échappement et un tiret initial, When `sync-claude.sh` s'exécute, Then aucune commande n'est lancée, aucun fichier `pwned` n'existe, chaque refus tient sur une ligne sans caractère de contrôle.
- **CS-03** Given la branche livrée, When on liste les fichiers modifiés, Then seuls `factory/sync.sh`, `factory/sync-claude.sh`, `factory/scripts/worktree-issue.sh`, `factory/init-projet.sh`, les tests, `factory/README.md`, `VERSION`, `CHANGELOG.md`, `UPGRADE.md`, `docs/` et `backlog.md` (statuts) le sont ; aucun prompt, aucune règle de refus d'outil, aucune dépendance.

## 8. Seams de test
Les scripts lancés comme commandes dans des dépôts jetables (classique et bare) : sortie, code, état du système de fichiers dans et hors du projet. Aucun test d'une fonction interne. Les tests ne touchent jamais les hooks ni les fichiers du dépôt courant.

## 9. Découpage indicatif (issues)
| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 039-01 | `sync-claude.sh` : dossiers, enveloppes, liens de la factory, réglages, sortie et code | CA-01 à CA-05, CS-02 (6) | aucune |
| 039-02 | `sync.sh` : `.agents`, total, dossier de hooks, cas légitimes | CA-06 à CA-10, CS-01 (6) | 039-01 |
| 039-03 | `creer`, `init-projet.sh`, non-régression, documentation, version | CA-11 à CA-14, CS-03 (5) | 039-02, 027-02 fusionnée |

## 10. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| D-163 | Besoin séparé P1, hors 027-02 | ce document |
| PRD 027, Q-03 (a) | Continuer puis code 1 avec le nombre de refus | RG-13 |
| PRD 027, RG-09, RG-10 | Aucune écriture à travers un lien, parents compris, cible jamais citée | RG-01, RG-02, RG-12 |
| D-167 (prise pour 027-02) | Tout `.md` en lien sous `.claude/agents` refusé | RG-08, à confirmer ici (Q-01) |

## 11. QUESTIONS
- **Q-01** Un fichier d'agent personnel en raccourci, que la factory n'écrit pas, doit-il être refusé ? (a) oui, comme D-167 (retenu) ; (b) non, seulement les fichiers que la factory écrit. Recommandation : (a), une seule règle pour l'installation et la synchronisation. Effet : tant que ce raccourci existe, la commande sort en code 1.
- **Q-02** Les raccourcis déjà protégés (un hook Git, le fichier des réglages locaux) : (a) garder l'avertissement actuel et le code 0 (retenu) ; (b) les compter comme des refus, code 1. Recommandation : (a), rien n'est écrit et des personnes partagent ces fichiers volontairement.
- **Q-03** Si tout le dossier des hooks Git est un raccourci : (a) ne rien y poser, refus et code 1 (retenu) ; (b) ne rien y poser, simple avertissement, code 0 ; (c) écrire dedans comme aujourd'hui. Recommandation : (a) ; qui veut son propre dossier de hooks a le réglage Git `core.hooksPath`.
- **Q-04** Si `.claude/skills` ou `.agents/skills` pointe ailleurs que vers les skills de la factory : (a) le remplacer en silence, comme aujourd'hui (retenu) ; (b) le remplacer et le dire ; (c) le garder et le refuser. Recommandation : (a), rien n'est écrit chez la cible.
- **Q-05** Quand la création d'un dossier de travail rencontre un refus : (a) garder le dossier, afficher ses informations et sortir en code 1 (retenu) ; (b) garder le dossier, avertir, code 0 ; (c) laisser comme aujourd'hui (message d'échec sans les informations). Recommandation : (a).
