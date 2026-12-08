# PRD 026 : `consigner.sh` ne lit plus une ligne de gravité qui dit une absence comme un constat

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Un relecteur écrit dans la section `## Constats` de son rapport une ligne par défaut : `BLOQUANT : …`, `IMPORTANT : …`, `MINEUR : …`. `scripts/consigner.sh` lit **toute** ligne qui commence par l'un de ces mots comme un constat réel. Or les relecteurs écrivent aussi, pour dire qu'il n'y a rien, `BLOQUANT : aucun.`, `IMPORTANT : aucun.` ou `MINEUR (aucune action requise) :`. Le 2026-12-05, à la revue de l'issue 023-01 (`docs/reviews/023-01.md`, lignes 25 à 27), ces trois lignes sont devenues trois constats fantômes au tableau de suivi : le verdict APPROUVÉ a été abaissé à CHANGEMENTS DEMANDÉS (règle 6 : un APPROUVÉ est incompatible avec un BLOQUANT ou IMPORTANT ouvert) et l'issue est repartie en correction pour rien.

**Ce que ce besoin change** (F-52)
1. Une ligne de gravité n'est **pas un constat** si le texte qui suit la gravité commence par `aucun`, `aucune` ou `néant` (liste fermée, casse ignorée), ou si la parenthèse qui suit directement la gravité commence par `aucun` ou `aucune`. Elle ne crée aucune ligne de tableau, ne compte pas, ne déclenche pas la règle 6.
2. Une ligne ainsi ignorée n'est jamais silencieuse : `consigner.sh` écrit une note sur la sortie d'erreur, une par ligne ignorée, avec un extrait borné et neutralisé de la ligne (réponse Q-01 (c)). Si la règle a ignoré un vrai constat, la session le voit.
3. Un vrai constat n'est jamais perdu : une ligne dont le mot « aucun » ne figure que plus loin dans le texte reste un constat.
4. `factory/prompts/report-format.md` dit de n'écrire une ligne de gravité que pour un constat réel, et `Aucun constat.` sinon.
5. Un test reproduit le cas de la revue 1 de 023-01 (trois constats fantômes) et montre qu'il n'a plus d'effet.

**Hors de ce besoin** : la règle 6 elle-même (un APPROUVÉ avec un vrai BLOQUANT ou IMPORTANT reste abaissé ; un CHANGEMENTS DEMANDÉS n'est jamais relevé) ; le format du tableau de suivi ; les autres lecteurs des rapports (`scripts/verdict-revue.sh` lit la première ligne seulement) ; la correction des revues déjà consignées.

**Points à ne pas manquer**
- Les prompts de la factory sont figés par des tests d'empreinte : modifier `report-format.md` change l'empreinte des prompts qui le citent ; ces tests, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` suivent dans la même issue (RG-10, CA-09). Ce besoin modifie donc un prompt, contrairement aux PRD 024 et 025.
- La liste de mots est une heuristique : la règle littérale peut ignorer un constat qui commence par « aucun » (« BLOQUANT : aucun test ne couvre CA-03 »). La note sur la sortie d'erreur (RG-12) rend cette perte visible, elle ne l'empêche pas.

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
- **RG-05 (aucune trace au tableau)** Une ligne d'absence ne crée aucune ligne de tableau, n'attribue aucun numéro, ne compte pas dans `CONSTATS_PAR_RAPPORT_MAX`, ne décale pas la numérotation des constats suivants, ne déclenche ni l'abaissement (règle 6) ni le refus de `cloturer`. Elle reste dans le texte du rapport recopié au fichier de revue (le rapport n'est pas modifié).
- **RG-06 (règle 6 inchangée)** Un rapport APPROUVÉ sans constat réel (zéro ligne de gravité, ou seulement des lignes d'absence, ou seulement des MINEUR réels) est consigné APPROUVÉ, sans note d'abaissement ; avec un BLOQUANT ou IMPORTANT réel, il est abaissé avec la note citant le premier de ceux-ci (numéro compté sans les lignes d'absence). Un CHANGEMENTS DEMANDÉS n'est jamais relevé.
- **RG-07 (modes)** RG-01 à RG-06 et RG-12 valent à l'identique en mode `unique` et pour chacun des trois relecteurs du mode `parallele`.
- **RG-08 (ligne « Aucun constat. »)** La phrase `Aucun constat.` ne commence pas par une gravité : elle n'est jamais une ligne de constat et ne provoque aucune note (comportement actuel, conservé, couvert par un test).
- **RG-12 (note sur la sortie d'erreur)** (réponse Q-01 : (c)) Pour chaque ligne de gravité ignorée par RG-01 ou RG-02, `consigner.sh` écrit **une** ligne sur la sortie d'erreur, de texte exact :
  `consigner.sh : ligne de gravité sans constat ignorée : <GRAVITÉ> <extrait>`
  où `<GRAVITÉ>` est `BLOQUANT`, `IMPORTANT` ou `MINEUR` et `<extrait>` est le reste de la ligne (parenthèse et texte), **neutralisé** (caractères de contrôle, séquences d'échappement, retours chariot et caractères bidirectionnels remplacés comme pour le résumé du tableau, sans jamais sortir sur plusieurs lignes) et **tronqué à 40 caractères**, suivi de `...` si la ligne a été coupée. La note n'est écrite ni au tableau de suivi, ni au fichier de revue, ni dans le commit ; elle ne change ni le code de sortie ni la dernière ligne de la sortie standard. Une ligne ignorée n'est jamais silencieuse ; une ligne qui est un constat ne provoque aucune note.

### 2.3 Format du rapport et documentation
- **RG-09 (format)** `factory/prompts/report-format.md` précise, aux deux endroits où il décrit `## Constats` (rapport du reviewer, rapport d'un relecteur), de n'écrire une ligne de gravité que pour un constat réel et, s'il n'y en a pas, la seule phrase `Aucun constat.` (qui remplace « aucun » et « aucun si rien »). Les autres passages de la factory qui décrivent ce format restent cohérents (tests existants de documentation).
- **RG-10 (empreintes et version)** Les prompts étant figés par des tests d'empreinte, la modification de `report-format.md` et la mise à jour de ces empreintes sont faites dans la même issue, dites dans le rapport du développeur ; `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md` suivent la règle de versionnement de la factory (`factory/README.md`). Aucun autre prompt n'est modifié.
- **RG-11 (documentation du script)** L'en-tête et le commentaire de la lecture des constats de `consigner.sh` décrivent les lignes d'absence, la liste fermée et la note de RG-12.

## 3. Modèle de données
Aucune donnée nouvelle, aucune clé de configuration. Le tableau de suivi (colonnes, statuts) est inchangé ; il compte moins de lignes quand un rapport en contient d'absence.

## 4. Messages
Un message nouveau, sur la sortie d'erreur seulement : la note de RG-12 (`consigner.sh : ligne de gravité sans constat ignorée : <GRAVITÉ> <extrait de 40 caractères au plus>`). Aucun autre.

## 5. Cas limites (variantes de lignes, une par cas de test)
| Variante | Ligne | Constat ? |
|---|---|---|
| v1 | `BLOQUANT : aucun.` | non (note) |
| v2 | `IMPORTANT : aucune.` | non (note) |
| v3 | `MINEUR : néant` | non (note) |
| v4 | `MINEUR (aucune action requise) :` | non (note) |
| v5 | `BLOQUANT (aucun) :` | non (note) |
| v6 | `IMPORTANT: Aucune` (sans espace avant `:`, majuscule) | non (note) |
| v7 | `MINEUR : NÉANT.` | non (note) |
| v8 | `BLOQUANT - aucun constat bloquant` (tiret au lieu de `:`) | non (note) |
| v9 | `IMPORTANT : aucun, rien à signaler` | non (note) |
| r1 | `MINEUR : mutation survivante … Aucun défaut de sécurité observé.` (revue 023-01, ligne 66) | oui |
| r2 | `BLOQUANT : le test ne couvre aucun cas limite` | oui |
| r3 | `IMPORTANT : aucunement testé` (`aucunement` n'est pas dans la liste) | oui |
| r4 | `MINEUR (nom) : aucune ligne n'est testée` (texte en tête) | non selon RG-01 (note) |
| r5 | `BLOQUANT :` (texte vide) | oui (inchangé) |
| r6 | `MINEUR : néantisation du nom` | oui |
Une ligne d'absence dans une autre section que `## Constats`, ou une ligne indentée : inchangée (non lue, comme avant, sans note).

## 6. Critères d'acceptation
Les tests sont dans `factory/scripts/tests/consigner.sh` (dépôts jetables et rapports fabriqués, comme les cas existants `ca21_…`), nommés `ca01_…`, `cs01_…`. **Preuve avant / après** : sur `develop`, CA-01 (v1 à v9) et CA-02 échouent (une ligne de tableau est créée, le verdict est abaissé) ; après, ils réussissent.

- **CA-01** Given un rapport APPROUVÉ dont `## Constats` ne contient que la ligne d'une variante v1 à v9 du tableau de la section 5 (un cas de test par variante), When `consigner.sh revue` s'exécute, Then le tableau de suivi n'a aucune ligne, la ligne de tête du fichier est `VERDICT: APPROUVÉ`, il n'y a aucune note `verdict abaissé`, l'issue reste En revue, et le code est 0.
- **CA-02** Given le rapport de la revue 1 de 023-01 : APPROUVÉ, `## Constats` = les trois lignes `BLOQUANT : aucun.`, `IMPORTANT : aucun.`, `MINEUR (aucune action requise) :`, When `consigner.sh revue … 1 unique <rapport>` s'exécute dans un dépôt jetable, Then il rend APPROUVÉ sans abaissement ; Given le même rapport sur `develop` avant la livraison, Then il rend CHANGEMENTS DEMANDÉS avec la note `constat 1, BLOQUANT` (preuve avant / après).
- **CA-03** Given, dans un rapport APPROUVÉ (un cas de test par ligne), les lignes r1, r2, r3, r5 ou r6 de la section 5, When `consigner.sh revue` s'exécute, Then chacune crée exactement une ligne de tableau avec sa gravité et son résumé ; r2, r3 et r5 (BLOQUANT, IMPORTANT, BLOQUANT) abaissent le verdict à CHANGEMENTS DEMANDÉS ; r1 et r6 (MINEUR) le laissent APPROUVÉ ; aucune ne provoque de note sur la sortie d'erreur.
- **CA-04** Given un rapport APPROUVÉ avec `BLOQUANT : aucun.`, puis `IMPORTANT : le garde-fou manque`, puis `MINEUR : néant`, puis `MINEUR : un nom`, When `consigner.sh revue` s'exécute, Then le tableau a exactement deux lignes (1 IMPORTANT, 2 MINEUR), numérotées 1 et 2, et la note de session dit `verdict abaissé (constat 1, IMPORTANT)`.
- **CA-05** Given un rapport avec `CONSTATS_PAR_RAPPORT_MAX` vrais constats suivis de cinq lignes d'absence, When `consigner.sh revue` s'exécute, Then la consignation réussit ; Given un vrai constat de plus, Then elle échoue comme avant (`plus de … constats dans un rapport`).
- **CA-06** Given le mode `parallele`, un relecteur APPROUVÉ dont les constats sont trois lignes d'absence et deux relecteurs APPROUVÉ sans constat, When `consigner.sh revue … parallele` s'exécute, Then les trois verdicts restent APPROUVÉ, le verdict global est APPROUVÉ, aucune note d'abaissement n'est écrite, et trois notes de RG-12 sont émises ; Given l'un des relecteurs avec en plus un IMPORTANT réel, Then seul celui-ci est abaissé (note dans sa section) et le global est CHANGEMENTS DEMANDÉS.
- **CA-07** Given un rapport APPROUVÉ avec lignes d'absence et un MINEUR réel, When `consigner.sh revue` puis `consigner.sh cloturer` (avec une ligne `FIN-ISSUE OK` valide) s'exécutent, Then le verdict reste APPROUVÉ et la clôture n'est pas refusée ; Given un rapport CHANGEMENTS DEMANDÉS réduit à des lignes d'absence, Then il n'est pas relevé en APPROUVÉ (règle 6, sens inverse inchangé) et le tableau reste vide.
- **CA-08** Given un rapport dont `## Constats` ne contient que la phrase `Aucun constat.` (puis un autre avec la seule ligne `aucun`), When `consigner.sh revue` s'exécute, Then le tableau est vide, le verdict APPROUVÉ est conservé et aucune note de RG-12 n'est émise.
- **CA-09** Given `factory/prompts/report-format.md`, When on le lit, Then, dans la description de `## Constats` du reviewer et dans celle du relecteur, il dit de n'écrire une ligne de gravité que pour un constat réel et `Aucun constat.` sinon ; Given les tests d'empreinte de prompts, Then ils passent avec les nouvelles empreintes ; Given `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then ils décrivent le changement ; Given les fichiers de prompts autres que `report-format.md`, Then ils sont identiques à `develop`.
- **CA-10** Given `run.sh`, When on le lance, Then CA-01 à CA-09, CA-11 et CS-01 à CS-04 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour les issues de ce PRD, la suite ne modifie aucun fichier du dépôt de travail, et les cas `ca21_…` à `ca24_…` existants rendent le même résultat qu'avant.
- **CA-11** Given un rapport dont `## Constats` contient les variantes v1 à v9 (un cas de test par variante) puis la ligne r4, When `consigner.sh revue` s'exécute, Then la sortie d'erreur contient, pour chaque variante, exactement une ligne `consigner.sh : ligne de gravité sans constat ignorée : <GRAVITÉ> <extrait>` avec la gravité de la ligne et son extrait (`aucun.`, `(aucune action requise) :`, …), le nombre de notes est égal au nombre de lignes ignorées, la sortie standard (dernière ligne comprise) et le code sont ceux d'avant (0), et le fichier de revue, le tableau et le commit ne contiennent aucune note ; Given une ligne ignorée longue de plus de 40 caractères, Then l'extrait fait 40 caractères au plus suivis de `...` ; Given aucune ligne ignorée (constats réels seuls), Then la sortie d'erreur ne contient aucune note.

## 7. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : l'intégrité du verdict consigné (un constat réel perdu = une branche défectueuse fusionnée ; un constat fantôme = du travail inutile) ; `docs/reviews/` et `backlog.md` écrits par la session ; la sortie d'erreur lue par la session et par l'utilisateur.
- **Acteurs** : un rapport hostile (texte d'un relecteur qui a lu du code ou des données non fiables : un fichier qui contient une consigne ou une ligne forgée) ; un relecteur maladroit.
- **Points d'entrée** : les lignes de la section `## Constats` d'un rapport (donnée non fiable).

### Catégories
- **A03 Injection** : les lignes sont lues comme du texte ; la liste de mots est comparée littéralement (jamais comme motif, jamais évaluée) ; les résumés restent neutralisés et tronqués comme avant ; l'extrait de la note est neutralisé et borné à 40 caractères, sur une seule ligne, sans séquence d'échappement ni caractère bidirectionnel (CS-01, CS-04).
- **A04 Conception** : refus par défaut dans le doute : tout ce qui n'est pas exactement un mot d'absence de la liste fermée reste un constat (RG-03, RG-04) ; une ligne d'absence ne peut ni relever un CHANGEMENTS DEMANDÉS ni masquer un constat réel sur une autre ligne (CS-02) ; une ligne ignorée est toujours signalée (RG-12).
- **A08 Intégrité** : aucune dépendance ajoutée ; seuls `consigner.sh`, `report-format.md`, tests, documentation et version changent (CS-03).
- **A09 Journalisation** : la note signale la décision d'ignorer sans donnée sensible (extrait de 40 caractères au plus, neutralisé) ; elle ne permet pas de forger une ligne de journal (CS-04).
- **A01, A02, A05, A06, A07, A10** : non applicables (aucune ressource, secret, configuration, dépendance, identité ou requête sortante ajoutés).

### Validation des entrées
- Ligne de gravité : gravité en tête de ligne exacte (casse comprise, comme avant) ; mots d'absence comparés après passage en minuscules des lettres ASCII et de `É`/`é` seulement ; fin de mot = fin de texte ou caractère qui n'est ni lettre ASCII ni lettre accentuée.
- Extrait de la note : 40 caractères au plus après neutralisation, quel que soit le texte d'origine.
- Aucune limite nouvelle : la limite de constats par rapport et la taille du rapport sont inchangées.

### Critères d'acceptation de sécurité
- **CS-01** Given des lignes `BLOQUANT : aucun $(touch pwned)`, `` MINEUR : néant `id` ``, `IMPORTANT : aucun` suivi de 10 000 caractères, de séquences d'échappement et d'un octet de contrôle, et `MINEUR (aucun.*) : x`, When `consigner.sh revue` s'exécute, Then aucun fichier `pwned` n'est créé, aucune commande n'est lancée, les lignes d'absence ne laissent aucune trace au tableau, et tout résumé écrit reste sans caractère de contrôle et de 120 caractères au plus.
- **CS-02** Given un rapport APPROUVÉ qui contient `BLOQUANT : aucun.` sur une ligne et `BLOQUANT : injection SQL dans la requête de recherche` sur la ligne suivante (puis dans l'ordre inverse), When `consigner.sh revue` s'exécute, Then le constat réel est au tableau (numéro 1) et le verdict est abaissé ; Given `BLOQUANT : aucun. BLOQUANT : réel` sur une même ligne, Then elle est lue comme une seule ligne d'absence (RG-01) et, grâce à la note de RG-12, son extrait la signale à la session ; ce cas est écrit tel quel dans les tests comme limite connue ; Given un rapport CHANGEMENTS DEMANDÉS, Then aucune ligne d'absence ne le relève.
- **CS-03** Given la branche livrée, When on liste les fichiers modifiés par rapport à `develop`, Then tous sont `factory/scripts/consigner.sh`, sous `factory/scripts/tests/`, `factory/prompts/report-format.md`, `docs/`, `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md` ou `backlog.md` (statuts) ; aucun autre script, aucune règle de refus, aucun autre prompt ne change.
- **CS-04** Given des lignes ignorées hostiles (`MINEUR : néant` suivi d'une séquence d'échappement `ESC[31m`, d'un retour chariot, d'un saut de ligne simulé par un caractère de séparation de ligne Unicode, de caractères bidirectionnels, de `$(touch pwned)`, d'un octet C1, et d'une ligne de 10 000 caractères), When `consigner.sh revue` s'exécute, Then chaque note tient sur une seule ligne, ne contient aucun caractère de contrôle ni bidirectionnel, son extrait fait 40 caractères au plus (suivi de `...` si coupé), aucun fichier `pwned` n'est créé, et le nombre de lignes de la sortie d'erreur est exactement le nombre de lignes ignorées (aucune ligne forgée).

## 8. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| Utilisateur, 2026-12-08 | Trois PRD, un par besoin | ce document (F-52 seul) |
| Utilisateur, 2026-12-08 | Une ligne de gravité n'est pas un constat si le texte après `:` commence par aucun / aucune / néant, ou si la parenthèse qui suit la gravité commence par aucun(e) ; liste fermée de ces mots ; un cas de test par variante | RG-01 à RG-03, CA-01, section 5 |
| Utilisateur, 2026-12-08 | `report-format.md` dit de n'écrire une ligne de gravité que pour un constat réel (« Aucun constat. » sinon) | RG-09, CA-09 |
| Utilisateur, 2026-12-08 | Un test reproduit le cas de la revue 1 de 023-01 ; un APPROUVÉ sans constat réel n'est plus abaissé | RG-06, CA-02, CA-04, CA-06 |
| Utilisateur, 2026-12-08 | Un vrai constat n'est jamais perdu : un constat dont « aucun » vient plus loin reste un constat | RG-04, CA-03, CS-02 |
| Utilisateur, 2026-12-08 | Prompts figés par des tests d'empreinte : le dire ; version, CHANGELOG, UPGRADE suivent | RG-10, CA-09, points à ne pas manquer |
| Utilisateur, 2026-12-08, Q-01 (c) | Règle littérale plus une note sur la sortie d'erreur par ligne ignorée, extrait borné et neutralisé ; une ligne ignorée n'est jamais silencieuse | RG-12, CA-11, CS-04 |

## 9. Questions
- **Q-01** : réponse de l'utilisateur (2026-12-08), option (c). Règle littérale (RG-01, RG-02) plus une note sur la sortie d'erreur par ligne ignorée (RG-12), texte exact fixé, extrait de 40 caractères au plus et neutralisé (entrée non fiable) ; critères CA-11 et CS-04.

## 10. Découpage proposé (issues)
| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 026-01 | Lecture des lignes de gravité : lignes d'absence, vrais constats conservés, effet sur le tableau, numérotation, limite, règle 6, modes `unique` et `parallele`, limite connue de la ligne collée | CA-01 à CA-07, CS-02 (8) | aucune |
| 026-02 | Note sur la sortie d'erreur, ligne `Aucun constat.`, entrées hostiles | CA-08, CA-11, CS-01, CS-04 (4) | 026-01 |
| 026-03 | `report-format.md`, empreintes de prompts, version, CHANGELOG, UPGRADE, preuve de la suite | CA-09, CA-10, CS-03 (3) | 026-02 |

Chaque critère (CA-01 à CA-11, CS-01 à CS-04, soit 15) figure dans exactement une issue ; 8, 4 et 3 critères, sous la limite de 10 (`MAX_CRITERES_ISSUE`). 026-03 passe en dernier : sa suite (CA-10) vérifie les critères des deux autres.

## QUESTIONS : aucune
