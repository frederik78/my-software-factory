---
id: 018-02
titre: Contrôle de fusion : portée, cas Git, hook pre-commit, contrôle impossible, aucune trace
prd: docs/prd/018-fusion-sans-nouvelle-erreur.md
besoin: F-38
statut: En cours
depend_de: [018-01]
criteres: [CA-09, CA-10, CA-11, CA-12, CA-13, CA-14, CS-06]
branche: feat/018-02-controle-fusion-cas-git
commits: []
revue:
---

## Objectif
Le contrôle ne s'applique qu'aux fusions dans `develop` (rien ailleurs), lance `statuts.sh` exactement deux fois par fusion contrôlée, couvre la conclusion d'une fusion par `git commit` (hook `pre-commit`, inactif pour un commit ordinaire), refuse quand il ne peut pas conclure, respecte `--no-verify` de l'utilisateur et ne laisse aucune trace (PRD 018, RG-01, RG-08 à RG-13, RG-18).

## Périmètre
- Dans : portée (`develop` seul, HEAD détaché exclu) ; hook `pre-commit` qui n'agit que lors d'une fusion en cours sur `develop` (posé par les tests) ; motifs de contrôle impossible et ligne d'usage (code 64) ; comptage des lancements et mesure de durée consignée ici ; avance rapide non contrôlée (limite) ; `git merge --no-verify` et `git commit --no-verify` ; nettoyage des fichiers temporaires, y compris sur signal ; aucune commande réseau.
- Hors : comparaison et messages de refus (018-01) ; installation et règles de refus de `settings.json` (018-03) ; documentation (018-04).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca09_…`, `cs06_…`). Texte du PRD :
- **CA-09** Given une fusion `--no-ff` dans une branche d'issue, puis dans `main`, puis en HEAD détaché, When elle crée un commit de fusion, Then `statuts.sh` n'est lancé aucune fois, rien n'est affiché par le contrôle, la fusion aboutit.
- **CA-10** Given une fusion contrôlée acceptée et une refusée, When on compte les lancements, Then `statuts.sh` est lancé exactement deux fois pour chacune, et aucun fichier n'est ajouté ni laissé dans le dépôt de travail ni dans le dossier Git commun (hors objets et état de fusion de Git) ; la durée mesurée de CA-01 est consignée dans l'issue (RG-18).
- **CA-11** Given une branche qui ajoute une erreur, When on la fusionne en avance rapide (`git merge --ff-only`) dans `develop`, Then la fusion aboutit sans contrôle (aucun lancement) : la limite de RG-11 est celle que la documentation décrit (CA-21).
- **CA-12** Given une branche qui ajoute une erreur, When l'utilisateur lance `git merge --no-ff --no-verify <branche>`, Then le commit de fusion est créé et `statuts.sh` n'est pas lancé ; et Given la fusion de CA-02 refusée, When l'utilisateur conclut par `git commit --no-verify`, Then le commit de fusion est créé sans lancement.
- **CA-13** Given une branche en conflit avec `develop` sur `backlog.md` dont la résolution ajoute une erreur, puis `git merge --no-ff --no-commit` d'une branche qui ajoute une erreur, puis la fusion de CA-02 refusée, When on conclut chacune par `git commit`, Then chaque commit est refusé avec les messages de la section 4 (fusion toujours en suspens) ; et Given la même conclusion après correction de l'erreur, Then le commit de fusion est créé ; et Given un commit ordinaire sur `develop` puis sur une autre branche, Then le hook `pre-commit` ne lance pas `statuts.sh`, n'affiche rien et le commit est créé (RG-12).
- **CA-14** Given un état après sans `scripts/statuts.sh`, puis un `statuts.sh` double qui rend 2, puis un qui écrit `ERREUR E06` sans objet ni ` : `, When on fusionne, Then chaque fusion est refusée avec le motif exact de la section 4 et le code 1 ; et Given `scripts/controle-fusion.sh x`, Then code 64 et la ligne d'usage.
- **CS-06** Given une fusion refusée, une acceptée, puis une interrompue par un signal pendant le contrôle, When on compare le dépôt avant et après, Then aucun fichier temporaire ne subsiste (dossier temporaire du système compris), aucune référence n'est créée ni déplacée par le contrôle, et aucune commande réseau n'est lancée (double de `git` qui refuse `fetch`, `ls-remote`, `push`).

## Preuve attendue
Un test par critère, RED avant (CA-13 : le commit de conclusion est créé sans contrôle ; CA-09 et CA-10 : comptes du double) puis GREEN ; durée mesurée de CA-01 (commande et chiffres) consignée dans les Notes ; `scripts/criteres-sans-test.sh 018-02` répond OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : Q-01 réponse (b) : hook `pre-commit` limité à une fusion en cours sur `develop`.
- 2026-11-28 : reçu de 018-01 (revue 2) : `lib-constats.sh` absent ou illisible doit donner « STATUTS FUSION REFUSÉE : contrôle impossible (…) », avec un test (CA-14) ; reprend aussi le code de `statuts.sh` ignoré, la ligne ERREUR illisible sautée et l'échec d'extraction sans message (controle-fusion.sh:17, :33, :39, :42).
