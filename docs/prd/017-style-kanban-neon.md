# PRD 017 : le dashboard prend le style « kanban néon », en deux thèmes, CSS seulement

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Le dashboard (`scripts/dashboard.sh`) a un style neutre (Pico, en-têtes de colonne à fond plein, police proportionnelle). L'utilisateur veut le style d'un kanban sombre à accents colorés, et sa version claire.

**Ce que ce besoin change**
1. **Deux palettes** (sombre et claire) reprises valeur par valeur de la maquette validée `docs/maquettes/f36-kanban-neon.html` (D-106) ; elles sont le contrat (section 2.2).
2. **Forme** : bordure et en-tête de chaque colonne teintés par statut, cartes sombres (ou blanc cassé) à fine bordure et identifiant en couleur d'accent, pastilles des détails, blocs pour les rubriques, police à chasse fixe.
3. **Police** : JetBrains Mono chargée de façon facultative depuis Google Fonts ; sans réseau, la pile locale prend le relais et la page reste complète (Q-01).
4. **Accessibilité mesurée** : contraste du texte au moins 4,5:1 dans les deux palettes, focus visible.

**Hors de ce besoin** (D-105) : tout changement du HTML produit (balises, classes, textes, ordre) ; colonnes repliées, étiquettes nouvelles ; une nouvelle clé ou option ; tout JavaScript ; toute ressource externe autre que la feuille de police Google Fonts.

**Comment lire la suite** : section 2, les règles et les palettes ; section 5, 10 critères ; section 6, 3 critères de sécurité ; section 8, les décisions du cadrage ; section 9, une issue, à livrer après les issues 016.

Besoin : F-36 (`backlog.md`). Décisions : D-105 (CSS seulement, thème clair = version claire du même style, P3), D-106 (maquette validée, référence du PRD), réponses Q-01 et Q-02 de l'utilisateur (section 8). Le « produit » est la factory elle-même : la feuille de style embarquée dans la page est le contrat ; aucune structure de code n'est décrite. Contraintes : bash 3.2 de macOS, aucune dépendance ajoutée. Pas d'ADR.

## 1. Contexte et besoin

### Existant (observé dans `scripts/dashboard.sh`, en-tête et feuille de style)
- Page statique, sans JavaScript ni ressource externe (Pico classless embarqué, sans `url()`) ; les gardes de `run.sh` refusent `<script`, `<link`, `<img`, `<iframe`, `@import`, `url(`, `http(s)://` dans la page, dans les trois thèmes.
- Thème : `DASHBOARD_THEME` / `--theme` = `clair` (défaut, `data-theme="light"`, palette claire seule), `sombre` (`data-theme="dark"`, palette sombre seule), `auto` (sans `data-theme`, palette claire puis sombre sous `@media (prefers-color-scheme: dark)`) ; `<meta name="color-scheme">` suit ; `@media print` réécrit toujours la palette claire.
- Palettes actuelles : variables `--fond`, `--texte`, `--discret`, `--vide`, `--bord`, `--bord-doux`, `--carte`, `--colonne`, `--bord-gauche`, `--ombre-a/b/c`, `--prochaine`, `--bloquee`, `--empilee`, `--marqueur-texte`, `--st-texte`, `--st-afaire` … `--st-fait`, `--st-inconnu`, `--agent-actif`, `--agent-sans-nouvelles`, une déclaration `--nom: valeur;` chacune.
- Mise en page gardée par des tests : kanban en grille à défilement (`grid-auto-columns: minmax`, `overflow-x: auto`, `max-height: 70vh`), en-têtes de colonne collants, descriptif des cartes limité à 3 lignes (déplié au survol), impression en lignes.
- HTML : colonne `div.colonne` sans classe de statut, titre `h3.statut-<statut>` ; carte `div.carte` (`.prochaine`, `.bloquee`), `strong` (identifiant), `.titre`, `.detail`, `.detail.desc`, `.detail.signal`, `.marqueur-*` ; `.vide` ; rubriques `section#agents-actifs` (`li.agent-actif`, `li.agent-sans-nouvelles`), `#en-cours` (`.etiquette.statut-<statut>`), `#besoins`, `#issues`, `#autres-travaux`, `#controle-statuts` (`li.constat-erreur`, `li.constat-avis`) ; la section « Pilotage » arrive avec le PRD 016.

### Analyse de la maquette (observé / supposé)
- **Observé** : deux palettes de 18 couleurs (section 2.2) ; police `"JetBrains Mono",ui-monospace,SFMono-Regular,Menlo,monospace` chargée par un `<link>` Google Fonts (`family=JetBrains+Mono:wght@400;600;700&display=swap`) ; colonne : bordure à 55 % de la teinte, ombre lumineuse légère, en-tête à 14 % de la teinte avec liseré à 45 %, titre en capitales espacées ; carte à bordure `--trait`, identifiant en `--accent` gras, pastilles `--pastille` / `--pastille2`, descriptif discret sous un trait pointillé ; blocs de rubrique (fond `--colonne`, bordure `--trait`, coins 8 px) ; `h2` en petites capitales `--discret` ; focus `2px solid var(--accent)` décalé de 2 px ; transition des cartes seulement sans `prefers-reduced-motion`.
- **Écarts entre le HTML de la maquette et celui du script** (la maquette dit pourtant « même HTML ») : la maquette met la classe de statut sur la colonne (`.colonne.encours`), le script sur le titre (`h3.statut-encours`) ; elle a `.detail.lien`, `.bloc`, `.liste`, `.point`, `.niveau`, `.n`, absents du script ; elle n'a ni `--st-inconnu` ni les marqueurs (`prochaine`, `bloquée`, `empilée`). Comme le HTML ne change pas (D-105), la forme est transposée sur les classes réelles (RG-06) et les couleurs absentes sont fixées en RG-04 (Q-02).
- **Mesuré** : dans la palette claire, `--st-clarification` (#b7791f) utilisé comme couleur de texte (étiquette « AVIS » de la maquette) ne donne que 3,6:1 sur blanc ; une teinte de statut n'est donc jamais une couleur de texte (RG-07).

## 2. Exigences fonctionnelles et règles de gestion

### 2.1 Périmètre (D-105)
- **RG-01 (CSS seulement)** Pour un même dépôt, un même thème et un même instant, la page livrée est identique à celle d'avant ce besoin, hors contenu des éléments `<style>` : mêmes balises, attributs, classes, textes et ordre. C'est pourquoi la feuille de police est chargée par un `@import` dans la feuille de style, et non par un `<link>` (Q-01).
- **RG-02 (thèmes)** `clair`, `sombre`, `auto`, la clé, l'option, leurs défauts, `data-theme`, `<meta name="color-scheme">` et le code 64 sur valeur refusée sont inchangés. Clair = palette claire seule ; sombre = palette sombre seule ; auto = claire, puis sombre sous `@media (prefers-color-scheme: dark)`.
- **RG-03 (impression claire)** Dans les trois thèmes, `@media print` réécrit la palette claire de la section 2.2 (une fois), retire les ombres et garde la mise en page d'impression actuelle.

### 2.2 Palettes (contrat, D-106, Q-02)
- **RG-04 (valeurs)** Chaque palette déclare exactement les variables ci-dessous, une fois chacune, sous la forme `--nom: valeur;`, valeurs en minuscules. Les 18 premières viennent de la maquette ; `--st-inconnu` vaut `--discret` ; les 4 dernières sont celles de l'ancien style, inchangées (Q-02). Les autres variables de l'ancien style (`--vide`, `--bord`, `--bord-doux`, `--bord-gauche`, `--ombre-a`, `--ombre-b`, `--ombre-c`, `--st-texte`, `--agent-actif`, `--agent-sans-nouvelles`) disparaissent. Une variable de couleur de signal ajoutée par le PRD 016 (limite dépassée, carte trop vieille) prend la valeur de `--alerte` de la palette.

| Variable | Claire | Sombre | Rôle |
|---|---|---|---|
| `--fond` | `#f4f3f8` | `#07060f` | fond de page |
| `--colonne` | `#ffffff` | `#0c0b1a` | colonne, bloc de rubrique |
| `--carte` | `#fbfaff` | `#0f0e22` | carte |
| `--texte` | `#1c1830` | `#e9e6ff` | texte |
| `--discret` | `#5b5675` | `#a39fc4` | texte secondaire, `h2`, colonne vide |
| `--accent` | `#6d28d9` | `#b794ff` | identifiant de carte, focus |
| `--trait` | `#e2def0` | `#26234a` | bordures neutres |
| `--st-afaire` | `#9d4edd` | `#c026d3` | teinte `À faire` |
| `--st-clarification` | `#b7791f` | `#eab308` | teinte `En clarification` |
| `--st-specifie` | `#2563eb` | `#3b82f6` | teinte `Spécifié` |
| `--st-encours` | `#15803d` | `#22c55e` | teinte `En cours` |
| `--st-enrevue` | `#c2410c` | `#f97316` | teinte `En revue` |
| `--st-fait` | `#0f766e` | `#14b8a6` | teinte `Fait` |
| `--pastille` | `#ede9fe` | `#2e1065` | fond de pastille |
| `--pastille-texte` | `#5b21b6` | `#d8b4fe` | texte de pastille |
| `--pastille2` | `#ccfbf1` | `#134e4a` | fond de pastille de signal Git |
| `--pastille2-texte` | `#0f766e` | `#5eead4` | texte de pastille de signal Git |
| `--alerte` | `#b91c1c` | `#f87171` | erreur, signal |
| `--st-inconnu` | `#5b5675` | `#a39fc4` | teinte d'un statut inconnu |
| `--prochaine` | `#2563eb` | `#2563eb` | marqueur et liseré « prochaine » |
| `--bloquee` | `#dc2626` | `#dc2626` | marqueur et liseré « bloquée » |
| `--empilee` | `#7c3aed` | `#7c3aed` | marqueur « empilée » |
| `--marqueur-texte` | `#fff` | `#fff` | texte des marqueurs |

### 2.3 Police (Q-01)
- **RG-05 (chargement facultatif)** La feuille propre au dashboard commence par une seule règle `@import url("https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;600;700&display=swap");` (URL de la maquette). Le corps de la page utilise la pile `"JetBrains Mono", ui-monospace, SFMono-Regular, Menlo, monospace`. Si la feuille ne charge pas (page hors ligne, réseau ou hôte bloqué), la pile locale prend le relais (JetBrains Mono si elle est installée sur le poste, sinon SF Mono, Menlo, puis la police à chasse fixe du système) : la page reste complète et lisible, sans attente bloquante (`display=swap`).
- **RG-10 (seule ressource externe)** Les seuls hôtes admis sont `fonts.googleapis.com` (cité dans la page) et `fonts.gstatic.com` (fichiers de police, appelés par la feuille Google, jamais cités dans la page). Aucun script, aucune image, aucun cadre, aucun `<link>`, aucun autre `@import` ni `url(` ; aucune police embarquée (`@font-face`) dans la feuille propre au dashboard.

### 2.4 Forme (référence : la maquette, transposée sur le HTML réel)
- **RG-06 (règles de forme)** Les teintes de statut ne viennent que des classes `statut-<statut>` du HTML (liste fixe, 7 statuts dont `inconnu`).
  - Colonne : fond `--colonne`, bordure teintée par le statut de son titre (sélection par le titre contenu ; un navigateur sans ce sélecteur garde une bordure `--trait`), ombre lumineuse légère de la teinte ; titre `h3` en capitales espacées, texte `--texte` sur fond de 14 % de la teinte mêlée à `--colonne`, liseré inférieur teinté ; en-tête toujours collant.
  - Carte : fond `--carte`, bordure 1 px `--trait` (survol : `--accent`), identifiant (`strong`) en `--accent` gras ; les cartes `.prochaine` et `.bloquee` gardent leur liseré gauche `--prochaine` / `--bloquee`.
  - Détails : `.detail` en pastille (`--pastille`, `--pastille-texte`) ; `.detail.signal` en pastille `--pastille2` (Q-02) ; `.detail.desc` en texte `--discret` sous un trait pointillé `--trait`, toujours limité à 3 lignes et déplié au survol ; `.vide` en `--discret` dans un cadre pointillé.
  - Étiquette de statut (`.etiquette`, rubrique « En cours ») : texte `--texte`, fond de 14 % de la teinte, bordure teintée.
  - Rubriques Agents actifs, En cours, Autres travaux, Pilotage (PRD 016) et Contrôle des statuts : bloc (fond `--colonne`, bordure `--trait`, coins arrondis), lignes sans cadre propre ; `#besoins` et `#issues` ne sont pas des blocs. `h2` en petites capitales espacées `--discret`.
  - Agents : point `--st-encours` lumineux devant `li.agent-actif` ; point `--st-clarification` devant `li.agent-sans-nouvelles`, texte `--discret` italique.
  - Constats : `li.constat-erreur` en texte `--alerte` avec liseré gauche `--alerte` ; `li.constat-avis` en texte `--texte` avec liseré gauche `--st-clarification`.
  - Signaux du PRD 016 (limite dépassée, trop vieille) : en `--alerte`, couleur distincte de toutes les teintes de titre.
  - Mise en page inchangée : grille à défilement, `70vh`, en-têtes collants, tri et impression actuels (la largeur fixe des colonnes de la maquette n'est pas reprise).
  - Mouvement : transition de bordure des cartes seulement sous `prefers-reduced-motion: no-preference`.

### 2.5 Accessibilité
- **RG-07 (contraste)** Chaque couple texte / fond ci-dessous a un rapport de contraste d'au moins **4,5:1** (WCAG 2.1, niveau AA, texte normal ; luminance relative sRGB), dans chaque palette : `--texte`, `--discret`, `--accent` et `--alerte` sur `--fond`, `--colonne` et `--carte` ; `--pastille-texte` sur `--pastille` ; `--pastille2-texte` sur `--pastille2` ; `--marqueur-texte` sur `--prochaine`, `--bloquee`, `--empilee` ; `--texte` sur le fond de chaque en-tête de colonne (14 % de chacune des 7 teintes `--st-*` + 86 % de `--colonne`, canal par canal). Une teinte `--st-*` n'est jamais une couleur de texte (`color:`).
- **RG-08 (focus visible)** Tout élément qui reçoit le focus au clavier (dont un kanban défilant) l'affiche par un contour `2px solid var(--accent)` décalé de 2 px ; aucune règle de la feuille propre au dashboard ne retire le contour (`outline: none` ou `0`). `--accent` sur `--fond` : au moins 3:1 dans chaque palette.

### 2.6 Documentation, version
- **RG-09** En-tête de `scripts/dashboard.sh` : style kanban néon, deux palettes, impression claire, et la phrase « aucune ressource externe » remplacée par « une seule ressource externe, facultative : la feuille de police Google Fonts (fonts.googleapis.com, fonts.gstatic.com) ; sans réseau, police locale » ; section du dashboard de `factory/README.md` (même contenu). Version suivante libre (`factory/VERSION`) ; `factory/CHANGELOG.md` (F-36) ; `factory/UPGRADE.md` : remplacer `factory/`, aucune clé ni donnée à migrer, aspect de la page changé, et l'avertissement : « chaque ouverture et chaque rafraîchissement de la page envoie une requête à Google (adresse IP du poste, en-têtes du navigateur) ; c'est un choix de l'utilisateur de la factory (F-36, Q-01) ».

## 3. Modèle de données
Aucun : ni fichier, ni clé, ni option ajoutés.

## 4. Contrats externes
- `scripts/dashboard.sh` : options, clés, codes de sortie et HTML inchangés ; seule la feuille de style change (RG-04 à RG-08, RG-10).
- Google Fonts : l'URL exacte de RG-05, en lecture ; aucune réponse n'est requise pour que la page soit complète.

## 5. Critères d'acceptation
Tests dans `run.sh`, nommés `ca01_…`, `cs01_…`, dans des dépôts jetables (`GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM`, `HOME` isolés), sans réseau. Les valeurs sont lues dans la page générée, jamais dans le script. **Feuille propre au dashboard** : le second élément `<style>` (le premier est Pico, inchangé). **Référence** : le commit de `develop` d'avant la livraison, nommé par son SHA dans le test ; ses scripts et `factory/assets` sont extraits par `git archive` dans le dossier temporaire. **Preuve avant / après** : sur la référence, CA-01, CA-02, CA-04 à CA-07 échouent ; après, ils passent.

- **CA-01** Given le thème `clair`, puis `sombre`, puis `auto`, When on génère la page, Then hors `@media print` : `clair` contient la palette claire seule, `sombre` la sombre seule, `auto` la claire puis la sombre sous `@media (prefers-color-scheme: dark)` ; chaque palette déclare les 23 variables de RG-04 avec leur valeur exacte, une fois chacune, et aucune des 10 variables retirées ; `data-theme` et `color-scheme` sont ceux d'avant.
- **CA-02** Given chacun des trois thèmes, When on lit `@media print`, Then il réécrit une fois la palette claire exacte de RG-04, n'a aucune ombre, et garde la règle d'impression du kanban d'avant.
- **CA-03** Given un dépôt de fixtures (besoins et issues dans tous les statuts dont un inconnu, prochaine, bloquée, empilée, signaux Git, agents actifs et sans nouvelles, autres travaux, constats ERREUR et AVIS, section « Pilotage ») et un instant fixé, When on génère la page avec le script livré et avec celui de la référence, dans les trois thèmes, Then les deux pages sont identiques octet pour octet une fois retirés le contenu des éléments `<style>` et la ligne « Généré le ».
- **CA-04** Given la page générée, When on lit la feuille propre au dashboard, Then sa première règle est l'`@import` exact de RG-05 (avec `display=swap`), la police du corps est la pile exacte de RG-05, qui se termine par `monospace`, et la feuille ne contient aucun `@font-face`.
- **CA-05** Given la page générée, When on lit la feuille propre au dashboard, Then chacune des 7 classes `statut-<statut>` reçoit sa teinte `--st-*`, la colonne et son titre en sont teintés (RG-06) ; `.detail`, `.detail.signal`, `.detail.desc`, le `strong` des cartes, les 5 rubriques en bloc, les points d'agent et les liserés des constats utilisent les variables de RG-06 ; et aucune couleur littérale (`#…`, `rgb(`, `hsl(`, nom de couleur) n'apparaît hors des palettes.
- **CA-06** Given chaque palette lue dans la page, When le test calcule les rapports de contraste de RG-07 (et 3:1 pour `--accent` sur `--fond`) et cherche une teinte `--st-*` dans une déclaration `color:`, Then tous les rapports atteignent le seuil et aucune teinte n'est couleur de texte ; Given une copie de la page où `--discret` clair vaut `#9ca3af`, puis une autre où `.constat-avis` prend `color: var(--st-clarification)`, Then le test échoue.
- **CA-07** Given la page générée, When on lit la feuille propre au dashboard, Then une règle `:focus-visible` donne `outline: 2px solid var(--accent)` et `outline-offset: 2px`, et la feuille ne contient ni `outline: none` ni `outline: 0`.
- **CA-08** Given la suite existante de `run.sh` (thèmes, `--theme`, `DASHBOARD_THEME`, viewport `70vh`, en-têtes collants, grille, tri de `Fait`, colonne vide, descriptif limité, `--boucle`, critères du PRD 016), When on la lance, Then elle passe ; les seules lignes modifiées sont les valeurs de l'ancienne palette citées par les gardes de thème (`#f3f4f6`, `#111827`, `#fff` de `--carte`), remplacées par celles de RG-04, et les deux gardes « aucune ressource externe », qui admettent la seule règle `@import` de RG-05 et refusent tout le reste comme avant ; sont aussi permises (amendement du 2026-12-04, décision de l'utilisateur) les adaptations des gardes qui lisent la page entière : le filtre des feuilles de style (`sans_feuilles`) appliqué aux gardes « hors section » et « sans liens », la garde « HTML injecté » qui cherche `alert(` dans toute la page, la garde de CA-31 sur les constats et celle de CS-06 sur le corps du constat d'erreur, chacune sans réduire sa portée.
- **CA-09** Given le dépôt livré, When on lit l'en-tête de `scripts/dashboard.sh`, `factory/README.md`, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then ils disent ce que demande RG-09 (dont la seule ressource externe et l'avertissement sur la requête à Google), et la version est supérieure à toute version déjà livrée.
- **CA-10** Given `run.sh`, When on le lance, Then CA-01 à CA-10 et CS-01 à CS-03 y figurent par leur identifiant, `scripts/criteres-sans-test.sh 017-01` ne rend aucun critère, et `git status --porcelain` du dépôt de travail est identique avant et après.

## 6. Sécurité (owasp-check)

### Modèle de menaces succinct
- **Actifs** : la page lue par l'utilisateur (vérité de ce qu'elle affiche, aucune exécution) ; la vie privée du poste.
- **Acteurs** : un backlog, une issue, un nom de branche ou un journal d'agents hostile ; Google Fonts, tiers qui sert la feuille de police ; une modification ultérieure qui ajoute une autre ressource externe.
- **Points d'entrée** : valeurs lues (inchangées) ; `DASHBOARD_THEME` / `--theme` (inchangés) ; la réponse de Google Fonts (feuille CSS et fichiers de police), donnée non fiable.

### Fuite d'information acceptée (Q-01)
Chaque ouverture et chaque rafraîchissement de la page (toutes les `--attente` secondes, sauf cache du navigateur) envoie une requête à Google : adresse IP du poste, en-têtes du navigateur, et la page référente si le navigateur l'envoie. C'est un choix explicite de l'utilisateur (Q-01), écrit dans `factory/UPGRADE.md` (RG-09). Aucune donnée du dépôt n'est transmise : l'URL est fixe.

### Catégories
- **A03 Injection** : aucune valeur lue n'entre dans la feuille de style, ni dans l'URL de la police (fixe) ; classes et couleurs d'une liste fixe ; échappement HTML inchangé (CS-02).
- **A05 Configuration** : thème validé en liste blanche comme avant (CS-03).
- **A06 Composants** : aucune dépendance ajoutée ; Pico embarqué inchangé ; la police vient d'un service tiers, sans version épinglée.
- **A08 Intégrité** : la feuille Google Fonts ne peut pas porter d'empreinte d'intégrité (`@import`) ; un contenu altéré pourrait changer l'apparence de la page, jamais exécuter de code (aucun script n'est admis) ; risque résiduel accepté avec Q-01. Un seul hôte cité, URL fixe (CS-01).
- **A10 Requêtes sortantes** : la requête vient du navigateur, vers une URL fixe, jamais construite d'une valeur lue ; le script lui-même n'en fait aucune (CS-01).
- **A01, A02, A04, A07, A09** : non applicables (page statique en lecture seule, aucun secret, aucune règle métier, aucune identité, aucun journal).

### Validation des entrées
Inchangée : `--theme` et `DASHBOARD_THEME` en liste blanche (`clair`, `sombre`, `auto`), code 64 sinon.

### Critères d'acceptation de sécurité
- **CS-01** Given les trois thèmes, When on génère la page, Then elle ne contient ni `<link`, ni `<script`, ni `<img`, ni `<iframe`, ni `@font-face` ; elle contient exactement une règle `@import` et un `url(`, ceux de RG-05 ; toute occurrence de `http://` ou `https://` est l'URL exacte de RG-05, et aucun autre hôte que `fonts.googleapis.com` n'apparaît ; Given une copie de la page où l'on ajoute un `@import url(https://exemple.invalid/x.css);`, puis un `<link rel="stylesheet" href="https://fonts.googleapis.com/x">`, puis une image de fond `url(https://fonts.gstatic.com/x.png)`, Then la garde échoue à chaque fois.
- **CS-02** Given les valeurs `<img src=x onerror=alert(1)>`, `</style><script>alert(1)</script>`, `x" class="statut-fait`, `https://exemple.invalid/` et `&amp;'` dans un titre de besoin, un titre d'issue, un nom de branche et une description d'agent, When on génère la page, Then les cinq caractères sont échappés partout, aucune balise ni classe issue d'une valeur n'apparaît, et le contenu des éléments `<style>` est identique octet pour octet à celui de la page générée sans ces valeurs.
- **CS-03** Given `--theme` puis `DASHBOARD_THEME` à `sombre;}</style><script>`, `dark`, vide (pour `DASHBOARD_THEME` seulement), When on lance le dashboard, Then code 64, message d'avant, aucune page écrite ; `--theme ''` vaut « option non fournie » (comportement d'avant, inchangé, amendement du 2026-12-04, décision de l'utilisateur) : la page s'écrit avec le thème de la configuration, ou le thème clair par défaut.

## 7. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| D-105 | CSS seulement ; thème clair = version claire du même style | RG-01 à RG-03, CA-03, CA-08 |
| D-106 | Maquette validée : palettes, police, forme, blocs de rubrique | RG-04 à RG-06, CA-01, CA-04, CA-05 |
| Q-01, Q-02 (2026-11-28) | Réponses de l'utilisateur, section 8 | RG-01, RG-04, RG-05, RG-06, RG-09, RG-10, CA-04, CA-08, CA-09, CS-01, section 6 |

## 8. Décisions du cadrage
Questions posées à l'utilisateur à la première rédaction, tranchées le 2026-11-28 ; aucune n'est ouverte.
- **Q-01** (F-36, RG-05) Chargement de JetBrains Mono. Réponse : option (b). Chargement facultatif depuis Google Fonts ; sans réseau, la pile locale prend le relais et la page reste complète ; aucune autre ressource externe (ni script, ni image) ; gardes de `run.sh` et en-tête du script mis à jour pour ce seul hôte (fonts.googleapis.com, fonts.gstatic.com), et un CS vérifie qu'aucun autre hôte n'apparaît ; la requête envoyée à Google est un choix de l'utilisateur, écrit dans le PRD et dans l'UPGRADE. Des deux formes permises par la réponse (`<link>` ou `@import`), le PRD retient `@import`, pour que le HTML reste inchangé (D-105). Appliquée en RG-01, RG-05, RG-09, RG-10, CA-04, CA-08, CA-09, CS-01, section 6.
- **Q-02** (F-36, RG-04) Couleurs absentes de la maquette. Réponse : option (a). `--st-inconnu` = `--discret`, marqueurs à leurs valeurs actuelles (contrastes ≥ 4,8:1), `.detail.signal` en pastille `--pastille2`. Appliquée en RG-04, RG-06.

## 9. Découpage en issues (indicatif)
| Issue | Contenu | Critères |
|---|---|---|
| 017-01 | Palettes, police, forme, accessibilité, non-régression du HTML, gardes de thème et de ressource externe mises à jour, documentation, version | CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CA-08, CA-09, CA-10, CS-01, CS-02, CS-03 |

Taille : 13 critères, au-delà de l'ordre de grandeur de 10 ; justifiée (`criteres_justification:`) par un seul fichier livré (la feuille de style), des critères qui lisent tous la page générée, et un découpage qui ferait livrer un style à moitié. Dépendances : après 016-02, 016-04 et 016-05 (mêmes fichiers `dashboard.sh`, `run.sh`, `README.md`, version ; la section « Pilotage » et les signaux du PRD 016 doivent exister pour être restylés).

## QUESTIONS : aucune
