---
id: 013-05
titre: Coût des livraisons : taille-revue.sh et revue réduite
prd: docs/prd/013-cout-des-livraisons.md
besoin: F-26
statut: Fait
depend_de: [013-03]
criteres: [CA-26, CA-27, CA-28, CA-29, CA-30, CS-10]
branche: feat/013-05-revue-proportionnee
commits: [928594b, d8c9f30, 206d5c7, 292ad6e, 3a22f65, c371fd0, fd9a8d3, f3462df, 8b64f70]
revue: docs/reviews/013-05.md
---

## Objectif
`scripts/taille-revue.sh <base>` classe une plage en `REVUE REDUITE` ou `REVUE COMPLETE` ; en mode parallèle, une petite issue est relue par le seul `code-reviewer` (D-94 à la place du tour final à trois relecteurs de D-84 pour ces issues) (RG-23 à RG-25).

## Périmètre
- Dans : commande `taille-revue.sh`, classement documentation et tests, seuil de 50 lignes, fichiers binaires, liste sensible, renommages, base non ancêtre, résolution de `DOSSIER_TESTS` comme `criteres-sans-test.sh` (RG-23) ; dans le noyau et l'annexe parallèle du skill : classement à chaque tour, lecture du diff par la session pour une entrée externe (RG-24), revue par le seul `code-reviewer` en mode parallèle, classement qui ne redescend pas, mode `unique` inchangé, D-94 à la place de D-84 pour ces issues (RG-25) ; en-tête du script (RG-34).
- Hors : découpage du skill (013-03) ; consignation (013-04) ; tours intermédiaires sur le diff et tour final (013-06) ; `factory/README.md`, `AGENTS.md`, version (013-06) ; mise à jour de la ligne D-84 du backlog (par l'utilisateur).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca26_…`, `cs10_…`). Texte du PRD :
- **CA-26** Given une plage qui ne modifie que des `.md` et des fichiers du dossier des tests (500 lignes), When on lance `taille-revue.sh <base>`, Then `REVUE REDUITE : documentation et tests seulement`.
- **CA-27** Given une plage de script de 49 lignes (sur une branche `feat/` puis `fix/`), puis 50, puis 3 lignes avec un fichier binaire, When on la classe, Then `REVUE REDUITE : 49 lignes modifiées` dans les deux premiers cas, puis `REVUE COMPLETE : …` deux fois.
- **CA-28** Given une ligne modifiée dans chaque fichier sensible de RG-23 (un `.md` compris : prompt de relecteur, skill `owasp-check`), When on classe, Then `REVUE COMPLETE` dont la raison nomme la catégorie.
- **CA-29** Given `DOSSIER_TESTS` réglé dans `.factory.conf` puis par la variable, When on classe une plage qui ne touche que ce dossier, Then la résolution est celle de `criteres-sans-test.sh`.
- **CA-30** Given le noyau du skill et l'annexe parallèle, When on les lit, Then ils disent : `taille-revue.sh` à chaque tour, lecture du diff par la session pour une entrée externe (rapport du developer jamais une preuve), revue par le seul `code-reviewer` en mode parallèle pour `REVUE REDUITE`, classement qui ne redescend pas, mode `unique` inchangé, et que D-94 remplace le tour final à trois relecteurs de D-84 pour ces issues.
- **CS-10** Given `taille-revue.sh` avec `<base>` valant `--output=x` ou un SHA inexistant, une base non ancêtre, un fichier renommé de `factory/claude/` vers `docs/x.md`, et un nom de fichier avec saut de ligne et ESC, When on classe, Then 64, 64, `REVUE COMPLETE`, `REVUE COMPLETE`, et la raison est neutralisée sur une ligne.

## Preuve attendue
Un test par critère, RED constaté puis GREEN (dépôts jetables pour le script, lecture du dépôt pour le skill) ; classement de quelques issues déjà livrées (dont des issues de documentation et de tests) avec leur sortie dans la PR ; `scripts/criteres-sans-test.sh 013-05` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : D-89 : F-32 (garde-fou d'écriture des tests) se livre avant les issues 013 ; ne pas démarrer cette issue avant sa clôture.
- 2026-11-28 : dépend de 013-03 (modifie le noyau et l'annexe parallèle) ; Q-04 (option A) : tout `.md` est de la documentation sauf la liste sensible, seuil de 50 lignes pour tout type d'issue ; D-84 reste valable hors tour final (limite d'itérations, garde de texte vers F-23).
- 2026-12-03 : FIN-ISSUE OK 013-05 8b64f70 : 5275 tests, 0 échec, 0 ignoré
