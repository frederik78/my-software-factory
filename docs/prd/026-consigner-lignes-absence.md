# PRD 026 : `consigner.sh` ne lit plus une ligne de gravité qui dit une absence comme un constat

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Un relecteur écrit dans la section `## Constats` de son rapport une ligne par défaut : `BLOQUANT : …`, `IMPORTANT : …`, `MINEUR : …`. `scripts/consigner.sh` lit **toute** ligne qui commence par l'un de ces mots comme un constat réel. Or les relecteurs écrivent aussi, pour dire qu'il n'y a rien, `BLOQUANT : aucun.`, `IMPORTANT : aucun.` ou `MINEUR (aucune action requise) :`. Le 2026-12-05, à la revue de l'issue 023-01 (`docs/reviews/023-01.md`, lignes 25 à 27), ces trois lignes sont devenues trois constats fantômes au tableau de suivi : le verdict APPROUVÉ a été abaissé à CHANGEMENTS DEMANDÉS (règle 6 : un APPROUVÉ est incompatible avec un BLOQUANT ou IMPORTANT ouvert) et l'issue est repartie en correction pour rien.

**Ce que ce besoin change** (F-52)
1. Une ligne de gravité n'est **pas un constat** si le texte qui suit la gravité commence par `aucun`, `aucune` ou `néant` (liste fermée, casse ignorée), ou si la parenthèse qui suit directement la gravité commence par `aucun` ou `aucune`. Elle ne crée aucune ligne de tableau, ne compte pas, ne déclenche pas la règle 6.
2. Un vrai constat n'est jamais perdu : une ligne dont le mot « aucun » ne figure que plus loin dans le texte reste un constat.
3. `factory/prompts/report-format.md` dit de n'écrire une ligne de gravité que pour un constat réel, et `Aucun constat.` sinon.
4. Un test reproduit le cas de la revue 1 de 023-01 (trois constats fantômes) et montre qu'il n'a plus d'effet.

**Hors de ce besoin** : la règle 6 elle-même (un APPROUVÉ avec un vrai BLOQUANT ou IMPORTANT reste abaissé ; un CHANGEMENTS DEMANDÉS n'est jamais relevé) ; le format du tableau de suivi ; les autres lecteurs des rapports (`scripts/verdict-revue.sh` lit la première ligne seulement) ; la correction des revues déjà consignées.

**Points à ne pas manquer**
- Les prompts de la factory sont figés par des tests d'empreinte : modifier `report-format.md` change l'empreinte des prompts qui le citent ; ces tests, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` suivent dans la même issue (RG-10, CA-09). Ce besoin modifie donc un prompt, contrairement aux PRD 024 et 025.
- La liste de mots est une heuristique : la lecture littérale de la décision de l'utilisateur peut perdre un constat qui commence par « aucun » (« BLOQUANT : aucun test ne couvre CA-03 »). Voir Q-01.

Besoin : F-52 (`backlog.md`, P2, constaté le 2026-12-05 à la revue de 023-01, approuvé par l'utilisateur le 2026-12-05). Décisions de l'utilisateur au cadrage (2026-12-08) : section 8. Le « produit » est la factory (scripts bash, prompts Markdown) ; les noms de scripts et les textes de messages sont des contrats. Contraintes : bash 3.2 de macOS et bash 5, aucune dépendance ajoutée, aucun réseau. Pas d'ADR.

## 1. Contexte et besoin

### Existant (observé dans `develop`)
- `consigner.sh revue` (modes `unique` et `parallele`, un rapport par relecteur) lit, dans la section `## Constats` de chaque rapport assaini, chaque ligne qui commence par `BLOQUANT`, `IMPORTANT` ou `MINEUR` suivi d'un caractère qui n'est pas une lettre ; il ajoute une ligne au tableau de suivi (numéro, gravité, résumé neutralisé et tronqué, relecteur, statut `ouvert`, itération). Le résumé est le texte qui suit la gravité, une fois retirés les espaces, `:`, `.` et `-` de tête.
- Plus de `CONSTATS_PAR_RAPPORT_MAX` lignes dans un rapport : échec de la consignation.
- Règle 6 : un relecteur (ou le rapport unique) APPROUVÉ qui porte un BLOQUANT ou IMPORTANT, même clos par `--suivi`, est abaissé à CHANGEMENTS DEMANDÉS avec la note `Note de la session : verdict abaissé (constat <n>, <gravité>)` ; `cloturer` refuse tant qu'un BLOQUANT ou IMPORTANT reste ouvert au tableau.
- `report-format.md` demande une ligne par constat dans `## Constats` et écrit « aucun » si rien, sans interdire la ligne de gravité vide : c'est ce flou qui a produit `BLOQUANT : aucun.`.
- Cas réel (`docs/reviews/023-01.md`, lignes 25 à 27) : `BLOQUANT : aucun.` ; `IMPORTANT : aucun.` ; `MINEUR (aucune action requise) :`. Plus bas dans la même revue (ligne 66), `MINEUR : mutation survivante … Aucun défaut de sécurité observé. …` est un vrai constat dont le mot « Aucun » n'est pas en tête.
- Aucun autre script de `factory/scripts/` ne lit les lignes de gravité (recherche faite).

## 2. Exigences et règles de gestion

### 2.1 Définition d'une ligne d'absence
Vocabulaire : **gravité** = `BLOQUANT`, `IMPORTANT` ou `MINEUR` en tête de ligne ; **texte** = ce qui suit la gravité (et sa parenthèse éventuelle), une fois retirés les espaces, `:`, `.`, `-` de tête (le même texte que le résumé du tableau) ; **parenthèse de gravité** = le groupe `( … )` placé directement après la gravité (espaces permis entre les deux), avant le `:`.
- **RG-01 (texte d'absence)** Une ligne dont le **texte** commence par `aucun`, `aucune` ou `néant`, casse ignorée (`Aucun`, `AUCUNE`, `Néant`, `NÉANT`), n'est pas un constat. Le mot est suivi d'une fin de texte ou d'un caractère qui n'est pas une lettre : `aucunement`, `aucunes`, `néantiser` ne sont pas des mots de la liste.
- **RG-02 (parenthèse d'absence)** Une ligne dont la **parenthèse de gravité** commence par `aucun` ou `aucune` (mêmes règles de casse et de fin de mot) n'est pas un constat, quel que soit le texte qui suit, y compris vide.
- **RG-03 (liste fermée)** Les seuls mots d'absence sont `aucun`, `aucune`, `néant` ; aucune autre forme (`rien`, `RAS`, `sans objet`, `n/a`, `none`) n'est reconnue. Ajouter un mot exige un nouveau besoin.
- **RG-04 (ce qui reste un constat)** Toute autre ligne de gravité reste un constat, comme avant : en particulier une ligne dont « aucun » figure plus loin dans le texte (`MINEUR : mutation survivante … Aucun défaut de sécurité observé.`, `BLOQUANT : le test ne couvre aucun cas limite`), une parenthèse qui ne commence pas par un mot d'absence (`MINEUR (nom) : …` quand le texte ne commence pas lui-même par un mot d'absence), et une ligne au texte vide sans parenthèse d'absence (`BLOQUANT :` : comportement actuel inchangé, un constat sans résumé).

### 2.2 Effet d'une ligne d'absence
- **RG-05 (aucune trace)** Une ligne d'absence ne crée aucune ligne de tableau, n'attribue aucun numéro, ne compte pas dans `CONSTATS_PAR_RAPPORT_MAX`, ne décale pas la numérotation des constats suivants, ne déclenche ni l'abaissement (règle 6) ni le refus de `cloturer`. Elle reste dans le texte du rapport recopié au fichier de revue (le rapport n'est pas modifié).
- **RG-06 (règle 6 inchangée)** Un rapport APPROUVÉ sans constat réel (zéro ligne de gravité, ou seulement des lignes d'absence, ou seulement des MINEUR réels) est consigné APPROUVÉ, sans note d'abaissement ; avec un BLOQUANT ou IMPORTANT réel, il est abaissé avec la note citant le premier de ceux-ci (numéro compté sans les lignes d'absence). Un CHANGEMENTS DEMANDÉS n'est jamais relevé.
- **RG-07 (modes)** RG-01 à RG-06 valent à l'identique en mode `unique` et pour chacun des trois relecteurs du mode `parallele`.
- **RG-08 (ligne « Aucun constat. »)** La phrase `Aucun constat.` ne commence pas par une gravité : elle n'est jamais une ligne de constat (comportement actuel, conservé, couvert par un test).

### 2.3 Format du rapport et documentation
- **RG-09 (format)** `factory/prompts/report-format.md` précise, aux deux endroits où il décrit `## Constats` (rapport du reviewer, rapport d'un relecteur), de n'écrire une ligne de gravité que pour un constat réel et, s'il n'y en a pas, la seule phrase `Aucun constat.` (qui remplace « aucun » et « aucun si rien »). Les autres passages de la factory qui décrivent ce format restent cohérents (tests existants de documentation).
- **RG-10 (empreintes et version)** Les prompts étant figés par des tests d'empreinte, la modification de `report-format.md` et la mise à jour de ces empreintes sont faites dans la même issue, dites dans le rapport du développeur ; `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` suivent la règle de versionnement de la factory (`factory/README.md`). Aucun autre prompt n'est modifié.
- **RG-11 (documentation du script)** L'en-tête et le commentaire de la lecture des constats de `consigner.sh` décrivent les lignes d'absence et la liste fermée.

## 3. Modèle de données
Aucune donnée nouvelle, aucune clé de configuration. Le tableau de suivi (colonnes, statuts) est inchangé ; il compte moins de lignes quand un rapport en contient d'absence.

## 4. Messages
Aucun message nouveau. [À CLARIFIER Q-01] Lecture provisoire : une ligne d'absence est ignorée sans rien afficher.

## 5. Cas limites (variantes de lignes, une par cas de test)
| Variante | Ligne | Constat ? |
|---|---|---|
| v1 | `BLOQUANT : aucun.` | non |
| v2 | `IMPORTANT : aucune.` | non |
| v3 | `MINEUR : néant` | non |
| v4 | `MINEUR (aucune action requise) :` | non |
| v5 | `BLOQUANT (aucun) :` | non |
| v6 | `IMPORTANT: Aucune` (sans espace avant `:`, majuscule) | non |
| v7 | `MINEUR : NÉANT.` | non |
| v8 | `BLOQUANT - aucun constat bloquant` (tiret au lieu de `:`) | non |
| v9 | `IMPORTANT : aucun, rien à signaler` | non |
| r1 | `MINEUR : mutation survivante … Aucun défaut de sécurité observé.` (revue 023-01, ligne 66) | oui |
| r2 | `BLOQUANT : le test ne couvre aucun cas limite` | oui |
| r3 | `IMPORTANT : aucunement testé` (`aucunement` n'est pas dans la liste) | oui |
| r4 | `MINEUR (nom) : aucune ligne n'est testée` (texte en tête : voir Q-01) | non selon RG-01 |
| r5 | `BLOQUANT :` (texte vide) | oui (inchangé) |
| r6 | `MINEUR : néantisation du nom` | oui |
Une ligne d'absence dans une autre section que `## Constats`, ou une ligne indentée : inchangée (non lue, comme avant).

## 6. Critères d'acceptation
Les tests sont dans `factory/scripts/tests/consigner.sh` (dépôts jetables et rapports fabriqués, comme les cas existants `ca21_…`), nommés `ca01_…`, `cs01_…`. **Preuve avant / après** : sur `develop`, CA-01 (v1 à v9) et CA-02 échouent (une ligne de tableau est créée, le verdict est abaissé) ; après, ils réussissent.

- **CA-01** Given un rapport APPROUVÉ dont `## Constats` ne contient que la ligne d'une variante v1 à v9 du tableau de la section 5 (un cas de test par variante), When `consigner.sh revue` s'exécute, Then le tableau de suivi n'a aucune ligne, la ligne de tête du fichier est `VERDICT: APPROUVÉ`, il n'y a aucune note `verdict abaissé`, l'issue reste En revue, et le code est 0.
- **CA-02** Given le rapport de la revue 1 de 023-01 : APPROUVÉ, `## Constats` = les trois lignes `BLOQUANT : aucun.`, `IMPORTANT : aucun.`, `MINEUR (aucune action requise) :`, When `consigner.sh revue … 1 unique <rapport>` s'exécute dans un dépôt jetable, Then il rend APPROUVÉ sans abaissement ; Given le même rapport sur `develop` avant la livraison, Then il rend CHANGEMENTS DEMANDÉS avec la note `constat 1, BLOQUANT` (preuve avant / après).
- **CA-03** Given, dans un rapport APPROUVÉ (un cas de test par ligne), les lignes r1, r2, r3, r5 ou r6 de la section 5, When `consigner.sh revue` s'exécute, Then chacune crée exactement une ligne de tableau avec sa gravité et son résumé ; r2, r3 et r5 (BLOQUANT, IMPORTANT, BLOQUANT) abaissent le verdict à CHANGEMENTS DEMANDÉS ; r1 et r6 (MINEUR) le laissent APPROUVÉ.
- **CA-04** Given un rapport APPROUVÉ avec `BLOQUANT : aucun.`, puis `IMPORTANT : le garde-fou manque`, puis `MINEUR : néant`, puis `MINEUR : un nom`, When `consigner.sh revue` s'exécute, Then le tableau a exactement deux lignes (1 IMPORTANT, 2 MINEUR), numérotées 1 et 2, et la note dit `verdict abaissé (constat 1, IMPORTANT)`.
- **CA-05** Given un rapport avec `CONSTATS_PAR_RAPPORT_MAX` vrais constats suivis de cinq lignes d'absence, When `consigner.sh revue` s'exécute, Then la consignation réussit ; Given un vrai constat de plus, Then elle échoue comme avant (`plus de … constats dans un rapport`).
- **CA-06** Given le mode `parallele`, un relecteur APPROUVÉ dont les constats sont trois lignes d'absence et deux relecteurs APPROUVÉ sans constat, When `consigner.sh revue … parallele` s'exécute, Then les trois verdicts restent APPROUVÉ, le verdict global est APPROUVÉ, aucune note n'est écrite ; Given l'un des relecteurs avec en plus un IMPORTANT réel, Then seul celui-ci est abaissé (note dans sa section) et le global est CHANGEMENTS DEMANDÉS.
- **CA-07** Given un rapport APPROUVÉ avec lignes d'absence et un MINEUR réel, When `consigner.sh revue` puis `consigner.sh cloturer` (avec une ligne `FIN-ISSUE OK` valide) s'exécutent, Then le verdict reste APPROUVÉ et la clôture n'est pas refusée ; Given un rapport CHANGEMENTS DEMANDÉS réduit à des lignes d'absence, Then il n'est pas relevé en APPROUVÉ (règle 6, sens inverse inchangé) et le tableau reste vide.
- **CA-08** Given un rapport dont `## Constats` ne contient que la phrase `Aucun constat.` (puis un autre avec la seule ligne `aucun`), When `consigner.sh revue` s'exécute, Then le tableau est vide et le verdict APPROUVÉ est conservé.
- **CA-09** Given `factory/prompts/report-format.md`, When on le lit, Then, dans la description de `## Constats` du reviewer et dans celle du relecteur, il dit de n'écrire une ligne de gravité que pour un constat réel et `Aucun constat.` sinon ; Given les tests d'empreinte de prompts, Then ils passent avec les nouvelles empreintes ; Given `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then ils décrivent le changement ; Given les fichiers de prompts autres que `report-format.md`, Then ils sont identiques à `develop`.
- **CA-10** Given `run.sh`, When on le lance, Then CA-01 à CA-09 et CS-01 à CS-03 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour les issues de ce PRD, la suite ne modifie aucun fichier du dépôt de travail, et les cas `ca21_…` à `ca24_…` existants rendent le même résultat qu'avant.

## 7. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : l'intégrité du verdict consigné (un constat réel perdu = une branche défectueuse fusionnée ; un constat fantôme = du travail inutile) ; `docs/reviews/` et `backlog.md` écrits par la session.
- **Acteurs** : un rapport hostile (texte d'un relecteur qui a lu du code ou des données non fiables : un fichier qui contient une consigne ou une ligne forgée) ; un relecteur maladroit.
- **Points d'entrée** : les lignes de la section `## Constats` d'un rapport (donnée non fiable).

### Catégories
- **A03 Injection** : les lignes sont lues comme du texte ; la liste de mots est comparée littéralement (jamais comme motif, jamais évaluée) ; les résumés restent neutralisés et tronqués comme avant (CS-01).
- **A04 Conception** : refus par défaut dans le doute : tout ce qui n'est pas exactement un mot d'absence de la liste fermée reste un constat (RG-03, RG-04) ; une ligne d'absence ne peut ni relever un CHANGEMENTS DEMANDÉS ni masquer un constat réel sur une autre ligne (CS-02). Risque résiduel de l'heuristique : Q-01.
- **A08 Intégrité** : aucune dépendance ajoutée ; seuls `consigner.sh`, `report-format.md`, tests, documentation et version changent (CS-03).
- **A01, A02, A05, A06, A07, A09, A10** : non applicables (aucune ressource, secret, configuration, dépendance, identité, journalisation ou requête sortante ajoutés).

### Validation des entrées
- Ligne de gravité : gravité en tête de ligne exacte (casse comprise, comme avant) ; mots d'absence comparés après passage en minuscules des lettres ASCII et de `É`/`é` seulement ; fin de mot = fin de texte ou caractère qui n'est ni lettre ASCII ni lettre accentuée.
- Aucune limite nouvelle : la limite de constats par rapport et la taille du rapport sont inchangées.

### Critères d'acceptation de sécurité
- **CS-01** Given des lignes `BLOQUANT : aucun $(touch pwned)`, `` MINEUR : néant `id` ``, `IMPORTANT : aucun` suivi de 10 000 caractères, de séquences d'échappement et d'un octet de contrôle, et `MINEUR (aucun.*) : x`, When `consigner.sh revue` s'exécute, Then aucun fichier `pwned` n'est créé, aucune commande n'est lancée, les lignes d'absence ne laissent aucune trace au tableau, et tout résumé écrit reste sans caractère de contrôle et de 120 caractères au plus.
- **CS-02** Given un rapport APPROUVÉ qui contient `BLOQUANT : aucun.` sur une ligne et `BLOQUANT : injection SQL dans la requête de recherche` sur la ligne suivante (puis dans l'ordre inverse), When `consigner.sh revue` s'exécute, Then le constat réel est au tableau (numéro 1) et le verdict est abaissé ; Given `BLOQUANT : aucun. BLOQUANT : réel` sur une même ligne, Then elle est lue comme une seule ligne d'absence (RG-01) : ce cas est écrit tel quel dans les tests comme limite connue (Q-01) ; Given un rapport CHANGEMENTS DEMANDÉS, Then aucune ligne d'absence ne le relève.
- **CS-03** Given la branche livrée, When on liste les fichiers modifiés par rapport à `develop`, Then tous sont `factory/scripts/consigner.sh`, sous `factory/scripts/tests/`, `factory/prompts/report-format.md`, `docs/`, `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` ou `backlog.md` (statuts) ; aucun autre script, aucune règle de refus, aucun autre prompt ne change.

## 8. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| Utilisateur, 2026-12-08 | Trois PRD, un par besoin | ce document (F-52 seul) |
| Utilisateur, 2026-12-08 | Une ligne de gravité n'est pas un constat si le texte après `:` commence par aucun / aucune / néant, ou si la parenthèse qui suit la gravité commence par aucun(e) ; liste fermée de ces mots ; un cas de test par variante | RG-01 à RG-03, CA-01, section 5 |
| Utilisateur, 2026-12-08 | `report-format.md` dit de n'écrire une ligne de gravité que pour un constat réel (« Aucun constat. » sinon) | RG-09, CA-09 |
| Utilisateur, 2026-12-08 | Un test reproduit le cas de la revue 1 de 023-01 ; un APPROUVÉ sans constat réel n'est plus abaissé | RG-06, CA-02, CA-04, CA-06 |
| Utilisateur, 2026-12-08 | Un vrai constat n'est jamais perdu : un constat dont « aucun » vient plus loin reste un constat | RG-04, CA-03, CS-02 |
| Utilisateur, 2026-12-08 | Prompts figés par des tests d'empreinte : le dire ; version, CHANGELOG, UPGRADE suivent | RG-10, CA-09, points à ne pas manquer |

## 9. Questions
- **Q-01** [À CLARIFIER] Une ligne dont le texte commence par « aucun » peut être un vrai constat (`BLOQUANT : aucun test ne couvre CA-03`, ou r4), et une parenthèse « (aucun) » peut précéder un vrai texte ; la règle littérale de la décision (RG-01, RG-02) les ferait ignorer, ce qui contredit « un vrai constat n'est jamais perdu ». Lecture provisoire : règle littérale, sans message. Options : (a) règle littérale, sans trace ; (b) mot d'absence reconnu seulement s'il est suivi d'une fin de texte ou de ponctuation (`aucun.`, `aucune,`, `néant`) ou d'une courte liste fermée de compléments (`aucun constat`, `aucune action`) : r4 et `aucun test ne couvre…` redeviennent des constats ; (c) règle littérale, mais `consigner.sh` écrit sur la sortie d'erreur une note par ligne ignorée (`ligne de gravité sans constat ignorée : <gravité>`), de sorte qu'une perte soit visible de la session. Recommandation : (c), simple à tester, ne perd rien en silence ; (b) si l'utilisateur préfère réduire le risque à la source (alors RG-01, section 5 et CA-03 sont à ajuster, la liste de compléments à fixer).

## 10. Découpage proposé (issues)
| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 026-01 | Lecture des lignes de gravité : lignes d'absence, vrais constats conservés, effet sur tableau, numérotation, limite, règle 6, modes `unique` et `parallele`, entrées hostiles | CA-01 à CA-08, CS-01, CS-02 | aucune |
| 026-02 | `report-format.md`, empreintes de prompts, version, CHANGELOG, UPGRADE, preuve de la suite | CA-09, CA-10, CS-03 | 026-01 |

Chaque critère (CA-01 à CA-10, CS-01 à CS-03) figure dans exactement une issue ; 10 et 3 critères, dans la limite de 10 (`MAX_CRITERES_ISSUE`).
