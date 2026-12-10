---
id: 008-03
titre: Boucle du dashboard : coût, documentation, version et non-régression
prd: docs/prd/008-boucle-dashboard-code-a-jour.md
besoin: F-11
statut: Fait
depend_de: [008-01, 008-02]
criteres: [CA-11, CA-12, CA-13, CA-14, CA-15, CA-16]
branche: feat/008-03-cout-documentation-version
commits: [0ff203f, 5fa60e1, a2803ac, aa1e5b4, 8178bc9, 6461a4b, 9d6f3c5, f8058f7, 743805b, d6c0275, b5fe370]
revue: docs/reviews/008-03.md
---

## Objectif
Coût (Git), documentation, version, CHANGELOG et UPGRADE, tests regroupés à durée bornée, non-régression.

## Périmètre
- Dans : Coût (Git), documentation, version, CHANGELOG et UPGRADE, tests regroupés à durée bornée, non-régression.
- Hors : les autres issues du PRD 008 (voir le découpage de sa section 9).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, `scripts/criteres-sans-test.sh 008-03` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-08 : CA-15 : cas de lecture de textes modifiés, quatre appels de `doc_motifs` du cas `ca26` de `factory/scripts/tests/dashboard.sh` (section de l'issue 003-05) qui citaient l'ancienne phrase du README (« reste à jour ») : l'en-tête de `dashboard.sh`, deux passages de `factory/README.md` (table des scripts et paragraphe du dashboard), `AGENTS.md` et son modèle ; ils cherchent maintenant « recharge le code à chaque tour », car l'ancienne phrase est supprimée (CA-12). Aucun autre cas existant n'est modifié.
- 2026-12-08 : version 1.38.0 choisie (CA-13) : `factory/VERSION` de develop vaut 1.36.0 ; 1.37.0 est prise par la branche 018-04, 021-07 est en parallèle ; la session renumérote selon l'ordre de fusion (la constante `b3_livree` du cas `ca13` de `dashboard.sh`, le titre du CHANGELOG et de l'UPGRADE, `(1.38.0)` du README et `factory/VERSION` changent ensemble).
- 2026-12-08 : `ca11` sans RED (comportement existant, comme `ca10` de 008-02) ; utilité prouvée par mutation dans le worktree, puis rétablie : un appel `git rev-parse HEAD` par tour = « 58 appels Git pour 3 générations au lieu de 3 x 18 + 2 » ; une écriture de `backlog.md` par tour = différence de somme de contrôle relevée.
- 2026-12-08 : `ca11` compte, en plus de N fois une génération (18 appels dans le projet du cas), un coût de lancement de la boucle elle-même (1 appel, `git rev-parse --git-common-dir` en tête de `dashboard.sh`), mesuré avec une boucle d'une génération et exigé identique pour N = 3 : le coût ne croît pas avec le nombre de tours. Lecture du PRD « N fois celui d'une génération seule » à confirmer.
- 2026-12-08 : `ca14` : le seul `sleep 30` de la suite (contrôle de statuts doublé de `ca09`, repéré par `B8_LENT`) est exclu de la garde de durée : il est tué par le signal du cas et jamais attendu.
- 2026-12-08 : compteur « 273 vérifications » du README (ligne « Éprouvé ») remplacé par une formule sans nombre (au moins un cas par critère), pour ne plus périmer.
- 2026-12-08 : écart avec CA-15 (« seuls changent les cas de lecture de textes qui citaient l'ancienne phrase ») : les cas `ca29` de `factory/scripts/tests/doc-revue-parallele.sh` (issue 006-07) lisaient la version COURANTE comme celle qui a livré le PRD 006 (10 échecs avec 1.38.0, constatés par `run.sh --section version --section documentation`) ; ils lisent maintenant 1.36.0 en constante (comme `b3_livree` ici), la version courante devant être au moins 1.36.0 (6461a4b). Toute montée de version, dont 1.37.0 de 018-04, aurait cassé ces cas.
- 2026-12-09 : après la revue APPROUVÉ, commit de la session b5fe370 (test seul, `factory/scripts/tests/doc-controle-fusion.sh`) : les tests `ca21` de 006-07/018 exigeaient la version exacte 1.37.0 et échouaient avec 1.38.0 (3 échecs à `fin-issue.sh`) ; même assouplissement que 025-02 (`plus_recente_ou_egale`, diff identique). Pas de nouvelle revue : aucun code de production touché.
- 2026-12-09 : FIN-ISSUE OK 008-03 b5fe370 : 6389 tests, 0 échec, 0 ignoré
