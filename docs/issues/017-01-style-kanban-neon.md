---
id: 017-01
titre: Style kanban néon du dashboard : palettes sombre et claire, police, forme, accessibilité
prd: docs/prd/017-style-kanban-neon.md
besoin: F-36
statut: Fait
depend_de: [016-02, 016-04, 016-05]
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CA-08, CA-09, CA-10, CS-01, CS-02, CS-03]
criteres_justification: 13 critères pour un seul livrable, la feuille de style de la page ; tous lisent la page générée, et découper livrerait un style à moitié (PRD 017, section 9).
branche: feat/017-01-style-kanban-neon
commits: [34a6f20, 86f74b4, 91f3162, 11e1178, 5d9ea97, 94517fa, d03c44c, c4197cf, e32550d, 98368f8, 789cab2, d714af3, 3b3a789, 851a2dd, 27f3687, 550eb90, f5b6979, 3d3a656]
revue: docs/reviews/017-01.md
---

## Objectif
Le dashboard prend le style « kanban néon » de la maquette validée, avec une palette sombre et une palette claire (valeurs de RG-04), une police à chasse fixe chargée de façon facultative et une forme teintée par statut. Le contraste est mesuré et le focus visible ; le HTML produit ne change pas (RG-01 à RG-10).

## Périmètre
- Dans : les palettes des thèmes clair, sombre et auto, et celle de l'impression (RG-02 à RG-04) ; la police, avec l'unique `@import` Google Fonts et la pile locale de repli (RG-05, RG-10) ; les règles de forme sur les classes réelles, y compris les rubriques et les signaux du PRD 016 (RG-06) ; le contraste et le focus (RG-07, RG-08) ; la non-régression du HTML par rapport à la référence (RG-01) ; la mise à jour des gardes de thème et de ressource externe de `run.sh` ; l'en-tête de `scripts/dashboard.sh`, `factory/README.md`, la version, `CHANGELOG.md` et `UPGRADE.md` (RG-09).
- Hors : tout changement du HTML, des options, des clés ou des codes de sortie de `scripts/dashboard.sh` ; les colonnes repliées et les nouvelles étiquettes (D-105) ; tout JavaScript ; toute autre ressource externe.

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs01_…`). Texte du PRD :
- **CA-01** Given le thème `clair`, puis `sombre`, puis `auto`, When on génère la page, Then hors `@media print` : `clair` contient la palette claire seule, `sombre` la sombre seule, `auto` la claire puis la sombre sous `@media (prefers-color-scheme: dark)` ; chaque palette déclare les 23 variables de RG-04 avec leur valeur exacte, une fois chacune, et aucune des 10 variables retirées ; `data-theme` et `color-scheme` sont ceux d'avant.
- **CA-02** Given chacun des trois thèmes, When on lit `@media print`, Then il réécrit une fois la palette claire exacte de RG-04, n'a aucune ombre, et garde la règle d'impression du kanban d'avant.
- **CA-03** Given un dépôt de fixtures (besoins et issues dans tous les statuts dont un inconnu, prochaine, bloquée, empilée, signaux Git, agents actifs et sans nouvelles, autres travaux, constats ERREUR et AVIS, section « Pilotage ») et un instant fixé, When on génère la page avec le script livré et avec celui de la référence, dans les trois thèmes, Then les deux pages sont identiques octet pour octet une fois retirés le contenu des éléments `<style>` et la ligne « Généré le ».
- **CA-04** Given la page générée, When on lit la feuille propre au dashboard, Then sa première règle est l'`@import` exact de RG-05 (avec `display=swap`), la police du corps est la pile exacte de RG-05, qui se termine par `monospace`, et la feuille ne contient aucun `@font-face`.
- **CA-05** Given la page générée, When on lit la feuille propre au dashboard, Then chacune des 7 classes `statut-<statut>` reçoit sa teinte `--st-*`, la colonne et son titre en sont teintés (RG-06) ; `.detail`, `.detail.signal`, `.detail.desc`, le `strong` des cartes, les 5 rubriques en bloc, les points d'agent et les liserés des constats utilisent les variables de RG-06 ; et aucune couleur littérale (`#…`, `rgb(`, `hsl(`, nom de couleur) n'apparaît hors des palettes.
- **CA-06** Given chaque palette lue dans la page, When le test calcule les rapports de contraste de RG-07 (et 3:1 pour `--accent` sur `--fond`) et cherche une teinte `--st-*` dans une déclaration `color:`, Then tous les rapports atteignent le seuil et aucune teinte n'est couleur de texte ; Given une copie de la page où `--discret` clair vaut `#9ca3af`, puis une autre où `.constat-avis` prend `color: var(--st-clarification)`, Then le test échoue.
- **CA-07** Given la page générée, When on lit la feuille propre au dashboard, Then une règle `:focus-visible` donne `outline: 2px solid var(--accent)` et `outline-offset: 2px`, et la feuille ne contient ni `outline: none` ni `outline: 0`.
- **CA-08** Given la suite existante de `run.sh` (thèmes, `--theme`, `DASHBOARD_THEME`, viewport `70vh`, en-têtes collants, grille, tri de `Fait`, colonne vide, descriptif limité, `--boucle`, critères du PRD 016), When on la lance, Then elle passe ; les seules lignes modifiées sont les valeurs de l'ancienne palette citées par les gardes de thème (`#f3f4f6`, `#111827`, `#fff` de `--carte`), remplacées par celles de RG-04, et les deux gardes « aucune ressource externe », qui admettent la seule règle `@import` de RG-05 et refusent tout le reste comme avant.
- **CA-09** Given le dépôt livré, When on lit l'en-tête de `scripts/dashboard.sh`, `factory/README.md`, `factory/VERSION`, `factory/CHANGELOG.md` et `factory/UPGRADE.md`, Then ils disent ce que demande RG-09 (dont la seule ressource externe et l'avertissement sur la requête à Google), et la version est supérieure à toute version déjà livrée.
- **CA-10** Given `run.sh`, When on le lance, Then CA-01 à CA-10 et CS-01 à CS-03 y figurent par leur identifiant, `scripts/criteres-sans-test.sh 017-01` ne rend aucun critère, et `git status --porcelain` du dépôt de travail est identique avant et après.
- **CS-01** Given les trois thèmes, When on génère la page, Then elle ne contient ni `<link`, ni `<script`, ni `<img`, ni `<iframe`, ni `@font-face` ; elle contient exactement une règle `@import` et un `url(`, ceux de RG-05 ; toute occurrence de `http://` ou `https://` est l'URL exacte de RG-05, et aucun autre hôte que `fonts.googleapis.com` n'apparaît ; Given une copie de la page où l'on ajoute un `@import url(https://exemple.invalid/x.css);`, puis un `<link rel="stylesheet" href="https://fonts.googleapis.com/x">`, puis une image de fond `url(https://fonts.gstatic.com/x.png)`, Then la garde échoue à chaque fois.
- **CS-02** Given les valeurs `<img src=x onerror=alert(1)>`, `</style><script>alert(1)</script>`, `x" class="statut-fait`, `https://exemple.invalid/` et `&amp;'` dans un titre de besoin, un titre d'issue, un nom de branche et une description d'agent, When on génère la page, Then les cinq caractères sont échappés partout, aucune balise ni classe issue d'une valeur n'apparaît, et le contenu des éléments `<style>` est identique octet pour octet à celui de la page générée sans ces valeurs.
- **CS-03** Given `--theme` puis `DASHBOARD_THEME` à `sombre;}</style><script>`, `dark`, vide, When on lance le dashboard, Then code 64, message d'avant, aucune page écrite.

## Preuve attendue
Un test par critère : sur la référence (SHA de `develop` avant la livraison, extrait par `git archive`), CA-01, CA-02 et CA-04 à CA-07 échouent ; après la livraison, tout passe. La PR contient les rapports de contraste mesurés (palette, couple, rapport), le diff vide du HTML de CA-03 dans les trois thèmes, et deux captures de la page générée (sombre et claire). `scripts/criteres-sans-test.sh 017-01` doit répondre OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : livrée après 016-02, 016-04 et 016-05 (mêmes fichiers) ; maquette de référence docs/maquettes/f36-kanban-neon.html.
- 2026-11-28 : Q-01 (b), police Google Fonts facultative par `@import` (validé par l'utilisateur) ; Q-02 (a), valeurs sûres pour les couleurs absentes de la maquette.
- 2026-12-04 : écarts au PRD tranchés par l'utilisateur : CA-08 complété (gardes de tests adaptées au-delà de la liste) et CS-03 complété (`--theme ''` = option non fournie), PRD 017 amendé ; l'asset `factory/assets/pico.classless.min.css` a perdu deux URL de ses commentaires de tête (CS-01 sur la page réelle), à refaire à chaque mise à jour de Pico.
- 2026-12-04 : décision : la police locale (JetBrains Mono, SIL OFL 1.1, woff2 inline) fera un besoin séparé qui amende CA-04, CS-01, RG-05 et RG-09.
- 2026-12-04 : FIN-ISSUE OK 017-01 3d3a656 : 5766 tests, 0 échec, 0 ignoré
