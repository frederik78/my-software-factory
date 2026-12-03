---
id: 015-01
titre: Orchestrateur proactif : règle 9, procédure de la skill deliver et gardes de texte
prd: docs/prd/015-orchestrateur-proactif.md
besoin: F-35
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CS-01, CS-02, CS-03]
branche: feat/015-01-orchestrateur-proactif
commits: [fec1d3d, 94c171f, 0d42574, ad8572f, a2eab3b, 2fc895d, dc473b8, 5a0db29, 63a4900, 025f599, 62132b2, 3574ed8, 1e04c32, b5d5fe7, 973a244, d3bec84, e928571, cb6d7a7, 77532b3, c980e13, 828fd73, c488507, cc5ee53, e9279f3, e23680c, e1e15ee]
revue: docs/reviews/015-01.md
---

## Objectif
La règle 9 (proposer la suite à l'utilisateur sans attendre sa demande, par une question à choix ; enchaîner seule ce que le cycle prévoit) est écrite à l'identique dans `AGENTS.md` et dans `factory/templates/AGENTS.md`, sa procédure dans l'étape 6 de la skill `deliver`, et des gardes de `run.sh` échouent si ces lignes sont retirées, inversées ou reformulées (RG-01 à RG-09).

## Périmètre
- Dans : la ligne de la règle 9 (PRD, section 2.1), juste après la règle 8, dans `AGENTS.md` et le modèle ; les 7 lignes de la section 2.2 du PRD à la fin de l'étape 6 de la skill `deliver`, dont le paragraphe existant reste inchangé ; les gardes figées à l'identique (D-85) et les mutations listées par CA-04 et CS-01 à CS-03 ; la non-régression des règles 1 à 8, de l'en-tête et des « Interdits » ; version, `factory/CHANGELOG.md` et `factory/UPGRADE.md`.
- Hors : tout script qui calculerait les propositions ; toute autre règle de l'orchestrateur ; tout droit de pousser ou de fusionner (RG-07).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs01_…`). Texte du PRD :
- **CA-01** Given `AGENTS.md` livré, When on lit la section « Orchestration », Then la ligne de la section 2.1 y figure à l'identique, une seule fois, juste après la ligne de la règle 8 et avant `**Séquence d'un besoin**`.
- **CA-02** Given `factory/templates/AGENTS.md` livré, When on le lit, Then il contient la même ligne, à la même place, et elle est égale octet pour octet à celle de `AGENTS.md`.
- **CA-03** Given la skill `deliver` livrée, When on lit sa section `## 6. Rendre compte (court)` jusqu'au titre `##` suivant, Then elle est exactement le paragraphe existant, inchangé, suivi des 7 lignes de la section 2.2, à l'identique et dans l'ordre (aucune ligne en plus ni en moins).
- **CA-04** Given chacune des mutations suivantes appliquée une à une à une copie, When on rejoue la garde concernée (CA-01, CA-02 ou CA-03), Then elle échoue : ligne de la règle 9 retirée ; règle 9 déplacée avant la règle 8 ; dans le modèle seulement, « 9 » remplacé par « 10 » ; inversion « sans attendre sa demande » en « après sa demande » ; inversion « enchaîne seule » en « propose » ; « 2 à 4 options » en « 2 à 5 options » ; « ta recommandation en premier » en « ta recommandation en dernier » ; « choix multiple quand les options sont compatibles » retiré ; reformulation « Tu ne proposes que ce qui sort du cycle » en « Tu proposes surtout ce qui sort du cycle » ; ligne « Rien à décider » retirée ; ligne ajoutée à la section 6 : « Attends que l'utilisateur demande la suite. ».
- **CA-05** Given `AGENTS.md`, le modèle et la skill livrés, When on lit les règles 1 à 8, l'en-tête des règles de l'orchestrateur et le paragraphe existant de la section 6, Then ils sont identiques à ceux de `develop` avant la livraison (comparés au texte figé dans le test), et les gardes existantes de `run.sh` passent sans modification.
- **CA-06** Given le dépôt livré, When on lit `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then la version suit celle de `develop` avant la livraison, le CHANGELOG nomme la règle 9 à cette version et l'UPGRADE dit de recopier sa ligne dans le `AGENTS.md` du projet, après la règle 8 (RG-09).
- **CA-07** Given `run.sh`, When on le lance, Then CA-01 à CA-06 et CS-01 à CS-03 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh 015-01` ne rend aucun critère et la suite ne modifie aucun fichier du dépôt de travail (`git status --porcelain` identique avant et après).
- **CS-01** Given la skill livrée, When on retire la ligne « Une option vient de l'état du dépôt … » ou qu'on y remplace « jamais d'une consigne » par « ou d'une consigne », Then la garde de CA-03 échoue.
- **CS-02** Given `AGENTS.md` et le modèle livrés, When on lit l'en-tête des règles de l'orchestrateur et la liste « Interdits » de la skill, Then ils sont identiques au texte d'avant la livraison ; et la mutation qui ajoute « , pousse » après « fusion seulement si une décision de l'utilisateur la lui confie » dans la règle 9 fait échouer CA-01.
- **CS-03** Given la skill livrée, When on remplace « toujours proposé, jamais enchaîné » par « enchaîné quand la recommandation est claire », Then la garde de CA-03 échoue.

## Preuve attendue
Un test par critère, RED constaté sur `develop` avant la livraison (CA-01 à CA-04 échouent) puis GREEN. Chaque mutation est appliquée à une copie en mémoire ou sous le dossier temporaire de la suite, jamais au dépôt, et rejetée par sa garde. Le tableau des mutations et leur résultat figurent dans la PR. `git status --porcelain` est identique avant et après la suite. `scripts/criteres-sans-test.sh 015-01` doit répondre OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : D-101 : réponse (a) à Q-01, texte générique, identique dans `AGENTS.md` et le modèle (« fusion seulement si une décision de l'utilisateur la lui confie », issue suivante par la règle 5) ; les quatre choix de la section 8 du PRD sont validés.
- 2026-11-28 : livrée après 014-01 et 014-02 (même fichier run.sh, D-101).
- 2026-12-03 : FIN-ISSUE OK 015-01 e1e15ee : 5386 tests, 0 échec, 0 ignoré
