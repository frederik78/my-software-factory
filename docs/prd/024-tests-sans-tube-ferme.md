# PRD 024 : les tests de la factory ne rendent plus de faux échec quand `grep -q` ferme un tube

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Le 2026-12-05, le test `ca09_readme` de la suite du tableau de bord a échoué sur GitHub Actions avec « printf: Broken pipe » (fonction `kn_contient`, ligne 2787 de `factory/scripts/tests/dashboard.sh`), alors qu'il passe en local. Cause : `printf '%s\n' "$t" | grep -q …` sous `set -o pipefail`. `grep -q` sort à la première correspondance et ferme le tube ; si `printf` n'a pas fini d'écrire (texte plus gros que le tampon du tube, environ 64 Ko, et selon le timing), il échoue et le pipeline rend un faux verdict. Le dépôt a déjà `grep_entier` (`factory/scripts/tests/lib/entete.sh`), qui lit toute l'entrée avant de chercher : 78 usages dans `dashboard.sh`.

**Ce que ce besoin change**
1. **Correction** : les 22 lignes `printf '%s\n' … | grep -q …` de la suite (21 dans `dashboard.sh`, 1 dans `fin-issue.sh`) et 5 lignes de même défaut avec un autre format de `printf` (réponse Q-01) passent par `grep_entier`, sans changer ce que chaque test vérifie : 27 lignes au total.
2. **Reproduction** : un test montre l'échec avec le motif ancien (texte de plus de 64 Ko, motif en tête, sous `pipefail`) et son absence avec `grep_entier`.
3. **Garde de texte** : un test échoue si un fichier de tests réintroduit ce motif, sous tout format de `printf` ou d'`echo`.
4. **Pas de version** : aucune montée de version de la factory (ni `CHANGELOG`, ni `UPGRADE`).

**Hors de ce besoin** : tout `grep -q` dont l'amont est un filtre qui lit tout avant de sortir (`tail`, `cat`, `lire_depot`) ; les scripts de production de la factory (ce besoin ne touche que `factory/scripts/tests/`) ; le comportement de `grep_entier` (inchangé).

Besoin : F-50 (`backlog.md`, P2, approuvé par l'utilisateur le 2026-12-05). Décisions de l'utilisateur du 2026-12-05 : (1) portée = les 22 occurrences, pas seulement `kn_contient` ; (2) une garde de texte échoue si le motif revient ; (3) aucune montée de version pour F-50 ; réponse à Q-01 (a) : les 5 variantes directes sont dans la portée. Pas d'ADR : aucun choix structurant (le mécanisme `grep_entier` existe).
Le « produit » est la factory elle-même (scripts bash, Markdown). Contraintes : bash 3.2 de macOS et Linux de la CI, aucune dépendance ajoutée, aucun réseau.

## 1. Contexte et besoin

### Existant (observé)
- `grep_entier [options de grep] <motif>` : lit l'entrée standard en entier (sentinelle `x` pour garder les sauts de ligne finaux), puis cherche ; une entrée vide ne correspond à aucun motif. Son commentaire explique l'échec évité.
- Comptes vérifiés dans l'arbre de `develop` (grep, 2026-12-05) :
  - lignes de `dashboard.sh` qui contiennent `printf '%s\n'` puis un `grep` quiet (`-q`) : **21** (1943, 1944, 2757, 2763, 2766, 2778, 2779, 2784, 2785, 2787, 2792, 2794, 2795, 2796, 2817, 2819, 2822, 2862, 2871, 2872, 2873) ; trois portent deux pipelines (2763, 2766, 2784) ; huit passent par un `grep` intermédiaire non quiet avant le `grep -q` final (2792, 2794 à 2796, 2817, 2819, 2871, 2872 ; la ligne 2784 pour son second pipeline) ;
  - `fin-issue.sh` : **1** ligne (212) `printf '%s\n' … | tail -1 | grep -q …` ;
  - le compte de 22 du backlog est donc exact, **par ligne**.
- Variantes cherchées dans tout `factory/scripts/tests/` :
  - **Retenues (réponse Q-01 a)** : `printf` branché directement sur un `grep` quiet, autre format : `dashboard.sh:2800` (`printf '%s'`), `doc-factory.sh:143` et `:159` (`printf "%s\n"`), `doc-revue-parallele.sh:89` (`printf "%s"`), `verify-clean.sh:167` (`printf '%s'`) : 5 lignes, soit 27 lignes avec les 22.
  - **Écartées** : `printf … | tail -1 | grep -Eq …` (`fin-issue.sh:198, 224, 227`) et `| head -1 | grep -Eq …` (`verify-clean.sh:65`) : `tail` lit toute l'entrée (le `printf` ne peut pas être bloqué) et `grep` ne reçoit qu'une ligne ; `head -1` ne ferme le tube qu'après la première ligne d'un texte court. Écartés aussi : `lire_depot … | grep -q`, `grep … fichier | grep -q`, `sed -n … | grep -q` (amont qui n'est ni un `printf` ni un `echo`). Aucune occurrence `echo … | grep -q` n'existe aujourd'hui.
  - Les autres `grep -q` (222 lignes au total, tous fichiers) lisent un fichier ou une redirection : sans tube, hors sujet.

## 2. Exigences et règles de gestion
- **RG-01 (motif)** Le **motif interdit** est : un `printf` (ou `echo`, quel que soit le format) dont la sortie est branchée directement (`|`) sur un `grep` à option quiet (`-q`, `-Eq`, `-qF`, `--quiet`, `--silent`, seule ou combinée), dans un fichier de `factory/scripts/tests/`. Un `grep` quiet derrière un autre filtre (`tail`, `head`, `lire_depot`, `cat`) n'est pas le motif. Cas des lignes 2792, 2794 à 2796, 2817, 2819, 2871, 2872 : le `printf` alimente un `grep` non quiet, lui-même suivi d'un `grep -q` ; elles sont traitées par RG-02.
- **RG-02 (correction)** Chaque ligne des 27 de la section 1 (22 + 5 variantes, et chaque occurrence de RG-01) est réécrite pour que l'amont du `grep` quiet final lise toute l'entrée : le `grep -q` final devient `grep_entier` avec les mêmes options et le même motif, y compris derrière un `!` ou devant un `|| { … }`. Verdict, messages d'erreur et nombre de tests inchangés.
- **RG-03 (comportement de `grep_entier`)** `grep_entier` reste inchangé ; son comportement (lecture complète, entrée vide sans correspondance) est couvert par un test.
- **RG-04 (reproduction)** Un test crée un texte de plus de 64 Ko dont le motif cherché figure sur la première ligne, et exécute sous `set -o pipefail` : (a) l'ancien motif `printf '%s\n' "$t" | grep -q …` ; (b) `grep_entier` sur le même texte. Le test prouve que (a) rend un faux verdict (échec du pipeline alors que le motif est présent), et que (b) rend un verdict juste (succès avec motif présent, échec sans). Le résultat ne dépend pas du timing : avec un texte de cette taille le tube se remplit avant que `grep` ait fini de lire.
- **RG-05 (garde de texte)** Un test parcourt tous les fichiers de `factory/scripts/tests/` (y compris `lib/`) et échoue, en nommant fichier et ligne, s'il trouve le motif de RG-01 (tout format de `printf`, et `echo`). Il ne se déclenche ni sur son propre texte (le motif y est écrit de façon à ne pas se reconnaître) ni sur les commentaires qui décrivent le défaut. Mutation : réintroduire le motif dans un fichier jetable le fait échouer.
- **RG-06 (non-régression)** Les sections de la suite que touche le changement (`run.sh --touchees <base>`) rendent le même résultat qu'avant : aucun test ajouté en échec, aucun test existant passé de vert à rouge ou ignoré.
- **RG-07 (pas de version)** `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` ne sont pas modifiés par ce besoin.

## 3. Modèle de données
Aucune donnée, aucune clé de configuration. Fichiers modifiés : fichiers de tests de `factory/scripts/tests/` (correction : `dashboard.sh`, `fin-issue.sh`, `doc-factory.sh`, `doc-revue-parallele.sh`, `verify-clean.sh`), un fichier de tests pour la reproduction et la garde, et `docs/` (PRD, issue). Aucun script de production.

## 4. Messages
La garde écrit, pour chaque occurrence : `motif printf | grep -q interdit : <fichier>:<ligne> (utiliser grep_entier)`. Aucun autre message nouveau.

## 5. Critères d'acceptation
Les tests sont dans `factory/scripts/tests/run.sh`, nommés `ca01_…`, `cs01_…`. Seams : dépôt réel pour la garde (lecture seule) ; texte généré dans le dossier temporaire de la suite pour la reproduction ; fichiers jetables pour la mutation. **Preuve avant / après** : sur `develop` avant la livraison, la garde échoue et liste les occurrences (27 lignes) ; après, elle réussit.

- **CA-01** Given un texte de plus de 64 Ko dont la première ligne contient le motif `cible`, When sous `set -o pipefail` on exécute `printf '%s\n' "$t" | grep -q cible`, Then le pipeline rend un échec (faux verdict, motif pourtant présent).
- **CA-02** Given le même texte et le même motif, When sous `set -o pipefail` on exécute `grep_entier cible` sur ce texte, Then le code est 0 ; Given le même texte et un motif absent, Then le code est non nul ; Given une entrée vide, Then le code est non nul.
- **CA-03** Given `dashboard.sh`, When on cherche le motif de RG-01 et les 21 lignes de la section 1, Then aucune ne passe plus par un `printf` suivi d'un `grep` quiet direct, et le nombre de tests (appels `ok` et `ko`) est identique avant et après.
- **CA-04** Given `fin-issue.sh`, When on cherche le motif de RG-01, Then aucune occurrence ne subsiste (ligne 212 corrigée) et le nombre de tests est identique avant et après.
- **CA-05** Given les cinq variantes retenues (`dashboard.sh:2800`, `doc-factory.sh:143` et `:159`, `doc-revue-parallele.sh:89`, `verify-clean.sh:167`), When on cherche le motif de RG-01, Then aucune occurrence ne subsiste et le nombre de tests de chacun de ces fichiers est identique avant et après.
- **CA-06** Given tous les fichiers de `factory/scripts/tests/` (y compris `lib/`), When la garde de RG-05 les parcourt, Then elle réussit ; Given un fichier jetable qui contient `printf '%s\n' "$x" | grep -q motif`, puis `printf "%s" "$x" | grep -Eq motif`, puis `echo "$x" | grep -qF motif`, Then elle échoue en nommant fichier et ligne de chacun ; Given `printf '%s\n' "$x" | tail -1 | grep -q motif` et `grep_entier motif <<<"$x"`, Then elle ne les signale pas.
- **CA-07** Given les lignes corrigées, When on lance les sections touchées (`run.sh --touchees <base>`, `<base>` = `develop` avant la livraison), Then aucun échec ni ignoré ; et Given une mutation du texte vérifié par l'une des lignes corrigées (le texte attendu retiré de la page), Then le test concerné échoue toujours.
- **CA-08** Given la branche livrée, When on compare `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` à `develop`, Then ils sont identiques.
- **CA-09** Given `run.sh`, When on le lance, Then CA-01 à CA-08 et CS-01, CS-02 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour l'issue de ce PRD, et la suite ne modifie aucun fichier du dépôt de travail.

## 6. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : la fiabilité du verdict des tests (un faux échec bloque la CI et pousse à relancer sans comprendre ; un faux succès masquerait un défaut).
- **Acteurs** : aucun acteur externe ; un contributeur qui réintroduit le motif sans le savoir.
- **Points d'entrée** : le texte passé aux tests (pages générées, sorties de scripts : données) ; aucun accès réseau, aucune entrée utilisateur nouvelle.

### Catégories
- **A03 Injection** : le texte testé et le motif cherché sont des données, jamais évalués ; `grep_entier` passe le motif en argument et l'entrée par redirection de chaîne (CS-01).
- **A04 Conception** : un test dont le verdict dépend du timing est une faille de conception : le défaut est supprimé, une garde l'empêche de revenir (RG-05), sans effet sur les verdicts existants (RG-06).
- **A08 Intégrité** : aucune dépendance ajoutée ; aucun script de production modifié (RG-07, CS-02).
- **A01, A02, A05, A06, A07, A09, A10** : non applicables (aucune ressource, secret, configuration, dépendance, identité, journalisation ou requête sortante ajoutés).

### Validation des entrées
- Motif de recherche et options de `grep_entier` : fournis par le code du test (jamais par un utilisateur) ; un motif commençant par `-` reste précédé de `-e` ou `--` comme avant la correction.
- La garde lit les fichiers de tests comme du texte, sans les exécuter.

### Critères d'acceptation de sécurité
- **CS-01** Given un texte contenant `$(touch pwned)`, des accents graves, `;`, `*` et `.*` et un motif cherché avec `-F`, When on exécute `grep_entier -F` sur ce texte, Then aucun fichier `pwned` n'est créé, la recherche est littérale, et le verdict est exact (présent : 0 ; absent : non nul).
- **CS-02** Given la branche livrée, When on liste les fichiers modifiés par rapport à `develop`, Then tous sont sous `factory/scripts/tests/`, `docs/` ou `backlog.md` (statuts) ; aucun script de production, aucun fichier de configuration, aucune règle de refus ne change.

## 7. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| Utilisateur, 2026-12-05 (1) | Portée : les 22 occurrences (21 dans `dashboard.sh`, 1 dans `fin-issue.sh`) ; compte vérifié, exact par ligne ; variantes examinées | Section 1, RG-01, RG-02, CA-03 à CA-05 |
| Utilisateur, 2026-12-05 (2) | Une garde de texte échoue si le motif revient | RG-05, CA-06 |
| Utilisateur, 2026-12-05 (3) | Aucune montée de version | RG-07, CA-08 |
| Utilisateur, 2026-12-05, Q-01 (réponse a) | Les 5 variantes directes (`dashboard.sh:2800`, `doc-factory.sh:143` et `:159`, `doc-revue-parallele.sh:89`, `verify-clean.sh:167`) sont dans la portée : garde et correction couvrent tout `printf`/`echo` direct vers un `grep` quiet, en plus des 22 lignes | Section 1, RG-01, RG-02, RG-05, CA-05, CA-06 |
| F-50 (backlog) | Test de reproduction avant la correction ; critère de non-régression | RG-04, RG-06, CA-01, CA-02, CA-07 |

## 8. Questions
- **Q-01** : réponse (a) de l'utilisateur (2026-12-05). Les 5 variantes directes sont dans la portée (RG-01, RG-02, RG-05, CA-05, CA-06).

## 9. Découpage proposé (issues)
| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 024-01 | Test de reproduction, garde de texte, correction des 27 lignes (5 fichiers), non-régression | CA-01 à CA-09, CS-01, CS-02 | aucune |

L'issue compte 11 critères : la garde et la correction se testent ensemble (mêmes fichiers) et un découpage en deux rendrait la garde rouge entre les deux livraisons. Ordre de travail dans l'issue : RED (CA-01, CA-02, garde rouge), puis GREEN (correction), puis non-régression.

## QUESTIONS : aucune
