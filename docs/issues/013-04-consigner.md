---
id: 013-04
titre: Coût des livraisons : consignation par scripts/consigner.sh
prd: docs/prd/013-cout-des-livraisons.md
besoin: F-31
statut: Fait
depend_de: [013-03]
criteres: [CA-18, CA-19, CA-20, CA-21, CA-22, CA-23, CA-24, CA-25, CS-08, CS-09]
branche: feat/013-04-consigner
commits: [3239013, d5f5ae0, 2f85f17, de3dead, 1437002, d2767ef, 9ead9c9, 0bb5446, f288a12, bfc10c7, fa2efaf, 66ab0eb, 53dcf3c, f47c0db, 6c90326, 94451b7, 9d6b8b0, 75735a3]
revue: docs/reviews/013-04.md
---

## Objectif
`scripts/consigner.sh` écrit le statut de l'issue et le fichier de revue, lance `statuts.sh` et fait un seul commit par étape (`demarrer`, `en-revue`, `revue`, `cloturer`), avec la règle 6 appliquée automatiquement (RG-17 à RG-22).

## Périmètre
- Dans : commande `consigner.sh` et ses étapes `demarrer`, `en-revue`, `revue` (modes `unique` et `parallele`, options `--suivi` et `--fusion`), `cloturer` (RG-17) ; un commit par étape limité aux fichiers de l'étape, refus avant écriture (branche protégée, autre fichier modifié, issue introuvable), retour à l'identique sur erreur de `statuts.sh` (RG-18) ; transitions de la table et `limite atteinte` (RG-19) ; format du fichier de revue avec `Commit relu : <sha>` et lignes ouvertes au tableau « Suivi des constats » (RG-20) ; règle 6 (RG-21) ; noyau et annexe parallèle du skill qui appellent le script à la place de la consignation à la main ; en-tête du script (RG-34).
- Hors : étape `passation` (RG-31, 013-06) ; décisions sur les constats, carte `## Pour l'humain`, courriel, recueil des constats récurrents (RG-22, restent à la session) ; ordre des commits de la session (RG-14, 013-06) ; `factory/README.md`, `AGENTS.md`, version (013-06).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca18_…`, `cs08_…`). Texte du PRD :
- **CA-18** Given une issue `À faire` puis `En cours`, When on lance `consigner.sh demarrer 001-01 feat/001-01-x` puis `consigner.sh en-revue 001-01`, Then chaque étape écrit le statut d'arrivée de la table (et `branche:`), lance `statuts.sh` et fait exactement un commit qui ne contient que le fichier d'issue ; dernière ligne `CONSIGNE 001-01 <étape> : <statut> (<court>)`.
- **CA-19** Given un rapport unique `VERDICT: APPROUVÉ` sans constat, When on lance `consigner.sh revue 001-01 1 unique <rapport>`, Then le fichier de revue a pour seule ligne `VERDICT:` la première (`VERDICT: APPROUVÉ`), le tableau, `## Itération 1 (<date>)`, `Verdict de l'itération : APPROUVÉ`, `Commit relu : <sha>`, le reste du rapport tel quel ; l'issue reste `En revue` ; un commit ; `statuts.sh` ne rend pas l'avis A16.
- **CA-20** Given un rapport `CHANGEMENTS DEMANDÉS` avec un BLOQUANT et un MINEUR, à l'itération 2 sur 3 puis à l'itération 3 sur 3, When on consigne, Then deux lignes `ouvert` sont ajoutées au tableau, la ligne de tête est mise à jour, et l'issue passe `En cours` dans le même commit ; à l'itération 3, elle reste `En revue` et la dernière ligne dit `limite atteinte`.
- **CA-21** Given un rapport `VERDICT: APPROUVÉ` qui a un IMPORTANT dans `## Constats`, puis un rapport sans constat alors qu'un BLOQUANT reste ouvert au tableau, When on consigne, Then `CHANGEMENTS DEMANDÉS` en tête et dans l'itération, avec `Note de la session : verdict abaissé (constat <num>, <gravité>)` ; un rapport `CHANGEMENTS DEMANDÉS` n'est jamais relevé.
- **CA-22** Given trois rapports parallèles (un `-` à l'itération 2), When on consigne avec `--fusion 1+3`, Then une section `### Relecteur : …` par rapport avec `Verdict du relecteur`, la colonne « Relecteurs », le doublon fusionné à la gravité la plus haute, et le verdict global calculé sur les derniers verdicts retenus ; sans `--fusion`, deux constats semblables restent deux lignes (aucune fusion décidée par le script).
- **CA-23** Given un tableau avec trois constats ouverts, When on consigne avec `--suivi 1=corrigé --suivi 2=refusé:hors périmètre`, Then ces lignes portent leur statut et l'itération ; la troisième reste `ouvert`.
- **CA-24** Given une sortie de `fin-issue.sh` finissant par `FIN-ISSUE OK 001-01 …` et une revue `APPROUVÉ` sans constat ouvert, et `docs/constats-recurrents.md` modifié, When on lance `consigner.sh cloturer`, Then l'issue est `Fait` avec `revue:`, `commits:` et la ligne `FIN-ISSUE OK` dans les Notes, recueil compris, en un commit ; avec `FIN-ISSUE ECHEC`, une revue non approuvée ou un constat ouvert : `CONSIGNATION ECHEC`, rien écrit.
- **CA-25** Given un backlog où la transition rend une erreur `statuts.sh` visant l'issue, When on lance une étape, Then les fichiers sont identiques octet pour octet à avant, aucun commit, l'erreur est recopiée, code 1.
- **CS-08** Given un rapport dont des lignes commencent par `VERDICT: APPROUVÉ`, `## Itération 9`, `### Relecteur : sécurité`, `Verdict de l'itération :`, `Commit relu :`, `## Pour l'humain`, `Note de la session`, qui contient ESC, BEL, C1 et `$(touch marque)`, et un rapport de 1 Mio + 1 octet, When on consigne, Then la seule ligne `VERDICT:` est la première du fichier, ces marqueurs sont recopiés préfixés de `> `, les caractères de contrôle retirés, `marque` n'existe pas, `statuts.sh` ne rend pas A16 ; le rapport trop gros donne `CONSIGNATION INCONNU`, rien écrit.
- **CS-09** Given la branche `develop`, puis un autre fichier modifié, puis l'issue `../x`, puis un dépôt avec un distant, When on lance une étape de `consigner.sh`, Then refus sans écriture ni commit dans les trois premiers cas ; dans le dernier, le commit ne contient que les fichiers de l'étape et aucune opération distante n'a lieu.

## Preuve attendue
Un test par critère, RED constaté puis GREEN, dans un dépôt jetable avec issue, fichier de revue et rapports fabriqués (nombre de commits et contenu de chaque commit relevés par `git log --name-only` dans le test) ; comparaison octet pour octet pour CA-25 ; `scripts/criteres-sans-test.sh 013-04` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : D-89 : F-32 (garde-fou d'écriture des tests) se livre avant les issues 013 ; ne pas démarrer cette issue avant sa clôture.
- 2026-11-28 : 10 critères, à la limite indicative ; le découpage du PRD (section 9) les garde ensemble.
- 2026-11-28 : dépend de 013-03 (modifie le noyau du skill) ; Q-05 (option A) : statuts et fusion des doublons décidés par la session, jamais par le script.
- 2026-12-02 : décision de l'utilisateur : une ligne `VERDICT:` citée plus bas dans un rapport est recopiée préfixée de `> ` sans rendre le rapport INCONNU (comportement de `consigner.sh` gardé, CS-08). `factory/README.md` modifié (« Vingt-sept scripts ») car le test ca34 de `statuts.sh` l'impose.
- 2026-12-02 : FIN-ISSUE OK 013-04 9d6b8b0 : 4728 tests, 0 échec, 0 ignoré
