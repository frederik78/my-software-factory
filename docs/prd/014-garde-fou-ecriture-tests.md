# PRD 014 : les tests de la factory n'écrivent jamais hors de leur dossier jetable

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** La suite `factory/scripts/tests/run.sh` crée ses dépôts de test sous un dossier temporaire, mais ses fonctions d'aide écrivent (`backlog.md`, `docs/issues/`, `docs/reviews/`) et commitent dans le dossier courant, quel qu'il soit. Le 2026-11-28, deux harnais de brouillon ont repris des morceaux de `run.sh` hors de ce dossier : un commit parasite `backlog` (auteur `t <t@t>`, 277070e) sur la branche d'une issue, puis un faux `backlog.md` et 42 issues `*-x.md` écrits dans `develop`. Dans le second cas, la fonction qui crée le dépôt jetable et s'y place manquait : l'appel a échoué (« commande introuvable »), et la suite du script a écrit là où il se trouvait (le script tourne sans arrêt sur erreur).

**Ce que ce besoin change**
1. **Garde-fou d'écriture** : toute fonction d'aide qui crée un dépôt de test, écrit un fichier de suivi ou commite refuse d'agir (rien écrit, message fixe, code 2) si le dossier courant ou le dossier visé n'est pas sous le dossier temporaire de la suite ; sans garde-fou disponible ou sans dossier temporaire reconnu, elle refuse aussi.
2. **Arrêt sur commande introuvable** : la suite, ou un extrait qui reprend son en-tête, s'arrête au premier appel d'une commande introuvable au lieu de continuer.
3. **Rien d'autre ne bouge** : les cas existants, leurs noms, leurs résultats et la ligne de résumé sont inchangés.

**Hors de ce besoin** : les écritures faites directement dans le corps de la suite, hors fonction d'aide (elles suivent toujours un `cd` vers un dépôt jetable ; un extrait sans en-tête qui les reprend n'est pas protégé, risque résiduel en section 6) ; les tests des projets qui utilisent la factory ; les harnais de brouillon eux-mêmes (leur règle d'usage relève de `docs/lessons.md`, tenu par la session).

**Comment lire la suite** : section 2, les règles (RG-xx) ; section 4, les messages ; section 5, 12 critères ; section 6, 5 critères de sécurité ; section 9, le découpage en 2 issues.

Besoin : F-32 (`backlog.md`, demandé par l'utilisateur le 2026-11-28 après les deux incidents). Décisions : D-89 (P1 à part, livré avant les optimisations de D-87), D-97 (ordre : F-32 avant les issues 013 et 006-07).
Le « produit » est la factory elle-même (scripts bash). Les textes de sortie et codes de sortie sont des contrats ; aucune structure de code n'est décrite. Contraintes : bash 3.2 de macOS, aucune dépendance ajoutée. Pas d'ADR.

## 1. Contexte et besoin

### Acteurs
- **Mainteneur, developer** : lancent `run.sh`, ou en reprennent un extrait dans un harnais de brouillon pour isoler un cas.
- **Session** : lit le résultat de `verify-clean.sh` et de `fin-issue.sh`, qui lancent la suite.

### Existant (observé dans `run.sh`)
- La suite tourne sous `set -uo pipefail`, sans arrêt sur erreur : une commande introuvable rend 127 et le script continue.
- Son en-tête crée le dossier temporaire par `mktemp -d "${TMPDIR:-/tmp}/factory-tests.XXXXXX"`, le supprime à la sortie et y place `HOME` ; chaque projet jetable est créé dessous.
- Fonctions d'aide qui créent un dépôt et s'y placent : `rat_depot`, `st_depot`, `bs_depot`, `pr_depot`, `a17_depot`, `b8_depot`, `rb_depot`, `nr_depot`, `cout_depot`, `rc8_depot`, etc. ; un projet vide renvoyé par la création (dossier temporaire inconnu) donne `cd ""`, qui ne change pas de dossier.
- Fonctions qui écrivent un fichier de suivi dans le dossier courant (`av_backlog`, `av_issue`, `st_backlog`, `st_issue`, `rat_issue`, `bs_issue`, `pr_issue`, `ro_issue`, `a17_issue`, `dp_backlog`, `nr_issue`…) ou dans un dossier passé en argument (`issue_id <projet>`, `issue_b` avec `DOSSIER_B`).
- Commits : l'enveloppe Git de test qui fixe l'auteur `t <t@t>` (y compris avec `-C <dossier>`), `rat_commit`, `commit_tout`, et des lignes `… add -A; … commit` dans le corps.

## 2. Exigences fonctionnelles et règles de gestion

Vocabulaire : **dossier temporaire** = le dossier créé par l'en-tête de la suite pour l'exécution en cours ; **sous** = égal au dossier temporaire ou descendant de lui, comparé sur les chemins physiques (liens symboliques résolus, `..` résolus), composant par composant ; **dossier visé** = le dossier où la fonction écrit (le dossier courant, ou le dossier passé en argument ou par variable) ou le dépôt dont elle change l'historique (`-C <dossier>` compris) ; **fonction d'aide d'écriture** = toute fonction de `run.sh` qui crée un dépôt de test, écrit `backlog.md` ou un fichier sous `docs/issues/` ou `docs/reviews/`, ou commite ; **dépôt factice** = un dépôt git créé par le test hors du dossier temporaire, dans un autre dossier jetable supprimé en fin de cas.

### 2.1 Garde-fou d'écriture (F-32, exigence 1)
- **RG-01 (refus)** Avant toute écriture, une fonction d'aide d'écriture vérifie que le dossier courant et le dossier visé sont sous le dossier temporaire. Sinon : elle n'écrit rien, ne crée rien, ne commite rien, écrit sur la sortie d'erreur la ligne `GARDE-FOU : écriture refusée hors du dossier temporaire de la suite (<fonction>)` et arrête le shell où elle est appelée avec le code 2 (dans un sous-shell, seul ce sous-shell s'arrête).
- **RG-02 (dossier temporaire reconnu)** Le dossier temporaire est refusé, donc toute écriture aussi, s'il est inconnu (variable absente ou vide), inexistant, s'il ne s'appelle pas `factory-tests.<suffixe>`, s'il est la racine du système, ou s'il est le dépôt de la factory, le dossier courant au lancement de la suite, ou un de leurs ancêtres.
- **RG-03 (fermé par défaut)** Une fonction d'aide d'écriture dont le garde-fou est indisponible (extrait qui reprend la fonction sans l'en-tête) n'écrit rien et rend un code non nul.
- **RG-04 (exhaustivité)** Toutes les fonctions d'aide d'écriture de `run.sh` portent le garde-fou, celles qui existent et celles qui seront ajoutées : un cas de la suite les recense mécaniquement dans le texte de `run.sh` et échoue en nommant toute fonction qui écrit ou commite sans refuser depuis un dépôt factice (CA-04).
- **RG-05 (sous le dossier temporaire, rien ne change)** Sous le dossier temporaire, chaque fonction écrit et commite exactement comme dans la version précédente.

### 2.2 Arrêt sur commande introuvable (F-32, exigence 2)
- **RG-06** Dans la suite, et dans tout extrait qui reprend son en-tête, l'appel d'une commande introuvable (code 127) arrête l'exécution : dernière ligne `GARDE-FOU : commande introuvable (<commande>, ligne <n>) : arrêt de la suite`, code 2, aucune ligne `TESTS OK` ni `TESTS EN ECHEC`, aucune commande suivante exécutée, dossier temporaire supprimé. Portée (D-128, limite assumée) : seule une commande introuvable dont le code 127 parvient au shell principal de la suite (ou de l'extrait) l'arrête, y compris quand une fonction ou une affectation `p="$(x)"` le lui rend, et quand un sous-shell `( x )` le lui rend en bash 4 et plus seulement (D-131 : en bash 3.2, la suite continue).
- **RG-07 (non concernés)** Une commande introuvable dans une condition (`if`, `while`, `&&`, `||`, `!`) ou lancée comme commande vérifiée par `verifier`, `verifier_exact` ou `verdict_cas` ne déclenche pas l'arrêt : ces cas gardent leur résultat actuel. Une commande introuvable dans le corps d'une fonction, dont le code n'est pas rendu au shell principal, ne le déclenche pas non plus (D-128).
- **RG-08 (pas de faux vert)** Un refus du garde-fou dans le shell principal de la suite l'arrête comme RG-06 (code 2, sans ligne de résumé) ; `verify-clean.sh` finit alors en `VERIFY ECHEC`, `fin-issue.sh` en `FIN-ISSUE ECHEC`.

### 2.3 Non-régression, documentation, version
- **RG-09** Sur la suite actuelle, aucun cas existant ne change de nom, de résultat ni de place ; la ligne de résumé ne change que par le nombre de vérifications ajoutées par ce PRD ; toute modification d'un cas existant est listée et justifiée dans l'issue. Surcoût de durée mesuré de la suite complète : au plus 5 %.
- **RG-10** L'en-tête de `run.sh` décrit en une ou deux phrases le garde-fou, l'arrêt sur commande introuvable et le code 2. Version suivante libre, entrée dans `factory/CHANGELOG.md` et `factory/UPGRADE.md` (comportement, migration « remplacer `factory/` », aucune donnée migrée).

## 3. Modèle de données
Aucun : pas de fichier ni de configuration ajoutés. État : dossier temporaire reconnu ou non (RG-02) ; dossier courant et dossier visé sous lui ou non.

## 4. Messages et codes
| Texte exact | Quand | Code |
|---|---|---|
| `GARDE-FOU : écriture refusée hors du dossier temporaire de la suite (<fonction>)` | RG-01, RG-02, RG-08 (sortie d'erreur) | 2 |
| `GARDE-FOU : commande introuvable (<commande>, ligne <n>) : arrêt de la suite` | RG-06 | 2 |

`<fonction>` est le nom de la fonction d'aide ; `<commande>` est neutralisé comme dans la suite (aucun caractère de contrôle) ; aucun chemin ni argument n'est recopié. Inchangés : `  ok`, `  ECHEC`, récapitulatif, `TESTS OK : <n> vérifications`, `TESTS EN ECHEC : <x> sur <n>`, codes 0 et 1.

## 5. Critères d'acceptation
Les tests sont dans `run.sh`, nommés `ca01_…`, `cs01_…`. Seams : appels des fonctions d'aide dans un sous-shell (`verifier`), depuis un dépôt factice créé par `mktemp -d` hors du dossier temporaire et supprimé en fin de cas, jamais le dépôt de travail ; extraits de `run.sh` et suites factices lancés comme processus séparés depuis ce dépôt factice. **Preuve avant / après** : `HEAD`, nombre de commits, `git status --porcelain --ignored` et liste triée des fichiers avec leur empreinte, relevés avant et après, identiques.

### Garde-fou
- **CA-01** Given un dépôt factice avec un commit, When on y appelle `av_backlog`, `av_issue`, `rat_issue`, une fonction qui écrit sous `docs/reviews/`, l'enveloppe Git de test avec `add -A` puis `commit`, `rat_commit` et `commit_tout`, Then chaque appel rend 2 avec la ligne de RG-01 qui nomme la fonction, et le dépôt factice est identique avant et après.
- **CA-02** Given un dépôt jetable sous le dossier temporaire, When on appelle les mêmes fonctions, Then elles écrivent et commitent comme dans la version précédente (mêmes fichiers, même contenu, un commit de plus par commit demandé).
- **CA-03** Given le dossier courant sous le dossier temporaire et un dossier visé dans le dépôt factice (`issue_id <dépôt factice>`, `issue_b` avec `DOSSIER_B` vers lui, l'enveloppe Git avec `-C <dépôt factice>`), When on les appelle, Then refus (code 2), dépôt factice identique.
- **CA-04** Given `run.sh`, When le cas d'inventaire recense les fonctions qui écrivent `backlog.md`, sous `docs/issues/` ou `docs/reviews/`, qui créent un dépôt ou qui commitent, et appelle chacune depuis un dépôt factice, Then la liste contient au moins `rat_depot`, `st_depot`, `bs_depot`, `av_backlog`, `av_issue`, `st_backlog`, `rat_commit` et l'enveloppe Git, chacune refuse sans rien écrire, et le cas nomme toute fonction qui ne refuse pas.
- **CA-05** Given un extrait qui ne contient que les définitions de `av_backlog`, `av_issue` et `rat_commit` (sans en-tête) suivies de leurs appels, When on le lance depuis le dépôt factice, Then chaque appel rend un code non nul et le dépôt factice est identique avant et après (RG-03).

### Arrêt sur commande introuvable
- **CA-06** Given un extrait fait de l'en-tête de `run.sh`, des définitions de `av_backlog` et `av_issue`, puis des appels `rat_depot` (non défini), `av_backlog`, `av_issue` et `… add -A; … commit -q -m backlog`, et d'une commande qui crée un fichier marque, When on le lance depuis le dépôt factice, Then il s'arrête sur `rat_depot` avec la dernière ligne de RG-06 et le code 2, le fichier marque n'existe pas, le dépôt factice est identique avant et après, et le dossier temporaire de l'extrait n'existe plus.
- **CA-07** Given une suite factice (en-tête de `run.sh` et cas factices) dont un cas appelle une commande introuvable entre deux vérifications, When on la lance, Then la vérification suivante n'est pas exécutée, la dernière ligne est celle de RG-06 avec le nom et la ligne de la commande, aucune ligne `TESTS …`, code 2.
- **CA-08** Given une suite factice où une commande introuvable est testée dans `if`, après `||`, après `!` et comme commande de `verifier` (code 127 attendu), When on la lance, Then elle va jusqu'au bout, la dernière ligne est `TESTS OK : <n> vérifications`, code 0 (RG-07).
- **CA-09** Given un projet dont la commande de build est une suite factice où une fonction d'aide d'écriture est appelée dans le shell principal hors du dossier temporaire, When on lance `verify-clean.sh` puis `fin-issue.sh`, Then la suite rend 2 sans ligne de résumé, la dernière ligne est `VERIFY ECHEC (code 2)` puis `FIN-ISSUE ECHEC : …`, et rien n'est écrit hors du dossier temporaire (RG-08).

### Non-régression, documentation, tests
- **CA-10** Given la suite de la version précédente et celle livrée, When on les lance sur le même commit, Then les noms et résultats des cas existants sont identiques et dans le même ordre, seules s'ajoutent les vérifications de ce PRD, et le surcoût de durée mesuré, consigné dans l'issue, est d'au plus 5 % (RG-09).
- **CA-11** Given le dépôt livré, When on lit l'en-tête de `run.sh`, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then ils décrivent le garde-fou, l'arrêt sur commande introuvable et le code 2, à la version suivante (RG-10).
- **CA-12** Given `run.sh`, When on le lance, Then CA-01 à CA-11 et CS-01 à CS-05 y figurent avec leur identifiant, dans des dossiers jetables isolés (`GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM`, `HOME`), sans réseau, et aucun dépôt factice ne subsiste après la suite.

## 6. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : le dépôt de travail et ses branches (`develop`, branches d'issue), son historique, les fichiers de suivi (`backlog.md`, `docs/issues/`, `docs/reviews/`).
- **Acteurs** : un agent ou un mainteneur qui lance la suite ou un extrait depuis un mauvais dossier ; un environnement hérité (variable de dossier temporaire, `TMPDIR`, lien symbolique) qui fait passer un dossier réel pour le dossier temporaire.
- **Points d'entrée** : dossier courant, arguments de dossier des fonctions d'aide, `-C <dossier>`, variables d'environnement, extraits de `run.sh`.

### Catégories
- **A01 Contrôle d'accès** : la « ressource » est le dossier d'écriture ; refus par défaut hors du dossier temporaire (RG-01), y compris dossier temporaire douteux (RG-02) ou garde-fou absent (RG-03) ; CS-01, CS-02.
- **A03 Injection** : nom de commande neutralisé dans le message, aucun chemin ni argument recopié ni évalué (CS-04).
- **A04 Conception** : fermé par défaut, inventaire mécanique contre l'oubli d'une fonction (RG-04), pas de faux vert (RG-08) ; un test échoue quand on retire le garde-fou (CS-03).
- **A05 Configuration** : aucun réglage ajouté ; le garde-fou ne se désactive pas.
- **A08 Intégrité** : historique et fichiers de suivi du dépôt réel protégés ; codes et lignes de résumé inchangés (RG-09).
- **A09 Journalisation** : refus et arrêt écrivent une ligne fixe, sans donnée de l'utilisateur.
- **A02, A06, A07, A10** : non applicables (aucun secret, aucune dépendance ajoutée, aucune identité, aucune requête sortante).

Risque résiduel accepté : une écriture du corps de la suite reprise dans un extrait sans en-tête, et sans fonction d'aide, n'est pas protégée (hors besoin) ; un processus tiers qui écrit dans le dossier temporaire pendant la suite n'est pas visé.

### Validation des entrées
| Entrée | Règle | Refus |
|---|---|---|
| Dossier courant, dossier visé | chemin physique sous le dossier temporaire, composant par composant | RG-01, code 2, rien écrit |
| Dossier temporaire | défini, existant, nommé `factory-tests.<suffixe>`, ni `/`, ni dépôt de la factory, ni dossier de lancement, ni un de leurs ancêtres | RG-02, toute écriture refusée |

### Critères d'acceptation de sécurité
- **CS-01** Given un lien symbolique sous le dossier temporaire vers le dépôt factice, un dossier frère `factory-tests.<suffixe>X` du dossier temporaire, et un chemin `<dossier temporaire>/p/../../<dépôt factice>`, When on appelle `av_backlog`, `av_issue` et l'enveloppe Git `commit` depuis chacun, Then refus (code 2), dépôt factice et dossier frère identiques avant et après.
- **CS-02** Given le dossier temporaire inconnu (absent, vide), inexistant, égal à `/`, au dépôt factice ou à un de ses ancêtres, ou nommé autrement que `factory-tests.<suffixe>`, When on appelle `av_backlog`, `rat_depot` et `rat_commit` depuis le dépôt factice, Then refus, code non nul, dépôt factice identique et aucun dossier créé.
- **CS-03** Given une copie de `run.sh` où le garde-fou d'une seule fonction d'aide d'écriture est retiré, When on lance le cas d'inventaire (CA-04) sur cette copie, Then il échoue en nommant cette fonction.
- **CS-04** Given des arguments et un nom de dossier contenant `$(touch marque)`, des backticks, `;`, un saut de ligne et `ESC[31m`, When une fonction refuse, puis un extrait s'arrête sur une commande introuvable dont le nom contient `ESC[31m`, Then la ligne de RG-01 ou RG-06 est exactement celle du catalogue, sans caractère de contrôle (`LC_ALL=C grep '[[:cntrl:]]'`), sans chemin ni argument, et aucun fichier `marque` n'existe.
- **CS-05** Given le dépôt factice avec une branche d'issue et `develop`, When on lance l'extrait de CA-06 puis la suite factice de CA-09 depuis lui, Then aucune branche, aucun tag, aucun commit ni aucune ligne de journal de références (`reflog`) n'est ajouté, et l'auteur `t <t@t>` n'apparaît dans aucun commit du dépôt factice.

## 7. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| Backlog F-32 (2026-11-28) | Refus d'écrire ou de commiter hors du dossier temporaire, arrêt si une fonction d'aide manque, cas prouvant le refus sans rien écrire | RG-01 à RG-08, CA-01 à CA-09, CS-01 à CS-05 |
| D-89 | F-32 en P1 à part, avant les optimisations de D-87 | En clair |
| D-97 | Ordre de livraison : F-32 avant les issues 013 et 006-07 | Section 9 |
| D-128 (2026-11-29) | Portée de l'arrêt sur commande introuvable (RG-06), limite assumée : seule une commande introuvable dont le code 127 parvient au shell principal de la suite (ou d'un extrait qui reprend l'en-tête) l'arrête, y compris par une fonction, un sous-shell ou une affectation `p="$(x)"` ; une commande introuvable dans le corps d'une fonction, dont le code n'est pas rendu au shell principal, ne l'arrête pas (pas de `set -E`, qui arrêterait aussi les 127 attendus de CA-08 ; bash 3.2 n'a pas `command_not_found_handle`) ; sous-shell : bash 4 et plus seulement, voir D-131 | RG-06, CA-06 à CA-09 |

## 8. Questions
Aucune ouverte. Choix de spécification à valider avec le PRD : code 2 pour le refus et l'arrêt (distinct de 1, « tests en échec ») ; refus si le dossier courant OU le dossier visé est hors du dossier temporaire ; un refus dans le shell principal arrête la suite (RG-08) plutôt que de compter un échec ; borne de surcoût de 5 %.

## 9. Découpage en issues (indicatif)
Dépendances : 014-01, puis 014-02 (l'arrêt de RG-08 s'appuie sur le refus de RG-01 ; CS-04 vérifie les deux messages, donc va dans 014-02). À livrer avant les issues 013 et 006-07 (D-97). Chaque critère est couvert par exactement une issue.

| Issue | Contenu | Critères (champ `criteres` de l'issue) |
|---|---|---|
| 014-01 | Garde-fou des fonctions d'aide d'écriture, dossier temporaire reconnu, fermé par défaut, inventaire | CA-01, CA-02, CA-03, CA-04, CA-05, CS-01, CS-02, CS-03 |
| 014-02 | Arrêt sur commande introuvable, pas de faux vert, messages neutralisés, non-régression, documentation, version | CA-06, CA-07, CA-08, CA-09, CA-10, CA-11, CA-12, CS-04, CS-05 |

## QUESTIONS : aucune
