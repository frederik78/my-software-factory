---
id: 009-03
titre: Règles de l'orchestrateur : règles à clé et protection des branches de worktree-issue.sh
prd: docs/prd/009-regles-orchestrateur-dans-la-factory.md
besoin: F-14
statut: Fait
depend_de: [009-01, 009-02]
criteres: [CA-10, CA-11, CA-12, CA-13, CS-02, CS-04, CS-07]
branche: feat/009-03-regles-a-cle-et-protection
commits: [276c089, e1119e9, 917152e, 3a32465, ebbf8d0, 0e286e4, 030ca04, 2f94f53, 04fd7bb, ac79505, ed78cbf]
revue: APPROUVÉ (itération 5, docs/reviews/009-03.md)
---

## Objectif
Règles à clé (3, 4, 5) dans `deliver`, protection des branches de `worktree-issue.sh` et son en-tête.

## Périmètre
- Dans : Règles à clé (3, 4, 5) dans `deliver`, protection des branches de `worktree-issue.sh` et son en-tête.
- Hors : les autres issues du PRD 009 (voir le découpage de sa section 9).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, `scripts/criteres-sans-test.sh 009-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-25 : `nettoyer` refuse aussi d'être lancé depuis le dossier de l'issue (code 1, rien supprimé, même avec `--force`) : CS-04 exige « rien n'est supprimé » pour la branche du dossier courant, alors que le script supprimait le dossier avant l'échec de `git branch -d`. Écart à RG-14 / CA-19 (« seul le refus des branches protégées change ») : à trancher par l'utilisateur. L'en-tête garde le même nombre de lignes (l'aide `usage` lit les lignes 2 à 24).
- 2026-11-25 : la règle 3 reste écrite une seule fois, dans « Contrôle des statuts » de `deliver` (puce rendue conditionnelle, motifs de ca33 conservés) ; les règles 4 et 5 et la lecture des clés sont dans la section nouvelle « Après une fusion demandée : règles à clé (3, 4 et 5) ».
- 2026-11-25 : les cas `cs07_creer …` (champ `branche:` hostile) et `ca12_nettoyer 001-02` / `001-04` (sorties inchangées) vérifient un comportement existant : verts dès leur écriture (non-régression, pas de RED). Le saut de ligne de CS-07 est testé par un retour chariot dans la valeur (un saut de ligne réel coupe le champ à la lecture de l'en-tête).
- 2026-11-25 (itération 2, constat 1 de la revue) : `nettoyer` compare `main`, `master`, `develop` sans tenir compte de la casse et refuse tout dossier cible dont la branche active (`git worktree list --porcelain`, même inode) est protégée, même avec `--force`. L'en-tête gagne une ligne : l'aide `usage` lit désormais les lignes 2 à 25.
- FIN-ISSUE OK 009-03 0e286e4 : 2666 tests, 0 échec, 0 ignoré
- 2026-11-25 (itération 3, constats 4 et 5 de la revue) : `nettoyer` refuse toute branche hors ASCII `[A-Za-z0-9._/-]` (code 1, message propre, même avec `--force`) : sous APFS `maſter` ou `maﬆer` désigne le fichier de `master`. `creer` inchangé (accepte toujours ces noms). Test `cs04_` du dossier cible en lien symbolique vers `develop` (garde par inode).
- FIN-ISSUE OK 009-03 2f94f53 : 2681 tests, 0 échec, 0 ignoré
- 2026-11-25 (itération 4, constats 6 et 8 de la revue, D-68) : `creer` refuse aussi toute branche hors ASCII `[A-Za-z0-9._/-]` (code 1, rien créé ni déplacé, message sans le champ) : avec `master` compactée, `branche: maſter` déplaçait `master`. Le refus porte sur la branche résolue (champ ou défaut `feat/<fichier>`), comme dans `nettoyer`, pour qu'une branche créée reste nettoyable. `nettoyer` traite aussi comme protégé un dossier cible dont la branche active est hors ASCII (constat 8). L'en-tête gagne une ligne : l'aide `usage` lit les lignes 2 à 26.
- 2026-11-25 (revue 4, constat 9, D-72, décision de l'utilisateur) : PRD amendé (RG-14, CS-07, CA-19, contrats, validation des entrées) : `creer` refuse aussi une branche protégée (`main`, `master`, `develop`) quelle que soit la casse (code 1, aucun dossier ni branche créé, aucune branche existante déplacée, message sans le champ), comme `nettoyer`. À faire : test `cs07_` avec `MASTER` et `Main` compactées (`git pack-refs --all`), plus `develop` et `DEVELOP`, qui vérifie le code 1 et le commit inchangé de la branche protégée. Critères de l'issue inchangés (CS-07 y est déjà ; CA-19 relève de 009-04).
- 2026-11-25 (revue 5) : test cs07_ des six casses fait (ed78cbf) ; APPROUVÉ ; casse des autres branches, préfixes `refs/` et lien symbolique reportés au besoin F-20 (décision de l'utilisateur).
- FIN-ISSUE OK 009-03 9b97a6d : 2995 tests, 0 échec, 0 ignoré
