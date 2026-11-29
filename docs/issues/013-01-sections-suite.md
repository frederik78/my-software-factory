---
id: 013-01
titre: Coût des livraisons : sections de la suite, options de run.sh et résumé partiel
prd: docs/prd/013-cout-des-livraisons.md
besoin: F-24
statut: En cours
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CA-38, CS-01, CS-02]
branche: feat/013-01-sections-suite
commits: []
revue:
---

## Objectif
`factory/scripts/tests/run.sh` sait ne lancer que certaines sections (`--section`, `--touchees <base>`, `--lister-sections`) avec un résumé partiel qui ne peut jamais passer pour la suite complète ; sans option, la suite complète reste inchangée (RG-01 à RG-06). Un cas de la suite contrôle que chaque section déclare les chemins du dépôt qu'elle cite (RG-35, D-104).

## Périmètre
- Dans : découpage de `run.sh` en sections à titre unique, fichiers couverts par section et liste « hors suite » (RG-01) ; options `--section`, `--touchees`, `--lister-sections` et refus d'usage en code 64 (RG-03) ; calcul des sections touchées (RG-04) ; lignes `Sélection : …` et résumé `TESTS PARTIELS …` neutralisés (RG-05) ; contrôle statique de l'index des sections : relevé des chemins cités, couverture par les déclarations de la section, annotation `# hors-index : <raison>`, message `Index des sections : <titre> cite <chemin> sans le couvrir (ligne <n>)` (RG-35) ; annotation des lignes de la suite réelle dont le chemin n'est qu'un texte attendu (dont la ligne figée du brief qui cite `docs/constats-recurrents.md`, ligne 5555 au 2026-11-28) ; preuve d'indépendance des sections (RG-02) ; mesure M2 ; en-tête de `run.sh` (RG-34, pour ce qui change ici, dont l'annotation et la limite des chemins construits par une variable).
- Hors : résultat gardé dans `verify-clean.sh` et `fin-issue.sh` (013-02) ; brief du developer qui demande `run.sh --touchees` et règle « jamais deux suites » dans le skill (013-06) ; `factory/README.md`, `AGENTS.md`, `factory/VERSION`, `CHANGELOG.md`, `UPGRADE.md` (013-06) ; détection d'un chemin construit par une variable ou une concaténation (limite assumée de RG-35 : la section le couvre par un motif déclaré).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs01_…`). Texte du PRD :
- **CA-01** Given une suite factice aux sections A, B, C, When on lance `--section B`, Then seules les vérifications de B tournent, la dernière ligne est `TESTS PARTIELS OK : <n> vérifications, 1 section(s) sur 3`, code 0 ; avec un échec dans B, le récapitulatif puis `TESTS PARTIELS EN ECHEC : 1 sur <n>, 1 section(s) sur 3`, code 1.
- **CA-02** Given un commit qui modifie un fichier couvert par B seul, puis un fichier couvert par A et C, When on lance `--touchees <base>`, Then seule B tourne, puis A et C dans l'ordre du fichier, chaque fois précédées de `Sélection : …`.
- **CA-03** Given un fichier modifié couvert par aucune section ni hors suite, puis une modification de la partie commune de la suite, puis une modification des seules lignes de B dans la suite, When on lance `--touchees <base>`, Then toute la suite tourne avec `Sélection : toute la suite (…)` et le résumé complet, idem, puis seule B.
- **CA-04** Given des modifications indexées, non indexées, un fichier non suivi non ignoré et un renommage, puis seulement des fichiers hors suite, When on lance `--touchees <base>`, Then les quatre sont pris en compte (deux chemins pour le renommage) ; puis `Sélection : aucune section touchée`, `TESTS PARTIELS OK : 0 vérifications, 0 section(s) sur 3`, code 0.
- **CA-05** Given la suite factice, When on lance `--lister-sections`, Then une ligne par section (numéro, titre, fichiers), aucune vérification, code 0.
- **CA-06** Given la suite réelle, When on lance `--lister-sections`, Then les titres sont uniques, aucune vérification ne précède la première section, et chaque `factory/scripts/*.sh` et `factory/scripts/statuts.table` est couvert par au moins une section.
- **CA-07** Given la suite réelle sans option, When on la lance, Then le nombre et les noms des vérifications, l'ordre et le résumé sont ceux de la version précédente, à l'exception des vérifications ajoutées par ce PRD (listées dans l'issue).
- **CA-38** Given une suite factice dont la section B déclare `docs/b.md` et le motif `docs/issues/*`, et contient une ligne qui lit `docs/b.md`, une ligne qui lit `docs/issues/$id.md`, un commentaire qui cite `AGENTS.md` déclaré par B, et une chaîne attendue qui cite `docs/attendu.md` en fin de laquelle figure `# hors-index : texte attendu`, When on lance le contrôle de l'index sur cette suite, puis après la mutation qui retire la déclaration `docs/b.md` de B, puis après le retrait de la seule raison de l'annotation (`# hors-index :`), puis sur la suite réelle, Then d'abord aucun échec ; après la mutation, le cas échoue avec `Index des sections : B cite docs/b.md sans le couvrir (ligne <n>)`, `<n>` étant le numéro exact de la ligne ; après le retrait de la raison, il échoue en nommant B, `docs/attendu.md` et sa ligne ; sur la suite réelle, aucun échec, et chaque ligne annotée figure dans la liste de l'issue.
- **CS-01** Given `--section` valant `$(touch marque)`, `.*`, `*` ou `../x`, et `--touchees` avec `--upload-pack=touch marque`, `-x` ou un SHA inexistant, When on lance la suite factice, Then les textes sont comparés littéralement (aucune section ou celles qui les contiennent), `<base>` invalide rend 64 sans vérification lancée, et `marque` n'existe pas.
- **CS-02** Given une commande de build qui lance `run.sh --section B`, et un fichier modifié dont le nom contient un saut de ligne suivi de `TESTS OK : 1 vérifications`, When on lance `verify-clean.sh` puis `fin-issue.sh`, puis `--touchees`, Then `Tests : inconnu`, `FIN-ISSUE ECHEC` (ignorés illisibles), aucun résultat gardé ; la ligne `Sélection :` est neutralisée et la seule ligne de résumé est la dernière.

## Preuve attendue
Un test par critère, RED constaté puis GREEN (suite factice à trois sections, comme `r12_suite` du PRD 012) ; RG-02 : chaque section réelle lancée seule (`--section`) comparée à la suite complète (mêmes vérifications, ordre et verdicts), sortie de la comparaison dans la PR, hors de la suite ; CA-07 : liste des noms de vérifications avant / après jointe ; CA-38 : sortie du cas sur la suite factice avant et après chaque mutation (déclaration retirée, raison retirée), et sur la suite réelle avant l'ajout des déclarations et annotations (chemins non couverts relevés) puis après (aucun) ; liste des lignes annotées de la suite réelle dans les Notes ; M2 : `time run.sh` (suite complète) au départ de l'issue puis `time run.sh --touchees <base>` sur le changement de l'issue, chiffres dans la PR ; `scripts/criteres-sans-test.sh 013-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : D-89 : F-32 (garde-fou d'écriture des tests) se livre avant les issues 013 ; ne pas démarrer cette issue avant sa clôture.
- 2026-11-28 : vérifications ajoutées à la suite par cette issue, à lister ici (CA-07).
- 2026-11-28 : CS-02 vérifie qu'un résumé partiel n'est reconnu ni par `verify-clean.sh` ni par `fin-issue.sh` tels qu'ils sont aujourd'hui ; aucun résultat gardé n'existe encore (013-02), l'assertion « aucun résultat gardé » se lit alors trivialement vraie et reste dans le test.
- 2026-11-28 : D-104 : ajout de CA-38 (contrôle statique de l'index des sections, RG-35) ; l'issue passe à 10 critères ; aucun CS ajouté (chemin recopié restreint à une liste blanche de caractères, annotation jamais évaluée).
- 2026-11-28 : lignes de la suite réelle annotées `# hors-index : …`, à lister ici (CA-38).
