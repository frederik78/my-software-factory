# PRD 025 : `fin-issue.sh` lit le résumé « TESTS EN ECHEC » et refuse toute suite partielle

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Quand la suite de tests de la factory échoue, elle termine par un résumé `TESTS EN ECHEC : x sur n`. `scripts/fin-issue.sh` ne connaît que le résumé de réussite (`TESTS OK : …`) : il ne sait pas lire celui-ci. Il répond « nombre de tests ignorés illisible » au lieu de « x test(s) en échec », et, avec l'autorisation `FIN_ISSUE_IGNORES_AUTORISES=inconnu`, il accepterait même ce résumé sans broncher (la ligne OK disant « tests non comptés, ignorés inconnus »). Une suite partielle (`TESTS PARTIELS …`, lancée sur quelques sections seulement) n'a pas non plus de lecture propre : elle tombe dans le même « illisible ».

**Ce que ce besoin change** (F-18)
1. Le résumé `TESTS EN ECHEC : x sur n` donne la raison `x test(s) en échec` ; la dernière ligne de `FIN-ISSUE ECHEC` ne dit plus « illisible ».
2. Ce résumé n'est jamais accepté : ni avec `inconnu`, ni parce que le build rend 0, ni par une autorisation venue de l'environnement.
3. Un résumé `TESTS PARTIELS …` est toujours refusé, avec un message distinct (« suite partielle »), pour les mêmes raisons.
4. Un résumé de ces deux familles qui est illisible (nombres incohérents, texte inattendu) est toujours refusé, avec un message distinct.
5. Tout le reste est inchangé : les autres outils de test (Maven, pytest, jest…), `TESTS OK`, la ligne `FIN-ISSUE OK`.

**Hors de ce besoin** : le format de la dernière ligne `FIN-ISSUE` (figé par F-17) ; la clé `FIN_ISSUE_IGNORES_AUTORISES` elle-même (le PRD 020 la renomme : ce PRD écrit le nom que le dépôt porte aujourd'hui sur `develop`, et c'est le PRD 020 qui l'adapte) ; ce que produit `verify-clean.sh` (lu tel quel) ; le format des résumés des autres outils.

Besoin : F-18 (`backlog.md`, P2, défaut constaté le 2026-11-25 à la rédaction du PRD 012, Q-04 ; séparé de F-17 sur décision de l'utilisateur). Décisions de l'utilisateur au cadrage (2026-12-08) : section 8. Le « produit » est la factory (scripts bash) ; les noms de scripts et les textes de messages sont des contrats. Contraintes : bash 3.2 de macOS et bash 5, aucune dépendance ajoutée, aucun réseau. Pas d'ADR (aucune décision structurante).

## 1. Contexte et besoin

### Existant (observé dans `develop`)
- `fin-issue.sh` lance `verify-clean.sh`, puis lit la **dernière** ligne de sa sortie qui commence par `Tests : ` (résumé). Selon le début du résumé, il en tire le total, les échecs et les ignorés : Maven (`Tests run: `), unittest (`Ran `), jest (`Tests: `), node:test, suite de la factory réussie (`TESTS OK : n …`, zéro échec, zéro ignoré), pytest (`passed`/`failed`).
- Aucune branche ne reconnaît `TESTS EN ECHEC : x sur n` ni `TESTS PARTIELS …` : total, échecs et ignorés restent vides. Le script ajoute alors `nombre de tests ignorés illisible dans le résumé (« <résumé> »), aucun succès annoncé`, sauf si `FIN_ISSUE_IGNORES_AUTORISES` vaut `inconnu` : dans ce cas aucune raison n'est ajoutée et, si le build rend 0, la ligne finale est `FIN-ISSUE OK … : tests non comptés, ignorés inconnus (autorisé)`.
- Quand le build échoue (code non nul), la raison `build en échec (code N)` est déjà ajoutée ; le résumé illisible s'y ajoute.
- La raison `x test(s) en échec` existe déjà pour les autres outils (`<n> test(s) en échec`).
- Le message « illisible » recopie le résumé lu (donnée issue de la sortie du build).

### Supposé (à confirmer à la lecture de la suite de la factory au début de l'issue)
- Le résumé d'échec de la suite est de la forme exacte `TESTS EN ECHEC : <x> sur <n>` ; le résumé partiel commence par `TESTS PARTIELS` et peut être suivi de texte libre. Le PRD ne fige pas ce qui suit `TESTS PARTIELS` ni un éventuel complément après `<n>`.

## 2. Exigences et règles de gestion

### 2.1 Lecture du résumé d'échec
- **RG-01 (forme)** Un résumé qui commence par `TESTS EN ECHEC : ` et se lit `<x> sur <n>` (deux entiers décimaux, sans signe, de 1 à 9 chiffres chacun, séparés par ` sur `) est un résumé d'échec lisible. Tout texte après `<n>` est ignoré.
- **RG-02 (cohérence)** Il faut `1 <= x <= n`. Sinon (x nul, x supérieur à n, n nul, nombre de plus de 9 chiffres, texte non numérique, un seul nombre, signe) le résumé est **illisible** (RG-05).
- **RG-03 (raison)** Un résumé lisible ajoute la raison `x test(s) en échec` (même texte que pour les autres outils, `x` en décimal sans zéros de tête), et **aucune** raison « ignorés illisible ». Le nombre de tests ignorés reste inconnu mais n'est pas reproché.
- **RG-04 (jamais accepté)** Avec une raison d'échec, la dernière ligne est `FIN-ISSUE ECHEC : <raisons>` (code 1), quel que soit le code de sortie du build (0 compris), la valeur de `FIN_ISSUE_IGNORES_AUTORISES` (vide, nombre, `inconnu`) et sa source (`.factory.conf`, `.factory.local.conf`, variable `FACTORY_FIN_ISSUE_IGNORES_AUTORISES`). Quand le build échoue aussi, les deux raisons figurent, dans l'ordre : `build en échec (code N) ; x test(s) en échec`.

### 2.2 Suite partielle et résumé illisible
- **RG-05 (illisible)** Un résumé de la famille `TESTS EN ECHEC` qui n'est pas lisible (RG-01, RG-02) est refusé avec la raison `résumé de la suite de la factory illisible : aucun succès annoncé`, même avec `inconnu`, même si le build rend 0. Cette raison ne recopie pas le résumé.
- **RG-06 (partielle)** Un résumé qui commence par `TESTS PARTIELS` (quelle que soit la suite du texte) est refusé avec la raison `suite de tests partielle : aucun succès annoncé`, même avec `inconnu`, même si le build rend 0. Ce message est distinct de « illisible » et de « x test(s) en échec ». Cette raison ne recopie pas le résumé.
- **RG-07 (étendue de `inconnu`)** [À CLARIFIER Q-01] `inconnu` continue à tolérer un résumé sans nombre lisible venu **d'un autre outil** de test (comportement actuel). Lecture retenue : le refus « toujours » de la décision de l'utilisateur vise les deux familles de la suite de la factory (`TESTS EN ECHEC`, `TESTS PARTIELS`), pas tous les résumés illisibles.

### 2.3 Inchangé
- **RG-08 (non-régression)** Pour tout résumé qui ne commence ni par `TESTS EN ECHEC` ni par `TESTS PARTIELS` : mêmes raisons, mêmes lignes `FIN-ISSUE OK` / `FIN-ISSUE ECHEC`, mêmes codes. La ligne `FIN-ISSUE OK` (format, notes) n'est pas modifiée ; la première ligne de sortie (`Commit vérifié : …`) et la sortie recopiée de `verify-clean.sh` non plus.
- **RG-09 (documentation)** L'en-tête de `fin-issue.sh` (aide) décrit le nouveau comportement ; le passage qui dit que `inconnu` tolère « un résumé sans nombre lisible » précise l'exception des deux familles. Les passages de `factory/README.md` et des PRD qui disent le contraire sont listés pour mise à jour par la session (la clôture), non modifiés ici.
- **RG-10 (version)** Le script livré aux projets change : `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` suivent la règle de versionnement de la factory (`factory/README.md`) ; aucun prompt ni empreinte de prompt n'est modifié par ce besoin.

## 3. Modèle de données
Aucune donnée persistante, aucune clé de configuration nouvelle. Entrée : le résumé (une ligne de texte, donnée non fiable issue de la sortie du build). Sortie : raisons et dernière ligne de `fin-issue.sh`.

## 4. Messages (contrats)
| Cas | Raison ajoutée à `FIN-ISSUE ECHEC : …` |
|---|---|
| Résumé d'échec lisible | `x test(s) en échec` |
| Résumé de la famille d'échec illisible | `résumé de la suite de la factory illisible : aucun succès annoncé` |
| Suite partielle | `suite de tests partielle : aucun succès annoncé` |
Les raisons sont séparées par ` ; `, comme aujourd'hui.

## 5. Cas limites
- `TESTS EN ECHEC : 3 sur 40` + build 0 + `inconnu` : refusé (RG-04).
- `TESTS EN ECHEC : 0 sur 40` : incohérent, illisible (RG-02).
- `TESTS EN ECHEC : 50 sur 40`, `TESTS EN ECHEC : 3`, `TESTS EN ECHEC : trois sur 40`, `TESTS EN ECHEC : -3 sur 40`, `TESTS EN ECHEC : 1234567890 sur 99` : illisibles.
- Plusieurs lignes `Tests : ` : la dernière est lue, comme aujourd'hui.
- Résumé `TESTS PARTIELS` seul, ou suivi de nombres, ou de texte : partiel dans tous les cas.
- Un résumé d'un autre outil qui contient la chaîne `TESTS EN ECHEC` ailleurs qu'au début : non concerné (la famille se reconnaît au début du résumé).

## 6. Critères d'acceptation
Les tests sont dans `factory/scripts/tests/fin-issue.sh` (dépôts jetables, `verify-clean.sh` doublé par un script qui rend la sortie voulue et le code voulu, comme les cas existants), nommés `ca01_…`, `cs01_…`. **Preuve avant / après** : sur `develop`, CA-01 donne « illisible » et CA-02 donne `FIN-ISSUE OK` ; après, ils échouent comme décrit.

- **CA-01** Given un build qui rend le code 1 avec le résumé `Tests : TESTS EN ECHEC : 3 sur 40`, When `fin-issue.sh` s'exécute, Then la dernière ligne est `FIN-ISSUE ECHEC : build en échec (code 1) ; 3 test(s) en échec`, le code est 1 et la ligne ne contient pas « illisible ».
- **CA-02** Given un build qui rend le code 0 avec ce résumé et `FIN_ISSUE_IGNORES_AUTORISES=inconnu` (dans `.factory.conf`), When `fin-issue.sh` s'exécute, Then la dernière ligne est `FIN-ISSUE ECHEC : 3 test(s) en échec`, le code est 1, et aucune ligne `FIN-ISSUE OK` n'est écrite.
- **CA-03** Given le même résumé, le build à 0 et chaque autorisation (vide, `0`, `5`, `inconnu`) ou chaque source (`.factory.local.conf`, variable `FACTORY_FIN_ISSUE_IGNORES_AUTORISES`), When `fin-issue.sh` s'exécute, Then le résultat est le même qu'en CA-02 ; Given `1 sur 1` et `12 sur 345`, Then la raison dit `1 test(s) en échec` et `12 test(s) en échec`.
- **CA-04** Given les résumés `TESTS EN ECHEC : 0 sur 40`, `… : 50 sur 40`, `… : 3`, `… : trois sur 40`, `… : -3 sur 40`, `… : 1234567890 sur 99`, `… : 3 sur 0` et `TESTS EN ECHEC :`, When `fin-issue.sh` s'exécute avec un build à 0 et `inconnu`, Then chacun rend `FIN-ISSUE ECHEC : résumé de la suite de la factory illisible : aucun succès annoncé` (un cas de test par résumé).
- **CA-05** Given un résumé `Tests : TESTS PARTIELS 3 sections sur 40` (puis `TESTS PARTIELS` seul, puis `TESTS PARTIELS : x`), un build à 0 et `inconnu`, When `fin-issue.sh` s'exécute, Then la dernière ligne est `FIN-ISSUE ECHEC : suite de tests partielle : aucun succès annoncé`, le code est 1 ; Given les mêmes avec une autorisation vide ou `5`, Then le même résultat.
- **CA-06** Given un build à 1 avec `TESTS PARTIELS …`, When `fin-issue.sh` s'exécute, Then les deux raisons figurent : `build en échec (code 1) ; suite de tests partielle : aucun succès annoncé`.
- **CA-07** Given un résumé `TESTS OK : 120 …`, puis Maven, pytest, jest, node:test, unittest (réussis, avec et sans ignorés), puis un résumé illisible d'un autre outil avec `inconnu` et sans, When `fin-issue.sh` s'exécute, Then chaque dernière ligne est identique, octet pour octet, à celle de `develop` avant la livraison (fichiers de référence tirés de la version précédente).
- **CA-08** Given un résumé d'échec lisible suivi, plus loin dans la sortie, d'un résumé `TESTS OK : 5 …` (dernière ligne `Tests : `), When `fin-issue.sh` s'exécute, Then le résumé lu est le dernier (comportement actuel inchangé : succès si le build rend 0).
- **CA-09** Given l'en-tête (aide) de `fin-issue.sh`, When on le lit, Then il nomme `TESTS EN ECHEC` et `TESTS PARTIELS`, dit qu'ils sont toujours refusés et précise la portée de `inconnu` ; Given `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md`, Then ils décrivent le changement ; Given les fichiers de prompts, Then ils sont identiques à `develop`.
- **CA-10** Given `run.sh`, When on le lance, Then CA-01 à CA-09 et CS-01 à CS-03 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour les issues de ce PRD, et la suite ne modifie aucun fichier du dépôt de travail.

## 7. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : la fiabilité du feu vert de fin d'issue (un faux OK laisserait fusionner une branche rouge) ; l'intégrité de la sortie du script.
- **Acteurs** : un test ou un build qui écrit un résumé forgé ou hostile ; un contributeur qui règle l'autorisation (fichier de configuration, variable d'environnement, arguments de build).
- **Points d'entrée** : le résumé (ligne lue dans la sortie du build, donnée non fiable) ; `FIN_ISSUE_IGNORES_AUTORISES` et ses sources.

### Catégories
- **A03 Injection** : le résumé est lu comme du texte : jamais évalué (`eval`, substitution), jamais utilisé comme motif ou option ; les nombres sont extraits par liste blanche de chiffres, bornés à 9 chiffres (pas de dépassement d'arithmétique). Les nouvelles raisons ne recopient pas le résumé (CS-01).
- **A04 Conception** : refus par défaut : tout résumé de la famille de la suite qui n'est pas un succès lisible est un échec ; aucune autorisation ne peut le lever (CS-02).
- **A05 Configuration** : l'autorisation `inconnu` ne couvre que les résumés des autres outils ; une valeur venue de l'environnement ne contourne pas le refus (CS-02).
- **A08 Intégrité** : aucune dépendance ajoutée ; seuls `fin-issue.sh`, ses tests, la documentation et la version changent (CS-03).
- **A01, A02, A06, A07, A09, A10** : non applicables (aucune ressource, secret, dépendance, identité, journal ni requête sortante).

### Validation des entrées
- Résumé : forme `TESTS EN ECHEC : <x> sur <n>`, entiers de 1 à 9 chiffres, `1 <= x <= n` ; tout le reste de la famille est refusé (RG-02, RG-05). La ligne lue s'arrête au saut de ligne, comme aujourd'hui.
- `FIN_ISSUE_IGNORES_AUTORISES` : validation inchangée (vide, entier, `inconnu` ; autre valeur = code 64).

### Critères d'acceptation de sécurité
- **CS-01** Given un résumé hostile (`TESTS EN ECHEC : $(touch pwned) sur 40`, `` `id` ``, `3 sur 40; rm -rf x`, séquences d'échappement et retour chariot, 10 000 caractères, nombre de 30 chiffres), When `fin-issue.sh` s'exécute, Then aucun fichier `pwned` n'est créé, la dernière ligne est un `FIN-ISSUE ECHEC` d'une seule ligne, et elle ne contient ni caractère de contrôle ni le texte du résumé.
- **CS-02** Given un résumé `TESTS EN ECHEC : 3 sur 40` ou `TESTS PARTIELS …` et chaque moyen d'autoriser (`.factory.conf`, `.factory.local.conf`, `FACTORY_FIN_ISSUE_IGNORES_AUTORISES`, variable `FIN_ISSUE_IGNORES_AUTORISES`, arguments de build après `--`), When `fin-issue.sh` s'exécute avec un build à 0, Then le résultat est toujours `FIN-ISSUE ECHEC`.
- **CS-03** Given la branche livrée, When on liste les fichiers modifiés par rapport à `develop`, Then tous sont `factory/scripts/fin-issue.sh`, sous `factory/scripts/tests/`, `docs/`, `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` ou `backlog.md` (statuts) ; aucun prompt, aucune règle de refus, aucun autre script ne change.

## 8. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| Utilisateur, 2026-12-08 | Trois PRD, un par besoin | ce document (F-18 seul) |
| Utilisateur, 2026-12-08 | `TESTS EN ECHEC : x sur n` donne `x test(s) en échec` | RG-01 à RG-03, CA-01 à CA-03 |
| Utilisateur, 2026-12-08 | Résumé partiel ou illisible toujours refusé, même avec `inconnu`, message distinct « suite partielle », le build à 0 n'y change rien | RG-04 à RG-07, CA-02 à CA-06, CS-02 |
| Utilisateur, 2026-12-08 | Nom de clé : celui du dépôt (`FIN_ISSUE_IGNORES_AUTORISES`) ; le PRD 020 le renomme | Hors de ce besoin |

## 9. Questions
- **Q-01** [À CLARIFIER] Étendue de « illisible » : la décision dit qu'un résumé partiel « ou illisible » est toujours refusé, même avec `inconnu`. Lecture retenue provisoirement (RG-07) : cela vise les deux familles de la suite de la factory ; `inconnu` garde sa tolérance pour les résumés sans nombre lisible d'**autres outils**. Options : (a) cette lecture ; (b) tout résumé illisible est refusé, `inconnu` ne tolère plus rien (la valeur devient sans effet : il faudrait la retirer, ce qui touche le PRD 020) ; (c) comme (a), mais `inconnu` ne tolère plus que les résumés d'outils nommés. Recommandation : (a).

## 10. Découpage proposé (issues)
| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 025-01 | Lecture du résumé d'échec : raison `x test(s) en échec`, refus quel que soit le build et l'autorisation, résumé illisible refusé, entrées hostiles | CA-01 à CA-04, CS-01, CS-02 | aucune |
| 025-02 | Suite partielle, non-régression des autres résumés, documentation, version, preuve de la suite | CA-05 à CA-10, CS-03 | 025-01 |

Chaque critère (CA-01 à CA-10, CS-01 à CS-03) figure dans exactement une issue ; 6 et 7 critères, sous la limite de 10 (`MAX_CRITERES_ISSUE`).
