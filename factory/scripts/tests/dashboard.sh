#!/usr/bin/env bash
# Tests de factory/scripts/dashboard.sh, dont ses sections communes avec etat-issues.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "dashboard.sh" \
  backlog.md docs/issues docs/issues/ docs/issues/001-01-x.md docs/issues/001-04-x.md docs/issues/001-07-x.md docs/issues/001-08-x.md \
  docs/issues/001-09-x.md docs/issues/009-01-x.md docs/issues/009-02-x.md docs/issues/009-03-x.md docs/issues/009-04-x.md docs/prd/001-m.md \
  docs/prd/005-m.md docs/prd/007-m.md docs/prd/009-m.md docs/prd/zzz-prd.md factory/assets/pico.classless.min.css factory/scripts/config-factory.sh \
  factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh \
  factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh \
  factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table scripts/config-factory.sh \
  scripts/dashboard.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1; printf 'WIP_LIMIT_ISSUES_IN_PROGRESS=0\nWIP_LIMIT_ISSUES_IN_REVIEW=0\nWIP_LIMIT_NEEDS_IN_PROGRESS=0\n' > .factory.conf # sans limite : titres d'avant PRD 016
cat > backlog.md <<'EOF'
# Backlog
## Besoins fonctionnels

| ID | Besoin | Priorité | Statut | PRD | Décisions |
|----|--------|----------|--------|-----|-----------|
| F-01 | Export <script>alert(1)</script> & "co" | P1 | Fait | docs/prd/001-m.md | |
| F-02 | Import des données | P2 | En cours | | |
| F-03 | | P1 | À faire | | |
| F-04 | Recherche | P3 | À faire | | |

## Besoins non fonctionnels

| ID | Besoin | Statut |
|----|--------|--------|
| NF-01 | Ne doit pas apparaître | À faire |
EOF
issue_id "$p" 001-01 "Fait" docs/prd/001-m.md "[CA-01]" "[]"
issue_id "$p" 001-02 "À faire" docs/prd/001-m.md "[CA-02]" "[001-01]"
issue_id "$p" 001-03 "À faire" docs/prd/001-m.md "[CA-03]" "[001-02]"
verifier "génère dashboard.html à la racine" 0 "dashboard.html" scripts/dashboard.sh
[ -f dashboard.html ] && ok "le fichier HTML existe" || ko "le fichier HTML existe"
grep -qx '<title>Dashboard</title>' dashboard.html && grep -qx '<h1>Dashboard</h1>' dashboard.html && ok "titre de la page : « Dashboard »" || ko "titre Dashboard" "$(grep -n '<title>\|<h1>' dashboard.html)"
grep -q '<meta http-equiv="refresh" content="30">' dashboard.html && ok "rafraîchissement automatique à 30 s par défaut" || ko "rafraîchissement par défaut"
grep -q 'F-02' dashboard.html && grep -q 'Import des données' dashboard.html && ok "les besoins du backlog sont affichés" || ko "besoins affichés"
! grep -q 'F-03' dashboard.html && ok "ligne vide (ID sans besoin) ignorée" || ko "ligne vide ignorée"
! grep -q 'NF-01' dashboard.html && ok "besoins non fonctionnels non listés" || ko "besoins non fonctionnels"
grep -q '001-02' dashboard.html && grep -q 'T001-02' dashboard.html && ok "les issues sont affichées" || ko "issues affichées"
grep -q 'Prochaine issue prête : <strong>001-02</strong>' dashboard.html && ok "prochaine issue prête = 001-02" || ko "prochaine issue prête"
! grep -q '<script' dashboard.html && grep -q '&lt;script&gt;alert(1)&lt;/script&gt; &amp; &quot;co&quot;' dashboard.html && ok "cs01_ texte du backlog échappé (pas de <script>)" || ko "cs01_ échappement du backlog" "$(grep -n 'script' dashboard.html | head -3)"
# Kanban : en-têtes « Statut (n) » d'une section, dans l'ordre de la page, séparés par « | ».
carte() { grep -F "<strong>$1</strong>" dashboard.html | grep -F 'class="carte' | sans_age; } # carte <id> : la ligne de la carte, sans son âge (PRD 016, 016-04)
[ "$(colonnes besoins)" = "À faire (1)|En clarification (0)|Spécifié (0)|En cours (1)|En revue (0)|Fait (1)|" ] && ok "kanban besoins : une colonne par statut du backlog, dans l'ordre, avec le nombre (pas de (autre) inutile)" || ko "colonnes des besoins" "$(colonnes besoins)"
[ "$(colonnes issues)" = "À faire (2)|En cours (0)|En revue (0)|Fait (1)|" ] && ok "kanban issues : une colonne par statut du cycle des issues, dans l'ordre (pas de (autre) inutile)" || ko "colonnes des issues" "$(colonnes issues)"
grep -q '<h3 class="statut-fait">Fait (1)</h3>' dashboard.html && grep -q '<h3 class="statut-afaire">À faire (2)</h3>' dashboard.html && ok "en-tête de colonne coloré selon le statut" || ko "couleur des en-têtes" "$(grep -n '<h3' dashboard.html | head -5)"
[ "$(carte F-01)" = '<div class="carte"><strong>F-01</strong> <span class="titre">Export &lt;script&gt;alert(1)&lt;/script&gt; &amp; &quot;co&quot;</span><span class="detail">P1</span><span class="detail">PRD : docs/prd/001-m.md</span></div>' ] && ok "carte de besoin : ID, libellé, priorité, PRD en texte" || ko "carte de besoin" "$(carte F-01)"
[ "$(carte F-02)" = '<div class="carte"><strong>F-02</strong> <span class="titre">Import des données</span><span class="detail">P2</span></div>' ] && ok "carte de besoin sans PRD : pas de mention PRD" || ko "carte de besoin sans PRD" "$(carte F-02)"
carte 001-02 | grep_entier 'class="carte prochaine".*<span class="marqueur marqueur-prochaine">prochaine</span>' && ! carte 001-02 | grep_entier 'bloquée' && ok "marqueur « prochaine » sur l'issue de etat-issues.sh --prochaine (dépendance Fait : pas bloquée)" || ko "marqueur prochaine" "$(carte 001-02)"
carte 001-03 | grep_entier 'class="carte bloquee".*<span class="marqueur marqueur-bloquee">bloquée</span>' && ! carte 001-03 | grep_entier '>prochaine<' && ok "marqueur « bloquée » sur une issue À faire dont une dépendance n'est pas Fait" || ko "marqueur bloquée" "$(carte 001-03)"
[ "$(carte 001-01)" = '<div class="carte"><strong>001-01</strong> <span class="titre">T001-01</span></div>' ] && ok "carte d'issue Fait sans besoin ni dépendance : ni marqueur ni ligne vide" || ko "carte d'issue minimale" "$(carte 001-01)"
# Descriptifs : « Objectif » de l'issue et « Décisions » du besoin, en un détail discret ; rien si absent (cartes ci-dessus inchangées).
sed -i.bak 's/^| F-02 | Import des données | P2 | En cours | | |/| F-02 | Import des données | P2 | En cours | | Pourquoi : <b>reprise<\/b> des anciens fichiers |/' backlog.md; rm -f backlog.md.bak
printf -- '---\nid: 001-09\ntitre: T001-09\nstatut: À faire\ndepend_de: []\nbranche:\n---\n\n## Objectif\nPermettre l'"'"'import <i>CSV</i>\nsur deux lignes.\n\nSecond paragraphe ignoré.\n\n## Périmètre\n- Dans : x\n' > docs/issues/001-09-x.md
scripts/dashboard.sh >/dev/null
carte F-02 | grep_entier -F '<span class="detail desc">Pourquoi : &lt;b&gt;reprise&lt;/b&gt; des anciens fichiers</span>' && ok "cartes : la décision du besoin est affichée (échappée)" || ko "descriptif de besoin" "$(carte F-02)"
carte 001-09 | grep_entier -F '<span class="detail desc">Permettre l&#39;import &lt;i&gt;CSV&lt;/i&gt; sur deux lignes.</span>' && ! carte 001-09 | grep_entier 'Second paragraphe' && ok "cartes : l'objectif de l'issue (premier paragraphe, échappé) est affiché" || ko "descriptif d'issue" "$(carte 001-09)"
grep '^\.detail\.desc {' dashboard.html | grep_entier 'color: var(--texte)' && ok "cartes : le descriptif suit la palette (lisible en thème sombre)" || ko "couleur du descriptif" "$(grep '^\.detail\.desc' dashboard.html)"
scripts/dashboard.sh --theme dark >/dev/null; ! grep '^\.detail\.desc {' dashboard.html | grep_entier '#[0-9a-f]\{3,6\}' && ok "thème sombre : aucune couleur en dur sur le descriptif" || ko "couleur en dur du descriptif"
# Colonne « Fait » : de la plus récente à la moins récente (date du dernier commit du fichier de l'issue, à défaut sa date de modification).
issue_id "$p" 001-07 "Fait" docs/prd/001-m.md "[CA-07]" "[]"; issue_id "$p" 001-08 "Fait" docs/prd/001-m.md "[CA-08]" "[]"
touch -t 202001010000 docs/issues/001-01-x.md; touch -t 202301010000 docs/issues/001-08-x.md; touch -t 202401010000 docs/issues/001-07-x.md
scripts/dashboard.sh >/dev/null
awk '/<section id="issues"/ { s = 1 } s && /<h3[^>]*>Fait/ { f = 1; next } f && /<h3/ { exit } f && /class="carte/ { sub(/.*<strong>/, ""); sub(/<\/strong>.*/, ""); printf "%s ", $0 }' dashboard.html | grep_entier -x '001-07 001-08 001-01 ' && ok "colonne Fait : de la plus récente à la moins récente" || ko "tri de la colonne Fait" "$(awk '/<h3[^>]*>Fait/ { f = 1 } f && /class="carte/' dashboard.html | cut -c1-80)"
grep -q '^\.kanban {.*max-height: [0-9]*vh' dashboard.html && grep '^\.kanban {' dashboard.html | grep_entier 'overflow-y: auto' && grep -q 'position: sticky' dashboard.html && ok "kanban dans un viewport à ascenseurs (en-têtes de colonnes fixes)" || ko "viewport du kanban" "$(grep -n 'kanban' dashboard.html | head -3)"
rm -f docs/issues/001-07-x.md docs/issues/001-08-x.md
rm -f docs/issues/001-09-x.md; scripts/dashboard.sh >/dev/null
awk '/<section id="issues"/ { s = 1 } s && /<h3[^>]*>En cours \(0\)<\/h3>/ { getline; print; exit }' dashboard.html | grep_entier -x '<p class="vide">—</p>' && ok "colonne vide : « — » discret" || ko "colonne vide" "$(grep -n -A1 'En cours (0)' dashboard.html | head -4)"
awk '/<section id="issues"/ { s = 1 } s && /class="carte/ { sub(/.*<strong>/, ""); sub(/<\/strong>.*/, ""); printf "%s ", $0 }' dashboard.html | grep_entier -x '001-02 001-03 001-01 ' && ok "cartes dans l'ordre des fichiers, par colonne" || ko "ordre des cartes" "$(grep -n 'class="carte' dashboard.html)"
grep -A2 '<section id="en-cours">' dashboard.html | grep_entier 'Aucune issue en cours.' && [ "$(grep -n '<section id="en-cours">' dashboard.html | cut -d: -f1)" -lt "$(grep -n '<section id="besoins">' dashboard.html | cut -d: -f1)" ] && ok "encart En cours en haut de page : « Aucune issue en cours. »" || ko "encart sans issue en cours" "$(grep -n -A3 'en-cours' dashboard.html)"
! grep -q 'class="compteur' dashboard.html && ! grep -q '<table' dashboard.html && ok "plus de compteurs ni de tables (redondants avec les en-têtes de colonnes)" || ko "compteurs ou tables restants"
grep -q 'grid-auto-columns: minmax' dashboard.html && grep -q 'overflow-x: auto' dashboard.html && ! grep -vFx '@import url("https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;600;700&display=swap");' dashboard.html | grep -Eqi '<script|<link|src=|@import|url\(' && ok "mise en page CSS seule (grid, défilement horizontal), aucune ressource externe (hors l'@import de la police, RG-05) ni JavaScript" || ko "CSS seule"
issue_id "$p" 001-04 "À faire" docs/prd/001-m.md "[CA-04]" "[]"
sed -i.bak "s/^titre: T001-04/titre: <img src=x onerror=1> l'a/" docs/issues/001-04-x.md; rm -f docs/issues/*.bak
scripts/dashboard.sh >/dev/null
! grep -q '<img' dashboard.html && grep -q '&lt;img src=x onerror=1&gt; l&#39;a' dashboard.html && ok "cs02_ titre d'issue échappé" || ko "cs02_ échappement des issues" "$(grep -n 'img' dashboard.html | head -3)"
verifier "--sortie écrit dans le fichier demandé" 0 "autre.html" scripts/dashboard.sh --sortie autre.html
[ -f autre.html ] && ok "fichier de --sortie créé" || ko "fichier de --sortie créé"
scripts/dashboard.sh --attente 5 >/dev/null
grep -q 'content="5"' dashboard.html && ok "--attente change le rafraîchissement" || ko "--attente"
verifier "--attente non numérique = 64" 64 "Usage" scripts/dashboard.sh --attente abc
verifier "argument inconnu = 64" 64 "Usage" scripts/dashboard.sh --bad
# Thème : clair (défaut, rendu inchangé), sombre, auto (prefers-color-scheme). Pas de JavaScript ni de ressource externe, quel que soit le thème.
sans_horodatage() { grep -v 'Généré le' "$1"; }
scripts/dashboard.sh --sortie defaut.html >/dev/null; scripts/dashboard.sh --sortie clair.html --theme light >/dev/null
scripts/dashboard.sh --sortie sombre.html --theme dark >/dev/null; scripts/dashboard.sh --sortie auto.html --theme auto >/dev/null
[ "$(sans_horodatage defaut.html)" = "$(sans_horodatage clair.html)" ] && ok "thème : le défaut est « clair »" || ko "thème par défaut = clair"
grep -q '<html lang="fr" data-theme="light">' clair.html && grep -q '<meta name="color-scheme" content="light">' clair.html && grep -q -- '--fond: #f4f3f8;' clair.html && grep -q -- '--carte: #fbfaff;' clair.html && ! grep -q 'prefers-color-scheme: dark' clair.html && ok "thème clair : data-theme=light, color-scheme light, palette claire d'origine, pas de palette sombre" || ko "thème clair" "$(grep -n 'data-theme\|color-scheme\|--fond' clair.html | head -5)"
grep -q '<html lang="fr" data-theme="dark">' sombre.html && grep -q '<meta name="color-scheme" content="dark">' sombre.html && grep -q -- '--fond: #07060f;' sombre.html && ! grep -q 'prefers-color-scheme: dark' sombre.html && ok "thème sombre : data-theme=dark, color-scheme dark, palette sombre" || ko "thème sombre" "$(grep -n 'data-theme\|color-scheme\|--fond' sombre.html | head -5)"
grep -q '<html lang="fr">' auto.html && grep -q '<meta name="color-scheme" content="light dark">' auto.html && grep -q -- '--fond: #f4f3f8;' auto.html && grep -q '@media (prefers-color-scheme: dark)' auto.html && grep -q -- '--fond: #07060f;' auto.html && ok "thème auto : sans data-theme, palette claire puis sombre sous prefers-color-scheme" || ko "thème auto" "$(grep -n 'data-theme\|color-scheme\|--fond' auto.html | head -5)"
for t in clair sombre auto; do
  ! grep -vFx '@import url("https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;600;700&display=swap");' "$t.html" | grep -Eqi '<script|<link|<img|<iframe|@import|url\(|https?://' && grep -q -- '@media print' "$t.html" && ok "thème $t : aucune ressource externe (hors l'@import de la police, RG-05) ni JavaScript, impression prévue" || ko "thème $t : ressource externe ou impression" "$(grep -vFx '@import url("https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;600;700&display=swap");' "$t.html" | grep -Eni '<script|<link|<img|<iframe|@import|url\(|https?://' | head -3)"
done
# L'impression redevient claire : la palette claire est réécrite après la palette sombre.
[ "$(awk '/@media print/ { p = 1 } p && /--fond: #f4f3f8;/ { n++ } END { print n + 0 }' sombre.html)" = 1 ] && ok "thème sombre : impression en palette claire" || ko "impression claire du thème sombre"
verifier "--theme invalide = 64" 64 "DASHBOARD_THEME invalide : light, dark ou auto attendu" scripts/dashboard.sh --theme violet
verifier "--theme sans valeur = 64" 64 "Usage" scripts/dashboard.sh --theme
printf 'DASHBOARD_THEME=dark\n' > .factory.conf; scripts/dashboard.sh --sortie conf.html >/dev/null
grep -q 'data-theme="dark"' conf.html && ok "DASHBOARD_THEME lu dans .factory.conf" || ko "DASHBOARD_THEME dans .factory.conf"
FACTORY_DASHBOARD_THEME=auto scripts/dashboard.sh --sortie env.html >/dev/null
! grep -q 'data-theme' env.html && grep -q 'prefers-color-scheme: dark' env.html && ok "FACTORY_DASHBOARD_THEME l'emporte sur .factory.conf" || ko "FACTORY_DASHBOARD_THEME"
scripts/dashboard.sh --sortie opt.html --theme light >/dev/null
grep -q 'data-theme="light"' opt.html && ok "--theme l'emporte sur la configuration" || ko "--theme prioritaire"
printf 'DASHBOARD_THEME=violet\n' > .factory.conf
verifier "DASHBOARD_THEME invalide en configuration = 64" 64 "DASHBOARD_THEME invalide" scripts/dashboard.sh
rm -f .factory.conf defaut.html clair.html sombre.html auto.html conf.html env.html opt.html
verifier "config-factory.sh : DASHBOARD_THEME=light par défaut" 0 "^DASHBOARD_THEME=light$" scripts/config-factory.sh
rm -f dashboard.html
# La page de la première génération est retirée : seule une deuxième génération la recrée (ou la boucle s'arrête d'elle-même, et le cas échoue).
db_page_ou_fin() { test -s dashboard.html || ! kill -0 "$b8_pid"; }
b8_lancer --boucle 1; b8_attendre 600 db_page_ou_fin; rm -f dashboard.html
b8_attendre 600 db_page_ou_fin; db_vivante=non; ! kill -0 "$b8_pid" 2>/dev/null || db_vivante=oui
b8_arreter; code=$b8_code
[ -s dashboard.html ] && [ "$db_vivante" = oui ] && [ "$code" -eq 143 ] && ok "--boucle régénère en continu (arrêté par signal)" || ko "--boucle" "deuxième génération attendue avant le signal : code $code, boucle vivante $db_vivante, page $([ -s dashboard.html ] && echo présente || echo absente)"
rm -rf docs/issues backlog.md dashboard.html; mkdir -p docs/issues
cat > backlog.md <<'EOF'
## Besoins fonctionnels

| ID | Besoin | Priorité | Statut | PRD | Décisions |
|----|--------|----------|--------|-----|-----------|
| F-05 | a \| b | P2 | En revue | docs/prd/005-m.md | |
| F-06 | Statut inventé | P2 | Inconnu | | |
EOF
printf -- '---\nid: 009-01\ntitre: Titre\nprd: docs/prd/zzz-prd.md\nbesoin: F-09\nstatut: À faire\ndepend_de: []\n---\n' > docs/issues/009-01-x.md
printf -- '---\nid: 009-02\ntitre: <script>x</script> & y\nbesoin: F-09\nstatut: En cours\ndepend_de: [009-01, 009-03]\n---\n' > docs/issues/009-02-x.md
printf -- '---\nid: 009-03\ntitre: Relue\nbesoin: F-09\nstatut: En revue\ndepend_de: []\n---\n' > docs/issues/009-03-x.md
printf -- '---\nid: 009-04\ntitre: Hors cycle\nbesoin: F-09\nstatut: Spécifié\ndepend_de: []\n---\n' > docs/issues/009-04-x.md
scripts/dashboard.sh >/dev/null
carte 009-01 | grep_entier '<span class="detail">F-09</span>' && ! grep -q 'zzz-prd' dashboard.html && ok "issues : besoin lu dans le champ besoin (pas prd)" || ko "besoin des issues" "$(grep -n 'F-09\|zzz' dashboard.html | head -3)"
[ "$(carte F-05)" = '<div class="carte"><strong>F-05</strong> <span class="titre">a | b</span><span class="detail">P2</span><span class="detail">PRD : docs/prd/005-m.md</span></div>' ] && ok "\\| dans une cellule du backlog ne décale pas les champs" || ko "\\| dans une cellule" "$(carte F-05)"
[ "$(colonnes besoins)" = "À faire (0)|En clarification (0)|Spécifié (0)|En cours (0/3)|En revue (1)|Fait (0)|(autre) (1)|" ] && grep -q '<h3 class="statut-inconnu">(autre) (1)</h3>' dashboard.html && awk '/<h3[^>]*>\(autre\) \(1\)</ { getline; print; exit }' dashboard.html | grep_entier '<strong>F-06</strong>' && ok "besoin à statut inconnu : colonne (autre) en dernier" || ko "colonne (autre) des besoins" "$(colonnes besoins)"
# fix_dashboard_colonnes_ : la description d'une carte est la colonne « Décisions », pas « Dépend de » (backlog à 8 colonnes) ; ancien format à 7 colonnes lisible
cat > backlog.md <<'EOF'
## Besoins fonctionnels

| ID | Besoin | Priorité | Statut | PRD | Dépend de | Décisions |
|----|--------|----------|--------|-----|-----------|-----------|
| F-07 | Huit colonnes | P2 | À faire | docs/prd/007-m.md | F-01, F-08 | Décision <b>a</b> \| b |
| F-08 | Sans décision | P2 | À faire | | F-07 | |
EOF
scripts/dashboard.sh >/dev/null
[ "$(carte F-07)" = '<div class="carte"><strong>F-07</strong> <span class="titre">Huit colonnes</span><span class="detail">P2</span><span class="detail">PRD : docs/prd/007-m.md</span><span class="detail">dépend de F-01 (inconnu)</span><span class="detail">dépend de F-08 (À faire)</span><span class="detail desc">Décision &lt;b&gt;a&lt;/b&gt; | b</span></div>' ] && ok "fix_dashboard_colonnes_huit : description = Décisions (échappée, \\| géré), « Dépend de » en lignes « dépend de » (PRD 011), jamais en description" || ko "fix_dashboard_colonnes_huit" "$(carte F-07)"
! carte F-08 | grep_entier 'F-07</span>' && ! carte F-08 | grep_entier 'class="detail desc"' && ok "fix_dashboard_colonnes_vide : Décisions vide = pas de description (pas « Dépend de »)" || ko "fix_dashboard_colonnes_vide" "$(carte F-08)"
cat > backlog.md <<'EOF'
## Besoins fonctionnels

| ID | Besoin | Priorité | Statut | PRD | Décisions |
|----|--------|----------|--------|-----|-----------|
| F-09 | Sept colonnes | P2 | À faire | docs/prd/009-m.md | Ancien format |
EOF
scripts/dashboard.sh >/dev/null
carte F-09 | grep_entier '<span class="detail desc">Ancien format</span>' && ok "fix_dashboard_colonnes_sept : ancien format, la dernière colonne reste la description" || ko "fix_dashboard_colonnes_sept" "$(carte F-09)"
# fix_dashboard_colonnes_ : « Décisions » repérée par l'en-tête (pas forcément la dernière colonne) ; lignes sans « | » final
cat > backlog.md <<'EOF'
## Besoins fonctionnels

| ID | Besoin | Priorité | Statut | PRD | Dépend de | Décisions | Notes |
|----|--------|----------|--------|-----|-----------|-----------|-------|
| F-10 | Milieu | P2 | À faire | | F-01 | Décision milieu | Note finale |
EOF
scripts/dashboard.sh >/dev/null
carte F-10 | grep_entier '<span class="detail desc">Décision milieu</span>' && ok "fix_dashboard_colonnes_milieu : « Décisions » n'est pas la dernière colonne" || ko "fix_dashboard_colonnes_milieu" "$(carte F-10)"
printf '## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Dépend de | Décisions\n|----|----|----|----|----|----|----\n| F-11 | Sans pipe final | P2 | À faire | | F-01 | dec a \\| b\n' > backlog.md
scripts/dashboard.sh >/dev/null
[ "$(carte F-11)" = '<div class="carte"><strong>F-11</strong> <span class="titre">Sans pipe final</span><span class="detail">P2</span><span class="detail">dépend de F-01 (inconnu)</span><span class="detail desc">dec a | b</span></div>' ] && ok "fix_dashboard_colonnes_sans_pipe_final : en-tête et ligne sans « | » final, \\| restauré" || ko "fix_dashboard_colonnes_sans_pipe_final" "$(carte F-11 | od -c | head -5)"
printf '## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Décisions\n|----|----|----|----|----|----\n| F-12 | Sept sans pipe | P2 | À faire | | ancien \\| format\n' > backlog.md
scripts/dashboard.sh >/dev/null
[ "$(carte F-12)" = '<div class="carte"><strong>F-12</strong> <span class="titre">Sept sans pipe</span><span class="detail">P2</span><span class="detail desc">ancien | format</span></div>' ] && ok "fix_dashboard_colonnes_ancien_sans_pipe_final : 6 cellules sans « | » final" || ko "fix_dashboard_colonnes_ancien_sans_pipe_final" "$(carte F-12 | od -c | head -5)"
# fix_dashboard_colonnes_ : repli sur la dernière colonne (en-tête sans « Décisions ») avec « | » final, avec et sans \r ; deux en-têtes
printf '## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Notes |\n|--|--|--|--|--|--|\n| F-13 | Repli | P2 | À faire | | note 13 |\n| F-14 | Repli CR | P2 | À faire | | note 14 |\r\n' > backlog.md
scripts/dashboard.sh >/dev/null
carte F-13 | grep_entier '<span class="detail desc">note 13</span>' && carte F-14 | grep_entier '<span class="detail desc">note 14</span>' && ok "fix_dashboard_colonnes_repli_pipe_final : en-tête sans Décisions, « | » final, avec et sans \\r" || ko "fix_dashboard_colonnes_repli_pipe_final" "$(carte F-13 | od -c | head -4) $(carte F-14 | od -c | head -4)"
printf '## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Dépend de | Décisions |\n|--|--|--|--|--|--|--|\n| F-15 | Premier bloc | P2 | À faire | | | dec 15 |\n\n| ID | Besoin | Priorité | Statut | PRD | Notes |\n|--|--|--|--|--|--|\n| F-16 | Second bloc | P2 | À faire | | note 16 |\n' > backlog.md
scripts/dashboard.sh >/dev/null
carte F-15 | grep_entier '<span class="detail desc">dec 15</span>' && carte F-16 | grep_entier '<span class="detail desc">note 16</span>' && ok "fix_dashboard_colonnes_deux_en_tetes : le repli du second bloc ne reprend pas la colonne du premier" || ko "fix_dashboard_colonnes_deux_en_tetes" "$(carte F-15) $(carte F-16)"
[ "$(colonnes issues)" = "À faire (1)|En cours (1/3)|En revue (1/3)|Fait (0)|(autre) (1)|" ] && carte 009-04 | grep_entier 'Hors cycle' && ok "issue hors du cycle des issues (Spécifié) : colonne (autre)" || ko "colonne (autre) des issues" "$(colonnes issues)"
[ "$(carte 009-02)" = '<div class="carte"><strong>009-02</strong> <span class="titre">&lt;script&gt;x&lt;/script&gt; &amp; y</span><span class="detail">F-09</span><span class="detail">dépend de : 009-01, 009-03</span></div>' ] && ok "cs03_ carte d'issue : id, titre échappé, besoin, dépendances (pas de marqueur hors À faire)" || ko "cs03_ carte d'issue" "$(carte 009-02)"
! grep -qi '<script' dashboard.html && ok "cs03_ aucune balise <script> dans la page" || ko "cs03_ <script> dans la page" "$(grep -n -i '<script' dashboard.html)"
encart="$(awk '/<section id="en-cours">/ { s = 1 } s { print } s && /<\/section>/ { exit }' dashboard.html)"
printf '%s' "$encart" | grep_entier -F '<li><strong>009-02</strong> &lt;script&gt;x&lt;/script&gt; &amp; y' && printf '%s' "$encart" | grep_entier -F '<li><strong>009-03</strong> Relue' && ! printf '%s' "$encart" | grep_entier '009-01\|009-04\|Aucune issue' && ok "encart En cours : issues En cours et En revue (référence + titre), seulement elles" || ko "encart avec issues en cours" "$encart"
err="$(scripts/dashboard.sh --sortie absent/x.html 2>&1 >/dev/null)"; code=$?
{ [ "$code" -eq 64 ] && [ "$err" = "Erreur : le dossier de sortie « $PWD/absent » n'existe pas." ] && [ ! -e absent ]; } && ok "--sortie vers un dossier inexistant : message clair, code 64, dossier non créé" || ko "--sortie dossier inexistant" "code $code ; $err"
rm -rf docs/issues backlog.md dashboard.html; mkdir -p docs/issues
verifier "sans backlog ni issue : page générée sans erreur" 0 "dashboard.html" scripts/dashboard.sh
droits() { ls -l "$1" | cut -c1-10; }
rm -f dashboard.html; (umask 022 && scripts/dashboard.sh >/dev/null)
[ "$(droits dashboard.html)" = "-rw-r--r--" ] && ok "page lisible selon l'umask (022 : -rw-r--r--, pas 0600)" || ko "page lisible selon l'umask 022" "$(droits dashboard.html)"
rm -f dashboard.html; (umask 027 && scripts/dashboard.sh >/dev/null)
[ "$(droits dashboard.html)" = "-rw-r-----" ] && ok "droits de la page tirés de l'umask (027 : -rw-r-----)" || ko "page selon l'umask 027" "$(droits dashboard.html)"
# Génération bloquée (une commande `date` lente, appelée pendant la génération) puis interrompue par un signal : le fichier temporaire ne doit pas rester.
mkdir -p "$racine_tmp/shim-date"
rm -f "$racine_tmp/shim-date/feu" "$racine_tmp/shim-date/abandon"
printf '%s\n' '#!/bin/sh' "touch \"$p/generation-en-cours\"" "i=0; while [ ! -e \"$racine_tmp/shim-date/feu\" ]; do [ \"\$i\" -lt 2400 ] || { : > \"$racine_tmp/shim-date/abandon\"; break; }; sleep 0.05; i=\$((i + 1)); done" "exec \"$(command -v date)\" \"\$@\"" > "$racine_tmp/shim-date/date"; chmod +x "$racine_tmp/shim-date/date"
# Une boucle arrêtée par un signal peut laisser un temporaire (mesuré 2 fois sur 250 sur le cas --boucle plus haut, alors arrêté par SIGALRM, mécanisme non identifié) : retiré ici, sinon ce cas échoue au hasard.
rm -f generation-en-cours dashboard.html.*; PATH="$racine_tmp/shim-date:$PATH" scripts/dashboard.sh --boucle 1 >/dev/null 2>&1 & pid=$!
attendre_securite "la génération (date lent appelé, préparation)" test -e generation-en-cours || echo "préparation : la génération n'a pas atteint la commande date lente"
kill -TERM "$pid" 2>/dev/null; : > "$racine_tmp/shim-date/feu"; wait "$pid" 2>/dev/null # feu vert après le signal et avant wait : un bash n'applique son piège qu'à la fin de sa commande en cours
restes="$(ls dashboard.html.* 2>/dev/null)"
[ -e generation-en-cours ] && [ ! -e "$racine_tmp/shim-date/abandon" ] && [ -z "$restes" ] && ok "interruption pendant la génération : aucun fichier temporaire résiduel" || ko "fichier temporaire résiduel après interruption" "$restes$([ ! -e "$racine_tmp/shim-date/abandon" ] || echo " ; le date doublé a abandonné faute de feu vert")"
rm -f generation-en-cours dashboard.html*
fi

if section "dashboard.sh : statut lu sur la branche de l'issue" \
  docs/issues/ docs/issues/002-04-x.md factory/CHANGELOG.md factory/README.md factory/assets/pico.classless.min.css factory/scripts/dashboard.sh \
  factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh \
  factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh \
  factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table scripts/dashboard.sh scripts/etat-issues.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1; printf 'WIP_LIMIT_ISSUES_IN_PROGRESS=0\nWIP_LIMIT_ISSUES_IN_REVIEW=0\nWIP_LIMIT_NEEDS_IN_PROGRESS=0\n' > .factory.conf # sans limite : titres d'avant PRD 016
git init -q -b develop .; printf 'dashboard.html\n' > .gitignore; rm -f docs/issues/[0-9]*.md
H1='feat/$(touch${IFS}pwn1)<script>alert(1)</script>'
H2='a b $(touch pwn2) <script>alert(2)</script>'
for ligne in "002-01|feat/a" "002-02|feat/absente" "002-03|feat/c" "002-04|feat/d" "002-05|feat/e" "002-06|$H1" "002-07|$H2" "002-08|--output=pwn3" "002-09|develop..feat/a" "002-10|feat/f" ; do
  issue_b "${ligne%%|*}" "À faire" "${ligne#*|}"
done
issue_b 002-03 "En revue" feat/c
issue_b 002-11 "À faire" "" 002-10
gd_ add -A; gd_ commit -qm init
sur_branche feat/a 002-01 "En cours" feat/a
sur_branche feat/c 002-03 "À faire" feat/c
git branch feat/d >/dev/null; git worktree add -q "$racine_tmp/wt-d" feat/d >/dev/null 2>&1; git -C "$racine_tmp/wt-d" rm -q docs/issues/002-04-x.md; gd_ -C "$racine_tmp/wt-d" commit -qm retire; git worktree remove --force "$racine_tmp/wt-d"
sur_branche feat/e 002-05 '<b>Inventé</b>' feat/e
sur_branche "$H1" 002-06 "En revue" "$H1"
sur_branche feat/f 002-10 "Fait" feat/f
sortie_b="$racine_tmp/branche.html"
verifier_exact "branche : aucune erreur, noms hostiles compris" 0 "$sortie_b" scripts/dashboard.sh --sortie "$sortie_b"
[ "$(colonne_de 002-01 "$sortie_b")" = "En cours" ] && ok "branche : statut plus avancé sur la branche affiché" || ko "branche : statut plus avancé" "$(colonne_de 002-01 "$sortie_b")"
grep -A3 '<section id="en-cours">' "$sortie_b" | grep_entier '002-01' && ok "branche : l'encart En cours compte aussi ce statut" || ko "branche : encart En cours"
attendu_a="$(git log -1 --format='%h' feat/a) du $(git log -1 --format='%cs' feat/a)"
carte_de 002-01 "$sortie_b" | grep_entier -F "dernier commit : $attendu_a" && ok "branche : dernier commit (hash court et date) sur la carte" || ko "branche : dernier commit" "$(carte_de 002-01 "$sortie_b")"
[ "$(colonne_de 002-02 "$sortie_b")" = "À faire" ] && ! carte_de 002-02 "$sortie_b" | grep_entier 'dernier commit' && ok "branche absente : statut local, sans commit" || ko "branche absente"
[ "$(colonne_de 002-03 "$sortie_b")" = "En revue" ] && ok "branche : statut local plus avancé conservé" || ko "statut local plus avancé" "$(colonne_de 002-03 "$sortie_b")"
[ "$(colonne_de 002-04 "$sortie_b")" = "À faire" ] && carte_de 002-04 "$sortie_b" | grep_entier 'dernier commit' && ok "fichier absent sur la branche : statut local, commit affiché" || ko "fichier absent sur la branche"
[ "$(colonne_de 002-05 "$sortie_b")" = "À faire" ] && ! grep -q 'Inventé' "$sortie_b" && ok "statut inconnu sur la branche : statut local, valeur non écrite" || ko "statut inconnu sur la branche"
[ "$(colonne_de 002-06 "$sortie_b")" = "En revue" ] && ok "branche au nom hostile mais valide : lue comme une donnée" || ko "branche hostile valide" "$(colonne_de 002-06 "$sortie_b")"
[ "$(colonne_de 002-07 "$sortie_b")" = "À faire" ] && [ "$(colonne_de 002-08 "$sortie_b")" = "À faire" ] && [ "$(colonne_de 002-09 "$sortie_b")" = "À faire" ] && ! carte_de 002-09 "$sortie_b" | grep_entier 'dernier commit' && ok "espaces, option ou intervalle dans le nom : statut local" || ko "noms invalides"
[ ! -e pwn1 ] && [ ! -e pwn2 ] && [ ! -e pwn3 ] && [ ! -e '=pwn3' ] && ok "cs_ nom de branche hostile : rien n'est exécuté" || ko "cs_ exécution depuis un nom de branche"
! grep -q 'alert(' "$sortie_b" && ! grep -Eq '<script|<b>' "$sortie_b" && ok "cs_ nom de branche hostile : aucun HTML injecté" || ko "cs_ HTML injecté"
carte_de 002-11 "$sortie_b" | grep_entier -F '<span class="marqueur marqueur-empilee">empilée sur feat/f</span>' && ! carte_de 002-11 "$sortie_b" | grep_entier 'bloquée' && ok "dépendance Fait sur sa branche seule, pas fusionnée : levée, « empilée sur feat/f » et non bloquée (ancienne règle : bloquée)" || ko "dépendance non fusionnée" "$(carte_de 002-11 "$sortie_b")"
verifier_exact "etat-issues --prochaine : une issue En cours sur sa branche n'est pas prête" 0 "002-02" scripts/etat-issues.sh --prochaine
git worktree add -q "$racine_tmp/wt-classique" -b wt-classique >/dev/null 2>&1
"$racine_tmp/wt-classique/scripts/dashboard.sh" --sortie "$racine_tmp/wt.html" >/dev/null 2>&1
[ "$(colonne_de 002-01 "$racine_tmp/wt.html")" = "En cours" ] && ok "worktree d'un dépôt classique : branche lue" || ko "worktree classique"
git worktree remove --force "$racine_tmp/wt-classique"
git clone -q --bare . "$racine_tmp/nu.git" >/dev/null 2>&1; git -C "$racine_tmp/nu.git" worktree add -q "$racine_tmp/wt-nu" develop >/dev/null 2>&1
"$racine_tmp/wt-nu/scripts/dashboard.sh" --sortie "$racine_tmp/nu.html" >/dev/null 2>&1
[ "$(colonne_de 002-01 "$racine_tmp/nu.html")" = "En cours" ] && [ -n "$(carte_de 002-01 "$racine_tmp/nu.html" | grep 'dernier commit')" ] && ok "worktree d'un clone bare : branche lue" || ko "worktree de clone bare"
lire_depot "$depot" factory/scripts/dashboard.sh | grep_entier "Limites : une preuve d'activité, pas un état" && ! lire_depot "$depot" factory/scripts/dashboard.sh | grep_entier "agent tourne encore" && lire_depot "$depot" factory/README.md | grep_entier "limites : une preuve d'activité, pas un état" && ! lire_depot "$depot" factory/README.md | grep_entier "agent tourne encore" && ok "limite du bandeau écrite (en-tête et README ; l'ancienne, devenue fausse, retirée)" || ko "limite du bandeau absente"
for f in factory/scripts/dashboard.sh factory/README.md factory/CHANGELOG.md; do
  lire_depot "$depot" "$f" | grep_entier "dossier entièrement non suivi" && ok "$f : limite des dossiers non suivis écrite" || ko "$f : limite des dossiers non suivis absente"
done
fi

if section "dashboard.sh : agents actifs (journal des hooks)" \
  factory/assets/pico.classless.min.css factory/scripts/config-factory.sh factory/scripts/dashboard.sh factory/scripts/etat-issues.sh \
  factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh \
  factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh \
  factory/scripts/statuts.table factory/sync-claude.sh factory/templates/.factory.conf scripts/config-factory.sh scripts/dashboard.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
git init -q -b develop .
bandeau() { awk '/<section id="agents-actifs">/ { s = 1 } s { print } s && /<\/section>/ { exit }' "${1:-dashboard.html}"; }
scripts/dashboard.sh >/dev/null
[ "$(bandeau | sed -n 3p)" = "<p>Aucun agent signalé (journal absent : hooks non installés, ou aucun sous-agent lancé depuis l'installation ; voir factory/sync-claude.sh).</p>" ] && ok "journal absent : « Aucun agent signalé (journal absent…) »" || ko "journal absent" "$(bandeau)"
[ "$(sed -n 2p <(bandeau))" = "<h2>Agents actifs</h2>" ] && [ "$(grep -n '<section id="agents-actifs">' dashboard.html | cut -d: -f1)" -lt "$(grep -n '<section id="en-cours">' dashboard.html | cut -d: -f1)" ] && ok "bandeau « Agents actifs » en haut, avant l'encart En cours" || ko "position du bandeau" "$(grep -n '<section' dashboard.html)"
maintenant=$(date +%s); jr=.git/factory-agents.log; T=$'\t'
printf 'debut%s%s%sF1%sdeveloper%s\nfin%s%s%sF1\n' "$T" "$((maintenant - 60))" "$T" "$T" "$T" "$T" "$((maintenant - 30))" "$T" > "$jr"
scripts/dashboard.sh >/dev/null
[ "$(bandeau | sed -n 3p)" = "<p>Aucun agent signalé.</p>" ] && ok "agent terminé (fin inscrite) : « Aucun agent signalé. »" || ko "fin inscrite" "$(bandeau)"
touch "$p/j-a1.jsonl" "$p/j-h1.jsonl"; touch -t "$(date_t $((maintenant - 2700)))" "$p/j-s1.jsonl"
{
  printf 'debut\t%s\tA1\tdeveloper\t%s\n' "$((maintenant - 720))" "$p/j-a1.jsonl"
  printf 'debut\t%s\tA2\tdeveloper\t%s\n' "$((maintenant - 180))" "$p/absent.jsonl"
  printf 'description\t%s\tA1\tancienne\n' "$maintenant"
  printf 'description\t%s\tA2\tEssai deux\n' "$maintenant"
  printf 'description\t%s\tA1\tEssai un\n' "$maintenant"
  printf 'debut\t%s\tS1\tcode-reviewer\t%s\n' "$((maintenant - 3000))" "$p/j-s1.jsonl"
  printf 'description\t%s\tS1\tRelecture\n' "$maintenant"
  printf 'debut\t%s\tR1\tdeveloper\t\n' "$((maintenant - 7200))"
  printf 'debut\t%s\tZ1\tspec-writer\t\n' "$((maintenant + 600))"
  printf 'debut\t%s\tH1\tdeveloper\t%s\n' "$((maintenant - 7500))" "$p/j-h1.jsonl"
  printf 'debut\t%s\tX1\t<script>alert(1)</script>\t\n' "$maintenant"
  printf 'description\t%s\tX1\t<img src=x onerror=1> & "q"\n' "$maintenant"
  printf 'debut\tabc\tM1\tdeveloper\t\nnimporte quoi\ndebut\t1\ndescription\t1\tA1\nfin\t1\tA1\textra\ndebut\t%s\t../M2\tdeveloper\t\n\n' "$maintenant"
} >> "$jr"
verifier_exact "journal malformé : aucune erreur" 0 "$p/x.html" scripts/dashboard.sh --sortie "$p/x.html"; rm -f "$p/x.html"; scripts/dashboard.sh >/dev/null
attendu_bandeau='<section id="agents-actifs">
<h2>Agents actifs</h2>
<ul>
<li class="agent-actif"><strong>developer</strong> Essai un depuis 12 min</li>
<li class="agent-actif"><strong>developer</strong> Essai deux depuis 3 min</li>
<li class="agent-sans-nouvelles"><strong>code-reviewer</strong> Relecture sans nouvelles depuis 45 min</li>
<li class="agent-actif"><strong>spec-writer</strong> depuis moins d'"'"'1 min</li>
<li class="agent-actif"><strong>developer</strong> depuis 2 h 05</li>
<li class="agent-actif"><strong>&lt;script&gt;alert(1)&lt;/script&gt;</strong> &lt;img src=x onerror=1&gt; &amp; &quot;q&quot; depuis moins d'"'"'1 min</li>
</ul>
</section>'
[ "$(bandeau)" = "$attendu_bandeau" ] && ok "bandeau : actif, sans nouvelles, retiré, fin, description la plus récente, deux agents de même rôle, horloge en avance, durées" || ko "bandeau" "$(diff <(printf '%s\n' "$attendu_bandeau") <(bandeau) | tr '\n' '|')"
! grep -q '<script\|<img' dashboard.html && ok "cs_agents rôle et description échappés : aucune balise injectée" || ko "cs_agents injection" "$(grep -n 'script\|img' dashboard.html | head -3)"
! grep -qi 'tourne' dashboard.html && ok "le bandeau affirme une preuve, jamais un état (« tourne » absent)" || ko "« tourne » dans la page"
FACTORY_AGENTS_SILENCE_MINUTES=1 FACTORY_AGENTS_REMOVAL_MINUTES=180 scripts/dashboard.sh >/dev/null
bandeau | grep_entier -xF '<li class="agent-sans-nouvelles"><strong>developer</strong> Essai deux sans nouvelles depuis 3 min</li>' && bandeau | grep_entier -xF '<li class="agent-sans-nouvelles"><strong>developer</strong> sans nouvelles depuis 2 h 00</li>' && ok "FACTORY_AGENTS_SILENCE_MINUTES et FACTORY_AGENTS_REMOVAL_MINUTES respectées" || ko "FACTORY_AGENTS_*" "$(bandeau)"
printf 'AGENTS_SILENCE_MINUTES=60\nAGENTS_REMOVAL_MINUTES=30\n' > .factory.conf; scripts/dashboard.sh >/dev/null
! bandeau | grep_entier 'sans nouvelles' && bandeau | grep_entier -F 'Essai un depuis 12 min' && ok "silence >= retrait (.factory.conf) : pas d'état « sans nouvelles », permis" || ko "silence >= retrait" "$(bandeau)"
rm -f .factory.conf dashboard.html
for cle in AGENTS_SILENCE_MINUTES AGENTS_REMOVAL_MINUTES; do
  for v in 0 abc 01 -3 '' '5<script>' 9999999999; do
    printf '%s=%s\n' "$cle" "$v" > .factory.conf
    verifier_exact "$cle=« $v » refusée : code 64, message sans la valeur, rien d'écrit" 64 "$cle invalide : entier entre 1 et 999999 attendu (voir .factory.conf, .factory.local.conf, FACTORY_$cle)." scripts/dashboard.sh
    [ ! -e dashboard.html ] || { ko "$cle=$v : page écrite malgré une valeur invalide"; rm -f dashboard.html; }
  done
done
rm -f .factory.conf
config_liste="$(scripts/config-factory.sh)"
printf '%s\n' "$config_liste" | grep_entier -x 'AGENTS_SILENCE_MINUTES=5' && printf '%s\n' "$config_liste" | grep_entier -x 'AGENTS_REMOVAL_MINUTES=60' && ok "config-factory.sh : AGENTS_SILENCE_MINUTES=5 et AGENTS_REMOVAL_MINUTES=60 par défaut" || ko "défauts AGENTS_*" "$config_liste"
grep -qx 'AGENTS_SILENCE_MINUTES=5' "$factory/templates/.factory.conf" && grep -qx 'AGENTS_REMOVAL_MINUTES=60' "$factory/templates/.factory.conf" && ok "modèle .factory.conf : clés AGENTS_*" || ko "modèle .factory.conf sans AGENTS_*"
fi

if section "dashboard.sh : signaux Git des worktrees" \
  docs/issues/ factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table \
  scripts/dashboard.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
git init -q -b develop .; printf 'dashboard.html\n' > .gitignore; rm -f docs/issues/[0-9]*.md
issue_s() { garde_ecriture issue_s || return $?; printf -- '---\nid: %s\ntitre: T%s\nbesoin: F-01\nstatut: %s\nbranche: %s\ndepend_de: []\n---\n' "$1" "$1" "$2" "$3" > "docs/issues/$1-x.md"; }
issue_s 003-01 "En cours" feat/s1; issue_s 003-02 "À faire" feat/s2; issue_s 003-03 "À faire" feat/s3; issue_s 003-04 "À faire" feat/s4; issue_s 003-05 "À faire" feat/s5
printf 'a\n' > f1.txt; printf 'b\n' > old.txt
gd_ add -A; gd_ commit -qm init
maintenant=$(date +%s)
for b in s1 s2 s3 s5; do git worktree add -q "$racine_tmp/wt-$b" -b "feat/$b" >/dev/null 2>&1; done
git branch feat/s4
w1="$racine_tmp/wt-s1"
printf 'modifié\n' >> "$w1/f1.txt"; git -C "$w1" mv old.txt new.txt; printf 'x\n' > "$w1/a b.txt"
printf 'c\n' > "$racine_tmp/wt-s2/c2.txt"; gd_ -C "$racine_tmp/wt-s2" add c2.txt
GIT_COMMITTER_DATE="@$((maintenant - 3600)) +0000" gd_ -C "$racine_tmp/wt-s2" commit -qm s2
printf 'u\n' > "$racine_tmp/wt-s2/u.txt"; touch -t "$(date_t $((maintenant - 600)))" "$racine_tmp/wt-s2/u.txt"
printf 'd\n' > "$racine_tmp/wt-s3/d.txt"; gd_ -C "$racine_tmp/wt-s3" add d.txt
GIT_COMMITTER_DATE="@$((maintenant - 7500)) +0000" gd_ -C "$racine_tmp/wt-s3" commit -qm s3
mv "$racine_tmp/wt-s5" "$racine_tmp/wt-s5-parti"
# Index périmé (fichier suivi touché, contenu identique) : un git status ordinaire réécrirait l'index en prenant index.lock.
index_w3="$(git -C "$racine_tmp/wt-s3" rev-parse --path-format=absolute --git-path index 2>/dev/null || echo "$p/.git/worktrees/wt-s3/index")"
touch -t "$(date_t $((maintenant + 5)))" "$racine_tmp/wt-s3/d.txt"; avant_index="$(cksum < "$index_w3")"
verifier_exact "signaux Git : aucune erreur (worktree disparu compris)" 0 "$p/x.html" scripts/dashboard.sh --sortie "$p/x.html"
mv "$p/x.html" dashboard.html
carte_s() { grep -F "<strong>$1</strong>" dashboard.html | grep -F 'class="carte'; }
carte_s 003-01 | grep_entier -F '<span class="detail signal">3 fichiers non commités · activité il y a moins d'"'"'1 min</span>' && ok "compte des fichiers non commités : modifié, renommé (une entrée), nom avec espace" || ko "compte" "$(carte_s 003-01)"
carte_s 003-02 | grep_entier -F '<span class="detail signal">1 fichier non commité · activité il y a 10 min</span>' && ok "singulier ; activité = fichier modifié plus récent que le dernier commit" || ko "singulier" "$(carte_s 003-02)"
carte_s 003-03 | grep_entier -F '<span class="detail signal">aucun fichier non commité · activité il y a 2 h 05</span>' && ok "aucun fichier : « aucun fichier non commité », activité = dernier commit" || ko "zéro" "$(carte_s 003-03)"
! carte_s 003-04 | grep_entier 'signal' && ! carte_s 003-05 | grep_entier 'signal' && ok "issue sans worktree, ou worktree disparu : aucun signal" || ko "sans worktree" "$(carte_s 003-04; carte_s 003-05)"
awk '/<section id="en-cours">/ { s = 1 } s && /003-01/ { print; exit }' dashboard.html | grep_entier -F '<span class="signal">3 fichiers non commités · activité il y a moins d'"'"'1 min</span></li>' && ok "encart En cours : signal sur la ligne de l'issue" || ko "encart" "$(grep -A4 'id="en-cours"' dashboard.html)"
[ "$(cksum < "$index_w3")" = "$avant_index" ] && [ ! -e "${index_w3}.lock" ] && ok "git status sans verrou optionnel : index d'un agent jamais réécrit" || ko "index réécrit par le dashboard"
git -C "$racine_tmp/wt-s3" status --porcelain >/dev/null; [ "$(cksum < "$index_w3")" != "$avant_index" ] && ok "témoin : un git status ordinaire, lui, réécrit cet index" || ko "témoin de l'index (le cas ne prouve rien)"
# Git en échec ou activité illisible : « état Git illisible », jamais « aucun fichier » ni une durée absurde.
issue_s 003-06 "À faire" feat/s6; issue_s 003-07 "À faire" feat/s7; issue_s 003-08 "À faire" feat/s8
for b in s6 s7 s8; do git worktree add -q "$racine_tmp/wt-$b" -b "feat/$b" >/dev/null 2>&1; done
printf 'c\n' > "$racine_tmp/wt-s6/c6.txt"; gd_ -C "$racine_tmp/wt-s6" add c6.txt
GIT_COMMITTER_DATE="@$((maintenant - 7500)) +0000" gd_ -C "$racine_tmp/wt-s6" commit -qm s6
mkdir "$racine_tmp/wt-s6/inconnu"; printf 'a\n' > "$racine_tmp/wt-s6/inconnu/f.txt"; printf 'b\n' >> "$racine_tmp/wt-s6/inconnu/f.txt"
touch -t "$(date_t $((maintenant - 9000)))" "$racine_tmp/wt-s6/inconnu"
printf 'gitdir: /inexistant\n' > "$racine_tmp/wt-s7/.git"
scripts/dashboard.sh >/dev/null
carte_s 003-07 | grep_entier -F '<span class="detail signal">état Git illisible</span>' && ok "git status en échec (.git corrompu) : « état Git illisible », sans durée" || ko "git status en échec" "$(carte_s 003-07)"
carte_s 003-06 | grep_entier -F '<span class="detail signal">1 fichier non commité · activité il y a 2 h 05</span>' && ok "limite figée : modifier un fichier existant d'un dossier non suivi ne bouge pas l'âge (entrée « dir/ »)" || ko "dossier non suivi" "$(carte_s 003-06)"
real_git="$(command -v git)"; mkdir -p "$p/stub"
printf '#!/bin/sh\nfor a in "$@"; do case "$a" in *%%ct*) exit 1 ;; esac; done\nexec "%s" "$@"\n' "$real_git" > "$p/stub/git"; chmod +x "$p/stub/git"
PATH="$p/stub:$PATH" scripts/dashboard.sh --sortie "$p/stub.html" >/dev/null 2>&1
grep -F '<strong>003-08</strong>' "$p/stub.html" | grep_entier -F '<span class="detail signal">état Git illisible</span>' && ! grep -Eq 'il y a [0-9]{4,} h' "$p/stub.html" && ok "activité illisible (git log en échec) : « état Git illisible », pas d'âge absurde" || ko "git log en échec" "$(grep -F '<strong>003-08</strong>' "$p/stub.html")"
fi
if section "dashboard.sh : encart « Autres travaux » (worktrees sans issue)" \
  docs/issues/ docs/z factory/CHANGELOG.md factory/README.md factory/VERSION factory/assets/pico.classless.min.css factory/scripts/dashboard.sh \
  factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh \
  factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh \
  factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table scripts/dashboard.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
git init -q -b develop .; printf 'dashboard.html\n' > .gitignore; rm -f docs/issues/[0-9]*.md
issue_a() { garde_ecriture issue_a || return $?; printf -- '---\nid: %s\ntitre: T%s\nbesoin: F-01\nstatut: En cours\nbranche: %s\ndepend_de: []\n---\n\n## Objectif\nObjectif non vide : la branche lue ne doit pas absorber le descriptif.\n' "$1" "$1" "$2" > "docs/issues/$1-x.md"; }
issue_a 004-01 feat/i1
gd_ add -A; gd_ commit -qm init
HA='fix/<b>x&y</b>'
git worktree add -q "$racine_tmp/wt-i1" -b feat/i1 >/dev/null 2>&1
git worktree add -q "$racine_tmp/wt-rx" -b refactor/x >/dev/null 2>&1
git worktree add -q "$racine_tmp/wt-ha" -b "$HA" >/dev/null 2>&1
git worktree add -q "$racine_tmp/wt-dz" -b docs/z >/dev/null 2>&1
git worktree add -q "$racine_tmp/wt-main" -b main >/dev/null 2>&1
git worktree add -q --detach "$racine_tmp/wt-det" >/dev/null 2>&1
printf 'a\n' > "$racine_tmp/wt-rx/a.txt"; printf 'b\n' > "$racine_tmp/wt-rx/b.txt"
printf 'a\n' > "$racine_tmp/wt-i1/a.txt"; printf 'a\n' > "$racine_tmp/wt-main/a.txt"; printf 'a\n' > "$racine_tmp/wt-det/a.txt"; printf 'a\n' > f-develop.txt
printf 'a\n' > "$racine_tmp/wt-ha/a.txt"
printf 'gitdir: /inexistant\n' > "$racine_tmp/wt-dz/.git"
sortie_a="$racine_tmp/autres.html"
verifier_exact "autres travaux : aucune erreur (branche hostile, détachée, .git corrompu)" 0 "$sortie_a" scripts/dashboard.sh --sortie "$sortie_a"
autres() { awk '/<section id="autres-travaux">/ { s = 1 } s { print } s && /<\/section>/ { exit }' "$1"; }
autres "$sortie_a" | grep_entier -F '<li><strong>refactor/x</strong> <span class="signal">2 fichiers non commités · activité il y a moins d'"'"'1 min</span></li>' && ok "autres travaux : worktree sans issue = branche, fichiers non commités et activité" || ko "autres travaux : ligne refactor/x" "$(autres "$sortie_a")"
! autres "$sortie_a" | grep_entier -F 'feat/i1' && [ -n "$(autres "$sortie_a")" ] && ok "autres travaux : la branche d'une issue n'y figure pas" || ko "autres travaux : branche d'issue présente" "$(autres "$sortie_a")"
! autres "$sortie_a" | grep_entier -F '<strong>develop</strong>' && ! autres "$sortie_a" | grep_entier -F '<strong>main</strong>' && [ -n "$(autres "$sortie_a")" ] && ok "autres travaux : ni develop ni main" || ko "autres travaux : develop ou main présent" "$(autres "$sortie_a")"
[ "$(autres "$sortie_a" | grep -c '<li>')" = 3 ] && ok "autres travaux : une ligne par worktree sur branche (HEAD détaché exclu)" || ko "autres travaux : nombre de lignes" "$(autres "$sortie_a")"
autres "$sortie_a" | grep_entier -F '<li><strong>fix/&lt;b&gt;x&amp;y&lt;/b&gt;</strong> ' && ! grep -qF '<b>x' "$sortie_a" && ok "cs_ autres travaux : nom de branche hostile échappé HTML" || ko "cs_ autres travaux : branche non échappée" "$(autres "$sortie_a")"
autres "$sortie_a" | grep_entier -F '<li><strong>docs/z</strong> <span class="signal">état Git illisible</span></li>' && ok "autres travaux : git en échec = « état Git illisible »" || ko "autres travaux : git en échec" "$(autres "$sortie_a")"
ordre_git="$(git worktree list --porcelain | sed -n 's#^branch refs/heads/##p' | grep -v -e '^develop$' -e '^main$' -e '^feat/i1$' | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' | paste -sd' ' -)"
[ "$(autres "$sortie_a" | sed -n 's#^<li><strong>\(.*\)</strong> <span.*#\1#p' | paste -sd' ' -)" = "$ordre_git" ] && [ -n "$ordre_git" ] && ok "autres travaux : lignes dans l'ordre de git worktree list" || ko "autres travaux : ordre" "$(autres "$sortie_a")"
[ "$(grep -n '<section id="issues">' "$sortie_a" | cut -d: -f1)" -lt "$(grep -n '<section id="autres-travaux">' "$sortie_a" | cut -d: -f1)" ] && ok "autres travaux : l'encart vient après les issues" || ko "autres travaux : position" "$(grep -n '<section' "$sortie_a")"
for w in i1 rx ha dz main det; do git worktree remove --force "$racine_tmp/wt-$w" >/dev/null 2>&1; done
rm -rf "$racine_tmp/wt-dz"; git worktree prune
scripts/dashboard.sh --sortie "$sortie_a" >/dev/null
autres "$sortie_a" | grep_entier -F '<p>Aucun autre travail.</p>' && ! autres "$sortie_a" | grep_entier '<li>' && ok "autres travaux : aucun worktree concerné = « Aucun autre travail. »" || ko "autres travaux : aucun autre travail" "$(autres "$sortie_a")"
for f in factory/scripts/dashboard.sh factory/README.md factory/CHANGELOG.md; do
  lire_depot "$depot" "$f" | grep_entier "Autres travaux" && ok "$f : encart « Autres travaux » documenté" || ko "$f : encart « Autres travaux » non documenté"
done
version_courante="$(lire_depot "$depot" factory/VERSION | sed -n '1p')"; titre_tete="$(lire_depot "$depot" factory/CHANGELOG.md | sed -n 's/^## //p' | sed -n '1p')"
[ -n "$version_courante" ] && [ "$titre_tete" = "$version_courante" ] && ok "version $version_courante : VERSION et en-tête du CHANGELOG concordent" || ko "VERSION ($version_courante) et première section du CHANGELOG ($titre_tete) divergent"
fi
if section "dashboard.sh et etat-issues.sh : rattachement d'une issue à sa branche par convention (PRD 003)" \
  docs/issues/ factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table \
  scripts/dashboard.sh scripts/etat-issues.sh; then
rat_detail() { rat_carte "$1" | grep_entier -F "<span class=\"detail\">$2</span>"; } # rat_detail <id> <texte échappé> : la carte porte cette ligne de détail
rat_sans_mention() { ! rat_carte "$1" | grep_entier 'déduite\|ambiguë\|dernier commit'; }

# ca01 : branche déduite quand le champ est vide
rat_depot
issue_b 002-02 "À faire" ""; rat_commit
sur_branche feat/002-02-x 002-02 "Fait" ""
rat_page
rat_c() { [ "$(rat_col 002-02)" = "Fait" ] && rat_detail 002-02 "branche : feat/002-02-x (déduite)" && rat_detail 002-02 "dernier commit : $(git log -1 --format='%h' feat/002-02-x) du $(git log -1 --format='%cs' feat/002-02-x)" || { printf '%s\n' "$(rat_col 002-02) | $(rat_carte 002-02)"; return 1; }; }; verifier "ca01_champ vide : la branche feat/002-02-x est déduite (colonne Fait, mention, dernier commit)" 0 "" rat_c
verifier "ca01_etat-issues : colonne Branche « feat/002-02-x (déduite) », statut local conservé" 0 '^\| 002-02 \| T002-02 \| À faire \| : \| feat/002-02-x \(déduite\) \|$' scripts/etat-issues.sh

# ca02 : tout type de branche
rat_depot
n=0; for t in fix docs refactor test build hotfix zz; do n=$((n + 1)); issue_b "003-0$n" "À faire" ""; done
rat_commit
n=0; for t in fix docs refactor test build hotfix zz; do n=$((n + 1)); git branch "$t/003-0$n-x"; done
rat_page
tout=1; n=0; for t in fix docs refactor test build hotfix zz; do n=$((n + 1)); rat_detail "003-0$n" "branche : $t/003-0$n-x (déduite)" || tout=0; done
rat_c() { [ "$tout" -eq 1 ] || { printf '%s\n' "$(grep -c 'déduite' "$racine_tmp/rat.html") déduites"; return 1; }; }; verifier "ca02_fix, docs, refactor, test, build, hotfix et zz : chaque branche est rattachée à son issue" 0 "" rat_c

# ca03 : le champ rempli l'emporte ; une branche déclarée par A n'est pas déduite pour B
rat_depot
issue_b 002-02 "À faire" "feat/a"; issue_b 002-03 "À faire" "feat/002-04-z"; issue_b 002-04 "À faire" ""; rat_commit
sur_branche feat/a 002-02 "En cours" "feat/a"; git branch feat/002-02-b; git branch feat/002-04-z
rat_page
rat_c() { [ "$(rat_col 002-02)" = "En cours" ] && rat_detail 002-02 "dernier commit : $(git log -1 --format='%h' feat/a) du $(git log -1 --format='%cs' feat/a)" && ! rat_carte 002-02 | grep_entier 'déduite\|ambiguë' || { printf '%s\n' "$(rat_carte 002-02)"; return 1; }; }; verifier "ca03_champ rempli et existant : feat/a retenue, sans « déduite » ni ambiguïté malgré feat/002-02-b" 0 "" rat_c
rat_c() { rat_sans_mention 002-04 || { printf '%s\n' "$(rat_carte 002-04)"; return 1; }; }; verifier "ca03_branche déclarée par 002-03 : jamais déduite pour 002-04" 0 "" rat_c

# ca04 : champ rempli invalide ou absent ; branche déduite supprimée
rat_depot
n=0; for b in "feat/absente" "-x" "a..b"; do n=$((n + 1)); issue_b "004-0$n" "À faire" "$b"; done
rat_commit
n=0; for b in 1 2 3; do n=$((n + 1)); git branch "feat/004-0$n-x"; done
rat_page; rat_code=$?
n=0; tout=1; for b in 1 2 3; do n=$((n + 1)); [ "$(rat_col "004-0$n")" = "À faire" ] && rat_sans_mention "004-0$n" || tout=0; done
rat_c() { [ "$tout" -eq 1 ] && [ ! -s "$racine_tmp/rat.err" ] || { printf '%s\n' "$(rat_carte 004-01) | $(cat "$racine_tmp/rat.err")"; return 1; }; }; verifier "ca04_champ rempli absent ou invalide : statut local, aucune déduction, aucun message" 0 "" rat_c
rat_depot
issue_b 002-02 "À faire" ""; rat_commit
sur_branche feat/002-02-x 002-02 "Fait" ""
rat_page; premier="$(rat_col 002-02)"
git update-ref -d refs/heads/feat/002-02-x; rat_page
rat_c() { [ "$premier" = "Fait" ] && [ "$(rat_col 002-02)" = "À faire" ] && rat_sans_mention 002-02 && [ ! -s "$racine_tmp/rat.err" ] || { printf '%s\n' "$premier | $(rat_col 002-02) | $(cat "$racine_tmp/rat.err")"; return 1; }; }; verifier "ca04_branche déduite supprimée entre deux générations : statut local, sans message" 0 "" rat_c

# ca05 : deux branches pour une issue
rat_depot
issue_b 002-02 "À faire" ""; issue_b 002-03 "À faire" ""; rat_commit
sur_branche fix/002-02-y 002-02 "Fait" ""; sur_branche feat/002-02-x 002-02 "Fait" ""
git branch feat/002-03-a; git branch feat/002-03-Z
rat_page
rat_c() { [ "$(rat_col 002-02)" = "À faire" ] && rat_detail 002-02 "branche ambiguë : feat/002-02-x, fix/002-02-y" && ! rat_carte 002-02 | grep_entier 'dernier commit\|déduite' || { printf '%s\n' "$(rat_col 002-02) | $(rat_carte 002-02)"; return 1; }; }; verifier "ca05_deux branches : aucune retenue (statut local, pas de commit), « branche ambiguë : » triée" 0 "" rat_c
rat_c() { rat_detail 002-03 "branche ambiguë : feat/002-03-Z, feat/002-03-a" || { printf '%s\n' "$(rat_carte 002-03)"; return 1; }; }; verifier "ca05_tri par ordre d'octets (Z avant a)" 0 "" rat_c
verifier "ca05_etat-issues : colonne Branche « ambiguë : feat/002-02-x, fix/002-02-y » ; Statut local" 0 '^\| 002-02 \| T002-02 \| À faire \| : \| ambiguë : feat/002-02-x, fix/002-02-y \|$' scripts/etat-issues.sh

# ca06 : l'identifiant doit être suivi d'un tiret
rat_depot
issue_b 002-1 "À faire" ""; issue_b 002-10 "À faire" ""; rat_commit
for b in feat/002-10-x feat/002-1 feat/002-1- feat/002-11-x; do git branch "$b"; done
rat_page
rat_c() { rat_detail 002-10 "branche : feat/002-10-x (déduite)" && rat_sans_mention 002-1 || { printf '%s\n' "$(rat_carte 002-10) | $(rat_carte 002-1)"; return 1; }; }; verifier "ca06_002-10 reçoit feat/002-10-x seulement ; 002-1 n'a aucune branche (002-1, 002-1-, 002-11-x ignorées)" 0 "" rat_c
git branch feat/002-1-x; rat_page
rat_c() { rat_detail 002-1 "branche : feat/002-1-x (déduite)" && rat_detail 002-10 "branche : feat/002-10-x (déduite)" || { printf '%s\n' "$(rat_carte 002-1)"; return 1; }; }; verifier "ca06_feat/002-1-x est celle de 002-1" 0 "" rat_c

# ca07 : forme du nom, branches locales seulement
rat_depot
issue_b 002-02 "À faire" ""; rat_commit
git branch 002-02-x; git branch a/b/002-02-x; git branch refs/tags/002-02-x; git branch feat/002-02-z/y
git tag feat/002-02-t; git update-ref refs/remotes/origin/feat/002-02-r HEAD
rat_page
rat_c() { rat_sans_mention 002-02 || { printf '%s\n' "$(rat_carte 002-02)"; return 1; }; }; verifier "ca07_sans type, deux segments, refs/tags/…, étiquette et branche de suivi distant : aucun retenu" 0 "" rat_c
git branch origin/002-02-x; rat_page
rat_c() { rat_detail 002-02 "branche : origin/002-02-x (déduite)" || { printf '%s\n' "$(rat_carte 002-02)"; return 1; }; }; verifier "ca07_la branche locale origin/002-02-x est retenue (le type est un segment quelconque)" 0 "" rat_c

# ca08 : identifiants inutilisables
rat_depot
rat_issue 01-absent "" "À faire" ""; rat_issue 02-vide "id:" "À faire" ""; rat_issue 03-etoile "id: 0*" "À faire" ""; rat_issue 04-point "id: 002.02" "À faire" ""
rat_issue 05-espace "id: a b" "À faire" ""; rat_issue 06-motif "id: .*" "À faire" ""; rat_issue 07-partage "id: 002-02" "À faire" ""; rat_issue 08-partage "id: 002-02" "À faire" ""; rat_issue 09-hostile "id: a;b" "À faire" ""
rat_commit
for b in feat/002-02-x feat/002x02-x feat/0-x "feat/a;b-x"; do git branch "$b"; done
rat_page; rat_code=$?
rat_c() { [ "$rat_code" -eq 0 ] && [ "$(grep -c '<div class="carte' "$racine_tmp/rat.html")" -eq 9 ] && [ ! -s "$racine_tmp/rat.err" ] && ! grep -q 'déduite\|ambiguë' "$racine_tmp/rat.html" || { printf '%s\n' "code $rat_code | $(cat "$racine_tmp/rat.err") | $(grep -c 'déduite\|ambiguë' "$racine_tmp/rat.html")"; return 1; }; }; verifier "ca08_id absent, vide, 0*, 002.02, a b, .*, ou partagé : aucune déduction, ni erreur ni message, page générée" 0 "" rat_c
verifier "ca08_etat-issues : aucune déduction pour ces identifiants, sans erreur (9 issues)" 0 "" scripts/etat-issues.sh
rat_c() { [ "$(scripts/etat-issues.sh | grep -c '^| ')" -eq 10 ] && ! scripts/etat-issues.sh | grep_entier 'déduite\|ambiguë' || { printf '%s\n' "$(scripts/etat-issues.sh | head -12 | tr '\n' '|')"; return 1; }; }; verifier "ca08_etat-issues : colonne Branche vide pour ces identifiants" 0 "" rat_c

# ca09 : l'identifiant le plus long l'emporte
rat_depot
rat_issue 01-courte "id: 002-01" "À faire" ""; rat_issue 02-longue "id: 002-01-b" "À faire" ""; rat_commit # la courte vient en premier : un choix « premier trouvé » échouerait
git branch feat/002-01-b-x; rat_page
rat_c() { rat_detail 002-01-b "branche : feat/002-01-b-x (déduite)" && rat_sans_mention 002-01 || { printf '%s\n' "$(rat_carte 002-01-b) | $(rat_carte 002-01)"; return 1; }; }; verifier "ca09_feat/002-01-b-x est celle de 002-01-b seulement (002-01 sans branche, pas d'ambiguïté)" 0 "" rat_c
git branch feat/002-01-x; rat_page
rat_c() { rat_detail 002-01 "branche : feat/002-01-x (déduite)" && rat_detail 002-01-b "branche : feat/002-01-b-x (déduite)" || { printf '%s\n' "$(rat_carte 002-01)"; return 1; }; }; verifier "ca09_feat/002-01-x reste celle de 002-01" 0 "" rat_c

# cs03 : un nom n'est jamais lu comme option, révision ou étiquette
rat_depot
printf 'a\n' > a.txt; gd_ add -A; gd_ commit -qm "un"; printf 'b\n' > b.txt; gd_ add -A; gd_ commit -qm "deux"
git tag tg-seul
n=0; for b in "-x" "--help" "HEAD" 'develop^' "main..develop" '@{1}' "tg-seul"; do n=$((n + 1)); issue_b "005-0$n" "À faire" "$b"; done
issue_b 002-02 "À faire" ""; rat_commit
rat_page
tout=1; n=0; for b in 1 2 3 4 5 6 7; do n=$((n + 1)); [ "$(rat_col "005-0$n")" = "À faire" ] && rat_sans_mention "005-0$n" || tout=0; done
rat_c() { [ "$tout" -eq 1 ] || { printf '%s\n' "$(rat_carte 005-03)"; return 1; }; }; verifier "cs03_branche: -x, --help, HEAD, develop^, main..develop, @{1}, étiquette seule : statut local, aucune branche retenue" 0 "" rat_c
anc="$(git rev-parse HEAD~1)"; git tag feat/002-02-x "$anc"; git branch feat/002-02-x HEAD 2>/dev/null; rat_page
rat_c() { rat_detail 002-02 "dernier commit : $(git log -1 --format='%h' refs/heads/feat/002-02-x) du $(git log -1 --format='%cs' refs/heads/feat/002-02-x)" || { printf '%s\n' "$(rat_carte 002-02)"; return 1; }; }; verifier "cs03_étiquette et branche de même nom : c'est la branche qui est lue" 0 "" rat_c

# cs05 : 500 branches, une trop longue
rat_depot
n=0; while [ "$n" -lt 12 ]; do n=$((n + 1)); issue_b "$(printf '006-%02d' "$n")" "À faire" ""; done
rat_commit
sha="$(git rev-parse HEAD)"; remplissage="$(printf 'a%.0s' $(seq 1 190))"
{
  printf '# pack-refs with: peeled fully-peeled \n'
  n=0; while [ "$n" -lt 10 ]; do n=$((n + 1)); printf '%s refs/heads/feat/006-%02d-x\n' "$sha" "$n"; done
  printf '%s refs/heads/feat/006-11-%s\n' "$sha" "$(printf '%s' "$remplissage" | cut -c1-188)"
  printf '%s refs/heads/feat/006-12-%s\n' "$sha" "$(printf '%s' "$remplissage" | cut -c1-189)"
  n=0; while [ "$n" -lt 488 ]; do n=$((n + 1)); printf '%s refs/heads/zz/remplissage-%d\n' "$sha" "$n"; done
} > .git/packed-refs
rat_c() { [ "$(git for-each-ref refs/heads | wc -l | tr -d ' ')" -ge 500 ] && [ "$(git for-each-ref --format='%(refname:short)' refs/heads/feat/006-11-* refs/heads/feat/006-12-* | awk '{ print length($0) }' | paste -sd, -)" = "200,201" ] || { printf '%s\n' "$(git for-each-ref refs/heads | wc -l)"; return 1; }; }; verifier "cs05_fixture : au moins 500 branches, dont deux noms de 200 et 201 caractères" 0 "" rat_c
mkdir -p "$racine_tmp/bin-compte"; printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "$COMPTE_GIT"\nexec "%s" "$@"\n' "$(command -v git)" > "$racine_tmp/bin-compte/git"; chmod +x "$racine_tmp/bin-compte/git"
export COMPTE_GIT="$racine_tmp/compte-git.log"; : > "$COMPTE_GIT"
PATH="$racine_tmp/bin-compte:$PATH" scripts/dashboard.sh --sortie "$racine_tmp/rat.html" >"$racine_tmp/rat.out" 2>"$racine_tmp/rat.err"; rat_code=$?
rat_c() { [ "$rat_code" -eq 0 ] && [ -s "$racine_tmp/rat.html" ] && [ "$(grep -c 'déduite' "$racine_tmp/rat.html")" -eq 11 ] && rat_sans_mention 006-12 && rat_detail 006-11 "branche : feat/006-11-$(printf '%s' "$remplissage" | cut -c1-188) (déduite)" || { printf '%s\n' "code $rat_code | $(grep -c 'déduite' "$racine_tmp/rat.html") déduites"; return 1; }; }; verifier "cs05_500 branches : page produite, la branche de 200 caractères est déduite, celle de 201 est ignorée" 0 "" rat_c
: > "$COMPTE_GIT"; PATH="$racine_tmp/bin-compte:$PATH" scripts/etat-issues.sh >/dev/null 2>&1
rat_c() { [ "$(grep -c 'for-each-ref' "$COMPTE_GIT")" -eq 1 ] || { printf '%s\n' "$(grep -c 'for-each-ref' "$COMPTE_GIT") listages"; return 1; }; }; verifier "cs05_le listage des branches locales est unique par exécution (etat-issues.sh, 500 branches, 12 issues)" 0 "" rat_c
unset COMPTE_GIT
fi

if section "dashboard.sh et etat-issues.sh : statut effectif, dépendance levée et prochaine issue prête (PRD 003, issue 003-02)" \
  docs/issues/006-01-x.md docs/issues/010-04-x.md factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh \
  factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh \
  factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh \
  factory/scripts/statuts.table scripts/etat-issues.sh; then
se_branche_ajout() { # se_branche_ajout <branche existante> <id> <statut> <branche de l'en-tête> : ajoute l'issue sur une branche qui existe déjà
  garde_git se_branche_ajout || return $?
  git worktree add -q "$racine_tmp/wt-aj-$2" "$1" >/dev/null 2>&1
  DOSSIER_B="$racine_tmp/wt-aj-$2/docs/issues" issue_b "$2" "$3" "$4"
  gd_ -C "$racine_tmp/wt-aj-$2" add -A; gd_ -C "$racine_tmp/wt-aj-$2" commit -qm "ajout $2"
  git worktree remove --force "$racine_tmp/wt-aj-$2"
}
se_lignes() { # se_lignes <ids...> : colonne de chaque issue, « id=colonne », sur une ligne
  local i; for i in "$@"; do printf '%s=%s ' "$i" "$(rat_col "$i")"; done
}

# ca10 : le statut effectif, branche déclarée ou déduite
rat_depot
issue_b 010-01 "À faire" "feat/a"; issue_b 010-02 "À faire" ""; issue_b 010-03 "Fait" ""; issue_b 010-04 "À faire" ""
issue_b 010-05 "À faire" ""; issue_b 010-06 "À faire" ""; issue_b 010-07 "À faire" ""; issue_b 010-08 "Abandonnée" ""
rat_commit
sur_branche feat/a 010-01 "En cours" "feat/a"; sur_branche feat/010-02-x 010-02 "En revue" ""; sur_branche feat/010-03-x 010-03 "À faire" ""
git branch feat/010-04-x; git worktree add -q "$racine_tmp/wt-se4" feat/010-04-x >/dev/null 2>&1; git -C "$racine_tmp/wt-se4" rm -q docs/issues/010-04-x.md; gd_ -C "$racine_tmp/wt-se4" commit -qm retire; git worktree remove --force "$racine_tmp/wt-se4"
sur_branche feat/010-05-x 010-05 "Abandonnée" ""; sur_branche feat/010-06-x 010-06 "Texte libre" ""; sur_branche feat/010-07-x 010-07 "" ""; sur_branche feat/010-08-x 010-08 "Fait" ""
rat_page
rat_c() { [ "$(se_lignes 010-01 010-02)" = "010-01=En cours 010-02=En revue " ] || { se_lignes 010-01 010-02; return 1; }; }; verifier "ca10_le plus avancé du local et de la branche, branche déclarée (010-01) ou déduite (010-02)" 0 "" rat_c
rat_c() { [ "$(se_lignes 010-03)" = "010-03=Fait " ] || { se_lignes 010-03; return 1; }; }; verifier "ca10_branche en retard (local Fait, branche À faire) : le local" 0 "" rat_c
rat_c() { [ "$(se_lignes 010-04)" = "010-04=À faire " ] || { se_lignes 010-04; return 1; }; }; verifier "ca10_fichier d'issue absent sur la branche : le local" 0 "" rat_c
rat_c() { [ "$(se_lignes 010-05 010-06 010-07)" = "010-05=À faire 010-06=À faire 010-07=À faire " ] || { se_lignes 010-05 010-06 010-07; return 1; }; }; verifier "ca10_statut de la branche hors cycle (Abandonnée, texte libre, vide) : le local" 0 "" rat_c
rat_c() { [ "$(se_lignes 010-08)" = "010-08=(autre) " ] || { se_lignes 010-08; return 1; }; }; verifier "ca10_statut local hors cycle : le local, même si la branche est Fait" 0 "" rat_c

# ca11, ca13, ca14 : dépendance levée sur branche, mention « empilée sur », prochaine issue prête
rat_depot
issue_b 002-03 "À faire" "feat/shared"; issue_b 002-04 "Fait" ""; issue_b 002-05 "À faire" ""
issue_b 002-06 "À faire" "" "002-05"; issue_b 002-07 "À faire" "" "002-05, 002-03"; issue_b 002-08 "À faire" "" "002-04"
issue_b 002-09 "À faire" "feat/shared"; issue_b 002-10 "À faire" "" "002-03, 002-09"
rat_commit
sur_branche feat/shared 002-03 "Fait" "feat/shared"; se_branche_ajout feat/shared 002-09 "Fait" "feat/shared"; sur_branche feat/002-05-x 002-05 "Fait" ""
rat_page
se_empilee() { rat_carte "$1" | grep_entier -F "<span class=\"marqueur marqueur-empilee\">empilée sur $2</span>" && ! rat_carte "$1" | grep_entier 'bloquée'; }
rat_c() { se_empilee 002-06 feat/002-05-x || { rat_carte 002-06; return 1; }; }; verifier "ca11_dépendance Fait sur sa branche déduite : « empilée sur feat/002-05-x », pas bloquée" 0 "" rat_c
rat_c() { se_empilee 002-07 "feat/002-05-x, feat/shared" || { rat_carte 002-07; return 1; }; }; verifier "ca11_deux dépendances sur branche (déduite puis déclarée) : branches séparées par « , », ordre des dépendances" 0 "" rat_c
rat_c() { se_empilee 002-10 feat/shared || { rat_carte 002-10; return 1; }; }; verifier "ca11_deux dépendances sur la même branche déclarée : nom sans doublon" 0 "" rat_c
rat_c() { ! rat_carte 002-08 | grep_entier 'empilée\|bloquée' || { rat_carte 002-08; return 1; }; }; verifier "ca11_toutes les dépendances Fait en local : ni empilée ni bloquée" 0 "" rat_c
verifier_exact "ca13_etat-issues --prochaine : première issue À faire dont toutes les dépendances sont levées (002-06), code 0" 0 "002-06" scripts/etat-issues.sh --prochaine
rat_c() { [ "$(grep -o 'Prochaine issue prête : <strong>[^<]*' "$racine_tmp/rat.html" | sed 's/.*<strong>//')" = "$(scripts/etat-issues.sh --prochaine)" ] && rat_carte 002-06 | grep_entier 'class="carte prochaine' && [ "$(grep -c 'class="carte prochaine' "$racine_tmp/rat.html")" -eq 1 ] || { grep -o 'Prochaine issue prête[^/]*' "$racine_tmp/rat.html"; return 1; }; }; verifier "ca14_dashboard : ligne « Prochaine issue prête » et carte marquée = etat-issues.sh --prochaine" 0 "" rat_c

# ca12, ca13, ca14 : dépendances non levées
rat_depot
issue_b 004-01 "À faire" "" "999-99"; issue_b 004-02 "En cours" ""; issue_b 004-03 "En revue" ""; issue_b 004-04 "Abandonnée" ""
issue_b 004-05 "À faire" "" "999-99"; issue_b 004-06 "À faire" ""
issue_b 004-11 "À faire" "" "004-01"; issue_b 004-12 "À faire" "" "004-02"; issue_b 004-13 "À faire" "" "004-03"; issue_b 004-14 "À faire" "" "004-04"
issue_b 004-15 "À faire" "" "999-98"; issue_b 004-16 "À faire" "" "004-05"; issue_b 004-17 "À faire" "" "004-06, 004-02"
rat_commit
sur_branche feat/004-05-a 004-05 "Fait" ""; sur_branche fix/004-05-b 004-05 "Fait" ""; sur_branche feat/004-06-x 004-06 "Fait" ""
rat_page
tout=1; for n in 11 12 13 14 15 16 17; do rat_carte "004-$n" | grep_entier 'marqueur-bloquee' && ! rat_carte "004-$n" | grep_entier 'empilée' || { tout=0; rat_carte "004-$n"; }; done
rat_c() { [ "$tout" -eq 1 ] || return 1; }; verifier "ca12_dépendance À faire, En cours, En revue, hors cycle, inexistante ou Fait mais ambiguë : bloquée, jamais empilée" 0 "" rat_c
rat_c() { rat_carte 004-17 | grep_entier 'marqueur-bloquee' && ! rat_carte 004-17 | grep_entier 'empilée'; }; verifier "ca12_deux dépendances dont une seule levée : bloquée" 0 "" rat_c
verifier_exact "ca13_etat-issues --prochaine sans issue prête : code 1 et rien affiché" 1 "" scripts/etat-issues.sh --prochaine
rat_c() { grep -qF 'Aucune issue prête.' "$racine_tmp/rat.html" && [ "$(grep -c 'class="carte prochaine' "$racine_tmp/rat.html")" -eq 0 ]; }; verifier "ca14_dashboard : « Aucune issue prête. » et aucune carte marquée quand etat-issues.sh rend le code 1" 0 "" rat_c

# ca15 : tableau d'etat-issues, colonne Branche enrichie, statut local
rat_depot
issue_b 005-01 "À faire" ""; issue_b 005-02 "À faire" "feat/decl"; issue_b 005-03 "À faire" ""; issue_b 005-04 "À faire" ""; issue_b 005-05 "Fait" ""
rat_commit
sur_branche feat/005-01-x 005-01 "Fait" ""; sur_branche feat/decl 005-02 "Fait" "feat/decl"; git branch feat/005-03-a; git branch fix/005-03-b
tableau="$(scripts/etat-issues.sh)"
rat_c() { [ "$tableau" = "| Id | Titre | Statut | Dépend de | Branche |
|---|---|---|---|---|
| 005-01 | T005-01 | À faire | : | feat/005-01-x (déduite) |
| 005-02 | T005-02 | À faire | : | feat/decl |
| 005-03 | T005-03 | À faire | : | ambiguë : feat/005-03-a, fix/005-03-b |
| 005-04 | T005-04 | À faire | : |  |
| 005-05 | T005-05 | Fait | : |  |" ] || { printf '%s\n' "$tableau"; return 1; }; }; verifier "ca15_branche déduite, déclarée, ambiguë, sans branche : colonne Branche enrichie, Statut local, mêmes colonnes" 0 "" rat_c
rat_c() { [ "$(scripts/etat-issues.sh --statut "À faire" | grep -c '^| 005-')" -eq 4 ] && [ "$(scripts/etat-issues.sh --statut Fait | grep -c '^| 005-')" -eq 1 ] && scripts/etat-issues.sh --statut Fait | grep_entier '^| 005-05 '; }; verifier "ca15_le filtre --statut reste sur le statut local (005-01, Fait sur sa branche, reste À faire)" 0 "" rat_c

# cs06 : fichier d'issue sur la branche : lien symbolique, très grand, sans « --- »
rat_depot
mkdir -p "$racine_tmp/hors-depot"; printf -- '---\nid: 006-01\ntitre: LECTURE-EXTERIEURE\nstatut: Fait\n---\n' > "$racine_tmp/hors-depot/ext.md"
issue_b 006-01 "À faire" ""; issue_b 006-02 "À faire" ""; issue_b 006-03 "À faire" ""; issue_b 006-04 "À faire" ""; issue_b 006-05 "À faire" ""
issue_b 006-11 "À faire" "" "006-01"
rat_commit
sur_branche feat/006-01-x 006-01 "Fait" ""; git worktree add -q "$racine_tmp/wt-ln" feat/006-01-x >/dev/null 2>&1
rm "$racine_tmp/wt-ln/docs/issues/006-01-x.md"; ln -s "$racine_tmp/hors-depot/ext.md" "$racine_tmp/wt-ln/docs/issues/006-01-x.md"; gd_ -C "$racine_tmp/wt-ln" add -A; gd_ -C "$racine_tmp/wt-ln" commit -qm lien; git worktree remove --force "$racine_tmp/wt-ln"
se_entete="$(printf -- '---\nid: 006-0%s\ntitre: T006-0%s\nbesoin: F-01\nstatut: Fait\nbranche: \ndepend_de: []\n---\n' 2 2)"
git branch feat/006-02-x; git worktree add -q "$racine_tmp/wt-gr" feat/006-02-x >/dev/null 2>&1
{ printf '%s\n' "$se_entete"; head -c 2000000 /dev/zero | tr '\0' 'a'; } > "$racine_tmp/wt-gr/docs/issues/006-02-x.md"; gd_ -C "$racine_tmp/wt-gr" add -A; gd_ -C "$racine_tmp/wt-gr" commit -qm grand; git worktree remove --force "$racine_tmp/wt-gr"
git branch feat/006-03-x; git worktree add -q "$racine_tmp/wt-sg" feat/006-03-x >/dev/null 2>&1
printf 'id: 006-03\nstatut: Fait\nbranche: \n' > "$racine_tmp/wt-sg/docs/issues/006-03-x.md"; gd_ -C "$racine_tmp/wt-sg" add -A; gd_ -C "$racine_tmp/wt-sg" commit -qm sans-tirets; git worktree remove --force "$racine_tmp/wt-sg"
# bornes : un fichier d'exactement 65536 octets est lu, 65537 octets est écarté
se_taille() { # se_taille <id> <octets> : écrit sur la branche feat/006-0N-x un fichier « Fait » de cette taille exacte
  garde_git se_taille || return $?
  git branch "feat/$1-x"; git worktree add -q "$racine_tmp/wt-t$1" "feat/$1-x" >/dev/null 2>&1
  printf -- '---\nid: %s\ntitre: T%s\nbesoin: F-01\nstatut: Fait\nbranche: \ndepend_de: []\n---\n' "$1" "$1" > "$racine_tmp/wt-t$1/docs/issues/$1-x.md"
  head -c $(( $2 - $(wc -c < "$racine_tmp/wt-t$1/docs/issues/$1-x.md") )) /dev/zero | tr '\0' 'a' >> "$racine_tmp/wt-t$1/docs/issues/$1-x.md"
  gd_ -C "$racine_tmp/wt-t$1" add -A; gd_ -C "$racine_tmp/wt-t$1" commit -qm taille; git worktree remove --force "$racine_tmp/wt-t$1"
}
se_taille 006-04 65536; se_taille 006-05 65537
rat_page; rat_code=$?
rat_c() { [ "$rat_code" -eq 0 ] && [ "$(se_lignes 006-01)" = "006-01=À faire " ] && ! grep -q 'LECTURE-EXTERIEURE' "$racine_tmp/rat.html" || { se_lignes 006-01; return 1; }; }; verifier "cs06_lien symbolique vers un fichier hors dépôt contenant statut: Fait : statut local, contenu ciblé absent de la page" 0 "" rat_c
rat_c() { [ "$(git show feat/006-01-x:docs/issues/006-01-x.md)" = "$racine_tmp/hors-depot/ext.md" ]; }; verifier "cs06_fixture : git show d'un blob lié rend le chemin cible, jamais le contenu" 0 "" rat_c
rat_c() { [ "$(se_lignes 006-02)" = "006-02=À faire " ]; }; verifier "cs06_fichier de 2 Mo dont l'en-tête dit Fait : statut local" 0 "" rat_c
rat_c() { [ "$(se_lignes 006-03)" = "006-03=À faire " ]; }; verifier "cs06_en-tête sans « --- » : statut local" 0 "" rat_c
rat_c() { [ "$(se_lignes 006-04 006-05)" = "006-04=Fait 006-05=À faire " ] || { se_lignes 006-04 006-05; return 1; }; }; verifier "cs06_borne : 65536 octets lus, 65537 octets écartés" 0 "" rat_c
rat_c() { rat_carte 006-11 | grep_entier 'marqueur-bloquee' && ! rat_carte 006-11 | grep_entier 'empilée'; }; verifier "cs06_dépendance sur l'issue au lien symbolique : reste bloquée" 0 "" rat_c
verifier_exact "cs06_etat-issues --prochaine : 006-01 (lien symbolique, statut local À faire) est prête, 006-11 qui en dépend ne l'est pas" 0 "006-01" scripts/etat-issues.sh --prochaine
fi

if section "dashboard.sh : signaux de worktree et sorties sûres pour une branche déduite (PRD 003, issue 003-03)" \
  factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table \
  scripts/etat-issues.sh; then
sw_worktree() { # sw_worktree <nom court> <branche> : worktree sur cette branche (créée depuis HEAD si elle n'existe pas)
  git worktree add -q "$racine_tmp/wt-sw-$1" "$2" >/dev/null 2>&1 || git worktree add -q "$racine_tmp/wt-sw-$1" -b "$2" >/dev/null 2>&1
}
sw_autres() { awk '/<section id="autres-travaux">/ { s = 1 } s { print } s && /<\/section>/ { exit }' "$racine_tmp/rat.html"; }
sw_encours() { awk '/<section id="en-cours">/ { s = 1 } s { print } s && /<\/section>/ { exit }' "$racine_tmp/rat.html"; }

# ca21, ca22 : worktrees d'une branche déduite, d'une branche ambiguë et d'un travail sans issue
rat_depot
issue_b 031-01 "En cours" ""; issue_b 031-02 "En cours" ""; issue_b 031-03 "En cours" "feat/decl"
rat_commit
sw_worktree d1 feat/031-01-x; sw_worktree a1 feat/031-02-a; sw_worktree a2 fix/031-02-b; sw_worktree zz feat/zz-autre; sw_worktree dc feat/decl; sw_worktree mn main
printf 'a\n' > "$racine_tmp/wt-sw-d1/a.txt"; printf 'b\n' > "$racine_tmp/wt-sw-d1/b.txt"
printf 'a\n' > "$racine_tmp/wt-sw-a1/a.txt"
rat_page
rat_c() { sw_autres | grep_entier -F '<strong>feat/zz-autre</strong>' && ! sw_autres | grep_entier -F 'feat/031-01-x' && ! sw_autres | grep_entier -F 'feat/decl' && ! sw_autres | grep_entier -F '<strong>develop</strong>' && ! sw_autres | grep_entier -F '<strong>main</strong>'; }; verifier "ca21_Autres travaux : la branche déduite (et la déclarée) n'y figure plus, develop et main restent exclus, un travail sans issue y reste" 0 "" rat_c
rat_c() { sw_autres | grep_entier -F '<strong>feat/031-02-a</strong>' && sw_autres | grep_entier -F '<strong>fix/031-02-b</strong>'; }; verifier "ca21_Autres travaux : une branche ambiguë portée par un worktree y figure" 0 "" rat_c
rat_c() { rat_carte 031-01 | grep_entier -F '<span class="detail signal">2 fichiers non commités · activité il y a moins d'"'"'1 min</span>' && sw_encours | grep -F '031-01' | grep_entier -F '<span class="signal">2 fichiers non commités · activité il y a moins d'"'"'1 min</span>'; }; verifier "ca22_branche déduite : la carte et l'encart En cours affichent le signal du worktree" 0 "" rat_c
rat_c() { ! rat_carte 031-02 | grep_entier 'signal' && ! sw_encours | grep -F '031-02' | grep_entier 'signal'; }; verifier "ca22_branche ambiguë : aucun signal sur la carte ni dans l'encart En cours" 0 "" rat_c

# cs01, cs02, cs04 : noms de branche et identifiants hostiles (HTML, commandes), puis dépôt intact. Aucune commande du contenu ne doit créer « marque ».
rat_depot
HB1='feat/034-01-<img-src=x-onerror=alert(1)>'; HB2a='feat/034-02-"><script>alert(1)<script>'; HB2b="fix/034-02-&amp;'"; HB4='feat/<b>x&y'"'"'</b>'; HZZ='zz/<i>"q"&'
C1='feat/035-01-$(touch${IFS}marque)'; C2='feat/035-02-;touch${IFS}marque'; C3='feat/035-03-`touch${IFS}marque`'; C4='feat/035-04-|a&&b'
issue_b 034-01 "À faire" ""; issue_b 034-02 "En cours" ""; issue_b 034-03 "À faire" "" "034-01"; issue_b 034-04 "À faire" "$HB4"
issue_b 035-01 "À faire" ""; issue_b 035-02 "À faire" ""; issue_b 035-03 "À faire" ""; issue_b 035-04 "À faire" ""
issue_b 'a;b' "À faire" ""; issue_b '$(touch${IFS}marque)' "À faire" ""
rat_commit
sur_branche "$HB1" 034-01 "Fait" ""; git branch "$HB2a"; git branch "$HB2b"; sur_branche "$HB4" 034-04 "En cours" "$HB4"
sur_branche "$C1" 035-01 "Fait" ""; sur_branche "$C2" 035-02 "Fait" ""; sur_branche "$C3" 035-03 "Fait" ""; sur_branche "$C4" 035-04 "Fait" ""
git branch 'feat/a;b-x'; git branch 'feat/$(touch${IFS}marque)-x'
n=0; for b in "$HB1" "$HB2a" "$HB2b" "$HB4" "$HZZ" "$C1" "$C2" "$C3" "$C4"; do n=$((n + 1)); sw_worktree "h$n" "$b"; printf 'x\n' > "$racine_tmp/wt-sw-h$n/nouveau.txt"; done
touch -t "$(date_t $(( $(date +%s) + 60 )))" f-develop.txt 2>/dev/null; touch -t "$(date_t $(( $(date +%s) + 60 )))" .gitignore "$racine_tmp/wt-sw-h1/docs/issues/034-01-x.md" # index périmé : un git status ordinaire le réécrirait
cd "$racine_tmp" && rm -rf marque; cd - >/dev/null || exit 1
sw_instantane() { # sw_instantane : empreinte de tout ce qui peut changer (dépôt .git entier, arbres de travail, liste des worktrees, refs, index)
  { git for-each-ref; git worktree list --porcelain; git ls-files -s
    find .git "$racine_tmp"/wt-sw-* -type f ! -name '*.html' -print0 2>/dev/null | sort -z | xargs -0 cksum
    find . -path ./.git -prune -o -type f -print0 | sort -z | xargs -0 cksum; } 2>&1 | cksum
}
sw_avant="$(sw_instantane)"; sw_index_avant="$(cksum < .git/index)"
rat_page; rat_code=$?
cs_tableau="$(scripts/etat-issues.sh 2>&1)"; cs_code_t=$?; cs_prochaine="$(scripts/etat-issues.sh --prochaine 2>&1)"; scripts/etat-issues.sh --statut "À faire" >/dev/null 2>&1
sw_apres="$(sw_instantane)"
rat_c() { [ "$rat_code" -eq 0 ] && [ -s "$racine_tmp/rat.html" ] && ! grep -qF '<img' "$racine_tmp/rat.html" && ! grep -qF '<script' "$racine_tmp/rat.html" && ! grep -qF '<b>' "$racine_tmp/rat.html" && ! grep -qF '</b>' "$racine_tmp/rat.html" && ! grep -qF '<i>' "$racine_tmp/rat.html" && ! grep -qF "&amp;'" "$racine_tmp/rat.html" || { printf 'code %s\n' "$rat_code"; return 1; }; }; verifier "cs01_aucune balise issue d'un nom de branche n'apparaît brute dans la page" 0 "" rat_c
rat_c() { rat_carte 034-01 | grep_entier -F '<span class="detail">branche : feat/034-01-&lt;img-src=x-onerror=alert(1)&gt; (déduite)</span>'; }; verifier "cs01_branche déduite hostile : échappée dans la mention de la carte" 0 "" rat_c
rat_c() { rat_carte 034-02 | grep_entier -F '<span class="detail">branche ambiguë : feat/034-02-&quot;&gt;&lt;script&gt;alert(1)&lt;script&gt;, fix/034-02-&amp;amp;&#39;</span>'; }; verifier "cs01_branches ambiguës hostiles : échappées, triées par ordre d'octets" 0 "" rat_c
rat_c() { rat_carte 034-03 | grep_entier -F '<span class="marqueur marqueur-empilee">empilée sur feat/034-01-&lt;img-src=x-onerror=alert(1)&gt;</span>'; }; verifier "cs01_empilée sur une branche hostile : échappée dans le marqueur" 0 "" rat_c
rat_c() { sw_autres | grep_entier -F '<li><strong>zz/&lt;i&gt;&quot;q&quot;&amp;</strong> ' && sw_autres | grep_entier -F '<li><strong>feat/034-02-&quot;&gt;&lt;script&gt;alert(1)&lt;script&gt;</strong> ' && sw_autres | grep_entier -F "<li><strong>fix/034-02-&amp;amp;&#39;</strong> " && ! sw_autres | grep_entier -F 'x&amp;y'; }; verifier "cs01_Autres travaux : noms hostiles échappés (branche non retenue, ambiguë), branche déclarée hostile absente" 0 "" rat_c
rat_c() { [ ! -e "$racine_tmp/marque" ] && [ ! -e marque ] && [ -z "$(find "$racine_tmp" -name marque -print -quit)" ]; }; verifier "cs02_noms et identifiants \$(…), ;, backtick, | : le dashboard n'exécute rien (aucun fichier « marque »)" 0 "" rat_c
rat_c() { [ "$cs_code_t" -eq 0 ] && [ ! -e marque ] && [ -z "$(find "$racine_tmp" -name marque -print -quit)" ] && printf '%s\n' "$cs_tableau" | grep_entier -F '| feat/035-01-$(touch${IFS}marque) (déduite) |' && printf '%s\n' "$cs_tableau" | grep_entier -F '| feat/035-02-;touch${IFS}marque (déduite) |' && printf '%s\n' "$cs_tableau" | grep_entier -F '| feat/035-04-|a&&b (déduite) |' && [ "$cs_prochaine" = 034-03 ] || { printf '%s\n' "$cs_tableau" "$cs_prochaine"; return 1; }; }; verifier "cs02_etat-issues.sh : rien n'est exécuté, les noms valides sont affichés comme du texte" 0 "" rat_c
rat_c() { rat_carte 035-01 | grep_entier -F 'branche : feat/035-01-$(touch${IFS}marque) (déduite)' && rat_carte 035-02 | grep_entier -F 'branche : feat/035-02-;touch${IFS}marque (déduite)' && rat_carte 035-03 | grep_entier -F 'branche : feat/035-03-`touch${IFS}marque` (déduite)' && rat_carte 035-04 | grep_entier -F 'branche : feat/035-04-|a&amp;&amp;b (déduite)' && ! rat_carte 'a;b' | grep_entier 'déduite' && [ "$(rat_col 035-01)" = "Fait" ]; }; verifier "cs02_noms valides traités comme du texte dans la page (statut lu sur la branche compris) ; identifiants hostiles sans déduction" 0 "" rat_c
rat_c() { [ "$sw_apres" = "$sw_avant" ] && [ "$(cksum < .git/index)" = "$sw_index_avant" ] && [ -z "$(find .git "$racine_tmp"/wt-sw-* -name '*.lock' -print -quit 2>/dev/null)" ]; }; verifier "cs04_refs, index, arbres de travail et liste des worktrees identiques avant et après (dashboard et etat-issues.sh), aucun verrou" 0 "" rat_c
fi

if section "dashboard.sh : avancement des besoins et alerte de divergence (PRD 003, issue 003-04)" \
  backlog.md factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table \
  scripts/dashboard.sh; then
av_col() { awk -v id="<strong>$1</strong>" '/<section id="besoins"/ { s = 1 } /<section id="issues"/ { s = 0 } s && /<h3/ { c = $0; sub(/<\/h3>.*/, "", c); sub(/.*>/, "", c); sub(/ \([0-9]+\)$/, "", c) } s && /class="carte/ && index($0, id) { print c; exit }' "$racine_tmp/rat.html"; }
av_detail() { rat_carte "$1" | grep_entier -F "<span class=\"detail\">$2</span>"; } # av_detail <besoin> <texte échappé>
av_sans_avancement() { ! rat_carte "$1" | grep_entier 'Fait\|à vérifier'; }

# ca16 : compte par statut effectif
rat_depot
av_backlog "F-05=En cours" "F-06=À faire" "F-07=En revue" "F-08=En cours" "F-09=En cours"
for n in 1 2 3 4; do av_issue "005-0$n" F-05 "Fait"; done
av_issue 005-05 F-05 "À faire"; av_issue 005-06 F-05 "En cours"
av_issue 006-01 F-06 "À faire"; av_issue 006-02 F-06 "À faire"
av_issue 007-01 F-07 "En revue"; av_issue 007-02 F-07 "Fait"; av_issue 007-03 F-07 "Abandonnée"
av_issue 008-01 F-08 "Zeta"; av_issue 008-02 F-08 "Abandonnée"; av_issue 008-03 F-08 "À faire"; av_issue 008-04 F-08 "Zeta"
av_issue 009-01 F-09 "<i>x</i>"
rat_commit
sur_branche feat/005-05-x 005-05 "Fait" ""
rat_page
rat_c() { av_detail F-05 "5/6 Fait · 1 En cours" || { rat_carte F-05; return 1; }; }; verifier "ca16_5 Fait sur 6 dont un Fait seulement sur sa branche, 1 En cours : « 5/6 Fait · 1 En cours »" 0 "" rat_c
rat_c() { av_detail F-06 "0/2 Fait · 2 À faire" || { rat_carte F-06; return 1; }; }; verifier "ca16_2 À faire : « 0/2 Fait · 2 À faire »" 0 "" rat_c
rat_c() { av_detail F-07 "1/3 Fait · 1 En revue · 1 Abandonnée" || { rat_carte F-07; return 1; }; }; verifier "ca16_En revue, Fait et Abandonnée : cycle d'abord, statut hors cycle ensuite" 0 "" rat_c
rat_c() { av_detail F-08 "0/4 Fait · 1 À faire · 2 Zeta · 1 Abandonnée" || { rat_carte F-08; return 1; }; }; verifier "ca16_statuts hors cycle dans l'ordre d'apparition, à zéro omis" 0 "" rat_c
rat_c() { av_detail F-09 "0/1 Fait · 1 &lt;i&gt;x&lt;/i&gt;" && ! rat_carte F-09 | grep_entier -F '<i>'; }; verifier "ca16_statut hostile échappé dans le compte" 0 "" rat_c

# ca17 : besoin sans issue, issue orpheline, identifiants voisins
rat_depot
av_backlog "F-01=Fait" "F-1=En cours" "F-10=À faire" "F-02=En cours"
av_issue 001-01 F-1 "Fait"; av_issue 001-02 F-10 "À faire"; av_issue 001-03 F-10 "À faire"; av_issue 001-04 "" "Fait"; av_issue 001-05 F-99 "Fait"
rat_commit
rat_page; rat_code=$?
rat_c() { av_sans_avancement F-01 && av_sans_avancement F-02; }; verifier "ca17_besoin sans issue : ni compte ni « à vérifier » (même au statut Fait)" 0 "" rat_c
rat_c() { [ "$rat_code" -eq 0 ] && [ ! -s "$racine_tmp/rat.err" ] && [ "$(grep -c '<span class="detail">[0-9]*/[0-9]* Fait' "$racine_tmp/rat.html")" -eq 2 ]; }; verifier "ca17_issue sans besoin ou liée à un besoin absent : page générée, comptée nulle part" 0 "" rat_c
rat_c() { av_detail F-1 "1/1 Fait" && av_detail F-10 "0/2 Fait · 2 À faire"; }; verifier "ca17_F-1 et F-10 : les issues de l'un ne sont pas comptées pour l'autre" 0 "" rat_c

# ca18 : chaque ligne du tableau de divergence
rat_depot
av_backlog "G-01=En cours" "G-02=En cours" "G-03=En revue" "G-04=Fait" "G-05=Fait" "G-06=Spécifié" "G-07=À faire" "G-08=En clarification"
av_issue 011-01 G-01 "Fait"; av_issue 011-02 G-01 "Fait"
av_issue 012-01 G-02 "À faire"; av_issue 013-01 G-03 "À faire"; av_issue 013-02 G-03 "À faire"
av_issue 014-01 G-04 "Fait"; av_issue 014-02 G-04 "À faire"
av_issue 015-01 G-05 "Fait"; av_issue 015-02 G-05 "En cours"; av_issue 015-03 G-05 "Abandonnée"
av_issue 016-01 G-06 "En cours"; av_issue 017-01 G-07 "Fait"; av_issue 018-01 G-08 "En revue"
rat_commit; rat_page
av_motif() { # av_motif <besoin> <statut du backlog> <motif>
  [ "$(av_col "$1")" = "$2" ] && av_detail "$1" "à vérifier : $3" || { av_col "$1"; rat_carte "$1"; return 1; }
}
rat_c() { av_motif G-01 "En cours" "toutes les issues sont Fait"; }; verifier "ca18_En cours avec toutes les issues Fait : « toutes les issues sont Fait »" 0 "" rat_c
rat_c() { av_motif G-02 "En cours" "aucune issue démarrée" && av_motif G-03 "En revue" "aucune issue démarrée"; }; verifier "ca18_En cours ou En revue avec toutes À faire : « aucune issue démarrée »" 0 "" rat_c
rat_c() { av_motif G-04 "Fait" "1 issue non Fait"; }; verifier "ca18_Fait avec 1 issue non Fait : « 1 issue non Fait »" 0 "" rat_c
rat_c() { av_motif G-05 "Fait" "2 issues non Fait"; }; verifier "ca18_Fait avec 2 issues non Fait dont une hors cycle : « 2 issues non Fait »" 0 "" rat_c
rat_c() { av_motif G-06 "Spécifié" "des issues sont déjà démarrées" && av_motif G-07 "À faire" "des issues sont déjà démarrées" && av_motif G-08 "En clarification" "des issues sont déjà démarrées"; }; verifier "ca18_À faire, En clarification ou Spécifié avec une issue démarrée : « des issues sont déjà démarrées »" 0 "" rat_c

# ca19 : pas de divergence
rat_depot
av_backlog "H-01=En cours" "H-02=En revue" "H-03=Fait" "H-04=Spécifié" "H-05=Abandonnée" "H-06=En cours"
av_issue 021-01 H-01 "En cours"; av_issue 022-01 H-02 "Fait"; av_issue 023-01 H-03 "Fait"; av_issue 024-01 H-04 "À faire"
av_issue 025-01 H-05 "À faire"; av_issue 026-01 H-06 "Fait"; av_issue 026-02 H-06 "À faire"
rat_commit; rat_page
rat_c() { local b; for b in H-01 H-02 H-03 H-04 H-05 H-06; do ! rat_carte "$b" | grep_entier 'à vérifier' || { rat_carte "$b"; return 1; }; done; }; verifier "ca19_aucune mention « à vérifier » hors des lignes du tableau (dont En revue tout Fait et statut hors cycle)" 0 "" rat_c
rat_c() { av_detail H-02 "1/1 Fait" && av_detail H-05 "0/1 Fait · 1 À faire"; }; verifier "ca19_le compte reste affiché sans divergence" 0 "" rat_c

# ca20 : backlog.md et issues intacts, seule la sortie est écrite
rat_depot
av_backlog "F-01=Fait" "F-02=En cours"
av_issue 001-01 F-01 "À faire"; av_issue 001-02 F-02 "Fait"
rat_commit
av_empreinte() { find . -path ./.git -prune -o -type f -print | sort | while IFS= read -r f; do cksum "$f"; done; }
avant="$(av_empreinte)"
rat_page; apres_unique="$(av_empreinte)"
mkdir -p "$racine_tmp/shim"
printf '#!/bin/sh\nn=$(cat "%s/shim/n" 2>/dev/null || echo 0); n=$((n + 1)); echo $n > "%s/shim/n"\n[ "$n" -lt 2 ] || kill -TERM $PPID\n' "$racine_tmp" "$racine_tmp" > "$racine_tmp/shim/sleep"; chmod +x "$racine_tmp/shim/sleep"
PATH="$racine_tmp/shim:$PATH" scripts/dashboard.sh --sortie "$racine_tmp/boucle.html" --boucle 1 >/dev/null 2>&1; code_boucle=$?
apres_boucle="$(av_empreinte)"
rat_c() { [ "$avant" = "$apres_unique" ] && [ -n "$avant" ] && grep -q 'backlog.md' <<< "$avant" || { printf '%s\n--\n%s\n' "$avant" "$apres_unique"; return 1; }; }; verifier "ca20_génération unique : backlog.md et issues identiques octet pour octet, aucun autre fichier écrit" 0 "" rat_c
rat_c() { [ "$avant" = "$apres_boucle" ] && [ "$(cat "$racine_tmp/shim/n")" = 2 ] && [ -s "$racine_tmp/boucle.html" ] && grep -q 'à vérifier' "$racine_tmp/boucle.html" || { printf '%s\n--\n%s\n%s\n' "$avant" "$apres_boucle" "$(cat "$racine_tmp/shim/n")"; return 1; }; }; verifier "ca20_boucle arrêtée après deux générations : mêmes empreintes, deux passages, page produite" 0 "" rat_c
rat_c() { [ -z "$(git status --porcelain)" ]; }; verifier "ca20_arbre git propre après les générations" 0 "" rat_c
fi

if section "dashboard.sh et etat-issues.sh : coût en appels Git, non-régression, documentation et version (PRD 003, issue 003-05)" \
  AGENTS.md backlog.md docs/agents/issue-tracker.md docs/issues/201-07-x.md docs/issues/README.md docs/reviews docs/reviews/ docs/reviews/001- \
  docs/reviews/003-01.md factory/CHANGELOG.md factory/README.md factory/UPGRADE.md factory/VERSION factory/assets/pico.classless.min.css \
  factory/scripts/criteres-sans-test.sh factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/fin-issue.sh \
  factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh \
  factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh \
  factory/scripts/statuts.table factory/scripts/tests/golden factory/scripts/verdict-revue.sh factory/scripts/verify-clean.sh \
  factory/templates/AGENTS.md factory/templates/docs/agents/issue-tracker.md factory/templates/docs/issues/README.md scripts/dashboard.sh \
  scripts/etat-issues.sh scripts/verdict-revue.sh; then
# Un `git` de comptage, placé en tête de PATH le temps d'une commande, consigne chaque appel (une ligne) puis lance le vrai git.
cout_shim="$racine_tmp/cout-shim"; cout_log="$racine_tmp/cout.log"; mkdir -p "$cout_shim"
printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s"\nexec "%s" "$@"\n' "$cout_log" "$(command -v git)" > "$cout_shim/git"; chmod +x "$cout_shim/git"
cout_appels() { : > "$cout_log"; PATH="$cout_shim:$PATH" "$@" >/dev/null 2>&1; wc -l < "$cout_log" | tr -d ' '; } # cout_appels <commande...> : nombre d'appels git de la commande
cout_listages() { grep -c 'for-each-ref' "$cout_log"; }                                                       # listages de branches du dernier cout_appels
cout_depot() { # cout_depot <issues> <branches> <A|B> : dépôt jetable ; chaque issue dépend de la précédente ; A : champ branche: rempli (la branche que B déduit, ou une branche sans correspondance), B : champ vide
  local n="$1" m="$2" mode="$3" i id champ dep
  rat_depot
  i=1; while [ "$i" -le "$n" ]; do
    id="$(printf '1%02d-01' "$i")"; champ=""; dep=""
    if [ "$mode" = A ]; then if [ "$i" -le "$m" ]; then champ="feat/$id-x"; else champ="feat/sans-branche-$i"; fi; fi
    [ "$i" -eq 1 ] || dep="$(printf '1%02d-01' $((i - 1)))"
    issue_b "$id" "À faire" "$champ" "$dep"; i=$((i + 1))
  done
  rat_commit
  i=1; while [ "$i" -le "$m" ]; do # les branches des issues portent leur statut (Fait ou En cours), les autres sont des branches de remplissage
    id="$(printf '1%02d-01' "$i")"
    if [ "$i" -le "$n" ]; then sur_branche "feat/$id-x" "$id" "$([ $((i % 2)) -eq 1 ] && echo Fait || echo "En cours")" ""; else git branch "feat/zz-remplissage-$i"; fi
    i=$((i + 1))
  done
}
cout_mesure() { # cout_mesure <A|B> <issues> <branches> : appels et listages du dashboard, de --prochaine et du tableau, dans cout_<A|B>_<…>
  cout_depot "$2" "$3" "$1"
  eval "cout_$1_dashboard=$(cout_appels scripts/dashboard.sh --sortie "$racine_tmp/cout.html") cout_$1_listages_dashboard=$(cout_listages)"
  eval "cout_$1_prochaine=$(cout_appels scripts/etat-issues.sh --prochaine) cout_$1_listages_prochaine=$(cout_listages)"
  eval "cout_$1_tableau=$(cout_appels scripts/etat-issues.sh) cout_$1_listages_tableau=$(cout_listages)"
}
cout_compare() { # cout_compare <commande> : (appels de B) − (appels de A) ≤ 1 ; exactement un listage dans B ; aucun dans A (aucune issue à champ vide)
  local a b la lb
  eval "a=\$cout_A_$1 b=\$cout_B_$1 la=\$cout_A_listages_$1 lb=\$cout_B_listages_$1"
  [ $((b - a)) -le 1 ] && [ "$lb" -eq 1 ] && [ "$la" -eq 0 ] || { printf 'A : %s appels, %s listage(s) ; B : %s appels, %s listage(s)\n' "$a" "$la" "$b" "$lb"; return 1; }
}
for cfg in "3 1" "3 50" "12 1" "12 50"; do
  cout_mesure A ${cfg% *} ${cfg#* }; cout_mesure B ${cfg% *} ${cfg#* }
  printf '  mesure %s issues, %s branches (appels git A -> B) : dashboard %s -> %s, --prochaine %s -> %s, tableau %s -> %s\n' "${cfg% *}" "${cfg#* }" "$cout_A_dashboard" "$cout_B_dashboard" "$cout_A_prochaine" "$cout_B_prochaine" "$cout_A_tableau" "$cout_B_tableau"
  verifier "ca23_${cfg% *} issues, ${cfg#* } branches : dashboard, (appels de B) - (appels de A) <= 1 et un seul listage dans B, aucun dans A" 0 "" cout_compare dashboard
  verifier "ca23_${cfg% *} issues, ${cfg#* } branches : etat-issues.sh --prochaine seul, différence <= 1 et un seul listage dans B" 0 "" cout_compare prochaine
  verifier "ca23_${cfg% *} issues, ${cfg#* } branches : le tableau de etat-issues.sh seul, différence <= 1 et un seul listage dans B" 0 "" cout_compare tableau
done

# ca24 : non-régression. Dépôt où chaque issue a branche: rempli (existante ou non) ou sans correspondance, aucune issue liée à un besoin, aucune dépendance Fait seulement sur sa branche :
# la page (de l'encart « En cours » à la fin, sans date de génération, hash de commit masqué) et les sorties de etat-issues.sh sont celles des scripts de 1.21.0, enregistrées avant PRD 003.
# nr-fonctions-debut
nr_depot() { # nr_depot : le dépôt de non-régression, dates de commit fixes
  garde_ecriture nr_depot || return $?
  export GIT_AUTHOR_DATE="2026-01-02T03:04:05Z" GIT_COMMITTER_DATE="2026-01-02T03:04:05Z"
  rat_depot
  nr_issue() { garde_ecriture nr_issue || return $?; printf -- '---\nid: %s\ntitre: T%s\nstatut: %s\nbranche: %s\ndepend_de: [%s]\n---\n\n## Objectif\nObjectif %s.\n' "$1" "$1" "$2" "$3" "${4:-}" "$1" > "docs/issues/$1-x.md"; }
  nr_issue 201-01 "Fait" ""; nr_issue 201-02 "En cours" "feat/a"; nr_issue 201-03 "À faire" "feat/absente" "201-01"; nr_issue 201-04 "À faire" "" "201-05"
  nr_issue 201-05 "À faire" ""; nr_issue 201-06 "En revue" "feat/b"; nr_issue 201-07 "Fait" "feat/c"
  printf '# Backlog\n## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Décisions |\n|----|--------|----------|--------|-----|-----------|\n| F-01 | Premier | P1 | En cours | | |\n' > backlog.md
  rat_commit
  printf '\nNotes.\n' >> docs/issues/201-07-x.md; GIT_AUTHOR_DATE="2026-01-03T03:04:05Z" GIT_COMMITTER_DATE="2026-01-03T03:04:05Z" gd_ commit -qam "notes" # 201-07 modifiée plus tard : la colonne Fait la place en tête
  sur_branche feat/a 201-02 "Fait" "feat/a"; sur_branche feat/b 201-06 "En revue" "feat/b"; sur_branche feat/c 201-07 "Fait" "feat/c"
  unset GIT_AUTHOR_DATE GIT_COMMITTER_DATE
}
nr_page() { # nr_page [interpréteur] : partie stable de la page, de l'encart « En cours » à la fin
  ${1:-bash} scripts/dashboard.sh --sortie "$racine_tmp/nr.html" >/dev/null 2>&1 && awk '/<section id="en-cours">/ { p = 1 } p { print } /<\/main>/ { exit }' "$racine_tmp/nr.html" | sans_controle | sed -E 's/[0-9a-f]{7,40} du /HASH du /'
}
nr_tableaux() { scripts/etat-issues.sh; echo "code $?"; scripts/etat-issues.sh --prochaine; echo "code $?"; scripts/etat-issues.sh --statut "À faire"; echo "code $?"; }
# nr-fonctions-fin
# Sorties enregistrées avec les scripts de 1.21.0 (avant PRD 003) sur ce dépôt ; l'issue 201-07 est la plus récente de la colonne Fait.
cat > "$racine_tmp/nr-page-attendue.txt" <<'XEOF'
<section id="en-cours">
<h2>En cours</h2>
<ul>
<li><strong>201-06</strong> T201-06 <span class="etiquette statut-enrevue">En revue</span></li>
</ul>
</section>
<section id="besoins">
<h2>Besoins</h2>
<div class="kanban">
<div class="colonne">
<h3 class="statut-afaire">À faire (0)</h3>
<p class="vide">—</p>
</div>
<div class="colonne">
<h3 class="statut-clarification">En clarification (0)</h3>
<p class="vide">—</p>
</div>
<div class="colonne">
<h3 class="statut-specifie">Spécifié (0)</h3>
<p class="vide">—</p>
</div>
<div class="colonne">
<h3 class="statut-encours">En cours (1)</h3>
<div class="carte"><strong>F-01</strong> <span class="titre">Premier</span><span class="detail">P1</span></div>
</div>
<div class="colonne">
<h3 class="statut-enrevue">En revue (0)</h3>
<p class="vide">—</p>
</div>
<div class="colonne">
<h3 class="statut-fait">Fait (0)</h3>
<p class="vide">—</p>
</div>
</div>
</section>
<section id="issues">
<h2>Issues</h2>
<p>Prochaine issue prête : <strong>201-03</strong></p>
<div class="kanban">
<div class="colonne">
<h3 class="statut-afaire">À faire (3)</h3>
<div class="carte prochaine"><strong>201-03</strong> <span class="titre">T201-03</span><span class="marqueur marqueur-prochaine">prochaine</span><span class="detail desc">Objectif 201-03.</span><span class="detail">dépend de : 201-01</span></div>
<div class="carte bloquee"><strong>201-04</strong> <span class="titre">T201-04</span><span class="marqueur marqueur-bloquee">bloquée</span><span class="detail desc">Objectif 201-04.</span><span class="detail">dépend de : 201-05</span></div>
<div class="carte"><strong>201-05</strong> <span class="titre">T201-05</span><span class="detail desc">Objectif 201-05.</span></div>
</div>
<div class="colonne">
<h3 class="statut-encours">En cours (0)</h3>
<p class="vide">—</p>
</div>
<div class="colonne">
<h3 class="statut-enrevue">En revue (1)</h3>
<div class="carte"><strong>201-06</strong> <span class="titre">T201-06</span><span class="detail desc">Objectif 201-06.</span><span class="detail">dernier commit : HASH du 2026-01-02</span></div>
</div>
<div class="colonne">
<h3 class="statut-fait">Fait (3)</h3>
<div class="carte"><strong>201-07</strong> <span class="titre">T201-07</span><span class="detail desc">Objectif 201-07.</span><span class="detail">dernier commit : HASH du 2026-01-02</span></div>
<div class="carte"><strong>201-01</strong> <span class="titre">T201-01</span><span class="detail desc">Objectif 201-01.</span></div>
<div class="carte"><strong>201-02</strong> <span class="titre">T201-02</span><span class="detail desc">Objectif 201-02.</span><span class="detail">dernier commit : HASH du 2026-01-02</span></div>
</div>
</div>
</section>
<section id="autres-travaux">
<h2>Autres travaux</h2>
<p>Aucun autre travail.</p>
</section>
</main>
XEOF
cat > "$racine_tmp/nr-tableaux-attendus.txt" <<'XEOF'
| Id | Titre | Statut | Dépend de | Branche |
|---|---|---|---|---|
| 201-01 | T201-01 | Fait | : |  |
| 201-02 | T201-02 | En cours | : | feat/a |
| 201-03 | T201-03 | À faire | 201-01 | feat/absente |
| 201-04 | T201-04 | À faire | 201-05 |  |
| 201-05 | T201-05 | À faire | : |  |
| 201-06 | T201-06 | En revue | : | feat/b |
| 201-07 | T201-07 | Fait | : | feat/c |
code 0
201-03
code 0
| Id | Titre | Statut | Dépend de | Branche |
|---|---|---|---|---|
| 201-03 | T201-03 | À faire | 201-01 | feat/absente |
| 201-04 | T201-04 | À faire | 201-05 |  |
| 201-05 | T201-05 | À faire | : |  |
code 0
XEOF
nr_depot
nr_page > "$racine_tmp/nr-page.txt"
nr_tableaux > "$racine_tmp/nr-tableaux.txt" 2>&1
nr_page /bin/bash > "$racine_tmp/nr-page-bash32.txt"
verifier "ca24_la page (hors date, durées et hash de commit) est celle de 1.21.0 : branches remplies ou sans correspondance, aucun besoin lié" 0 "" diff "$racine_tmp/nr-page-attendue.txt" "$racine_tmp/nr-page.txt"
verifier "ca24_etat-issues.sh : tableau, --prochaine, --statut et codes de sortie identiques à 1.21.0" 0 "" diff "$racine_tmp/nr-tableaux-attendus.txt" "$racine_tmp/nr-tableaux.txt"
verifier "ca24_la page est la même sous /bin/bash (3.2 sur macOS : pas de mapfile, tri de la colonne Fait compris)" 0 "" diff "$racine_tmp/nr-page-attendue.txt" "$racine_tmp/nr-page-bash32.txt"

# ca25 : les cas de CA-01 à CA-24 et CS-01 à CS-06 de PRD 003 figurent dans cette suite (section ci-dessus), nom contenant l'identifiant ; dépôts jetables et environnement Git isolé.
suite_prd003="$(suite_sections_precedentes <(lire_suite_depot "$depot") "dashboard.sh et etat-issues.sh : rattachement d'une issue à sa branche par convention (PRD 003)")"
for n in 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24; do
  verifier "ca25_le cas ca${n}_ de PRD 003 figure dans run.sh" 0 "" contient_motif "$suite_prd003" "^[^#]*[\"']ca${n}_"
done
for n in 01 02 03 04 05 06; do
  verifier "ca25_le cas cs${n}_ de PRD 003 figure dans run.sh" 0 "" contient_motif "$suite_prd003" "^[^#]*[\"']cs${n}_"
done
entete_suite="$(lire_suite_depot "$depot" | head -n 60)"
for v in GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM HOME; do
  verifier "ca25_$v isolé en tête de run.sh (aucune configuration ni dépôt de l'utilisateur lu)" 0 "" contient_motif "$entete_suite" "^export (.* )?$v="
done
verifier "ca25_les dépôts de test sont créés sous le dossier temporaire de la suite" 0 "" contient_motif "$entete_suite" 'racine_tmp="\$\(mktemp -d'

# ca26 : documentation (RG-24), chaque motif est cherché dans le passage concerné, jamais dans le fichier entier.
doc_passage() { lire_depot "$depot" "$1" | awk "$2"; } # doc_passage <fichier> <programme awk>
doc_motifs() { # doc_motifs <fichier> <programme awk> <motif littéral...> : le passage existe et contient chaque motif
  local f="$1" doc motif; doc="$(doc_passage "$1" "$2")"; shift 2
  verifier "ca26_$f : le passage existe" 0 "" test -n "$doc"
  for motif in "$@"; do verifier "ca26_$f décrit « $motif »" 0 "" contient "$doc" "$motif"; done
}
passage_entete_script='/^set -uo pipefail/ { exit } { print }'
motifs_dashboard=("par convention" "quelconque" "suivi d'un tiret" "prioritaire" "ambig" "empilée sur" "avancement" "à vérifier" "--boucle" "recharge le code à chaque tour")
doc_motifs factory/scripts/dashboard.sh "$passage_entete_script" "${motifs_dashboard[@]}"
doc_motifs factory/scripts/etat-issues.sh "$passage_entete_script" "par convention" "ambig" "sur leur branche"
doc_motifs factory/README.md '/^\| `scripts\/dashboard\.sh` \|/' "${motifs_dashboard[@]}"
doc_motifs factory/README.md '/^\| `scripts\/dashboard\.sh \[--sortie/' "par convention" "empilée sur" "avancement" "recharge le code à chaque tour"
doc_motifs factory/README.md '/^\| `scripts\/etat-issues\.sh` \|/' "sur leur branche" "par convention"
for f in AGENTS.md factory/templates/AGENTS.md; do doc_motifs "$f" '/^- `scripts\/dashboard\.sh/' "par convention" "recharge le code à chaque tour"; done
for f in docs/issues/README.md factory/templates/docs/issues/README.md; do doc_motifs "$f" '/^## État/ { p = 1 } p' "par convention" "sur leur branche"; done
for f in docs/agents/issue-tracker.md factory/templates/docs/agents/issue-tracker.md; do doc_motifs "$f" '/ready-for-agent/' "sur leur branche"; done
for f in factory/README.md docs/issues/README.md factory/templates/docs/issues/README.md; do # l'ancienne règle (dépendance Fait seulement dans le dossier courant) n'est plus décrite
  verifier "ca26_$f ne décrit plus l'ancienne règle de dépendance" 1 "" contient_motif "$(lire_depot "$depot" "$f")" 'dépendances sont `Fait`, et pas déjà|dépendances `Fait`, pas déjà commencée|dépendance pas `Fait` dans le dossier courant'
done
verifier "ca26_docs/issues/README.md et son modèle disent la même chose de l'état" 0 "" test "$(doc_passage docs/issues/README.md '/^## État/ { p = 1 } p')" = "$(doc_passage factory/templates/docs/issues/README.md '/^## État/ { p = 1 } p')"

# ca27 : version suivante libre, CHANGELOG (changement et migration), README et guide de mise à jour.
version="$(lire_depot "$depot" factory/VERSION | head -n1)"
changelog="$(lire_depot "$depot" factory/CHANGELOG.md)"
entree="$(awk '/^## /{n++} n==1' <<<"$changelog")"
entree_f08="$(awk '/^## /{p = ($0 == "## 1.22.0")} p' <<<"$changelog")" # l'entrée 1.22.0 (F-08), quelle que soit la version courante
# version_a_sa_place <version> <texte> : dans les titres de version du texte (« ## x.y.z » du CHANGELOG, « ## … (x.y.z) » d'UPGRADE, le plus récent en tête), la version
# figure, n'est précédée que de versions plus récentes et n'est suivie que de plus anciennes ; une version publiée ensuite (1.27.0 en tête) ne la rend pas fausse.
etiquettes_fautives() { # etiquettes_fautives <dépôt> <version> : étiquettes vX.Y.Z supérieures à la version (une étiquette égale est admise)
  local e; for e in $(git -C "$1" tag --list 'v[0-9]*.[0-9]*.[0-9]*'); do plus_grande "${e#v}" "$2" && echo "$e"; done
}
verifier "ca27_factory/VERSION est une version x.y.z" 0 "" contient_motif "$version" '^[0-9]+\.[0-9]+\.[0-9]+$'
verifier "ca27_le CHANGELOG commence par l'entrée de la version courante" 0 "" contient_motif "$(head -n1 <<<"$entree")" "^## ${version//./\\.}$"
# Supérieure à toute version déjà livrée : aux autres entrées titrées du CHANGELOG (présent aussi en copie propre) ...
for titre in $(awk '/^## /{n++; if (n > 1) print $2}' <<<"$changelog"); do
  verifier "ca27_la version est supérieure à l'entrée $titre du CHANGELOG" 0 "" plus_grande "$version" "$titre"
done
# ... et aux étiquettes Git quand le dépôt en a (égalité admise : l'utilisateur étiquette la version livrée). Le garde-fou est éprouvé sur un dépôt jetable.
etiq="$racine_tmp/etiquettes"; mkdir -p "$etiq"; git -C "$etiq" init -q -b develop .; git -C "$etiq" -c user.name=t -c user.email=t@t commit -q --allow-empty -m x
git -C "$etiq" tag "v$version"
verifier "ca27_une étiquette égale à la version n'est pas une faute (la suite reste verte après v$version)" 0 "" test -z "$(etiquettes_fautives "$etiq" "$version")"
git -C "$etiq" tag v99.0.0
verifier "ca27_une étiquette supérieure à la version est une faute" 0 "" test "$(etiquettes_fautives "$etiq" "$version")" = "v99.0.0"
if depot_git "$depot" && [ -n "$(git -C "$depot" tag --list 'v[0-9]*.[0-9]*.[0-9]*')" ]; then
  verifier "ca27_la version n'est inférieure à aucune étiquette de ce dépôt" 0 "" test -z "$(etiquettes_fautives "$depot" "$version")"
else
  ok "ca27_aucune étiquette lisible (copie propre ou clone sans étiquettes) : comparaison aux étiquettes non faite, celle au CHANGELOG fait foi"
fi
for motif in 'rattach' 'par convention' 'empilée sur' 'avancement' 'à vérifier' '--boucle' 'Migration : remplacer `factory/`' 'sans action'; do
  verifier "ca27_entrée 1.22.0 du CHANGELOG : « $motif »" 0 "" contient "$entree_f08" "$motif"
done
verifier "ca27_factory/README.md mentionne la nouveauté (1.22.0)" 0 "" contient "$(lire_depot "$depot" factory/README.md)" "(1.22.0)"
verifier "ca27_factory/UPGRADE.md décrit la migration sans action de 1.22.0" 0 "" contient "$(lire_depot "$depot" factory/UPGRADE.md | awk -v v="(1.22.0)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p')" "sans action"

# F-01 (PRD 001, issue 001-06) : CA-17 non-régression de fin-issue.sh, du dashboard, de etat-issues.sh et des revues existantes ; CA-18 version 1.23.0 (D-27) et documents.
# CA-17 s'entend ainsi (D-27 : 1.22.0 est F-08, qui a modifié dashboard.sh et etat-issues.sh) : aucun commit de F-01 (sujet citant 001-01 à 001-06), depuis la base de F-01
# (le commit qui a créé les issues de F-01), ne modifie ces trois scripts, leurs fichiers de référence (tests/golden), les lignes de run.sh qui les nomment, ni une revue de docs/reviews créée avant F-01.
# Limites : (1) verify-clean.sh et fin-issue.sh exécutent la suite dans une copie sans .git : ce bloc ne tourne que dans un run.sh direct dans le dépôt Git (sinon un ok explicite le dit) ;
# (2) l'attribution d'un commit à F-01 repose sur son sujet (001-01 à 001-06) : un commit de F-01 sans cette mention échappe au contrôle ; (3) les lignes retirées de ca17_ (ce bloc) sont exclues de la deuxième comparaison.
base_f01="935e0ed~1"
commits_f01() { git -C "$depot" log --no-merges --format=%H -E --grep='001-0[1-6]' "$base_f01..HEAD"; }
f01_fichiers() { local c; for c in $(commits_f01); do git -C "$depot" show --no-renames --name-only --format= "$c" -- "$@"; done; } # fichiers touchés par F-01 sous <chemins>
f01_modifie() { # revues présentes à la base de F-01 (D-30 : « existantes avant F-01 »), hors 001-* (celles de F-01), modifiées ou supprimées par un commit de F-01
  local c f; for c in $(commits_f01); do git -C "$depot" show --no-renames --diff-filter=MD --name-only --format= "$c" -- 'docs/reviews/[0-9]*.md'; done | grep -v '^docs/reviews/001-' | sort -u |
    while read -r f; do git -C "$depot" cat-file -e "$base_f01:$f" 2>/dev/null && echo "$f"; done
}
f01_lignes_retirees() { local c; for c in $(commits_f01); do git -C "$depot" show -U0 --format= "$c" -- factory/scripts/tests/run.sh | grep '^-[^-]'; done; } # lignes de run.sh retirées par F-01
if depot_git "$depot" && git -C "$depot" cat-file -e "$base_f01^{commit}" 2>/dev/null && [ -n "$(commits_f01)" ]; then
  verifier "ca17_l'historique de F-01 est lisible (au moins un commit de F-01 trouvé)" 0 "" test -n "$(commits_f01)"
  verifier "ca17_aucun commit de F-01 ne touche fin-issue.sh, dashboard.sh, etat-issues.sh ni tests/golden (comparaison vide)" 0 "" test -z "$(f01_fichiers factory/scripts/fin-issue.sh factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/tests/golden)"
  verifier "ca17_aucun commit de F-01 ne retire de ligne de run.sh qui nomme fin-issue, dashboard ou etat-issues" 0 "" test -z "$(f01_lignes_retirees | grep -v 'ca17_' | grep -E 'fin-issue|dashboard|etat-issues')"
  verifier "ca17_aucune revue de docs/reviews créée avant F-01 n'est modifiée par F-01 (comparaison vide)" 0 "" test -z "$(f01_modifie)"
  # Le contrôle voit une violation : sur un dépôt jetable, un commit de F-01 qui modifie dashboard.sh et une revue antérieure est détecté.
  ca17_j="$racine_tmp/ca17"; mkdir -p "$ca17_j/factory/scripts" "$ca17_j/docs/reviews"; git -C "$ca17_j" init -q -b develop .
  printf 'a\n' > "$ca17_j/factory/scripts/dashboard.sh"; printf 'a\n' > "$ca17_j/docs/reviews/003-01.md"
  git -C "$ca17_j" add -A; git -C "$ca17_j" -c user.name=t -c user.email=t@t commit -q -m "base"
  printf 'a\n' > "$ca17_j/docs/reviews/003-05.md" # revue créée pendant F-01 (absente de la base)
  git -C "$ca17_j" add -A; git -C "$ca17_j" -c user.name=t -c user.email=t@t commit -q -m "docs: revue 003-05"
  printf 'b\n' > "$ca17_j/factory/scripts/dashboard.sh"; printf 'b\n' > "$ca17_j/docs/reviews/003-01.md"; printf 'b\n' > "$ca17_j/docs/reviews/003-05.md"
  git -C "$ca17_j" add -A; git -C "$ca17_j" -c user.name=t -c user.email=t@t commit -q -m "fix: 001-02 touche tout"
  ca17_d() { depot="$ca17_j"; base_f01="HEAD~2"; echo "$(f01_fichiers factory/scripts/dashboard.sh)|$(f01_modifie)"; }
  verifier "ca17_le contrôle détecte un commit de F-01 qui modifie dashboard.sh et une revue antérieure, mais pas une revue créée pendant F-01 puis reformatée" 0 "" test "$(ca17_d)" = "factory/scripts/dashboard.sh|docs/reviews/003-01.md"
else
  ok "ca17_historique Git de F-01 absent (copie propre ou clone partiel) : comparaison des commits non faite"
fi
verifier "ca17_fin-issue.sh, dashboard.sh et etat-issues.sh existent dans le dépôt" 0 "" test -n "$(lire_depot "$depot" factory/scripts/fin-issue.sh)$(lire_depot "$depot" factory/scripts/dashboard.sh)$(lire_depot "$depot" factory/scripts/etat-issues.sh)"

# CA-18 : version 1.23.0, entrée en tête du CHANGELOG (changement et migration), guide d'utilisation (script, ligne de verdict, carte, liste d'escalade, règle d'arrêt), guide de mise à jour.
v_f01="1.23.0"
cl_f01="$(lire_depot "$depot" factory/CHANGELOG.md | awk -v t="## $v_f01" '/^## /{p = ($0 == t)} p')"
rd_f01="$(lire_depot "$depot" factory/README.md)"
verifier "ca18_factory/VERSION est $v_f01 ou une version plus récente (ca35 de PRD 004 fixe la courante)" 0 "" plus_recente_ou_egale "$(lire_depot "$depot" factory/VERSION | head -n1)" "$v_f01"
verifier "ca18_le CHANGELOG a une entrée $v_f01" 0 "" contient_motif "$(head -n1 <<<"$cl_f01")" '^## 1\.23\.0$'
verifier "ca18_l'entrée $v_f01 figure une seule fois au CHANGELOG (plus la première depuis 1.24.0 : voir ca35)" 0 "" test "$(lire_depot "$depot" factory/CHANGELOG.md | grep -c -x "## $v_f01")" = 1
for motif in 'scripts/verdict-revue.sh' 'VERDICT:' 'APPROUVÉ' 'CHANGEMENTS DEMANDÉS' 'INCONNU' 'Codes : 0 valeur valide, 1 `INCONNU`' '64 usage' '200 octets' '1 Mio' 'relance' 'MAX_ITERATIONS_REVUE' 'Pour l'"'"'humain' 'courriel' 'BLOQUANT' 'escalade' 'secrets et identifiants' 'écart avec le PRD' 'tous les rôles' 'AGENTS.md' 'Migration : remplacer `factory/`' 'sans action'; do
  verifier "ca18_entrée $v_f01 du CHANGELOG : « $motif »" 0 "" contient "$cl_f01" "$motif"
done
for motif in 'scripts/verdict-revue.sh' 'VERDICT: APPROUVÉ' 'INCONNU' "## Pour l'humain" '**Décision à prendre**' '**Fichiers à lire**' '**Vérification suggérée**' "## Sujets à remonter à l'utilisateur" 'secrets et identifiants' 'authentification et autorisation' 'dépendance et licence' 'déploiement et CI' "contrat d'un service externe" 'écart avec le PRD' "($v_f01)"; do
  verifier "ca18_factory/README.md : « $motif »" 0 "" contient "$rd_f01" "$motif"
done
# La règle d'arrêt est décrite avec la carte aux deux endroits du guide (étape 4 de la livraison, tableau des situations) : les lignes qui citent la limite de revues et notifier.sh citent la carte.
verifier "ca18_factory/README.md : la règle d'arrêt (étape 4 de la livraison) cite la carte « pour l'humain »" 0 "" test "$(grep -F 'au-delà, s'"'"'arrête' <<<"$rd_f01" | grep -cF "pour l'humain")" = 1
verifier "ca18_factory/README.md : la ligne du tableau des situations (arrêt après les revues) cite la carte « pour l'humain »" 0 "" test "$(grep -F '| **`MAX_ITERATIONS_REVUE` itérations de revue' <<<"$rd_f01" | grep -cF "pour l'humain")" = 1
verifier "ca18_factory/README.md : la ligne de notifier.sh cite la carte" 0 "" test "$(grep -F '| `scripts/notifier.sh`' <<<"$rd_f01" | grep -cF "pour l'humain")" = 1
verifier "ca18_factory/UPGRADE.md : section $v_f01 de migration sans action" 0 "" contient "$(lire_depot "$depot" factory/UPGRADE.md | awk -v v="($v_f01)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p')" "sans action"
verifier "ca18_factory/UPGRADE.md : la section $v_f01 dit d'ajouter la liste d'escalade aux AGENTS.md des projets" 0 "" contient "$(lire_depot "$depot" factory/UPGRADE.md | awk -v v="($v_f01)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p')" "Sujets à remonter à l'utilisateur"
fi

if section "dashboard.sh : section « Contrôle des statuts » (PRD 004, issue 004-05)" \
  backlog.md docs/issues/004-81-x.md docs/issues/004-82-x.md docs/issues/004-83-x.md docs/prd/absent.md docs/prd/p.md docs/reviews/ \
  factory/assets/pico.classless.min.css factory/prompts/briefs/reviewer.md factory/scripts/dashboard.sh factory/scripts/etat-issues.sh \
  factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh \
  factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh \
  factory/scripts/statuts.table scripts/dashboard.sh scripts/statuts.sh; then
d5_page() { # d5_page [fichier] : génère le dashboard du projet courant dans $racine_tmp/d5.html (ou le fichier donné) ; code du dashboard dans $d5_code
  scripts/dashboard.sh --sortie "${1:-$racine_tmp/d5.html}" > "$racine_tmp/d5.out" 2> "$racine_tmp/d5.err"; d5_code=$?
}
d5_egal() { # d5_egal <fichier attendu> <fichier obtenu> : le dashboard a réussi (code 0) et les deux fichiers sont identiques
  [ "$d5_code" = 0 ] || { echo "code $d5_code"; return 1; }; diff "$1" "$2"
}
ro_riche; d5_page
cat > "$racine_tmp/d5.attendu" <<'TXT'
Contrôle des statuts
STATUTS : 5 erreur(s), 4 avis
ERREUR E05 besoin F-03 : statut inconnu « Zut » (attendus : À faire, En clarification, Spécifié, En cours, En revue, Fait, Abandonnée)
ERREUR E06 besoin F-04 : statut Spécifié sans PRD valide (fichier absent : docs/prd/absent.md)
ERREUR E10 issue 004-74 : statut inconnu « Bof » (attendus : À faire, En cours, En revue, Fait, Abandonnée)
ERREUR E12 issue 004-75 : besoin « F-99 » inconnu du backlog
ERREUR E13 issue 004-76 : statut Abandonnée sans raison dans les Notes
AVIS A08 issue 004-73 : En revue sans branche retenue
AVIS A17 issue 004-73 : En revue sans champ branche renseigné
AVIS A14 issue 004-76 : PRD docs/prd/p.md non listé dans le backlog pour le besoin F-04
AVIS A01 issue 004-77 : Fait sans champ revue renseigné
TXT
d5_section "$racine_tmp/d5.html" > "$racine_tmp/d5.section"
verifier "ca31_dashboard : dépôt à erreurs et avis : la section « Contrôle des statuts » donne le récapitulatif puis chaque constat, code et texte exacts de RG-23, erreurs avant avis (code $d5_code)" 0 "" d5_egal "$racine_tmp/d5.attendu" "$racine_tmp/d5.section"
verifier "ca31_dashboard : une seule section de contrôle dans la page" 0 "" test "$(grep -c '<section id="controle-statuts"' "$racine_tmp/d5.html")" = 1
st_depot; printf '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |\n' | st_backlog; bs_depot; printf '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |\n' | st_backlog; bs_issue 004-71 "En cours" F-01 feat/nf; d5_page
printf 'Contrôle des statuts\nSTATUTS : 0 erreur(s), 0 avis\nAucune incohérence.\n' > "$racine_tmp/d5.attendu"
d5_section "$racine_tmp/d5.html" > "$racine_tmp/d5.section"
verifier "ca31_dashboard : dépôt cohérent : le récapitulatif et « Aucune incohérence. », sans liste" 0 "" d5_egal "$racine_tmp/d5.attendu" "$racine_tmp/d5.section"
d5_a_constat() { d5_corps "$1" | grep -q 'constat-'; } # d5_a_constat <page> : le corps de la page (hors feuille de style, qui nomme les classes) porte une liste de constats
verifier "ca31_dashboard : dépôt cohérent : aucune liste de constats dans la section" 1 "" d5_a_constat "$racine_tmp/d5.html"
# Contrôle qui ne peut pas s'exécuter : « Contrôle indisponible », sans chemin ni détail brut (script absent, code 64, sortie sans récapitulatif, plantage, non exécutable).
d5_indispo() { # d5_indispo <description du cas> : la page porte « Contrôle indisponible » seul, sans le chemin du projet, le nom du script ni le texte brut ; le dashboard réussit
  local desc="$1"
  d5_page
  printf 'Contrôle des statuts\nContrôle indisponible\n' > "$racine_tmp/d5.attendu"; d5_section "$racine_tmp/d5.html" > "$racine_tmp/d5.section"
  verifier "ca31_dashboard : $desc : « Contrôle indisponible » seul (code $d5_code)" 0 "" d5_egal "$racine_tmp/d5.attendu" "$racine_tmp/d5.section"
  verifier "ca31_dashboard : $desc : ni chemin, ni nom de script, ni détail brut dans la page" 1 "" grep -E -e "$PWD|statuts\.sh|SECRET-BRUT|Traceback" "$racine_tmp/d5.html" "$racine_tmp/d5.out" "$racine_tmp/d5.err"
}
rm -f factory/scripts/statuts.sh; d5_indispo "script absent"
printf '#!/usr/bin/env bash\necho "Traceback SECRET-BRUT %s" >&2; echo "ERREUR E99 x : y"; exit 64\n' "$PWD" > factory/scripts/statuts.sh; chmod +x factory/scripts/statuts.sh; d5_indispo "script qui rend 64 et une ligne sans récapitulatif"
printf '#!/usr/bin/env bash\necho "SECRET-BRUT %s"; exit 2\n' "$PWD" > factory/scripts/statuts.sh; d5_indispo "script qui plante (code 2, texte brut)"
printf '#!/usr/bin/env bash\necho "STATUTS : 0 erreur(s), 0 avis"\n' > factory/scripts/statuts.sh; chmod -x factory/scripts/statuts.sh; d5_indispo "script non exécutable"
printf '#!/usr/bin/env bash\necho "AVIS A01 issue x : y"\necho "STATUTS : 0 erreur(s), 1 avis"\necho "SECRET-BRUT"\n' > factory/scripts/statuts.sh; chmod +x factory/scripts/statuts.sh; d5_indispo "récapitulatif qui n'est pas la dernière ligne"

# ca32 : le dashboard reste à 0 (ou 64 pour un mauvais usage) quelles que soient les erreurs du contrôle ; cartes, colonnes et ordre ne changent pas.
ro_riche; d5_page "$racine_tmp/d5.avec.html"; d5_c1=$d5_code
verifier "ca32_dashboard : dépôt à 5 erreurs de contrôle : le dashboard rend 0 (statuts.sh rend 1 sur le même dépôt)" 0 "" test "$d5_c1|$(scripts/statuts.sh > /dev/null 2>&1; echo $?)|$(grep -c '^<li class="constat-erreur">' "$racine_tmp/d5.avec.html")" = "0|1|5"
verifier "ca32_dashboard : mauvais usage avec des erreurs de contrôle : toujours 64" 64 "Usage" scripts/dashboard.sh --attente abc
verifier "ca32_dashboard : thème invalide avec des erreurs de contrôle : toujours 64" 64 "DASHBOARD_THEME invalide" scripts/dashboard.sh --theme violet
mv factory/scripts/statuts.sh "$racine_tmp/statuts.sh.ecarte"; d5_page "$racine_tmp/d5.sans.html"; d5_c2=$d5_code; mv "$racine_tmp/statuts.sh.ecarte" factory/scripts/statuts.sh
d5_hors_section "$racine_tmp/d5.avec.html" > "$racine_tmp/d5.avec.hors"; d5_hors_section "$racine_tmp/d5.sans.html" > "$racine_tmp/d5.sans.hors"
d5_memes_cartes() { [ "$d5_c1|$d5_c2" = "0|0" ] && [ "$(grep -c '<div class="carte' "$racine_tmp/d5.avec.hors")" -ge 6 ] && cmp "$racine_tmp/d5.avec.hors" "$racine_tmp/d5.sans.hors"; }
verifier "ca32_dashboard : cartes, colonnes et ordre identiques que le contrôle trouve 8 constats ou soit indisponible (hors section ; codes $d5_c1 et $d5_c2)" 0 "" d5_memes_cartes

# cs05 : valeurs hostiles dans les statuts, identifiants, cellules PRD, chemins de revue et noms de branche : rien n'est écrit brut dans la page.
d5_hostile() { # d5_hostile : projet courant = dépôt jetable dont chaque champ lu porte une valeur hostile
  garde_git d5_hostile || return $?
  local img='<img src=x onerror=alert(1)>' scr='"><script>alert(1)</script>' amp="&amp;'" br
  br="feat/$scr$amp"
  bs_depot
  printf '%s\n' "| $img | $scr | P1 | $amp | \`$img\` | $scr |" "| F-02 | B | P1 | $scr | \`$amp\` | $img |" "| F-03 | B | P1 | En cours | \`docs/prd/p.md\` | $amp |" | st_backlog
  git branch "$br"; git worktree add -q "$racine_tmp/wt-hostile-$$" "$br" > /dev/null 2>&1
  printf -- '---\nid: %s\ntitre: %s\nbesoin: %s\nprd: %s\nstatut: %s\ndepend_de: [%s, %s]\ncriteres: [CA-01]\nbranche: %s\ncommits: [%s]\nrevue: %s\n---\n\n## Objectif\n%s\n\n## Notes\n%s\n' \
    "$img" "$scr" "$amp" "$scr" "$amp" "$scr" "$img" "$br" "$amp" "$img" "$img" "$scr" > docs/issues/004-81-x.md
  printf -- '---\nid: 004-82\ntitre: %s\nbesoin: F-03\nprd: %s\nstatut: En revue\ndepend_de: []\ncriteres: [CA-01]\nbranche: %s\ncommits: []\nrevue: docs/reviews/%s.md\n---\n' "$amp" "$img" "$br" "$img" > docs/issues/004-82-x.md
  printf -- '---\nid: 004-83\ntitre: T\nbesoin: F-03\nprd: docs/prd/p.md\nstatut: Fait\ndepend_de: []\ncriteres: [CA-01]\nbranche:\ncommits: [%s]\nrevue: %s\n---\n\n## Notes\n%s\n' "$scr" "$scr" "$amp" > docs/issues/004-83-x.md
}
d5_hostile; d5_page "$racine_tmp/d5.hostile.html"; d5_c3=$d5_code
verifier "cs05_dashboard : valeurs hostiles dans statuts, identifiants, PRD, revues et branches : le dashboard réussit (code $d5_c3) et la section de contrôle liste bien les valeurs (le cas est réel)" 0 "" test "$d5_c3|$(d5_section "$racine_tmp/d5.hostile.html" | grep -c -F -e '&lt;img src=x onerror=alert(1)&gt;')" = "0|4"
verifier "cs05_dashboard : aucune balise <img> ni <script> ni valeur brute (&amp;', alert(1)>) dans la page" 0 "" test "$(d5_brut "$racine_tmp/d5.hostile.html")" = 0
verifier "cs05_dashboard : les seules balises du corps sont celles de la page (aucune balise issue d'une valeur)" 0 "" test "$(d5_corps "$racine_tmp/d5.hostile.html" | grep -o '<[a-zA-Z][a-zA-Z0-9]*' | sort -u | tr '\n' ' ')" = "<body <div <h1 <h2 <h3 <li <main <p <section <span <strong <ul "
verifier "cs05_dashboard : les seuls attributs du corps sont class et id (aucun attribut issu d'une valeur)" 0 "" test "$(d5_corps "$racine_tmp/d5.hostile.html" | grep -o '<[^>]*>' | grep -o ' [a-zA-Z-]*="' | sort -u | tr '\n' ' ')" = ' class="  id=" '
d5_echappees() { # les cinq caractères sont écrits en entités partout où une valeur est écrite : cartes, section de contrôle et encart des autres travaux
  local p="$racine_tmp/d5.hostile.html"
  [ "$(d5_corps "$p" | grep -c -F -e '&lt;img src=x onerror=alert(1)&gt;')" -ge 5 ] && [ "$(d5_corps "$p" | grep -c -F -e '&quot;&gt;&lt;script&gt;alert(1)&lt;/script&gt;')" -ge 3 ] \
    && [ "$(d5_corps "$p" | grep -c -F -e '&amp;amp;&#39;')" -ge 3 ] && d5_corps "$p" | grep_entier -F -e 'feat/&quot;&gt;&lt;script&gt;alert(1)&lt;/script&gt;&amp;amp;&#39;'
}
verifier "cs05_dashboard : les valeurs hostiles sont écrites avec &amp; &lt; &gt; &quot; &#39; (cartes, section de contrôle, branches)" 0 "" d5_echappees

# cs06 : une génération puis --boucle (arrêtée après deux générations) n'écrivent que la sortie : backlog.md, issues, refs, index et worktrees identiques octet pour octet.
ro_riche; mkdir -p "$racine_tmp/cs06"; rm -f "$racine_tmp/cs06"/*
d5_comptes() { ls "$racine_tmp/cs06" | tr '\n' ' '; }
ro_instantane "$racine_tmp/cs06.avant"
scripts/dashboard.sh --sortie "$racine_tmp/cs06/d.html" > /dev/null 2>&1; d5_u=$?
ro_instantane "$racine_tmp/cs06.apres1"
mkdir -p "$racine_tmp/cs06-shim"; printf '#!/bin/sh\nn=$(cat "%s/cs06-shim/n" 2>/dev/null || echo 0); n=$((n + 1)); echo $n > "%s/cs06-shim/n"\n[ "$n" -lt 2 ] || kill -TERM $PPID\n' "$racine_tmp" "$racine_tmp" > "$racine_tmp/cs06-shim/sleep"; chmod +x "$racine_tmp/cs06-shim/sleep"; rm -f "$racine_tmp/cs06-shim/n"
PATH="$racine_tmp/cs06-shim:$PATH" scripts/dashboard.sh --sortie "$racine_tmp/cs06/d.html" --boucle 1 > /dev/null 2>&1; d5_b=$?
ro_instantane "$racine_tmp/cs06.apres2"
d5_inchange() { # d5_inchange <état attendu « codes|nombre d'erreurs|sorties »> <état obtenu> <instantané après> : le même état et le même instantané qu'avant
  [ "$1" = "$2" ] || { echo "état $2 (attendu $1)"; return 1; }; cmp "$racine_tmp/cs06.avant" "$3"
}
verifier "cs06_dashboard : une génération avec le contrôle (dépôt à erreurs, code $d5_u) : backlog.md, issues, refs, index et worktrees identiques, seule la sortie est écrite ($(d5_comptes))" 0 "" d5_inchange "0|5|d.html " "$d5_u|$(d5_corps "$racine_tmp/cs06/d.html" | grep -c constat-erreur)|$(d5_comptes)" "$racine_tmp/cs06.apres1"
verifier "cs06_dashboard : --boucle arrêtée après deux générations (sleep n° $(cat "$racine_tmp/cs06-shim/n" 2>/dev/null), code $d5_b) : arbre identique, seule la sortie est écrite" 0 "" d5_inchange "2|143|d.html " "$(cat "$racine_tmp/cs06-shim/n" 2>/dev/null)|$d5_b|$(d5_comptes)" "$racine_tmp/cs06.apres2"

# ca29 (004-05) : le contrôle s'exécute exactement une fois par génération, y compris en --boucle (un appel par génération), statuts.sh de comptage dans le projet jetable.
d5_compteur() { # d5_compteur : installe un statuts.sh de comptage (une ligne par exécution dans $racine_tmp/d5.appels) qui rend un contrôle cohérent
  rm -f factory/scripts/statuts.sh; printf '#!/usr/bin/env bash\necho x >> "%s/d5.appels"\necho "STATUTS : 0 erreur(s), 0 avis"\n' "$racine_tmp" > factory/scripts/statuts.sh; chmod +x factory/scripts/statuts.sh; : > "$racine_tmp/d5.appels"
}
bs_depot; printf '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |\n' | st_backlog; bs_issue 004-71 "En cours" F-01 feat/b none
mkdir -p "$racine_tmp/d5-dash"; d5_compteur
scripts/dashboard.sh --sortie "$racine_tmp/d5-dash/d.html" > /dev/null 2>&1; d5_c=$?
verifier "ca29_cout : une génération du dashboard exécute le contrôle exactement une fois (code $d5_c)" 0 "" test "$d5_c|$(wc -l < "$racine_tmp/d5.appels" | tr -d ' ')" = "0|1"
d5_compteur; rm -f "$racine_tmp/cs06-shim/n"
PATH="$racine_tmp/cs06-shim:$PATH" scripts/dashboard.sh --sortie "$racine_tmp/d5-dash/d.html" --boucle 1 > /dev/null 2>&1; d5_c=$?
verifier "ca29_cout : --boucle arrêtée après deux générations : le contrôle s'exécute exactement deux fois, une par génération (code $d5_c)" 0 "" test "$d5_c|$(wc -l < "$racine_tmp/d5.appels" | tr -d ' ')" = "143|2"

# Interpréteur de macOS (bash 3.2, awk BSD) : même section, mêmes échappements.
for ro_sh in $ro_shells; do
  [ "$ro_sh" = b32 ] || continue
  ro_riche
  PATH="$ro_b32:$PATH" scripts/dashboard.sh --sortie "$racine_tmp/d5.b32.html" > /dev/null 2>&1; d5_code=$?
  cat > "$racine_tmp/d5.attendu" <<'TXT'
Contrôle des statuts
STATUTS : 5 erreur(s), 4 avis
ERREUR E05 besoin F-03 : statut inconnu « Zut » (attendus : À faire, En clarification, Spécifié, En cours, En revue, Fait, Abandonnée)
ERREUR E06 besoin F-04 : statut Spécifié sans PRD valide (fichier absent : docs/prd/absent.md)
ERREUR E10 issue 004-74 : statut inconnu « Bof » (attendus : À faire, En cours, En revue, Fait, Abandonnée)
ERREUR E12 issue 004-75 : besoin « F-99 » inconnu du backlog
ERREUR E13 issue 004-76 : statut Abandonnée sans raison dans les Notes
AVIS A08 issue 004-73 : En revue sans branche retenue
AVIS A17 issue 004-73 : En revue sans champ branche renseigné
AVIS A14 issue 004-76 : PRD docs/prd/p.md non listé dans le backlog pour le besoin F-04
AVIS A01 issue 004-77 : Fait sans champ revue renseigné
TXT
  d5_section "$racine_tmp/d5.b32.html" > "$racine_tmp/d5.section"
  verifier "ca31_dashboard [b32] : bash 3.2 de macOS : la section donne les 8 constats exacts et le dashboard rend 0 (code $d5_code)" 0 "" d5_egal "$racine_tmp/d5.attendu" "$racine_tmp/d5.section"
  d5_hostile; PATH="$ro_b32:$PATH" scripts/dashboard.sh --sortie "$racine_tmp/d5.b32.html" > /dev/null 2>&1; d5_code=$?
  verifier "cs05_dashboard [b32] : bash 3.2 de macOS : valeurs hostiles, aucune balise ni valeur brute dans la page (code $d5_code)" 0 "" test "$d5_code|$(d5_brut "$racine_tmp/d5.b32.html")|$(d5_corps "$racine_tmp/d5.b32.html" | grep -o '<[a-zA-Z][a-zA-Z0-9]*' | sort -u | tr '\n' ' ')" = "0|0|<body <div <h1 <h2 <h3 <li <main <p <section <span <strong <ul "
done
fi

# ---------------------------------------------------------------------------------------------------------------------------------
# PRD 008 / issue 008-01 : la boucle du dashboard relance le script du disque, une génération par tour (processus distinct), options fixées au lancement.
# Projets jetables, boucle à 1 s, attentes bornées par sondage (jamais d'attente de 30 s), tout processus est arrêté en fin de cas.
if section "dashboard.sh --boucle : une génération par tour depuis le disque (PRD 008, issue 008-01)" \
  factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table \
  scripts/dashboard.sh; then
# Nombre d'exécutions TERMINÉES du contrôle de statuts (une par génération). Un signal arrête la boucle génération en cours comprise (CA-09) :
# l'exécution alors en cours, tuée avec son groupe au milieu de sa remontée des ancêtres, laisse une chaîne partielle sans FIN ; elle n'est pas comptée.
b8_interrompues() { awk '$2 == "FIN" { fin[$1] = 1; next } { vu[$1] = 1 } END { for (e in vu) if (!(e in fin)) n++; print n + 0 }' "$B8_LOG"; } # exécutions sans FIN

# ca01 : le script modifié pendant la boucle est exécuté au tour suivant
b8_ca01() {
  b8_depot; local page="$racine_tmp/b8-ca01.html"
  b8_lancer --sortie "$page" --boucle 1
  b8_attendre 600 test -s "$page" || { b8_arreter; echo "aucune page produite"; return 1; }
  ! grep -q MARQUE-CA01 "$page" || { b8_arreter; echo "marque déjà présente"; return 1; }
  b8_marquer_script CA01 || { b8_arreter; echo "modification du script impossible"; return 1; }
  b8_attendre 600 grep -q MARQUE-CA01 "$page"; local r=$?
  b8_arreter; [ "$r" -eq 0 ] || echo "la page ne contient pas la marque du script modifié"; return "$r"
}
verifier "ca01_le script modifié pendant la boucle est exécuté sans relancer la boucle (marque dans la page)" 0 "" b8_ca01

# ca02 : une bibliothèque modifiée pendant la boucle est relue au tour suivant
b8_ca02() {
  b8_depot; local page="$racine_tmp/b8-ca02.html"
  b8_lancer --sortie "$page" --boucle 1
  b8_attendre 600 test -s "$page" || { b8_arreter; echo "aucune page produite"; return 1; }
  # la bibliothèque remplace la fonction date, seulement pour l'horodatage de l'en-tête de la page
  printf 'date() { case "$1" in +%%Y*) echo MARQUE-CA02 ;; *) command date "$@" ;; esac; }\n' >> factory/scripts/lib-issues.sh
  b8_attendre 600 grep -q MARQUE-CA02 "$page"; local r=$?
  b8_arreter; [ "$r" -eq 0 ] || echo "la page ne reflète pas la bibliothèque modifiée"; return "$r"
}
verifier "ca02_une bibliothèque lib-* modifiée pendant la boucle est relue au tour suivant" 0 "" b8_ca02

# ca03 : exactement un contrôle de statuts et un processus de génération par tour, distinct de la boucle
b8_ca03() {
  b8_depot
  b8_lancer --sortie "$racine_tmp/b8-ca03.html" --boucle 1
  b8_attendre 600 b8_au_moins 3 || { b8_arreter; echo "moins de 3 générations : $(b8_generations)"; return 1; }
  b8_arreter
  local n sans_boucle
  n="$(b8_generations)"
  # au plus une exécution interrompue : celle de la génération en cours au moment du signal (une de plus trahirait une génération tuée en plein tour)
  [ "$(b8_interrompues)" -le 1 ] || { echo "$(b8_interrompues) exécutions interrompues (au plus 1 attendue, celle arrêtée par le signal)"; return 1; }
  # pour chaque exécution terminée : le processus juste sous la boucle (le plus proche d'elle dans la chaîne des ancêtres) est son processus de génération
  awk -v boucle="$b8_pid" '
    NR == FNR { if ($2 == "FIN") fin[$1] = 1; next }
    !($1 in fin) || $2 == "FIN" { next }
    $1 != courant { courant = $1; prec = "" ; cmd = "" }
    $2 == boucle && prec != "" { print prec, (cmd ~ /dashboard\.sh/ ? "script" : "autre"), (cmd ~ /--boucle/ ? "avec--boucle" : "sans--boucle"); next }
    { prec = $2; cmd = $0 }
  ' "$B8_LOG" "$B8_LOG" | sort -u > "$racine_tmp/b8.fils"
  [ "$(wc -l < "$racine_tmp/b8.fils" | tr -d ' ')" = "$n" ] || { echo "$n exécutions, processus de génération : $(cat "$racine_tmp/b8.fils" | tr '\n' ';')"; return 1; }
  [ "$(awk '{ print $1 }' "$racine_tmp/b8.fils" | sort -u | wc -l | tr -d ' ')" = "$n" ] || { echo "processus de génération partagés"; return 1; }
  ! awk '{ print $1 }' "$racine_tmp/b8.fils" | grep_entier -x "$b8_pid" || { echo "génération dans le processus de la boucle"; return 1; }
  ! grep -qv ' script sans--boucle$' "$racine_tmp/b8.fils" || { echo "processus de génération inattendu : $(tr '\n' ';' < "$racine_tmp/b8.fils")"; return 1; }
}
verifier "ca03_exactement une exécution du contrôle de statuts et un processus de génération distinct de la boucle par tour" 0 "" b8_ca03

# ca04 : options fixées au lancement (sortie, délai, thème résolu au démarrage, D-50)
b8_ca04() { # b8_ca04 <thème en option ou vide> <thème de la configuration au départ>
  b8_depot; local page="$racine_tmp/b8-ca04.html" opt=()
  rm -f "$page"
  [ -z "$1" ] || opt=(--theme "$1")
  printf 'DASHBOARD_THEME=%s\n' "$2" > .factory.conf
  b8_lancer --sortie "$page" --attente 7 --boucle 1 ${opt[@]+"${opt[@]}"}
  b8_attendre 600 test -s "$page" || { b8_arreter; echo "aucune page produite"; return 1; }
  grep -q 'data-theme="dark"' "$page" || { b8_arreter; echo "thème de départ inattendu"; return 1; }
  # la configuration change pendant la boucle, et le code aussi : seul le code est rechargé
  printf 'DASHBOARD_THEME=light\n' > .factory.conf; printf 'DASHBOARD_THEME=light\n' > .factory.local.conf
  b8_marquer_script CA04 || { b8_arreter; return 1; }
  rm -f "$page"
  b8_attendre 600 grep -q MARQUE-CA04 "$page"; local r=$?
  b8_arreter
  [ "$r" -eq 0 ] || { echo "le code n'a pas été rechargé"; return 1; }
  grep -q 'data-theme="dark"' "$page" && grep -q '<meta http-equiv="refresh" content="7">' "$page" && ! grep -q 'data-theme="light"' "$page" || { echo "options non conservées"; return 1; }
  [ "$(ls "$racine_tmp" | grep -c '^b8-ca04\.html')" = 1 ] || { echo "autre fichier de sortie : $(ls "$racine_tmp" | grep '^b8-ca04')"; return 1; }
}
verifier "ca04_options fixées au lancement : --sortie, --attente 7, --theme dark conservés malgré le code et la configuration modifiés" 0 "" b8_ca04 dark dark
verifier "ca04_thème issu de la configuration résolu au démarrage (D-50) : DASHBOARD_THEME passé à light en cours de boucle sans effet" 0 "" b8_ca04 "" dark

# ca05 : options invalides, code 64 immédiat, aucune boucle, aucune page
b8_ca05() { # b8_ca05 <arguments...> : code 64, aucun fichier écrit (limite de sécurité de 120 s), rien sur la sortie standard
  b8_depot; mkdir "$racine_tmp/b8-ca05"; rm -f "$racine_tmp/b8-ca05"/*
  local sortie code
  sortie="$(perl -e 'alarm 120; exec @ARGV' scripts/dashboard.sh "$@" 2>"$racine_tmp/b8.err")"; code=$?
  [ "$code" -eq 64 ] || { echo "code $code au lieu de 64"; return 1; }
  [ -z "$sortie" ] || { echo "sortie standard : $sortie"; return 1; }
  [ -s "$racine_tmp/b8.err" ] || { echo "aucun message"; return 1; }
  [ -z "$(ls -A "$racine_tmp/b8-ca05")" ] || { echo "fichier écrit : $(ls -A "$racine_tmp/b8-ca05")"; return 1; }
  [ -z "$(ls "$p" | grep '\.html')" ] || { echo "page écrite dans le projet"; return 1; }
}
verifier "ca05_--boucle non numérique : code 64, aucune boucle" 0 "" b8_ca05 --boucle abc --sortie "$racine_tmp/b8-ca05/d.html"
verifier "ca05_--boucle nul : code 64, aucune boucle" 0 "" b8_ca05 --boucle 0 --sortie "$racine_tmp/b8-ca05/d.html"
verifier "ca05_--attente non numérique avec --boucle : code 64, aucune page" 0 "" b8_ca05 --boucle 1 --attente x --sortie "$racine_tmp/b8-ca05/d.html"
verifier "ca05_dossier de sortie inexistant avec --boucle : code 64, aucune boucle" 0 "" b8_ca05 --boucle 1 --sortie "$racine_tmp/b8-ca05/absent/d.html"
verifier "ca05_thème invalide avec --boucle : code 64, aucune page" 0 "" b8_ca05 --boucle 1 --theme bogus --sortie "$racine_tmp/b8-ca05/d.html"
b8_depot; verifier_exact "ca05_dossier de sortie inexistant : message inchangé" 64 "Erreur : le dossier de sortie « $racine_tmp/b8-ca05/absent » n'existe pas." "$p/scripts/dashboard.sh" --boucle 1 --sortie "$racine_tmp/b8-ca05/absent/d.html"

# ca06 : message de démarrage de la boucle conservé ; mode une génération inchangé
b8_ca06_boucle() {
  b8_depot; local page="$racine_tmp/b8-ca06.html"
  b8_lancer --sortie "$page" --boucle 1
  b8_attendre 600 test -s "$page" || { b8_arreter; echo "aucune page produite"; return 1; }
  b8_arreter
  [ "$(cat "$racine_tmp/b8.out")" = "Régénération de $page toutes les 1 s (Ctrl-C pour arrêter)." ] || { echo "sortie : $(cat "$racine_tmp/b8.out")"; return 1; }
  [ "$b8_code" -eq 143 ] || { echo "code $b8_code au lieu de 143"; return 1; }
}
verifier "ca06_message de démarrage de la boucle conservé tel quel, seule ligne de la sortie standard, arrêt par TERM en 143" 0 "" b8_ca06_boucle
b8_ca06_unique() {
  b8_depot; local page="$racine_tmp/b8-ca06u.html" sortie code
  sortie="$(scripts/dashboard.sh --sortie "$page" 2>&1)"; code=$?
  [ "$code" -eq 0 ] && [ "$sortie" = "$page" ] && [ -s "$page" ] || { echo "code $code, sortie $sortie"; return 1; }
  scripts/dashboard.sh --bogus >/dev/null 2>&1; [ "$?" -eq 64 ] || { echo "usage : pas 64"; return 1; }
  mkdir "$racine_tmp/b8-ro"; chmod 555 "$racine_tmp/b8-ro"
  scripts/dashboard.sh --sortie "$racine_tmp/b8-ro/d.html" >/dev/null 2>&1; code=$?
  chmod 755 "$racine_tmp/b8-ro"
  [ "$code" -eq 1 ] || { echo "échec d'écriture : code $code au lieu de 1"; return 1; }
}
verifier "ca06_sans --boucle : sortie (nom du fichier), page et codes 0, 64 (usage) et 1 (échec d'écriture) inchangés" 0 "" b8_ca06_unique

# cs01 : noms de sortie hostiles, passés tels quels à chaque tour, rien n'est évalué
b8_cs01() { # b8_cs01 <nom de fichier de sortie, relatif au dossier courant du lanceur>
  b8_depot; local d="$racine_tmp/b8-cs01.$RANDOM"; mkdir -p "$d" && cd "$d" || return 1
  "$p/scripts/dashboard.sh" --sortie "$1" --attente 9 --theme dark --boucle 1 > "$racine_tmp/b8.out" 2> "$racine_tmp/b8.err" & b8_pid=$!
  b8_attendre 600 b8_au_moins 2 || { b8_arreter; echo "moins de 2 générations"; return 1; }
  b8_arreter
  [ -f "$d/$1" ] || { echo "page absente sous le nom exact"; return 1; }
  [ "$(find "$d" -mindepth 1 -print0 | tr -cd '\0' | wc -c | tr -d ' ')" = 1 ] || { echo "plus d'un fichier dans le dossier de sortie"; return 1; }
  [ -z "$(find "$p" "$d" -name marque 2>/dev/null)" ] || { echo "marque créée : un nom a été évalué"; return 1; }
  grep -q '<meta http-equiv="refresh" content="9">' "$d/$1" && grep -q 'data-theme="dark"' "$d/$1" || { echo "options non transmises au dernier tour"; return 1; }
}
verifier "cs01_nom avec espaces" 0 "" b8_cs01 'a b  c.html'
verifier "cs01_nom commençant par un tiret (précédé de ./)" 0 "" b8_cs01 './-x.html'
verifier "cs01_nom \$(touch\${IFS}marque).html" 0 "" b8_cs01 '$(touch${IFS}marque).html'
verifier "cs01_nom avec backticks" 0 "" b8_cs01 '`touch marque`.html'
verifier "cs01_nom «; touch marque»" 0 "" b8_cs01 '; touch marque'
verifier "cs01_nom avec guillemets" 0 "" b8_cs01 "x\"y'z\".html"
verifier "cs01_nom avec saut de ligne" 0 "" b8_cs01 $'a\nb.html'

# cs02 : le script relancé est celui du démarrage, jamais un script trouvé par le répertoire courant ou le PATH
b8_cs02() {
  b8_depot; local d="$racine_tmp/b8-cs02.$RANDOM" page="$racine_tmp/b8-cs02.html"
  mkdir -p "$d/scripts"
  printf '#!/bin/sh\ntouch marque\n' > "$d/dashboard.sh"; cp "$d/dashboard.sh" "$d/scripts/dashboard.sh"; chmod +x "$d/dashboard.sh" "$d/scripts/dashboard.sh"
  cd "$d" || return 1
  PATH="$d:$d/scripts:$PATH" "$p/scripts/dashboard.sh" --sortie "$page" --boucle 1 > "$racine_tmp/b8.out" 2> "$racine_tmp/b8.err" & b8_pid=$!
  b8_attendre 600 b8_au_moins 3 || { b8_arreter; echo "moins de 3 générations"; return 1; }
  b8_arreter
  [ -z "$(find "$p" "$d" -name marque 2>/dev/null)" ] || { echo "un script du répertoire courant ou du PATH a été exécuté"; return 1; }
  [ -s "$page" ] || { echo "aucune page"; return 1; }
}
verifier "cs02_un dashboard.sh du répertoire courant ou du PATH n'est jamais exécuté, seul le script de démarrage l'est" 0 "" b8_cs02
fi

# ---------------------------------------------------------------------------------------------------------------------------------
# PRD 008 / issue 008-02 : une génération en erreur n'arrête pas la boucle (page gardée, message sur la sortie d'erreur, nouvel essai au tour suivant) ;
# seuls INT, TERM et HUP l'arrêtent, sans processus de génération ni temporaire restant ; page atomique ; pas de boucle serrée.
# Mêmes projets jetables et mêmes attentes bornées que 008-01 (fonctions b8_*). Le script est remplacé comme par une mise à jour (nouveau fichier déplacé) :
# la boucle déjà lancée garde son propre fichier ouvert, seules les générations suivantes lisent le nouveau.
if section "dashboard.sh --boucle : erreur de génération sans arrêt, signaux, page atomique (PRD 008, issue 008-02)" \
  factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table; then
b8_remplacer_script() { # b8_remplacer_script : remplace factory/scripts/dashboard.sh par l'entrée standard (nouveau fichier), l'original est gardé dans .b8-orig
  [ -f .b8-orig ] || cp -p factory/scripts/dashboard.sh .b8-orig
  cat > .b8-nouveau && chmod +x .b8-nouveau && mv .b8-nouveau factory/scripts/dashboard.sh
}
b8_retablir_script() { cp -p .b8-orig .b8-nouveau && mv .b8-nouveau factory/scripts/dashboard.sh; } # rétablit le script d'origine (nouveau fichier)
b8_erreurs() { grep -c '^Génération en erreur (code [0-9]*) : nouvel essai dans 1 s\.$' "$racine_tmp/b8.err"; } # lignes d'erreur de la boucle
b8_erreurs_au_moins() { test "$(b8_erreurs)" -ge "$1"; }
b8_err_court() { tr '\n' '|' < "$racine_tmp/b8.err" | tr -d '\033' | head -c 300; } # début de la sortie d'erreur de la boucle, sur une ligne, pour un message d'échec
b8_dossier() { b8_d="$racine_tmp/b8-$1.$RANDOM"; mkdir -p "$b8_d"; b8_page="$b8_d/d.html"; } # b8_dossier <cas> : dossier de sortie vide (b8_d), page b8_page

# ca07 : une génération en erreur garde la page, est rapportée sur la sortie d'erreur, et la boucle réessaie jusqu'au rétablissement du script
b8_ca07() {
  b8_depot; b8_dossier ca07
  b8_lancer --sortie "$b8_page" --boucle 1
  b8_attendre 600 test -s "$b8_page" || { b8_arreter; echo "aucune page produite"; return 1; }
  b8_remplacer_script <<'XEOF'
#!/bin/sh
echo "ECHEC-CA07 message de la génération" >&2
exit 3
XEOF
  b8_attendre 600 b8_erreurs_au_moins 1 || { b8_arreter; echo "aucune ligne d'erreur de la boucle ; sortie d'erreur : $(b8_err_court)"; return 1; }
  cp "$b8_page" "$racine_tmp/b8-ca07.avant"
  b8_attendre 600 b8_erreurs_au_moins 3 || { b8_arreter; echo "la boucle ne réessaie pas : $(b8_erreurs) erreur(s)"; return 1; }
  kill -0 "$b8_pid" 2>/dev/null || { b8_arreter; echo "la boucle s'est arrêtée sur l'erreur (code $b8_code)"; return 1; }
  cmp -s "$b8_page" "$racine_tmp/b8-ca07.avant" || { b8_arreter; echo "page modifiée pendant les erreurs"; return 1; }
  [ "$(ls -A "$b8_d")" = d.html ] || { b8_arreter; echo "autre fichier dans le dossier de sortie : $(ls -A "$b8_d" | tr '\n' ' ')"; return 1; }
  awk 'prec == "ECHEC-CA07 message de la génération" && $0 == "Génération en erreur (code 3) : nouvel essai dans 1 s." { n++ } { prec = $0 } END { exit !(n >= 3) }' "$racine_tmp/b8.err" \
    || { b8_arreter; echo "message de la génération puis ligne de la boucle attendus ; sortie d'erreur : $(b8_err_court)"; return 1; }
  b8_retablir_script && b8_marquer_script CA07 || { b8_arreter; echo "rétablissement du script impossible"; return 1; }
  b8_attendre 600 grep -q MARQUE-CA07 "$b8_page"; local r=$?
  b8_arreter
  [ "$r" -eq 0 ] || { echo "aucune nouvelle page après le rétablissement du script"; return 1; }
  [ "$b8_code" -eq 143 ] || { echo "code $b8_code au lieu de 143"; return 1; }
}
verifier "ca07_génération en erreur (code 3) : page gardée octet pour octet, message de la génération puis ligne de la boucle, nouvel essai, nouvelle page une fois le script rétabli" 0 "" b8_ca07

# ca08 : la première génération échoue (script ou bibliothèque absent ou illisible) : ni page ni temporaire, la boucle continue, la page vient au rétablissement.
# Pour que la boucle démarre avec le script intact, un git doublé suspend son premier appel (après le chargement des bibliothèques par la boucle) tant que
# le fichier B8_PAUSE existe : le test casse alors le script ou la bibliothèque, puis lève la pause ; la première génération rencontre le fichier cassé.
b8_pause() { # b8_pause : git doublé en tête de PATH (dossier $p/b8-bin), suspendu tant que B8_PAUSE existe (limite de sécurité de 120 s : sans feu vert il laisse la trace $B8_PAUSE.abandon, PRD 040, RG-02)
  B8_PAUSE="$p/.b8-pause"; export B8_PAUSE; : > "$B8_PAUSE"
  mkdir -p "$p/b8-bin"
  printf '#!/bin/sh\nif [ -e "$B8_PAUSE" ]; then : > "$B8_PAUSE.vu"; n=0; while [ -e "$B8_PAUSE" ]; do [ "$n" -lt 600 ] || { : > "$B8_PAUSE.abandon"; break; }; sleep 0.2; n=$((n + 1)); done; fi\nexec %s "$@"\n' "$(command -v git)" > "$p/b8-bin/git"
  chmod +x "$p/b8-bin/git"
}
b8_ca08() { # b8_ca08 <casse> <rétablit> <code> : commandes (évaluées dans le projet) qui cassent puis rétablissent le code ; code de sortie attendu de la génération
  b8_depot; b8_dossier ca08; b8_pause
  PATH="$p/b8-bin:$PATH" b8_lancer --sortie "$b8_page" --boucle 1
  b8_attendre 600 test -e "$B8_PAUSE.vu" || { rm -f "$B8_PAUSE"; b8_arreter; echo "la boucle n'a pas atteint la pause"; return 1; }
  eval "$1"; rm -f "$B8_PAUSE"
  b8_attendre 600 b8_erreurs_au_moins 2 || { b8_arreter; echo "moins de 2 lignes d'erreur de la boucle ; sortie d'erreur : $(b8_err_court)"; return 1; }
  [ -z "$(ls -A "$b8_d")" ] || { b8_arreter; echo "page ou temporaire pendant l'échec : $(ls -A "$b8_d" | tr '\n' ' ')"; return 1; }
  kill -0 "$b8_pid" 2>/dev/null || { b8_arreter; echo "la boucle s'est arrêtée (code $b8_code)"; return 1; }
  [ "$(grep -cxF "Génération en erreur (code $3) : nouvel essai dans 1 s." "$racine_tmp/b8.err")" = "$(b8_erreurs)" ] \
    || { b8_arreter; echo "code de la génération autre que $3 ; sortie d'erreur : $(b8_err_court)"; return 1; }
  eval "$2"
  b8_attendre 600 test -s "$b8_page"; local r=$?
  b8_arreter
  [ "$r" -eq 0 ] || { echo "aucune page après le rétablissement"; return 1; }
  [ ! -e "$B8_PAUSE.abandon" ] || { echo "le git doublé a abandonné sa pause faute de feu vert"; return 1; }
  tail -n 1 "$b8_page" | grep_entier '</html>' || { echo "page incomplète"; return 1; }
  [ "$(ls -A "$b8_d")" = d.html ] || { echo "autre fichier dans le dossier de sortie : $(ls -A "$b8_d" | tr '\n' ' ')"; return 1; }
}
# Codes attendus : 127 et 126, ceux du shell pour une commande absente ou non exécutable ; 1 pour une bibliothèque absente ou illisible (RG-11, D-62).
verifier "ca08_script absent à la première génération (code 127) : ni page ni temporaire, la boucle continue, page produite une fois le script rétabli" 0 "" \
  b8_ca08 'mv factory/scripts/dashboard.sh .b8-orig' 'mv .b8-orig factory/scripts/dashboard.sh' 127
verifier "ca08_script illisible à la première génération (code 126) : ni page ni temporaire, la boucle continue, page produite une fois le script rétabli" 0 "" \
  b8_ca08 'chmod 000 factory/scripts/dashboard.sh' 'chmod 755 factory/scripts/dashboard.sh' 126
verifier "ca08_bibliothèque lib-issues.sh absente à la première génération (code 1) : ni page ni temporaire, la boucle continue, page produite une fois rétablie" 0 "" \
  b8_ca08 'mv factory/scripts/lib-issues.sh .b8-lib' 'mv .b8-lib factory/scripts/lib-issues.sh' 1
verifier "ca08_bibliothèque lib-config.sh illisible à la première génération (code 1) : ni page ni temporaire, la boucle continue, page produite une fois rétablie" 0 "" \
  b8_ca08 'chmod 000 factory/scripts/lib-config.sh' 'chmod 644 factory/scripts/lib-config.sh' 1

# ca09 et cs04 : INT, TERM ou HUP pendant l'attente, pendant une génération (ralentie par le contrôle de statuts doublé) ou après une génération en échec.
b8_lenteur() { # b8_lenteur : tant que B8_LENT existe, le contrôle de statuts doublé lance un fils qui attend le feu vert « $B8_LENT.feu », note « <pid du fils> <son pid> » dans B8_LENT.pids et l'attend ; sans feu vert à la limite de sécurité (120 s) le fils laisse la trace « $B8_LENT.abandon »
  B8_LENT="$p/.b8-lent"; export B8_LENT
  { head -n 1 factory/scripts/statuts.sh
    printf '%s\n' '[ ! -e "$B8_LENT" ] || { { i=0; while [ ! -e "$B8_LENT.feu" ]; do [ "$i" -lt 2400 ] || { : > "$B8_LENT.abandon"; break; }; sleep 0.05; i=$((i + 1)); done; } & echo "$! $$" >> "$B8_LENT.pids"; wait; }'
    tail -n +2 factory/scripts/statuts.sh; } > .b8-statuts && chmod +x .b8-statuts && mv .b8-statuts factory/scripts/statuts.sh
}
b8_descendants() { # b8_descendants <pid> : pids de tous les descendants du processus
  ps -A -o pid= -o ppid= | awk -v r="$1" '{ pere[$1] = $2 } END { for (q in pere) { a = q; while ((a in pere) && a != r && a > 1) a = pere[a]; if (a == r && q != r) print q } }'
}
b8_en_attente() { # b8_en_attente : la boucle n'a qu'un descendant, sa commande d'attente (sleep)
  local d; d="$(b8_descendants "$b8_pid")"
  [ -n "$d" ] && [ "$(printf '%s\n' "$d" | wc -l | tr -d ' ')" = 1 ] && ps -o command= -p "$d" | grep_entier '^sleep '
}
b8_interrompre() { # b8_interrompre <signal> <attente|generation|echec> [umask] : boucle arrêtée par le signal dans la phase ; b8_code, b8_survivants (pids encore vivants)
  b8_depot; b8_dossier "$2"; b8_lenteur
  local intervalle=1 umask_avant tous q; umask_avant="$(umask)"
  [ "$2" != attente ] || intervalle=600 # attente qui ne finit pas d'elle-même avant la limite de sécurité : le signal arrive pendant elle, et une attente non arrêtée reste un survivant
  [ -z "${3:-}" ] || umask "$3"
  b8_lancer --sortie "$b8_page" --boucle "$intervalle"
  umask "$umask_avant"
  b8_attendre 600 test -s "$b8_page" || { b8_arreter; echo "aucune page produite"; return 1; }
  case "$2" in
    generation) : > "$B8_LENT"; b8_attendre 600 test -s "$B8_LENT.pids" || { rm -f "$B8_LENT"; : > "$B8_LENT.feu"; b8_arreter; echo "aucune génération ralentie"; return 1; } ;;
    echec) b8_remplacer_script <<'XEOF'
#!/bin/sh
echo "ECHEC-CS04" >&2
exit 4
XEOF
      b8_attendre 600 b8_erreurs_au_moins 1 || { b8_arreter; echo "aucune génération en échec"; return 1; } ;;
  esac
  [ "$2" = generation ] || b8_attendre 600 b8_en_attente || { b8_arreter; echo "la boucle n'est pas en attente"; return 1; }
  cp "$b8_page" "$racine_tmp/b8-signal.avant"
  tous="$(b8_descendants "$b8_pid") $(cat "$B8_LENT.pids" 2>/dev/null)"
  b8_arreter "$1"
  b8_survivants=""; for q in $tous; do attendre_securite "la fin du processus $q" processus_fini "$q" || b8_survivants="$b8_survivants $q"; done
  [ -z "$b8_survivants" ] || kill -9 $b8_survivants 2>/dev/null
  rm -f "$B8_LENT"; : > "$B8_LENT.feu" # feu vert seulement une fois les survivants relevés : aucun processus de la génération n'a pu finir de lui-même
  [ ! -e "$B8_LENT.abandon" ] || { echo "le contrôle doublé a abandonné faute de feu vert : la génération n'a pas été arrêtée par le signal (code $b8_code)"; return 1; }
}
b8_ca09() { # b8_ca09 <signal> <code attendu> <attente|generation>
  b8_interrompre "$1" "$3" || return 1
  [ "$b8_code" -eq "$2" ] || { echo "code $b8_code au lieu de $2"; return 1; }
  [ -z "$b8_survivants" ] || { echo "processus de génération ou d'attente survivants :$b8_survivants"; return 1; }
  [ "$(ls -A "$b8_d")" = d.html ] || { echo "temporaire restant : $(ls -A "$b8_d" | tr '\n' ' ')"; return 1; }
  cmp -s "$b8_page" "$racine_tmp/b8-signal.avant" && tail -n 1 "$b8_page" | grep_entier '</html>' || { echo "page tronquée ou modifiée"; return 1; }
}
verifier "ca09_INT pendant l'attente : code 130, aucun processus restant, aucun temporaire, page complète" 0 "" b8_ca09 INT 130 attente
verifier "ca09_TERM pendant l'attente : code 143, aucun processus restant, aucun temporaire, page complète" 0 "" b8_ca09 TERM 143 attente
verifier "ca09_HUP pendant l'attente : code 129, aucun processus restant, aucun temporaire, page complète" 0 "" b8_ca09 HUP 129 attente
verifier "ca09_INT pendant une génération : code 130, la génération est arrêtée, aucun temporaire, page précédente complète" 0 "" b8_ca09 INT 130 generation
verifier "ca09_TERM pendant une génération : code 143, la génération est arrêtée, aucun temporaire, page précédente complète" 0 "" b8_ca09 TERM 143 generation
verifier "ca09_HUP pendant une génération : code 129, la génération est arrêtée, aucun temporaire, page précédente complète" 0 "" b8_ca09 HUP 129 generation

# ca10 : pendant plusieurs tours, dont certains en erreur, chaque lecture de la page (au moins 50) donne une page HTML complète
b8_lire_jusqu() { # b8_lire_jusqu <ce qui est attendu> <commande...> : lit la page en boucle jusqu'à ce que la commande réussisse (état atteint) ; limite de sécurité de 120 s (2 400 lectures) : au-delà, faux avec le message
  # Compte les lectures (b8_lectures), les lectures incomplètes (b8_mauvaises) et décrit la première (b8_premiere) ; la fin n'est jamais décidée par une durée (PRD 040, RG-06).
  local quoi="$1" i=0 lu; shift
  until "$@" >/dev/null 2>&1; do
    [ "$i" -lt 2400 ] || { echo "limite de sécurité atteinte en attendant : $quoi"; return 1; }
    lu="$(cat "$b8_page" 2>/dev/null)"; b8_lectures=$((b8_lectures + 1))
    case "$lu" in *'</html>') ;; *) b8_mauvaises=$((b8_mauvaises + 1)); [ -n "$b8_premiere" ] || b8_premiere="lecture $b8_lectures : ${#lu} caractères, fin « ${lu: -20} »" ;; esac
    i=$((i + 1)); sleep 0.05
  done
}
b8_ca10_fin() { b8_au_moins "$1" && [ "$b8_lectures" -ge 50 ]; } # b8_ca10_fin <n> : au moins n générations réussies ET 50 lectures (PRD 008, CA-10)
b8_ca10() {
  b8_depot; b8_dossier ca10
  b8_lancer --sortie "$b8_page" --boucle 1
  b8_attendre 600 test -s "$b8_page" || { b8_arreter; echo "aucune page produite"; return 1; }
  b8_lectures=0; b8_mauvaises=0; b8_premiere=""
  local avant
  b8_lire_jusqu "2 générations réussies" b8_au_moins 2 || { b8_arreter; return 1; }
  b8_remplacer_script <<'XEOF'
#!/bin/sh
echo "ECHEC-CA10" >&2
exit 2
XEOF
  b8_lire_jusqu "2 lignes d'erreur de la boucle" b8_erreurs_au_moins 2 || { b8_arreter; return 1; }
  b8_retablir_script; avant="$(b8_generations)"
  b8_lire_jusqu "2 générations réussies après le rétablissement et 50 lectures" b8_ca10_fin $((avant + 2)) || { b8_arreter; return 1; }
  local generations erreurs; generations="$(b8_generations)"; erreurs="$(b8_erreurs)"
  b8_arreter
  [ "$b8_lectures" -ge 50 ] || { echo "$b8_lectures lecture(s) au lieu de 50 au moins"; return 1; }
  [ "$b8_mauvaises" -eq 0 ] || { echo "$b8_mauvaises lecture(s) incomplète(s) sur $b8_lectures ; $b8_premiere"; return 1; }
  [ "$generations" -ge 3 ] && [ "$erreurs" -ge 1 ] || { echo "tours insuffisants : $generations génération(s) réussie(s), $erreurs en erreur"; return 1; }
}
verifier "ca10_lectures répétées pendant des tours réussis puis en erreur puis réussis : chaque lecture est une page HTML complète (se termine par </html>), jamais vide ni tronquée" 0 "" b8_ca10

b8_cs04_signal() { # b8_cs04_signal <signal> <phase> <umask> <droits attendus (ls -l)>
  b8_interrompre "$1" "$2" "$3" || return 1
  [ -z "$b8_survivants" ] || { echo "processus survivants :$b8_survivants"; return 1; }
  [ "$(ls -A "$b8_d")" = d.html ] || { echo "temporaire restant : $(ls -A "$b8_d" | tr '\n' ' ')"; return 1; }
  [ "$(ls -l "$b8_page" | cut -c1-10)" = "$4" ] || { echo "droits $(ls -l "$b8_page" | cut -c1-10) au lieu de $4"; return 1; }
}
verifier "cs04_INT pendant une génération sous umask 027 : aucun temporaire, page en -rw-r----- comme en mode une génération" 0 "" b8_cs04_signal INT generation 027 -rw-r-----
verifier "cs04_TERM pendant l'attente sous umask 022 : aucun temporaire, page en -rw-r--r--" 0 "" b8_cs04_signal TERM attente 022 -rw-r--r--
verifier "cs04_HUP après une génération en échec : aucun temporaire, aucun processus restant" 0 "" b8_cs04_signal HUP echec 022 -rw-r--r--
b8_cs04_lien() { # b8_cs04_lien <dossier|fichier> : un lien symbolique vers l'extérieur placé à la place de la page n'est pas suivi pour écrire
  b8_depot; b8_dossier cs04-lien
  local dehors="$racine_tmp/b8-dehors.$RANDOM"; mkdir -p "$dehors"
  if [ "$1" = dossier ]; then ln -s "$dehors" "$b8_page"; else printf 'cible\n' > "$dehors/cible"; ln -s "$dehors/cible" "$b8_page"; fi
  b8_lancer --sortie "$b8_page" --boucle 1
  b8_attendre 600 b8_au_moins 2 || { b8_arreter; echo "moins de 2 générations"; return 1; }
  b8_arreter
  if [ "$1" = dossier ]; then [ -z "$(ls -A "$dehors")" ] || { echo "écrit hors du dossier de sortie : $(ls -A "$dehors" | tr '\n' ' ')"; return 1; }
  else [ "$(ls -A "$dehors")" = cible ] && [ "$(cat "$dehors/cible")" = cible ] || { echo "cible du lien modifiée"; return 1; }; fi
  [ -f "$b8_page" ] && [ ! -L "$b8_page" ] && tail -n 1 "$b8_page" | grep_entier '</html>' || { echo "la page n'est pas un fichier complet à la place du lien"; return 1; }
  [ "$(ls -A "$b8_d")" = d.html ] || { echo "autre fichier dans le dossier de sortie : $(ls -A "$b8_d" | tr '\n' ' ')"; return 1; }
}
verifier "cs04_lien symbolique vers un dossier extérieur à la place de la page : rien n'est écrit hors du dossier, la page le remplace" 0 "" b8_cs04_lien dossier
verifier "cs04_lien symbolique vers un fichier extérieur à la place de la page : la cible est intacte, la page le remplace" 0 "" b8_cs04_lien fichier

# cs03 : le message d'une génération en erreur (caractères de contrôle, sauts de ligne, substitutions) est rapporté tel qu'émis, jamais évalué ni mis dans la page
b8_cs03() {
  b8_depot; b8_dossier cs03
  b8_lancer --sortie "$b8_page" --boucle 1
  b8_attendre 600 test -s "$b8_page" || { b8_arreter; echo "aucune page produite"; return 1; }
  cp "$b8_page" "$racine_tmp/b8-cs03.avant"
  b8_remplacer_script <<'XEOF'
#!/bin/sh
printf 'debut \033[31mrouge\033[0m\n$(touch marque)\n`touch marque`\nfin\n' >&2
exit 5
XEOF
  b8_attendre 600 b8_erreurs_au_moins 2 || { b8_arreter; echo "moins de 2 lignes d'erreur de la boucle ; sortie d'erreur : $(b8_err_court)"; return 1; }
  b8_arreter
  local attendu
  attendu="$(printf 'debut \033[31mrouge\033[0m\n$(touch marque)\n`touch marque`\nfin\nGénération en erreur (code 5) : nouvel essai dans 1 s.')"
  perl -0777 -ne 'BEGIN { $b = shift } $n = () = /\Q$b\E\n/g; exit !($n >= 2)' "$attendu" "$racine_tmp/b8.err" \
    || { echo "message de la génération non rapporté tel qu'émis, ou ligne de la boucle différente : $(b8_err_court)"; return 1; }
  [ -z "$(find "$p" "$b8_d" -name marque 2>/dev/null)" ] || { echo "marque créée : le message a été évalué"; return 1; }
  cmp -s "$b8_page" "$racine_tmp/b8-cs03.avant" && ! grep -q rouge "$b8_page" || { echo "le message de la génération est entré dans la page"; return 1; }
}
verifier "cs03_message d'erreur hostile (ESC[31m, sauts de ligne, \$(touch marque), backticks) rapporté tel qu'émis, ligne de la boucle au texte fixe, rien d'évalué ni dans la page" 0 "" b8_cs03

# cs05 : une génération qui échoue immédiatement en permanence donne au plus un lancement et un message par tour, sans accumulation de processus.
# Compté en tours (PRD 040, RG-07, CA-08) : un tour est une attente que la boucle demande entre deux lancements, quelle que soit sa durée.
b8_enfants() { ps -A -o ppid= -o pid= | awk -v p="$1" '$1 == p' | wc -l | tr -d ' '; } # b8_enfants <pid> : nombre de processus fils
b8_tours() { # b8_tours : « sleep » de la boucle doublé, en tête de PATH ($p/b8-bin). Après le premier lancement en échec, chaque attente est notée « A » dans le journal des
  # lancements (« L »), avec le nombre de processus fils de la boucle ; la 5e dure jusqu'au feu vert du test : la boucle est alors immobile pendant les vérifications.
  # Sans feu vert à la limite de sécurité (2400 sondages, 120 s au moins), elle laisse la trace d'abandon.
  b8_journal="$B8_LOG.lancements"; local reel; reel="$(command -v sleep)"; mkdir -p "$p/b8-bin"; : > "$b8_journal.fils"
  cat > "$p/b8-bin/sleep" <<XEOF
#!/bin/sh
[ "\$1" = 1 ] || exec '$reel' "\$@"
[ -s '$b8_journal' ] || exec '$reel' 0.05
echo A >> '$b8_journal'
ps -A -o ppid= | awk -v p="\$PPID" '\$1 == p { n++ } END { print n + 0 }' >> '$b8_journal.fils'
[ "\$(grep -c A '$b8_journal')" -ge 5 ] || exec '$reel' 0.05
: > '$b8_journal.immobile'; i=0
while [ ! -e '$b8_journal.feu' ]; do [ "\$i" -lt 2400 ] || { : > '$b8_journal.abandon'; exit 0; }; '$reel' 0.05; i=\$((i + 1)); done
XEOF
  chmod +x "$p/b8-bin/sleep"
}
b8_cinq_tours() { [ -e "$b8_journal.immobile" ] || [ "$(grep -c L "$b8_journal")" -ge 7 ] || ! kill -0 "$b8_pid" 2>/dev/null; } # 5e tour atteint, ou déjà trop de lancements
b8_cs05_verdict() { # b8_cs05_verdict : état de la boucle immobile à son 5e tour
  local suite n=5
  kill -0 "$b8_pid" 2>/dev/null || { echo "la boucle s'est arrêtée"; return 1; }
  suite="$(tr -d '\n' < "$b8_journal" | head -c 40)"
  [ "$suite" = LALALALALA ] || { echo "lancements (L) et attentes (A) : $suite (attendu : LALALALALA, un lancement par tour)"; return 1; }
  [ ! -e "$b8_journal.abandon" ] || { echo "le 5e tour a abandonné à sa limite de sécurité"; return 1; }
  [ "$(sort -u "$b8_journal.fils")" = 1 ] || { echo "processus fils de la boucle par tour : $(tr '\n' ' ' < "$b8_journal.fils")(attendu : le seul « sleep »)"; return 1; }
  [ "$(b8_erreurs)" = "$n" ] || { echo "$(b8_erreurs) ligne(s) d'erreur de la boucle pour $n lancements"; return 1; }
  [ "$(grep -c . "$racine_tmp/b8.err")" = $((2 * n)) ] || { echo "sortie d'erreur de $(grep -c . "$racine_tmp/b8.err") lignes pour $n lancements (attendu : 2 par lancement)"; return 1; }
  [ "$(ls -A "$b8_d")" = d.html ] || { echo "autre fichier dans le dossier de sortie : $(ls -A "$b8_d" | tr '\n' ' ')"; return 1; }
}
b8_cs05() { # b8_cs05 [bloque] [sondages de l'attente des 5 tours] : « bloque » : la génération en échec ne finit pas d'elle-même (cas CS-02)
  local r=0 q
  b8_depot; b8_dossier cs05; b8_tours; rm -f "$b8_journal" "$b8_journal".{immobile,feu,abandon,generation}
  PATH="$p/b8-bin:$PATH" b8_lancer --sortie "$b8_page" --boucle 1
  b8_attendre 600 test -s "$b8_page" || { b8_arreter; echo "préparation : aucune page produite à la limite de sécurité"; return 1; }
  b8_remplacer_script <<'XEOF'
#!/bin/sh
echo L >> "$B8_LOG.lancements"
echo "ECHEC-CS05 immédiat" >&2
if [ -n "${B8_BLOQUE:-}" ] && [ ! -e "$B8_LOG.lancements.feu" ]; then
  echo $$ > "$B8_LOG.lancements.generation"; i=0
  while [ ! -e "$B8_LOG.lancements.feu" ] && [ "$i" -lt 2400 ]; do sleep 0.05; i=$((i + 1)); done
fi
exit 1
XEOF
  b8_attendre 600 test -s "$b8_journal" || { b8_arreter; echo "préparation : aucun lancement du script en échec à la limite de sécurité"; return 1; }
  if b8_attendre "${1:-600}" b8_cinq_tours; then b8_cs05_verdict || r=1
  else echo "limite de sécurité atteinte en attendant 5 tours de la boucle : $(tr -d '\n' < "$b8_journal")"; r=1; fi
  b8_restants="$(b8_descendants "$b8_pid") $(cat "$b8_journal.generation" 2>/dev/null)"
  b8_arreter; : > "$b8_journal.feu"
  for q in $b8_restants; do attendre_securite "la fin du processus $q de la boucle" processus_fini "$q" || r=1; done
  return "$r"
}
verifier "cs05_ca08_échec immédiat permanent : sur 5 tours, un lancement et une ligne d'erreur par tour (au plus 6), aucun processus accumulé, aucun fichier ajouté" 0 "" b8_cs05
# cs02 (PRD 040) : une génération qui ne finit pas (limite des 5 tours abrégée ici) : le cas échoue en le disant, et ni boucle ni génération ne reste.
b8_cs02_boucle() {
  local sortie
  B8_BLOQUE=1; export B8_BLOQUE
  sortie="$(b8_cs05 10 2>&1)" && { unset B8_BLOQUE; echo "le cas réussit malgré la génération bloquée"; return 1; }
  unset B8_BLOQUE
  [ "$sortie" = "limite de sécurité atteinte en attendant 5 tours de la boucle : L" ] || { echo "sortie : $sortie"; return 1; }
}
verifier "cs02_boucle interrompue par sa limite de sécurité : le cas échoue en le disant, sans processus restant ni écriture hors du dossier temporaire" 0 "" b8_cs02_boucle

echo
fi


# ---------------------------------------------------------------------------------------------------------------------------------
# PRD 008 / issue 008-03 : coût de la boucle (Git), documentation, version, inventaire des cas et non-régression.
# Projet jetable et `git` de comptage pour CA-11 ; les autres cas lisent le dépôt (lire_depot) ; les comparaisons avec l'historique sont faites seulement avec Git.
if section "dashboard.sh --boucle : coût Git, documentation, version, tests regroupés et non-régression (PRD 008, issue 008-03)" \
  docs/prd/008-boucle-dashboard-code-a-jour.md \
  AGENTS.md docs/issues/008-03-cout-documentation-version.md factory/CHANGELOG.md factory/README.md factory/UPGRADE.md factory/VERSION \
  factory/assets/pico.classless.min.css factory/scripts factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table \
  factory/scripts/tests factory/scripts/tests/dashboard.sh factory/scripts/tests/lib/entete.sh factory/templates/AGENTS.md scripts/dashboard.sh; then

# ca11 : une boucle arrêtée après N générations fait N fois les appels Git d'une génération (mesurés dans le même projet) et n'écrit que la page.
b3_projet() { # b3_projet : projet jetable (backlog, issues dont une sur sa branche et son worktree), vrai statuts.sh ; on s'y place
  garde_git b3_projet || return $?
  rat_depot
  av_backlog "F-11=En cours" "F-12=À faire"
  av_issue 008-91 F-11 "En cours" feat/008-91-x; av_issue 008-92 F-11 "À faire" ""
  rat_commit
  gd_ branch feat/008-91-x; gd_ worktree add -q "$racine_tmp/b3-wt.$RANDOM" feat/008-91-x
}
b3_etat() { # b3_etat : tout ce que la boucle ne doit pas écrire : fichiers du projet (hors .git), références, worktrees, index
  find . -path ./.git -prune -o -type f -print | LC_ALL=C sort | while IFS= read -r f; do cksum "$f"; done
  git for-each-ref; git worktree list --porcelain; cksum < "$(git rev-parse --git-dir)/index"
}
b3_attentes() { wc -l < "$racine_tmp/b3-sleep.log" | tr -d ' '; } # nombre d'attentes commencées (une par génération terminée), relu à chaque sondage
b3_au_moins() { [ "$(b3_attentes)" -ge "$1" ]; }
b3_boucle() { # b3_boucle <N> : N générations en boucle (git et sleep de comptage), puis arrêt ; range les appels Git dans b3_appels ; vrai si la boucle n'a écrit que la page
  local n="$1" shim="$racine_tmp/b3-shim" avant apres
  : > "$racine_tmp/b3-git.log"; : > "$racine_tmp/b3-sleep.log"; rm -rf "$racine_tmp/b3-sortie"; mkdir "$racine_tmp/b3-sortie"
  avant="$(b3_etat)"
  PATH="$shim:$PATH" b8_lancer --sortie "$racine_tmp/b3-sortie/boucle.html" --boucle 1
  b8_attendre 600 b3_au_moins "$n" || { b8_arreter; echo "moins de $n générations"; return 1; }
  b8_arreter
  [ "$(b3_attentes)" = "$n" ] || { echo "$(b3_attentes) attentes au lieu de $n : la boucle a commencé un tour de plus"; return 1; }
  b3_appels="$(wc -l < "$racine_tmp/b3-git.log" | tr -d ' ')"; apres="$(b3_etat)"
  [ "$avant" = "$apres" ] || { diff <(printf '%s\n' "$avant") <(printf '%s\n' "$apres") | head -c 600; return 1; }
  [ -z "$(git status --porcelain)" ] || { echo "arbre modifié : $(git status --porcelain | head -c 300)"; return 1; }
  [ "$(ls -A "$racine_tmp/b3-sortie")" = "boucle.html" ] || { echo "fichiers de sortie inattendus : $(ls -A "$racine_tmp/b3-sortie" | tr '\n' ' ')"; return 1; }
}
b3_ca11() { # b3_ca11 <N> : la boucle de N générations coûte N fois une génération seule (même projet), plus un coût de lancement qui ne dépend pas de N
  local n="$1" shim="$racine_tmp/b3-shim" g un fixe
  b3_projet || return 1
  mkdir -p "$shim"
  printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s"\nexec "%s" "$@"\n' "$racine_tmp/b3-git.log" "$(command -v git)" > "$shim/git"
  printf '#!/bin/sh\nprintf "x\\n" >> "%s"\nexec "%s" "$@"\n' "$racine_tmp/b3-sleep.log" "$(command -v sleep)" > "$shim/sleep"; chmod +x "$shim/git" "$shim/sleep"
  : > "$racine_tmp/b3-git.log"; mkdir -p "$racine_tmp/b3-seule"
  PATH="$shim:$PATH" scripts/dashboard.sh --sortie "$racine_tmp/b3-seule/seule.html" >/dev/null 2>&1 || { echo "génération seule en échec"; return 1; }
  g="$(wc -l < "$racine_tmp/b3-git.log" | tr -d ' ')"; [ "$g" -gt 0 ] || { echo "aucun appel Git compté pour une génération"; return 1; }
  b3_boucle 1 || return 1; un="$b3_appels"
  b3_boucle "$n" || return 1
  fixe=$((un - g)) # coût du lancement de la boucle elle-même (une fois), mesuré avec une seule génération
  [ "$fixe" -ge 0 ] && [ "$b3_appels" = $((n * g + fixe)) ] || { echo "$b3_appels appels Git pour $n générations (une seule : $g, boucle d'une génération : $un) au lieu de $n x $g + $fixe"; return 1; }
}
verifier "ca11_coût Git : 3 générations en boucle = 3 fois les appels Git d'une génération seule (git de comptage), seules la page et son temporaire sont écrits" 0 "" b3_ca11 3

# ca12 : documentation (RG-13) : la phrase de la boucle, au même mot près, aux endroits qui parlent de la boucle ; le rappel est supprimé.
b3_phrase='la boucle recharge le code à chaque tour, sauf ses propres options (`--sortie`, `--attente`, `--boucle`, `--theme`, à relancer pour les changer)'
b3_passage() { lire_depot "$depot" "$1" | awk "$2"; } # b3_passage <fichier> <programme awk>
b3_a() { grep -qF -e "$2" <<<"$1"; } # b3_a <texte> <chaîne littérale> : sensible à la casse, jamais une expression
b3_non_a() { ! b3_a "$@"; }
b3_motif() { grep -qE -e "$2" <<<"$1"; } # b3_motif <texte> <motif grep -E>
b3_readme_table="$(b3_passage factory/README.md '/^\| `scripts\/dashboard\.sh \[--sortie/')"
b3_readme_para="$(b3_passage factory/README.md '/^\| `scripts\/dashboard\.sh` \|/')"
b3_entete="$(b3_passage factory/scripts/dashboard.sh '/^set -uo pipefail/ { exit } { print }')"
verifier "ca12_README, table des scripts : la phrase de la boucle, mot pour mot" 0 "" b3_a "$b3_readme_table" "$b3_phrase"
verifier "ca12_README, paragraphe du dashboard : la phrase de la boucle, mot pour mot" 0 "" b3_a "$b3_readme_para" "$b3_phrase"
verifier "ca12_README : la phrase n'apparaît qu'aux deux endroits qui parlent de la boucle" 0 "" test "$(lire_depot "$depot" factory/README.md | grep -cF -e "$b3_phrase")" = 2
verifier "ca12_en-tête de dashboard.sh : la même phrase" 0 "" b3_a "$b3_entete" "$b3_phrase"
for b3_f in AGENTS.md factory/templates/AGENTS.md; do
  verifier "ca12_$b3_f : la ligne de dashboard.sh dit la même chose en une phrase" 0 "" b3_a "$(b3_passage "$b3_f" '/^- `scripts\/dashboard\.sh/')" "$b3_phrase"
done
for b3_t in "$b3_readme_table" "$b3_readme_para" "$b3_entete" "$(b3_passage AGENTS.md '/^- `scripts\/dashboard\.sh/')" "$(b3_passage factory/templates/AGENTS.md '/^- `scripts\/dashboard\.sh/')"; do
  verifier "ca12_l'ancien rappel (« doit tourner pour que la page reste à jour », « ne reste à jour que ») et tout « relancez … après une mise à jour » ont disparu" 1 "" b3_motif "$b3_t" 'reste à jour|relanc[a-z]+ [^|.]*mise à jour'
done
verifier "ca12_README entier : aucun « relancez … après une mise à jour » sur une ligne qui parle de la boucle" 1 "" b3_motif "$(lire_depot "$depot" factory/README.md | grep -i 'boucle')" 'relanc[a-z]+ [^|.]*(après|apres) une mise à jour'
b3_mut() { printf '%s\n' "$1" | sed "s/$2/$3/"; } # b3_mut <texte> <motif sed> <remplacement>
verifier "ca12_mutation_sauf_inversé : « sauf ses propres options » devenu « avec ses propres options » fait échouer la garde" 0 "" b3_non_a "$(b3_mut "$b3_readme_table" 'sauf ses propres options' 'avec ses propres options')" "$b3_phrase"
verifier "ca12_mutation_option_oubliée : sans « --theme » dans la liste des options, la garde échoue" 0 "" b3_non_a "$(b3_mut "$b3_readme_para" ', `--theme`' '')" "$b3_phrase"

# ca13 : version suivante libre, CHANGELOG et UPGRADE (RG-14), compteurs du README.
b3_livree=1.38.0 # version qui a livré 008-03 (1.37.0 : branche 018-04 en parallèle) : ses sections restent lues, la version courante pouvant être plus récente
b3_v="$(lire_depot "$depot" factory/VERSION | head -n1)"; b3_cl="$(lire_depot "$depot" factory/CHANGELOG.md)"; b3_up="$(lire_depot "$depot" factory/UPGRADE.md)"
b3_cl_v="$(printf '%s\n' "$b3_cl" | awk -v t="## $b3_livree" '$0 == t { p = 1; next } /^## / { p = 0 } p')"
b3_up_v="$(printf '%s\n' "$b3_up" | awk -v v="($b3_livree)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p')"
verifier "ca13_version : factory/VERSION ($b3_v) n'est pas inférieure à $b3_livree, et la section de $b3_livree est à sa place dans le CHANGELOG (au-dessus de 1.36.0)" 0 "" bash -c 'plus_grande() { [ "$1" != "$2" ] && [ "$(printf "%s\n%s\n" "$1" "$2" | sort -t. -k1,1n -k2,2n -k3,3n | tail -n1)" = "$1" ]; }; { [ "$1" = "$2" ] || plus_grande "$1" "$2"; } && printf "%s\n" "$3" | grep -qx "## $2" && plus_grande "$2" 1.36.0' _ "$b3_v" "$b3_livree" "$b3_cl"
verifier "ca13_changelog : la section décrit le comportement (F-11, rechargement à chaque tour, erreur sans arrêt), aucune migration de données, la migration « remplacer factory/ » et la relance unique d'une boucle ancienne" 0 "" bash -c 'for m in "F-11" "recharge le code à chaque tour" "Génération en erreur" "Aucune donnée" "remplacer \`factory/\`" "relancée une fois"; do grep -qF -e "$m" <<<"$1" || { echo "absent : $m"; exit 1; }; done' _ "$b3_cl_v"
verifier "ca13_upgrade : la section décrit le comportement, remplacer factory/, aucune clé ni donnée, et la boucle ancienne relancée une fois" 0 "" bash -c 'for m in "recharge le code à chaque tour" "Remplacez \`factory/\`" "aucune clé" "Aucune donnée" "relancée une fois"; do grep -qF -e "$m" <<<"$1" || { echo "absent : $m"; exit 1; }; done' _ "$b3_up_v"
verifier "ca13_readme : la version qui livre le rechargement est citée à la ligne du dashboard, et le compteur « 273 vérifications » périmé a disparu" 0 "" bash -c 'grep -qF -e "($3)" <<<"$1" && ! grep -qE "[0-9]+ vérifications" <<<"$2"' _ "$b3_readme_para" "$(lire_depot "$depot" factory/README.md)" "$b3_livree"

# ca14 : les cas de CA-01 à CA-11 et CS-01 à CS-05 figurent dans cette suite, leur nom contient l'identifiant, durées bornées, environnement isolé.
b3_cas="$(lire_depot "$depot" factory/scripts/tests/dashboard.sh | awk '/^if section "dashboard.sh --boucle : une génération par tour/ { p = 1 } /^if section "dashboard.sh : dépendances entre besoins/ { p = 0 } p')"
for b3_c in ca01 ca02 ca03 ca04 ca05 ca06 ca07 ca08 ca09 ca10 ca11 cs01 cs02 cs03 cs04 cs05; do
  verifier "ca14_${b3_c} figure dans la suite : un cas dont le nom commence par l'identifiant" 0 "" b3_motif "$b3_cas" "^verifier(_exact)? \"${b3_c}_"
done
b3_entete_suite="$(lire_suite_depot "$depot" | head -n 60)"
for b3_e in GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM HOME; do
  verifier "ca14_$b3_e isolé en tête de la suite (aucune configuration de l'utilisateur lue)" 0 "" b3_motif "$b3_entete_suite" "^export (.* )?$b3_e="
done
# PRD 008 CA-14, réécrit par le PRD 040 (CA-16) : aucun cas qui réussit n'attend 30 s. Un sondage ou une boucle de 30 s ou plus n'est accepté que comme limite de sécurité
# (au moins 120 s, soit 600 sondages de 0,2 s) dont l'expiration fait échouer le cas ; ni pause fixe ni boucle comptée de 30 s ou plus.
# Aucune exception : le contrôle de statuts doublé de ca09 (B8_LENT) attend un feu vert du cas, avec une trace d'abandon.
b3_attentes_bornees() { # b3_attentes_bornees <texte des cas> : faux, avec la ligne en cause, à la première attente refusée
  printf '%s\n' "$1" | LC_ALL=C awk '
    function refus(raison) { print raison " : " substr($0, 1, 160); exit 1 }
    /^[ \t]*#/ { next }
    /--boucle [0-9]+/ { l = $0; while (match(l, /--boucle [0-9]+/)) { if (substr(l, RSTART + 9, RLENGTH - 9) + 0 > 1) refus("boucle à plus de 1 s"); l = substr(l, RSTART + RLENGTH) } }
    { l = $0; while (match(l, /sleep [0-9]+(\.[0-9]+)?/)) { if (substr(l, RSTART + 6, RLENGTH - 6) + 0 >= 30) refus("pause de 30 s ou plus"); l = substr(l, RSTART + RLENGTH) } }
    /while \[ "\$[a-z]+" -lt [0-9]+ \]/ && /sleep [0-9]/ {
      match($0, /-lt [0-9]+/); n = substr($0, RSTART + 4, RLENGTH - 4); match($0, /sleep [0-9.]+/); if (n * substr($0, RSTART + 6, RLENGTH - 6) >= 30) refus("boucle comptée de 30 s ou plus") }
    match($0, /b8_attendre [0-9]+/) {
      n = substr($0, RSTART + 12, RLENGTH - 12) + 0
      if (n >= 150 && n < 600) refus("sondage de 30 s ou plus sous la limite de sécurité de 120 s")
      if ($0 !~ /\|\|[ \t]*(\{.*)?return 1/ && $0 !~ /; local r=\$\?/) refus("attente dont l\047expiration ne fait pas échouer le cas")
    }'
}
verifier "ca14_ca16_durées bornées : toute boucle valide est lancée à 1 s, aucun cas qui réussit n'attend 30 s" 0 "" b3_attentes_bornees "$b3_cas"
# ca16 : le contrôle lui-même, sur des lignes écrites pour lui (les mots sont dans des variables pour ne pas être pris pour des attentes de cette section)
b3_a8=b8_attendre; b3_s=sleep; b3_w=while; b3_b=--boucle
verifier "ca16_une limite de sécurité d'au moins 120 s dont l'expiration fait échouer le cas est acceptée" 0 "" b3_attentes_bornees "  $b3_a8 600 test -s x || { echo non; return 1; }"
for b3_m in "  $b3_s 30" "  $b3_s 120" "  $b3_a8 150 test -s x || return 1" "  $b3_a8 599 test -s x || return 1" "  $b3_a8 600 false || true" "  $b3_a8 600 false; true" \
  "  $b3_w [ \"\$i\" -lt 150 ]; do i=\$((i + 1)); $b3_s 0.2; done" "  scripts/dashboard.sh $b3_b 30"; do
  verifier "ca16_un cas réussi qui peut attendre 30 s est refusé : $b3_m" 1 "" b3_attentes_bornees "$b3_m"
done
b3_prd="$(lire_depot "$depot" docs/prd/008-boucle-dashboard-code-a-jour.md | grep '^- \*\*CA-14\*\*')"
verifier "ca16_PRD 008 CA-14 : le texte dit « aucun cas qui réussit n'attend 30 s »" 0 "" b3_a "$b3_prd" "aucun cas qui réussit n'attend 30 s"
verifier "ca16_PRD 008 CA-14 : l'ancien « aucun cas n'attend 30 s » a disparu" 1 "" b3_a "$b3_prd" "aucun cas n'attend 30 s"

# ca15 : la liste des cas de lecture de textes qui citaient l'ancienne phrase est justifiée dans l'issue, et plus aucun cas ne la cite.
b3_issue="$(lire_depot "$depot" docs/issues/008-03-cout-documentation-version.md)"
verifier "ca15_liste justifiée dans l'issue : une ligne CA-15 dans les Notes nomme les cas modifiés (ca26) et dit pourquoi" 0 "" b3_motif "$b3_issue" '^- [0-9-]+ : CA-15 .*ca26.*(citaient|ancienne phrase)'
verifier "ca15_aucun cas de ca26 ne cherche plus « reste à jour » dans les passages du dashboard" 1 "" b3_motif "$(lire_depot "$depot" factory/scripts/tests/dashboard.sh | grep -E '^(motifs_dashboard=|doc_motifs |for f in AGENTS.md)')" 'reste à jour'

# ca16 : la boucle livrée ne modifie, parmi les scripts, que les commentaires de l'en-tête de dashboard.sh (comparaison avec l'historique, commits de l'issue).
b3_ca16() { # b3_ca16 : pour chaque commit de la ligne « commits: » de l'issue, aucun script de factory/scripts/*.sh autre que dashboard.sh, et aucune ligne qui n'est pas un commentaire dans dashboard.sh
  depot_git "$depot" || { echo "historique Git absent (copie propre) : comparaison non faite"; return 0; }
  local liste c f n=0 a b
  liste="$(printf '%s\n' "$b3_issue" | sed -n 's/^commits: \[\(.*\)\]$/\1/p' | tr -d ',')"
  for c in $liste; do
    git -C "$depot" cat-file -e "$c^{commit}" 2>/dev/null || { echo "commit $c absent"; return 1; }
    n=$((n + 1))
    for f in $(git -C "$depot" diff-tree --no-commit-id --name-only -r "$c" -- 'factory/scripts/*' ':!factory/scripts/tests'); do
      [ "$f" = factory/scripts/dashboard.sh ] || { echo "$c modifie $f"; return 1; }
      a="$(git -C "$depot" show "$c^:$f" | grep -v '^#')"; b="$(git -C "$depot" show "$c:$f" | grep -v '^#')"
      [ "$a" = "$b" ] || { echo "$c modifie une ligne de code de $f"; return 1; }
    done
  done
  [ "$n" -gt 0 ] || { echo "aucun commit déclaré dans l'issue"; return 1; }
}
verifier "ca16_non-régression : les commits de l'issue ne changent que des commentaires de dashboard.sh (aucune ligne de code, aucun autre script) : page, statuts, etat-issues identiques" 0 "" b3_ca16
fi

if section "dashboard.sh : dépendances entre besoins sur la carte, documentation, version et non-régression (PRD 011, issue 011-03)" \
  AGENTS.md backlog.md docs/issues/ docs/issues/011-83-x.md docs/prd/011-dependances-entre-besoins.md docs/prd/p.md factory/CHANGELOG.md \
  factory/README.md factory/UPGRADE.md factory/VERSION factory/assets/pico.classless.min.css factory/scripts factory/scripts/criteres-sans-test.sh \
  factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/fin-issue.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh \
  factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh \
  factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table factory/scripts/tests \
  factory/scripts/verify-clean.sh factory/templates/AGENTS.md scripts/criteres-sans-test.sh scripts/dashboard.sh scripts/etat-issues.sh \
  scripts/statuts.sh; then
dd_page() { scripts/dashboard.sh --sortie "$racine_tmp/dd.html" > "$racine_tmp/dd.out" 2> "$racine_tmp/dd.err"; dd_code=$?; } # dd_page : dashboard du projet courant ; code dans $dd_code
dd_carte() { awk -v id="<strong>$1</strong>" '/<section id="besoins"/ { s = 1 } s && /<\/section>/ { exit } s && /class="carte/ && index($0, id) { print; exit }' "${2:-$racine_tmp/dd.html}" | sans_age; } # dd_carte <id> [page] : la ligne de la carte du besoin, sans son âge (PRD 016, 016-04)
dd_liens() { dd_carte "$@" | grep -o '<span class="detail">dépend de [^<]*</span>' | sed -e 's/<span class="detail">//' -e 's/<\/span>//'; } # dd_liens <id> [page] : les lignes « dépend de … » de la carte, une par ligne

# ca15 : une ligne « dépend de <id> (<statut>) » par dépendance, dans l'ordre de la cellule ; rien sans dépendance ni sans colonne
bs_depot
{ a18_ligne F-01 Fait '-'; a18_ligne F-09 Fait '-'; a18_ligne F-10 "À faire" 'F-09, F-01' "Décision F-10"; a18_ligne F-11 "À faire" '-'; a18_ligne F-12 "À faire" ''; } | dp_backlog
dd_page
verifier "ca15_carte_du_besoin : « dépend de F-09 (Fait) » puis « dépend de F-01 (Fait) », une ligne chacune, dans l'ordre de la cellule (code $dd_code)" 0 "" test "$dd_code|$(dd_liens F-10 | tr '\n' '/')" = "0|dépend de F-09 (Fait)/dépend de F-01 (Fait)/"
verifier "ca15_carte_du_besoin : la ligne « dépend de » est une ligne de détail de la carte, après le PRD et avant la description" 0 "" test -n "$(dd_carte F-10 | grep -F '<span class="detail">PRD : `docs/prd/p.md`</span><span class="detail">dépend de F-09 (Fait)</span><span class="detail">dépend de F-01 (Fait)</span><span class="detail desc">Décision F-10</span></div>')"
verifier "ca15_sans_dependance : cellules « - » et vide : aucune ligne « dépend de »" 0 "" test -z "$(dd_liens F-11)$(dd_liens F-12)$(dd_liens F-01)"
printf '%s\n' '| F-01 | B | P1 | Fait | `docs/prd/p.md` | F-09 |' '| F-09 | B | P1 | À faire | | F-01 |' | dp_backlog '| ID | Besoin | Priorité | Statut | PRD | Décisions |'
dd_page
verifier "ca15_sans_colonne : backlog sans colonne « Dépend de » : aucune ligne « dépend de » (F-09 en Décisions reste la description)" 0 "" test "$dd_code|$(dd_liens F-01)$(dd_liens F-09)|$(dd_carte F-01 | grep -c '<span class="detail desc">F-09</span>')" = "0||1"

# ca15 : les valeurs de la ligne « dépend de » sont neutralisées (PRD 004 RG-21) : caractères de contrôle retirés, tabulation en espace, 120 caractères au plus puis « … »
bs_depot
{ a18_ligne F-20 "À faire" "$(printf 'F-99\033[31mx, F-98\tz, ')$(printf 'y%.0s' $(seq 1 130))"; } | dp_backlog
dd_page
verifier "ca15_valeurs_neutralisees : ESC retiré, tabulation en espace, valeur de 130 caractères tronquée à 120 suivis de « … », aucun caractère de contrôle sur la carte" 0 "" test "$dd_code|$(dd_liens F-20 | tr '\n' '/')|$(dd_carte F-20 | LC_ALL=C grep -c '[[:cntrl:]]')" = "0|dépend de F-99[31mx (inconnu)/dépend de F-98 z (inconnu)/dépend de $(printf 'y%.0s' $(seq 1 120))… (inconnu)/|0"

# ca16 : dépendance absente, à statut hors table ou Abandonnée : « inconnu » ou le statut de la table, jamais une valeur libre
bs_depot
{ a18_ligne F-03 Zut '-'; a18_ligne F-04 Abandonnée '-' "Abandonné : x"; a18_ligne F-05 "En cours" '-'; a18_ligne F-10 "À faire" 'F-99, F-03, F-04, F-05'; } | dp_backlog
dd_page
verifier "ca16_statut_de_la_dependance : F-99 absent et F-03 à statut hors table = « inconnu », F-04 = « Abandonnée », F-05 = « En cours », dans l'ordre de la cellule (code $dd_code)" 0 "" test "$dd_code|$(dd_liens F-10 | tr '\n' '/')" = "0|dépend de F-99 (inconnu)/dépend de F-03 (inconnu)/dépend de F-04 (Abandonnée)/dépend de F-05 (En cours)/"
verifier "ca16_aucune_valeur_libre : le statut hors table « Zut » n'apparaît pas sur la carte qui en dépend" 0 "" test "$(dd_carte F-10 | grep -c Zut)" = 0

# ca16 : identifiant en double (RG-16 bis, D-79) : la ligne « dépend de » prend le statut de sa première ligne (« inconnu » s'il est hors table) ; chaque ligne garde sa carte
bs_depot
{ a18_ligne F-01 Fait '-' Premiere; a18_ligne F-01 "À faire" '-' Seconde; a18_ligne F-02 Zut '-'; a18_ligne F-02 "En cours" '-'; a18_ligne F-10 "À faire" 'F-01, F-02'; } | dp_backlog
dd_page
verifier "ca16_identifiant_en_double : F-01 (Fait puis À faire) donne « Fait », F-02 (Zut puis En cours) donne « inconnu » : statut de la première ligne (code $dd_code)" 0 "" test "$dd_code|$(dd_liens F-10 | tr '\n' '/')" = "0|dépend de F-01 (Fait)/dépend de F-02 (inconnu)/"
verifier "ca16_identifiant_en_double : chaque ligne garde sa carte (deux cartes F-01, descriptions Premiere puis Seconde)" 0 "" test "$(awk '/<section id="besoins"/ { s = 1 } s && /<\/section>/ { exit } s && /<strong>F-01<\/strong>/' "$racine_tmp/dd.html" | grep -o 'detail desc">[^<]*' | sort | tr '\n' '/')" = 'detail desc">Premiere/detail desc">Seconde/'

# ca17 : la description est « Décisions », jamais « Dépend de » ; colonnes lues par leur nom
st_depot
printf '%s\n' '| F-01 | B | P1 | À faire | | F-02 |' '| F-02 | B | P1 | À faire | | - |' | dp_backlog '| ID | Besoin | Priorité | Statut | PRD | Dépend de |'
dd_page
verifier "ca17_jamais_depend_de : sans colonne « Décisions », la colonne « Dépend de » (dernière) n'est pas la description : aucune description, la ligne « dépend de » seule" 0 "" test "$dd_code|$(dd_carte F-01 | grep -c 'detail desc')|$(dd_carte F-02 | grep -c 'detail desc')|$(dd_liens F-01)" = "0|0|0|dépend de F-02 (À faire)"
# ca17 : l'en-tête est la première ligne de chaque tableau, lu une seule fois : une cellule de données qui vaut « ID » (Besoin, Décisions) n'est pas un en-tête ;
# un second tableau de la section est lu par son propre en-tête (autre ordre)
bs_depot
{ printf '| F-01 | B1 | P1 | Fait | `docs/prd/p.md` | - | |\n'; printf '| F-02 | ID | P2 | À faire | `docs/prd/p.md` | - | D2 |\n'
  printf '| F-03 | B3 | P3 | À faire | `docs/prd/p.md` | F-01 | ID |\n'; printf '| F-04 | B4 | P4 | À faire | `docs/prd/p.md` | F-01 | Décision F-04 |\n'
  printf '\n| Statut | ID | Besoin | PRD | Priorité | Décisions | Dépend de |\n|--|--|--|--|--|--|--|\n| À faire | F-05 | B5 | | P5 | D5 | F-04 |\n'; } | dp_backlog
dd_page
dd_pp='<span class="detail">PRD : `docs/prd/p.md`</span>'
verifier "ca17_en_tete_une_fois : une ligne dont la cellule Besoin vaut « ID » reste une carte (F-02), exacte (code $dd_code)" 0 "" test "$dd_code|$(dd_carte F-02)" = "0|<div class=\"carte\"><strong>F-02</strong> <span class=\"titre\">ID</span><span class=\"detail\">P2</span>$dd_pp<span class=\"detail desc\">D2</span></div>"
verifier "ca17_en_tete_une_fois : une ligne dont la cellule Décisions vaut « ID » reste une carte (F-03), exacte" 0 "" test "$(dd_carte F-03)" = "<div class=\"carte\"><strong>F-03</strong> <span class=\"titre\">B3</span><span class=\"detail\">P3</span>$dd_pp<span class=\"detail\">dépend de F-01 (Fait)</span><span class=\"detail desc\">ID</span></div>"
verifier "ca17_en_tete_une_fois : la ligne suivante (F-04) est lue dans ses colonnes, carte exacte" 0 "" test "$(dd_carte F-04)" = "<div class=\"carte\"><strong>F-04</strong> <span class=\"titre\">B4</span><span class=\"detail\">P4</span>$dd_pp<span class=\"detail\">dépend de F-01 (Fait)</span><span class=\"detail desc\">Décision F-04</span></div>"
verifier "ca17_en_tete_une_fois : le second tableau est lu par son propre en-tête (F-05, carte exacte), aucune carte « ID » ni « B… » en identifiant" 0 "" test "$(dd_carte F-05)|$(grep -c '<strong>ID</strong>\|<strong>B[0-9]</strong>' "$racine_tmp/dd.html")" = "<div class=\"carte\"><strong>F-05</strong> <span class=\"titre\">B5</span><span class=\"detail\">P5</span><span class=\"detail\">dépend de F-04 (À faire)</span><span class=\"detail desc\">D5</span></div>|0"
# ca17 : un nom de colonne attendu absent de l'en-tête (RG-16 bis, D-79) : colonne lue à sa position historique (Besoin 2e, Priorité 3e, Statut 4e, PRD 5e) ;
# les colonnes nommées restent lues par leur nom (second tableau : ID et Besoin permutés, Statut et PRD sans nom)
bs_depot
{ printf '| F-01 | B1 | P1 | Fait | `docs/prd/p.md` | - | D1 |\n| F-02 | B2 | P2 | À faire | `docs/prd/p.md` | F-01 | D2 |\n'
  printf '\n| Besoin | ID | Priorité | X | Y | Dépend de | Décisions |\n|--|--|--|--|--|--|--|\n| B3 | F-03 | P3 | Fait | `docs/prd/p.md` | - | D3 |\n| B4 | F-04 | P4 | À faire | `docs/prd/p.md` | F-03 | D4 |\n'; } | dp_backlog '| ID | Libellé | Prio | État | Chemin | Dépend de | Décisions |'
dd_page
verifier "ca17_nom_absent : sans les noms Besoin, Priorité, Statut et PRD, la carte F-02 est lue aux positions historiques, exacte (code $dd_code)" 0 "" test "$dd_code|$(dd_carte F-02)" = "0|<div class=\"carte\"><strong>F-02</strong> <span class=\"titre\">B2</span><span class=\"detail\">P2</span>$dd_pp<span class=\"detail\">dépend de F-01 (Fait)</span><span class=\"detail desc\">D2</span></div>"
verifier "ca17_nom_absent : ID et Besoin lus par leur nom, Statut et PRD sans nom à leur position historique : carte F-04 exacte, aucune carte B3 ni B4 en identifiant" 0 "" test "$(dd_carte F-04)|$(grep -c '<strong>B[0-9]</strong>' "$racine_tmp/dd.html")" = "<div class=\"carte\"><strong>F-04</strong> <span class=\"titre\">B4</span><span class=\"detail\">P4</span>$dd_pp<span class=\"detail\">dépend de F-03 (Fait)</span><span class=\"detail desc\">D4</span></div>|0"
# ca17 : un nom repris dans l'en-tête se lit comme le contrôle (besoins_lire, lib-besoins.sh) : la dernière colonne de ce nom, sauf « Dépend de » (la première)
bs_depot
{ printf '| F-01 | Bx | P1 | Zut | `docs/prd/p.md` | - | - | Dx | Fait | D1 | B1 |\n'
  printf '| F-02 | Bx | P2 | Zut | `docs/prd/p.md` | F-01 | F-09 | Dx | À faire | D2 | B2 |\n'; } | dp_backlog '| ID | Besoin | Priorité | Statut | PRD | Dépend de | Dépend de | Décisions | Statut | Décisions | Besoin |'
dd_page
verifier "ca17_nom_repete : Besoin, Statut et Décisions lus dans leur dernière colonne, « Dépend de » dans sa première : carte F-02 exacte (code $dd_code)" 0 "" test "$dd_code|$(dd_carte F-02)" = "0|<div class=\"carte\"><strong>F-02</strong> <span class=\"titre\">B2</span><span class=\"detail\">P2</span>$dd_pp<span class=\"detail\">dépend de F-01 (Fait)</span><span class=\"detail desc\">D2</span></div>"
# ca17 : tableau sans en-tête (RG-16 bis) : lu aux positions historiques (ID 1re à PRD 5e colonne), sans « Dépend de », description = dernière cellule ;
# seul, puis après un tableau dont l'en-tête est dans un autre ordre (il n'hérite pas de ses colonnes)
bs_depot
printf '# Backlog\n\n## Besoins fonctionnels\n\n| F-01 | B1 | P1 | Fait | `docs/prd/p.md` | D1 |\n| F-02 | B2 | P2 | À faire | `docs/prd/p.md` | F-01 | D2 |\n' > backlog.md
dd_page
verifier "ca17_tableau_sans_en_tete : seul, cartes F-01 et F-02 exactes aux positions historiques, aucune ligne « dépend de » (code $dd_code)" 0 "" test "$dd_code|$(dd_carte F-01)|$(dd_carte F-02)" = "0|<div class=\"carte\"><strong>F-01</strong> <span class=\"titre\">B1</span><span class=\"detail\">P1</span>$dd_pp<span class=\"detail desc\">D1</span></div>|<div class=\"carte\"><strong>F-02</strong> <span class=\"titre\">B2</span><span class=\"detail\">P2</span>$dd_pp<span class=\"detail desc\">D2</span></div>"
{ printf '# Backlog\n\n## Besoins fonctionnels\n\n| Décisions | Dépend de | PRD | Statut | Priorité | Besoin | ID |\n|--|--|--|--|--|--|--|\n| D3 | - | `docs/prd/p.md` | Fait | P3 | B3 | F-03 |\n'
  printf '\n| F-04 | B4 | P4 | À faire | `docs/prd/p.md` | F-03 | D4 |\n'; } > backlog.md
dd_page
verifier "ca17_tableau_sans_en_tete : après un tableau à l'en-tête inversé, carte F-04 exacte aux positions historiques, F-03 lue par son en-tête, aucune carte « D… » ni « B… » en identifiant" 0 "" test "$dd_code|$(dd_carte F-04)|$(dd_carte F-03)|$(grep -c '<strong>[BD][0-9]</strong>' "$racine_tmp/dd.html")" = "0|<div class=\"carte\"><strong>F-04</strong> <span class=\"titre\">B4</span><span class=\"detail\">P4</span>$dd_pp<span class=\"detail desc\">D4</span></div>|<div class=\"carte\"><strong>F-03</strong> <span class=\"titre\">B3</span><span class=\"detail\">P3</span>$dd_pp<span class=\"detail desc\">D3</span></div>|0"
# ca17 : un en-tête est suivi d'une ligne de séparation (Markdown) : un fragment séparé du tableau par une ligne vide, sans séparation, dont la première ligne a
# « ID » dans la colonne Besoin, est lu aux positions historiques et garde ses cartes (F-05, F-06)
bs_depot
{ a18_ligne F-01 Fait '-' D1; printf '\n| F-05 | ID | P5 | À faire | `docs/prd/p.md` | D5 |\n| F-06 | B6 | P6 | À faire | `docs/prd/p.md` | D6 |\n'; } | dp_backlog
dd_page
verifier "ca17_en_tete_avec_separation : fragment sans ligne de séparation, cartes F-05 et F-06 exactes, aucune carte « B6 » en identifiant (code $dd_code)" 0 "" test "$dd_code|$(dd_carte F-05)|$(dd_carte F-06)|$(grep -c '<strong>B6</strong>' "$racine_tmp/dd.html")" = "0|<div class=\"carte\"><strong>F-05</strong> <span class=\"titre\">ID</span><span class=\"detail\">P5</span>$dd_pp<span class=\"detail desc\">D5</span></div>|<div class=\"carte\"><strong>F-06</strong> <span class=\"titre\">B6</span><span class=\"detail\">P6</span>$dd_pp<span class=\"detail desc\">D6</span></div>|0"
# ca17 : sans colonne « Décisions », un en-tête qui répète « Dépend de » : la dernière cellule, dans une colonne « Dépend de », n'est jamais la description (RG-16 bis)
bs_depot
printf '%s\n' '| F-01 | B1 | P1 | Fait | `docs/prd/p.md` | - | - |' '| F-02 | B2 | P2 | À faire | `docs/prd/p.md` | F-01 | F-09 |' | dp_backlog '| ID | Besoin | Priorité | Statut | PRD | Dépend de | Dépend de |'
dd_page
verifier "ca17_depend_de_repete : la seconde colonne « Dépend de » (dernière) n'est pas la description : carte F-02 exacte, sans description (code $dd_code)" 0 "" test "$dd_code|$(dd_carte F-02)" = "0|<div class=\"carte\"><strong>F-02</strong> <span class=\"titre\">B2</span><span class=\"detail\">P2</span>$dd_pp<span class=\"detail\">dépend de F-01 (Fait)</span></div>"
# ca17 : la dernière ligne du fichier est la première ligne d'un tableau et a une cellule « ID » : aucune séparation ne la suit, elle reste une carte (RG-16 bis, D-88)
bs_depot
{ a18_ligne F-01 Fait '-' D1; printf '\n| F-05 | ID | P5 | À faire | `docs/prd/p.md` | D5 |\n'; } | dp_backlog
dd_page
verifier "ca17_id_en_fin_de_fichier : la ligne « ID » en fin de fichier reste la carte F-05, exacte (code $dd_code)" 0 "" test "$dd_code|$(tail -n 1 backlog.md)|$(dd_carte F-05)" = "0|| F-05 | ID | P5 | À faire | \`docs/prd/p.md\` | D5 ||<div class=\"carte\"><strong>F-05</strong> <span class=\"titre\">ID</span><span class=\"detail\">P5</span>$dd_pp<span class=\"detail desc\">D5</span></div>"
# ca17 : ligne courte sous un en-tête qui répète « Dépend de » : sa dernière cellule est dans la première colonne « Dépend de », jamais la description (D-88)
bs_depot
printf '%s\n' '| F-01 | B1 | P1 | Fait | `docs/prd/p.md` | - | x | - |' '| F-02 | B2 | P2 | À faire | `docs/prd/p.md` | F-01 |' | dp_backlog '| ID | Besoin | Priorité | Statut | PRD | Dépend de | X | Dépend de |'
dd_page
verifier "ca17_ligne_courte_depend_de : la cellule F-01 de la première colonne « Dépend de », dernière de la ligne courte, n'est pas la description : carte F-02 exacte (code $dd_code)" 0 "" test "$dd_code|$(dd_carte F-02)" = "0|<div class=\"carte\"><strong>F-02</strong> <span class=\"titre\">B2</span><span class=\"detail\">P2</span>$dd_pp<span class=\"detail\">dépend de F-01 (Fait)</span></div>"
dd_permuter() { # dd_permuter : réécrit les lignes des tableaux de « ## Besoins fonctionnels » de backlog.md, cellules dans l'ordre inverse (même contenu, autres positions)
  garde_ecriture dd_permuter || return $?
  awk '/^## / { actif = ($0 ~ /^## Besoins fonctionnels/) } actif && /^\|/ { gsub(/\\\|/, "\001"); sub(/[[:space:]]+$/, ""); sub(/^\|/, ""); sub(/\|$/, ""); n = split($0, c, "|"); l = "|"; for (k = n; k >= 1; k--) l = l c[k] "|"; gsub(/\001/, "\\|", l); print l; next } { print }' backlog.md > backlog.permute && mv backlog.permute backlog.md
}
dd_sans_date() { grep -v '^<p>Généré le ' "$1"; } # dd_sans_date <page> : la page sans la date de génération
lire_depot "$depot" backlog.md > backlog.md
gd_ add -A; gd_ commit -q -m backlog
dd_page; cp "$racine_tmp/dd.html" "$racine_tmp/dd.reel.html"; dd_c1=$dd_code
dd_permuter; dd_page; dd_c2=$dd_code
verifier "ca17_autre_ordre : le backlog réel aux colonnes dans l'ordre inverse donne la même page (hors date), cartes, descriptions, liens et contrôle compris (codes $dd_c1 $dd_c2)" 0 "" test "$dd_c1|$dd_c2|$(diff <(dd_sans_date "$racine_tmp/dd.reel.html") <(dd_sans_date "$racine_tmp/dd.html") | head -c 400)" = "0|0|"
verifier "ca17_backlog_reel : le cas est réel (au moins dix cartes de besoin, au moins une ligne « dépend de »)" 0 "" test "$(awk '/<section id="besoins"/ { s = 1 } s && /<\/section>/ { exit } s && /class="carte/' "$racine_tmp/dd.reel.html" | wc -l | tr -d ' ')" -ge 10 -a "$(grep -c 'dépend de F-' "$racine_tmp/dd.reel.html")" -ge 1
# Avant la livraison : la page de la version d'avant (scripts de la factory au commit 368a460, juste avant 011-03) sur le même backlog réel, aux colonnes d'origine,
# est identique à celle d'aujourd'hui une fois retirées les lignes « dépend de » (seul ajout) : priorité, PRD, avancement, description et ordre des cartes inchangés.
dd_base="368a460" # propre à 011-03, à rebaser au prochain changement voulu (ce cas et ca22_non_regression comparent à ce commit figé)
if depot_git "$depot" && git -C "$depot" cat-file -e "$dd_base^{commit}" 2>/dev/null; then
  dd_avant="$racine_tmp/dd-avant"; rm -rf "$dd_avant"; mkdir -p "$dd_avant"; cp -R "$p/." "$dd_avant/"
  rm -rf "$dd_avant/factory/scripts"; mkdir -p "$dd_avant/factory/scripts"
  git -C "$depot" archive "$dd_base" factory/scripts | tar -x -C "$dd_avant" && rm -rf "$dd_avant/factory/scripts/tests"
  (cd "$dd_avant" && lire_depot "$depot" backlog.md > backlog.md && scripts/dashboard.sh --sortie "$racine_tmp/dd.avant.html" > /dev/null 2>&1); dd_c3=$?
  dd_sans_liens() { dd_sans_date "$1" | sans_controle | sans_feuilles | sed 's|<span class="detail">dépend de [^<]*</span>||g'; }
  verifier "ca17_avant_la_livraison : page d'avant 011-03 et page d'aujourd'hui identiques sur le backlog réel, hors lignes « dépend de », date et section de contrôle (code $dd_c3)" 0 "" test "$dd_c3|$(diff <(dd_sans_liens "$racine_tmp/dd.avant.html") <(dd_sans_liens "$racine_tmp/dd.reel.html") | head -c 400)" = "0|"
else
  ok "ca17_avant_la_livraison : historique Git absent (copie propre) : comparaison avec la version d'avant non faite"
fi

# ca18 : E15 et A18 dans la section de contrôle, code 0, un cycle ne fait pas boucler, 64 lignes « dépend de » au plus
bs_depot
dd_65="$(seq -f 'X-%02g' 1 65 | paste -sd, - | sed 's/,/, /g')"
{ a18_ligne F-01 "En cours" 'F-02, F-99'; a18_ligne F-02 "À faire" '-'; a18_ligne F-03 "À faire" 'F-04'; a18_ligne F-04 "À faire" 'F-03'; a18_ligne F-05 "À faire" "$dd_65"; } | dp_backlog
bs_issue 011-71 "En cours" F-01 feat/b
perl -e 'alarm 120; exec @ARGV' scripts/dashboard.sh --sortie "$racine_tmp/dd.html" > "$racine_tmp/dd.out" 2> "$racine_tmp/dd.err"; dd_code=$?
d5_section "$racine_tmp/dd.html" > "$racine_tmp/dd.section"
verifier "ca18_section_de_controle : chaque E15 (inconnu, cycle, plus de 64) et l'A18, code et texte exacts de RG-18, dans la section « Contrôle des statuts »" 0 "" ro_contient "$racine_tmp/dd.section" \
  "ERREUR E15 besoin F-01 : dépend de « F-99 », besoin inconnu du backlog" "ERREUR E15 besoin F-03 : dépendance en cycle (F-03, F-04)" "ERREUR E15 besoin F-04 : dépendance en cycle (F-03, F-04)" \
  "ERREUR E15 besoin F-05 : colonne « Dépend de » : plus de 64 identifiants" "AVIS A18 besoin F-01 : statut En cours alors que la dépendance F-02 est À faire"
verifier "ca18_code_du_dashboard : le dashboard termine (code 0, sans boucler sur le cycle F-03 F-04), rien sur la sortie d'erreur" 0 "" test "$dd_code|$(wc -c < "$racine_tmp/dd.err" | tr -d ' ')" = "0|0"
verifier "ca18_cycle_sur_la_carte : F-03 et F-04 portent chacun une seule ligne « dépend de » (l'autre, À faire)" 0 "" test "$(dd_liens F-03)|$(dd_liens F-04)" = "dépend de F-04 (À faire)|dépend de F-03 (À faire)"
verifier "ca18_64_lignes : une cellule de 65 identifiants n'affiche que 64 lignes « dépend de », de X-01 à X-64" 0 "" test "$(dd_liens F-05 | wc -l | tr -d ' ')|$(dd_liens F-05 | head -1)|$(dd_liens F-05 | tail -1)" = "64|dépend de X-01 (inconnu)|dépend de X-64 (inconnu)"

# cs03 : valeurs hostiles dans la cellule « Dépend de » et dans les statuts des besoins désignés : tout est échappé, dans les cartes et dans la section de contrôle
bs_depot
dd_img='<img src=x onerror=alert(1)>'; dd_scr='"><script>alert(1)</script>'; dd_amp="&amp;'"
{ a18_ligne F-01 "$dd_img" '-'; a18_ligne F-02 "$dd_scr" '-'; a18_ligne F-03 "$dd_amp" '-'
  a18_ligne F-10 "En cours" "F-01, F-02, F-03, $dd_img, $dd_scr, $dd_amp"; } | dp_backlog
bs_issue 011-71 "En cours" F-10 feat/b
dd_page
verifier "cs03_le_cas_est_reel : le dashboard réussit (code $dd_code), la carte de F-10 a six lignes « dépend de » et la section de contrôle cite les valeurs (E05, E15)" 0 "" test "$dd_code|$(dd_liens F-10 | wc -l | tr -d ' ')|$(d5_section "$racine_tmp/dd.html" | grep -c -F -e '&lt;img src=x onerror=alert(1)&gt;')" = "0|6|2"
verifier "cs03_echappement_des_cartes : identifiants échappés, statuts hors table affichés « inconnu » (aucune valeur libre)" 0 "" test "$(dd_liens F-10 | tr '\n' '/')" = "dépend de F-01 (inconnu)/dépend de F-02 (inconnu)/dépend de F-03 (inconnu)/dépend de &lt;img src=x onerror=alert(1)&gt; (inconnu)/dépend de &quot;&gt;&lt;script&gt;alert(1)&lt;/script&gt; (inconnu)/dépend de &amp;amp;&#39; (inconnu)/"
verifier "cs03_aucune_valeur_brute : aucune balise <img> ni <script> ni valeur brute (&amp;', alert(1)>) dans le corps de la page" 0 "" test "$(d5_brut "$racine_tmp/dd.html")" = 0
verifier "cs03_balises_de_la_page : les seules balises et les seuls attributs du corps sont ceux de la page" 0 "" test "$(d5_corps "$racine_tmp/dd.html" | grep -o '<[a-zA-Z][a-zA-Z0-9]*' | sort -u | tr '\n' ' ')|$(d5_corps "$racine_tmp/dd.html" | grep -o '<[^>]*>' | grep -o ' [a-zA-Z-]*="' | sort -u | tr '\n' ' ')" = "<body <div <h1 <h2 <h3 <li <main <p <section <span <strong <ul | class=\"  id=\" "

# ca19 : documentation (lue dans HEAD) : catalogue, colonne décrite pour le contrôle et la carte, en-têtes des scripts, plages de codes ; backlog.md non modifié
dd_rd="$(lire_depot "$depot" factory/README.md)"
verifier "ca19_catalogue : factory/README.md donne E15 avec son texte exact de RG-18 (trois textes)" 0 "" test "$(grep -c -x -F '| E15 | erreur | `besoin <id>` | `dépend de « <valeur> », besoin inconnu du backlog` \| `dépendance en cycle (<liste des besoins du cycle>)` \| `colonne « Dépend de » : plus de 64 identifiants` |' <<<"$dd_rd")" = 1
verifier "ca19_catalogue : factory/README.md donne A18 avec son texte exact de RG-18" 0 "" test "$(grep -c -x -F '| A18 | avis | `besoin <id>` | `statut <statut> alors que la dépendance <id> est <statut de la dépendance>` |' <<<"$dd_rd")" = 1
verifier "ca19_colonne_controle : factory/README.md, section du contrôle : la colonne « Dépend de » (repérée par son nom) donne E15 et A18" 0 "" test -n "$(grep -F 'La colonne « Dépend de »' <<<"$dd_rd" | grep -F 'repérée par son nom' | grep -F 'E15' | grep -F 'A18')"
verifier "ca19_colonne_carte : factory/README.md, guide du dashboard : ligne « dépend de <id> (<statut>) » sur la carte, colonnes lues par leur nom, description « Décisions »" 0 "" test -n "$(grep -F '`scripts/dashboard.sh`' <<<"$dd_rd" | grep -F '`dépend de <id> (<statut>)`' | grep -F 'lues par leur nom' | grep -F 'jamais « Dépend de »')"
dd_st="$(lire_depot "$depot" factory/scripts/statuts.sh | sed -n '1,/^set -/p')"; dd_db="$(lire_depot "$depot" factory/scripts/dashboard.sh | sed -n '1,/^set -/p')"
for dd_m in 'Dépend de' 'E15' 'A18' 'E01 à E15' 'A01 à A19'; do
  verifier "ca19_en-tête de statuts.sh : « $dd_m »" 0 "" contient "$dd_st" "$dd_m"
done
for dd_m in 'dépend de <id> (<statut>)' 'lues par leur nom' 'jamais la colonne « Dépend de »' 'E15' 'A18' 'inconnu'; do
  verifier "ca19_en-tête de dashboard.sh : « $dd_m »" 0 "" contient "$dd_db" "$dd_m"
done
for dd_f in AGENTS.md factory/templates/AGENTS.md; do
  verifier "ca19_plages : $dd_f, commande scripts/statuts.sh : « erreurs E01 à E15, avis A01 à A19 »" 0 "" contient "$(lire_depot "$depot" "$dd_f" | grep -F -e '- `scripts/statuts.sh')" "(erreurs E01 à E15, avis A01 à A19)"
done
# backlog.md est la propriété de l'utilisateur : aucun commit de cette livraison (message terminé par « (011-03) ») ne le modifie ; la phrase « pas encore contrôlé » est proposée, pas changée.
dd_commits() { git -C "$depot" log --no-merges --format=%H -E --grep='\(011-03\)$' "$@"; }
if depot_git "$depot" && [ -n "$(dd_commits)" ]; then
  verifier "ca19_backlog_non_modifie : aucun commit de 011-03 ne touche backlog.md ($(dd_commits | wc -l | tr -d ' ') commits lus)" 0 "" test -z "$(for c in $(dd_commits); do git -C "$depot" show --no-renames --name-only --format= "$c" -- backlog.md; done)"
else
  ok "ca19_backlog_non_modifie : historique Git de 011-03 absent (copie propre) : comparaison des commits non faite"
fi

# ca20 : version suivante libre (1.27.0, après 1.26.0 de 010-03, fusionnée avant : D-79), CHANGELOG, UPGRADE, README
dd_v="$(lire_depot "$depot" factory/VERSION | head -n1)"; dd_cl="$(lire_depot "$depot" factory/CHANGELOG.md)"; dd_upgrade="$(lire_depot "$depot" factory/UPGRADE.md)"
dd_entree="$(awk '/^## /{p = ($0 == "## 1.27.0")} p' <<<"$dd_cl")"
dd_up="$(awk -v v="(1.27.0)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p' <<<"$dd_upgrade")"
verifier "ca20_version : factory/VERSION ($dd_v) est au moins 1.27.0, la suivante libre après 1.26.0" 0 "" plus_recente_ou_egale "$dd_v" "1.27.0"
verifier "ca20_version : le CHANGELOG a une entrée 1.27.0, une seule fois" 0 "" test "$(grep -c -x '## 1.27.0' <<<"$dd_cl")" = 1
verifier "ca20_version : l'entrée 1.27.0 du CHANGELOG n'est précédée que de plus récentes ni suivie que de plus anciennes (1.26.0 de 010-03 en dessous)" 0 "" version_a_sa_place 1.27.0 "$dd_cl"
verifier "ca20_version : l'entrée 1.27.0 du CHANGELOG ne décrit pas le recueil des constats récurrents (entrée 1.26.0 de 010-03)" 1 "" contient "$dd_entree" 'constats-recurrents.md'
for dd_m in 'Dépend de' 'E15' 'A18' 'dépend de <id> (<statut>)' 'lues par leur nom' 'scripts/dashboard.sh' 'fin-issue.sh' 'Migration : remplacer `factory/`' 'aucune migration de données' \
  "Changement de comportement du dashboard : un tableau sans en-tête (première ligne sans cellule « ID », ou non suivie d'une ligne de séparation) est lu aux positions historiques" \
  'sauf un tableau sans en-tête (changement de comportement ci-dessus)'; do
  verifier "ca20_changelog : entrée 1.27.0 : « $dd_m »" 0 "" contient "$dd_entree" "$dd_m"
done
for dd_m in 'remplacez `factory/`' 'aucune migration de données' 'E15' 'A18' 'dépend de <id> (<statut>)' 'pas encore contrôlée' \
  "Changement de comportement du dashboard : un tableau sans en-tête (première ligne sans cellule « ID », ou non suivie d'une ligne de séparation) est lu aux positions historiques"; do
  verifier "ca20_upgrade : factory/UPGRADE.md, section 1.27.0 : « $dd_m »" 0 "" contient "$dd_up" "$dd_m"
done
verifier "ca20_upgrade : la première section de version de factory/UPGRADE.md est celle de factory/VERSION ($dd_v)" 0 "" test "$(grep -m1 -E '^## .*\([0-9]+\.[0-9]+\.[0-9]+\)$' <<<"$dd_upgrade" | sed -E 's/.*\(([0-9.]+)\)$/\1/')" = "$dd_v"
verifier "ca20_upgrade : la section 1.27.0 de factory/UPGRADE.md n'est précédée que de versions plus récentes ni suivie que de plus anciennes" 0 "" version_a_sa_place 1.27.0 "$dd_upgrade"
verifier "ca20_readme : factory/README.md mentionne la nouveauté (1.27.0) : « Dépendances entre besoins (1.27.0) »" 0 "" contient "$dd_rd" "**Dépendances entre besoins (1.27.0)**"
for dd_m in 'E15 et A18) (1.27.0)' "dont une dépendance n'est pas \`Fait\`) (1.27.0)" '**dépendances entre besoins** (1.27.0)' 'partagée avec le dashboard (1.27.0)' 'est contrôlée (1.27.0)'; do
  verifier "ca20_readme : factory/README.md, guides des scripts : « $dd_m »" 0 "" contient "$dd_rd" "$dd_m"
done
verifier "ca20_readme : factory/README.md ne cite 1.26.0 que pour la nouveauté de 010-03 (« Constats récurrents (1.26.0) »), jamais pour ce besoin" 0 "" test "$(grep -F '(1.26.0)' <<<"$dd_rd")" = "**Constats récurrents (1.26.0)**"


# ca21 : les cas du PRD 011 (CA-01 à CA-22, CS-01 à CS-04) sont dans la suite, nommés par leur identifiant ; dépôts jetables isolés ; criteres-sans-test.sh OK pour les trois issues
dd_suite() { suite_sections_precedentes "$suite_plat" "statuts.sh : colonne « Dépend de » et erreur E15 (PRD 011, issue 011-01)" "statuts.sh : colonne « Dépend de » et erreur E15 (PRD 011, issue 011-01)"; suite_sections_precedentes "$suite_plat" "statuts.sh : avis A18, besoin démarré avant ses dépendances (PRD 011, issue 011-02)"; }
dd_manquants() { local id sec; sec="$(dd_suite)"; for id in ca01 ca02 ca03 ca04 ca05 ca06 ca07 ca08 ca09 ca10 ca11 ca12 ca13 ca14 ca15 ca16 ca17 ca18 ca19 ca20 ca21 ca22 cs01 cs02 cs03 cs04; do
  grep -Eq "^[[:space:]]*verifier \"${id}_" <<<"$sec" || echo "$id"; done; }
verifier "ca21_suite : chaque critère CA-01 à CA-22 et CS-01 à CS-04 du PRD 011 a un cas nommé par son identifiant dans les sections du PRD 011" 0 "" test -z "$(dd_manquants)"
verifier "ca21_couverture : chaque critère du PRD 011 (26) est couvert par exactement une issue (couverture-prd.sh)" 0 "OK .*26 critère" "$depot/scripts/couverture-prd.sh" docs/prd/011-dependances-entre-besoins.md
for dd_i in 011-01 011-02 011-03; do
  verifier "ca21_criteres_sans_test : criteres-sans-test.sh $dd_i répond OK" 0 "^OK" sh -c 'cd "$1" && scripts/criteres-sans-test.sh "$2"' _ "$depot" "$dd_i"
done
verifier "ca21_isolement : GIT_CONFIG_GLOBAL et GIT_CONFIG_SYSTEM valent /dev/null, HOME est un dossier jetable de la suite" 0 "" d5_isole
verifier "ca21_depots_jetables : le projet courant est sous le dossier jetable de la suite, sans remote" 0 "" d5_jetable

# ca22 : non-régression : colonne « Dépend de » absente ou à « - » : statuts.sh, etat-issues.sh (sans option, --prochaine) et dashboard (hors section de contrôle et date)
# donnent les mêmes sorties et codes que la version d'avant 011-03 (scripts au commit 368a460) ; --prochaine ne dépend pas des dépendances entre besoins ; fin-issue.sh inchangé.
# Base figée (dd_base) : propre à 011-03, à rebaser au prochain changement voulu.
dd_projet() { # dd_projet <absente|tirets|non-terminees> : dépôt jetable à trois besoins et cinq issues (dépendances d'issues, une issue Fait, une En cours)
  garde_ecriture dd_projet || return $?
  bs_depot
  case "$1" in
    absente) printf '%s\n' '| F-01 | B1 | P1 | En cours | `docs/prd/p.md` | |' '| F-02 | B2 | P2 | En cours | `docs/prd/p.md` | Décision 2 |' '| F-03 | B3 | P3 | À faire | | |' | dp_backlog '| ID | Besoin | Priorité | Statut | PRD | Décisions |' ;;
    tirets) { a18_ligne F-01 "En cours" '-'; a18_ligne F-02 "En cours" '-' "Décision 2"; printf '| F-03 | B | P1 | À faire | | - | |\n'; } | dp_backlog ;;
    non-terminees) { a18_ligne F-01 "En cours" 'F-03'; a18_ligne F-02 "En cours" 'F-03, F-01' "Décision 2"; printf '| F-03 | B | P1 | À faire | | - | |\n'; } | dp_backlog ;;
  esac
  bs_issue 011-81 Fait F-01 feat/b; bs_issue 011-82 "En cours" F-01 feat/b; bs_issue 011-83 "À faire" F-02; bs_issue 011-84 "À faire" F-02; bs_issue 011-85 "À faire" F-01
  sed -i.bak 's/^depend_de: \[\]$/depend_de: [011-82]/' docs/issues/011-83-x.md && rm -f docs/issues/*.bak
}
dd_sorties() { # dd_sorties <sortie> : statuts.sh, etat-issues.sh, etat-issues.sh --prochaine et dashboard (hors section de contrôle et date) du projet courant, avec leurs codes
  { scripts/statuts.sh; echo "code $?"; scripts/etat-issues.sh; echo "code $?"; scripts/etat-issues.sh --prochaine; echo "code $?"
    scripts/dashboard.sh --sortie "$racine_tmp/dd-nr.html" >/dev/null 2>&1; echo "code $?"; d5_hors_section "$racine_tmp/dd-nr.html"; } > "$1" 2>&1
}
if depot_git "$depot" && git -C "$depot" cat-file -e "$dd_base^{commit}" 2>/dev/null; then
  for dd_cas in absente tirets; do
    dd_projet "$dd_cas"; dd_sorties "$racine_tmp/dd-nr.apres"
    rm -rf factory/scripts; git -C "$depot" archive "$dd_base" factory/scripts | tar -x -C . && rm -rf factory/scripts/tests
    dd_sorties "$racine_tmp/dd-nr.avant"
    verifier "ca22_non_regression : colonne « Dépend de » $dd_cas : statuts.sh, etat-issues.sh, --prochaine et dashboard (hors contrôle et date) identiques à la version d'avant 011-03" 0 "" test "$(diff "$racine_tmp/dd-nr.avant" "$racine_tmp/dd-nr.apres" | head -c 400)|$(grep -c '^code ' "$racine_tmp/dd-nr.apres")" = "|4"
  done
else
  ok "ca22_non_regression : historique Git absent (copie propre) : comparaison avec la version d'avant non faite"
fi
dd_projet tirets; dd_p1="$(scripts/etat-issues.sh --prochaine; echo "code $?")"; dd_projet non-terminees; dd_p2="$(scripts/etat-issues.sh --prochaine; echo "code $?")"
verifier "ca22_prochaine_inchangee : etat-issues.sh --prochaine identique avec et sans dépendances de besoins non terminées (RG-14, D-53) : $(tr '\n' ' ' <<<"$dd_p1")" 0 "" test "$dd_p1" = "$dd_p2" -a -n "$(grep -E '^011-8[0-9]$' <<<"$dd_p1")"
dd_avis="$(scripts/statuts.sh 2>&1 | grep -c '^AVIS A18 ')"
verifier "ca22_prochaine_inchangee : le cas est réel (trois A18 dans le dépôt aux dépendances non terminées : F-01 vers F-03, F-02 vers F-03 et F-01)" 0 "" test "$dd_avis" = 3
# fin-issue.sh : aucune ligne modifiée par le PRD 011 (commits de ses branches fusionnées « feat/011-0x-… », plus ceux de la branche courante si c'est celle de 011-03).
dd_fichiers_011() {
  local m; for m in $(git -C "$depot" log --merges --format=%H -E --grep="^Merge branch 'feat/011-0[1-3]-"); do git -C "$depot" diff --name-only "$m^1" "$m"; done
  case "$(git -C "$depot" symbolic-ref --short -q HEAD)" in feat/011-03-*) git -C "$depot" diff --name-only "$dd_base" HEAD ;; esac
}
if depot_git "$depot" && git -C "$depot" cat-file -e "$dd_base^{commit}" 2>/dev/null; then
  verifier "ca22_fin_issue_inchange : aucune modification de factory/scripts/fin-issue.sh par les branches du PRD 011 ($(dd_fichiers_011 | sort -u | wc -l | tr -d ' ') fichiers lus)" 0 "" test -n "$(dd_fichiers_011)" -a -z "$(dd_fichiers_011 | grep -x 'factory/scripts/fin-issue.sh')"
else
  ok "ca22_fin_issue_inchange : historique Git absent (copie propre) : comparaison non faite"
fi
fi
# PRD 016 / issue 016-02 : colonnes limitées au dashboard (compte, limite, signal de dépassement), clé refusée, ligne A19 du contrôle.
# Projets jetables sans git (statut effectif = statut de l'en-tête), limites par défaut (3) sauf mention.
if section "dashboard.sh : colonnes limitées, signal de dépassement et clés de limite (PRD 016, issue 016-02)" \
  backlog.md docs/issues docs/issues/ docs/issues/016-999-x.md factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh \
  factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh \
  factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh \
  factory/scripts/statuts.table scripts/dashboard.sh scripts/statuts.sh; then
cl_cles="WIP_LIMIT_ISSUES_IN_PROGRESS WIP_LIMIT_ISSUES_IN_REVIEW WIP_LIMIT_NEEDS_IN_PROGRESS"
cl_projet() { # cl_projet <issues En cours> <issues En revue> <besoins En cours> [issues À faire] : projet jetable (on s'y place), limites par défaut
  local k
  garde_ecriture cl_projet || return $?
  p="$(nouveau_projet)"; cd "$p" || exit 1
  { printf '# Backlog\n## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Décisions |\n|----|--------|----------|--------|-----|-----------|\n'
    k=0; while [ "$k" -lt "$3" ]; do k=$((k + 1)); printf '| F-%02d | B%d | P1 | En cours | | |\n' "$k" "$k"; done; } > backlog.md
  k=0; while [ "$k" -lt "$1" ]; do k=$((k + 1)); issue_id "$p" "$(printf '016-1%02d' "$k")" "En cours" PRD-016 "[CA-01]" "[]"; done
  k=0; while [ "$k" -lt "$2" ]; do k=$((k + 1)); issue_id "$p" "$(printf '016-2%02d' "$k")" "En revue" PRD-016 "[CA-01]" "[]"; done
  k=0; while [ "$k" -lt "${4:-0}" ]; do k=$((k + 1)); issue_id "$p" "$(printf '016-3%02d' "$k")" "À faire" PRD-016 "[CA-01]" "[]"; done
  rm -f dashboard.html
}
cl_titres() { grep '<h3' dashboard.html; }
# ca07 : compte/limite, textes « limite atteinte » et « limite dépassée », classe de signal seulement au dépassement
cl_ca07() {
  cl_projet 2 3 4 || return 1
  scripts/dashboard.sh > /dev/null || return 1
  [ "$(colonnes issues)" = "À faire (0)|En cours (2/3)|En revue (3/3) limite atteinte|Fait (0)|" ] || { colonnes issues; return 1; }
  [ "$(colonnes besoins)" = "À faire (0)|En clarification (0)|Spécifié (0)|En cours (4/3) limite dépassée|En revue (0)|Fait (0)|" ] || { colonnes besoins; return 1; }
  [ "$(cl_titres | grep -c 'limite-depassee')" = 1 ] || { cl_titres; return 1; }
  cl_titres | grep -Fx '<h3 class="statut-encours limite-depassee">En cours (4/3) <span class="limite">limite dépassée</span></h3>' > /dev/null || { cl_titres; return 1; }
  cl_titres | grep -Fx '<h3 class="statut-enrevue">En revue (3/3) <span class="limite">limite atteinte</span></h3>' > /dev/null || { cl_titres; return 1; }
  cl_titres | grep -Fx '<h3 class="statut-encours">En cours (2/3)</h3>' > /dev/null || { cl_titres; return 1; }
}
verifier "ca07_titres : issues 2/3, 3/3 « limite atteinte » sans classe de signal, besoins 4/3 « limite dépassée » avec la classe de signal" 0 "" cl_ca07
cl_ca07_sans_limite() {
  cl_projet 10 0 4 10 || return 1
  FACTORY_WIP_LIMIT_ISSUES_IN_PROGRESS=0 FACTORY_WIP_LIMIT_NEEDS_IN_PROGRESS=0 scripts/dashboard.sh > /dev/null || return 1
  cl_titres | grep -Fx '<h3 class="statut-encours">En cours (10)</h3>' > /dev/null || { cl_titres; return 1; }  # limite 0 : titre d'avant ce besoin
  cl_titres | grep -Fx '<h3 class="statut-encours">En cours (4)</h3>' > /dev/null || { cl_titres; return 1; }
  cl_titres | grep -Fx '<h3 class="statut-afaire">À faire (10)</h3>' > /dev/null || { cl_titres; return 1; }  # colonne non limitée
  [ "$(cl_titres | grep -c 'limite')" = 0 ] || { cl_titres; return 1; }
}
verifier "ca07_sans_limite : une limite à 0 ou une colonne non limitée (10 éléments) garde son titre d'avant, sans compte/limite ni signal" 0 "" cl_ca07_sans_limite
# ca08 : classe et texte dans les trois thèmes ; couleur de signal distincte des couleurs de titre dans chaque palette (clair, sombre, impression)
cl_palettes() { awk '/^:root \{$/ { on = 1; l = ""; next } on && /^\}$/ { if (l ~ /--st-afaire/) print l; on = 0; next } on { l = l " " $0 }' dashboard.html; }
cl_palette_distincte() { # une palette par ligne : la couleur de signal est définie et différente de chaque couleur de statut
  local ligne signal n=0 v
  while IFS= read -r ligne; do
    n=$((n + 1))
    signal="$(printf '%s' "$ligne" | grep -o -e '--limite-depassee-fond: #[0-9a-f]*' | sed 's/.*: //')"
    [ -n "$signal" ] || { echo "palette $n sans couleur de signal"; return 1; }
    for v in $(printf '%s' "$ligne" | grep -o -e '--st-[a-z]*: #[0-9a-f]*' | sed 's/.*: //'); do
      [ "$v" != "$signal" ] || { echo "palette $n : signal $signal identique à une couleur de statut"; return 1; }
    done
  done
  [ "$n" = "$1" ] || { echo "$n palettes au lieu de $1"; return 1; }
}
cl_ca08() { # cl_ca08 <thème> <palettes attendues>
  cl_projet 0 0 4 || return 1
  scripts/dashboard.sh --theme "$1" > /dev/null || return 1
  cl_titres | grep -Fx '<h3 class="statut-encours limite-depassee">En cours (4/3) <span class="limite">limite dépassée</span></h3>' > /dev/null || { cl_titres; return 1; }
  grep -F '.colonne h3.limite-depassee { background: var(--limite-depassee-fond); color: var(--limite-depassee-texte); }' dashboard.html > /dev/null || { echo "règle de style absente"; return 1; }
  cl_palettes | cl_palette_distincte "$2"
}
verifier "ca08_light : classe de signal et texte, couleur distincte dans la palette claire et à l'impression" 0 "" cl_ca08 light 2
verifier "ca08_dark : classe de signal et texte, couleur distincte dans la palette sombre et à l'impression" 0 "" cl_ca08 dark 2
verifier "ca08_auto : classe de signal et texte, couleur distincte dans les palettes claire, sombre et à l'impression" 0 "" cl_ca08 auto 3
# ca07 (RG-10 amendé, D-142) : le titre compte toutes les cartes de la colonne, éléments en erreur compris ; A19 ne compte que les éléments contrôlés
cl_ca07_erreur() {
  garde_ecriture cl_ca07_erreur || return $?
  cl_projet 3 0 0 || return 1
  printf -- '---\nid: 016-101\ntitre: Double\nprd: PRD-016\nstatut: En cours\ndepend_de: []\ncriteres: [CA-01]\nbranche:\n---\n' > docs/issues/016-999-x.md # identifiant déjà pris : E11
  scripts/dashboard.sh > /dev/null || return 1
  [ "$(colonnes issues)" = "À faire (0)|En cours (4/3) limite dépassée|En revue (0/3)|Fait (0)|" ] || { colonnes issues; return 1; }
  local controle; controle="$(scripts/statuts.sh)"
  printf '%s\n' "$controle" | grep -q '^ERREUR E11 ' || { echo "pas d'E11 : $controle"; return 1; }
  ! printf '%s\n' "$controle" | grep -q '^AVIS A19 colonne issues En cours' || { echo "A19 présent"; return 1; }
}
verifier "ca07_erreur : une issue En cours en erreur (E11) est comptée par le titre (4/3, limite dépassée) mais pas par A19 (RG-10 amendé)" 0 "" cl_ca07_erreur
# ca07 (CA-27 amendé) : le filtre des anciennes comparaisons ne retire que les lignes exactes de la feuille de style du signal
cl_ca07_filtre() {
  local page="$racine_tmp/cl-filtre.html"
  cl_projet 0 0 4 || return 1
  scripts/dashboard.sh > /dev/null || return 1
  [ "$(sans_controle < dashboard.html | grep -c -e '--limite-depassee' -e '{ background: var(--limite' -e '^\.limite {')" = 0 ] || { echo "lignes du signal restantes"; return 1; }
  { cat dashboard.html; printf '<h3 class="statut-afaire limite-depassee">À faire (1)</h3>\n<div class="carte limite-depassee">x</div>\n'; } > "$page"
  [ "$(sans_controle < "$page" | grep -c 'limite-depassee')" = "$(( $(sans_controle < dashboard.html | grep -c 'limite-depassee') + 2 ))" ] || { echo "classe hors feuille de style masquée"; return 1; }
}
verifier "ca07_filtre : sans_controle retire les lignes de la feuille de style du signal, pas une classe limite-depassee sur un titre ou une carte" 0 "" cl_ca07_filtre
# ca08 : à l'impression, le signal garde sa couleur (règle explicite dans @media print)
cl_ca08_impression() {
  cl_projet 0 0 4 || return 1
  scripts/dashboard.sh > /dev/null || return 1
  awk '/^@media print \{$/ { on = 1; next } on && /^\}$/ { on = 0 } on' dashboard.html | grep -Fx '  .colonne h3.limite-depassee { background: var(--limite-depassee-fond); color: var(--limite-depassee-texte); }' > /dev/null
}
verifier "ca08_impression : la feuille d'impression redonne au titre en dépassement sa couleur de signal et son texte" 0 "" cl_ca08_impression
# ca09 : clé refusée = 64, ligne de RG-02, rien sur la sortie standard, aucune page ; en --boucle : démarrage refusé, puis génération en erreur sans perdre la page
cl_refus() { # cl_refus <clé> <valeur> [--boucle 1]
  local cle="$1" valeur="$2"; shift 2
  cl_projet 1 0 0 || return 1
  env "FACTORY_$cle=$valeur" perl -e 'alarm 120; exec @ARGV' scripts/dashboard.sh "$@" > "$racine_tmp/cl.out" 2> "$racine_tmp/cl.err"; local code=$?
  [ "$code" -eq 64 ] || { echo "code $code au lieu de 64"; return 1; }
  [ ! -s "$racine_tmp/cl.out" ] || { echo "sortie standard : $(head -c 200 "$racine_tmp/cl.out")"; return 1; }
  [ "$(cat "$racine_tmp/cl.err")" = "$cle invalide : entier entre 0 et 999 attendu (voir .factory.conf, .factory.local.conf, FACTORY_$cle)." ] || { echo "message : $(head -c 300 "$racine_tmp/cl.err")"; return 1; }
  [ ! -e dashboard.html ] && [ ! -e marque ] || { echo "page ou marque écrite"; return 1; }
}
for cle in $cl_cles; do
  for v in '' -1 03 1000 3.5 trois '$(touch marque)'; do
    verifier "ca09_${cle}_« ${v} »_refusée_une_génération_64_ligne_exacte_aucune_page" 0 "" cl_refus "$cle" "$v"
  done
  verifier "ca09_${cle}_« trois »_refusée_au_démarrage_de_--boucle_64_aucune_page" 0 "" cl_refus "$cle" trois --boucle 1
done
cl_erreurs_64_au_moins() { test "$(grep -c 'Génération en erreur (code 64)' "$racine_tmp/b8.err")" -ge "$1"; } # le nombre d'essais en erreur de la boucle, relu à chaque sondage (un nouvel essai a eu lieu)
cl_page_inchangee() { [ "$(cksum < dashboard.html)" = "$cl_empreinte" ]; }
cl_boucle() {
  cl_projet 1 0 0 || return 1
  b8_lancer --boucle 1
  b8_attendre 600 test -s dashboard.html || { b8_arreter; echo "aucune page produite"; return 1; }
  printf 'WIP_LIMIT_ISSUES_IN_REVIEW=trois\n' > .factory.conf
  b8_attendre 600 grep -q 'Génération en erreur (code 64)' "$racine_tmp/b8.err" || { b8_arreter; echo "aucune génération en erreur"; return 1; }
  cl_empreinte="$(cksum < dashboard.html)"
  b8_attendre 600 cl_erreurs_64_au_moins 2 || { b8_arreter; echo "la boucle ne réessaie pas après l'erreur"; return 1; }
  kill -0 "$b8_pid" 2>/dev/null || { b8_arreter; echo "la boucle s'est arrêtée"; return 1; }
  cl_page_inchangee || { b8_arreter; echo "la page précédente n'est pas intacte"; return 1; }
  grep -Fx 'WIP_LIMIT_ISSUES_IN_REVIEW invalide : entier entre 0 et 999 attendu (voir .factory.conf, .factory.local.conf, FACTORY_WIP_LIMIT_ISSUES_IN_REVIEW).' "$racine_tmp/b8.err" > /dev/null || { b8_arreter; echo "ligne de RG-02 absente"; return 1; }
  printf 'WIP_LIMIT_ISSUES_IN_REVIEW=3\n' > .factory.conf
  b8_attendre 600 eval '! cl_page_inchangee' || { b8_arreter; echo "la boucle n'a pas réussi après correction"; return 1; }
  b8_arreter
}
verifier "ca09_boucle : clé rendue invalide = génération en erreur (64), page précédente intacte, boucle vivante, puis réussite dès que la clé est corrigée" 0 "" cl_boucle
# ca10 : la ligne A19 est dans « Contrôle des statuts », code de sortie 0
cl_ca10() {
  cl_projet 0 0 4 || return 1
  scripts/dashboard.sh > /dev/null; local code=$?
  [ "$code" -eq 0 ] || { echo "code $code"; return 1; }
  awk 'index($0, "<section id=\"controle-statuts\"") { on = 1 } on { print } on && /<\/section>/ { on = 0 }' dashboard.html \
    | grep -Fx '<li class="constat-avis">AVIS A19 colonne besoins En cours : 4 besoins pour une limite de 3</li>' > /dev/null || { echo "ligne A19 absente de la section"; return 1; }
}
verifier "ca10_a19 : la section « Contrôle des statuts » contient la ligne A19 exacte, code de sortie 0" 0 "" cl_ca10
fi
if section "dashboard.sh : prochaine issue prête à la limite de travail en cours (PRD 016, issue 016-03)" \
  docs/issues/016-001-x.md factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh \
  factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh \
  factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh \
  factory/scripts/statuts.table scripts/dashboard.sh; then
pd_mention() { # pd_mention <issues En cours> <limite> : génère le dashboard (issue prête 016-001) ; écrit la mention de la prochaine issue prête
  local k=0
  garde_ecriture pd_mention || return $?
  rat_depot
  issue_b 016-001 "À faire" ""
  while [ "$k" -lt "$1" ]; do k=$((k + 1)); issue_b "$(printf '016-1%02d' "$k")" "En cours" ""; done
  FACTORY_WIP_LIMIT_ISSUES_IN_PROGRESS="$2" scripts/dashboard.sh --sortie "$racine_tmp/pd.html" > /dev/null || return 1
  grep -o 'Prochaine issue prête : <strong>[^<]*</strong>' "$racine_tmp/pd.html" | sed 's/.*<strong>//; s/<.strong>//'
}
verifier_exact "ca12_limite_atteinte : 2 issues En cours pour une limite de 2 : « aucune : limite de travail en cours atteinte (2/2) »" 0 "aucune : limite de travail en cours atteinte (2/2)" pd_mention 2 2
verifier_exact "ca12_limite_depassee : 3 issues En cours pour une limite de 2 : le compte réel (3/2)" 0 "aucune : limite de travail en cours atteinte (3/2)" pd_mention 3 2
verifier_exact "ca12_sous_la_limite : 1 issue En cours pour une limite de 2 : l'issue prête, comme avant ce besoin" 0 "016-001" pd_mention 1 2
verifier_exact "ca12_limite_0 : limite 0 et 5 issues En cours : l'issue prête, comme avant ce besoin" 0 "016-001" pd_mention 5 0
pd_carte() { pd_mention 2 2 > /dev/null; grep -c 'class="carte prochaine' "$racine_tmp/pd.html" || true; }
verifier_exact "ca12_aucune_carte_marquee : à la limite, aucune carte n'est marquée prochaine" 0 "0" pd_carte
fi
# PRD 016 / issue 016-04 : âge des cartes, carte trop vieille, historique borné lu en un seul appel Git, données hostiles.
# Dépôts jetables ; « maintenant » est fixé par un `date` de substitution (ag_now), les dates de commit s'en déduisent : les âges sont exacts.
if section "dashboard.sh : âge des cartes, carte trop vieille et historique borné (PRD 016, issue 016-04)" \
  backlog.md docs/issues/ docs/issues/016-951-x.md docs/issues/016-952-x.md docs/issues/016-953-x.md docs/issues/016-954-x.md \
  docs/issues/016-961-x.md docs/issues/016-962-x.md docs/issues/016-963-x.md docs/issues/016-964-x.md docs/issues/016-965-x.md docs/issues/900-01-x.md \
  factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh \
  factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh \
  factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table scripts/dashboard.sh scripts/etat-issues.sh scripts/statuts.sh; then
ag_cles="MAX_AGE_ISSUES_IN_PROGRESS MAX_AGE_ISSUES_IN_REVIEW MAX_AGE_NEEDS_SPECIFIED HISTORY_DAYS HISTORY_COMMITS"
ag_bornes() { case "$1" in HISTORY_DAYS) echo "1 et 3650" ;; HISTORY_COMMITS) echo "1 et 100000" ;; *) echo "0 et 999" ;; esac; } # bornes d'une clé (RG-01)
ag_lancer() { # ag_lancer <clé> <valeur> [--boucle 1] : dashboard avec la clé en variable d'environnement ; ag_code, ag.out, ag.err
  local cle="$1" valeur="$2"; shift 2
  rm -f "$racine_tmp/ag.html" marque
  env "FACTORY_$cle=$valeur" perl -e 'alarm 120; exec @ARGV' scripts/dashboard.sh --sortie "$racine_tmp/ag.html" "$@" > "$racine_tmp/ag.out" 2> "$racine_tmp/ag.err"; ag_code=$?
}
ag_refuse() { # ag_refuse <clé> <valeur> [--boucle 1] : code 64, la ligne de RG-02 avec les bornes de la clé, rien sur la sortie standard, aucune page, aucun fichier « marque »
  local cle="$1" b
  ag_lancer "$@"; b="$(ag_bornes "$cle")"
  [ "$ag_code" -eq 64 ] || { echo "code $ag_code au lieu de 64"; return 1; }
  [ ! -s "$racine_tmp/ag.out" ] || { echo "sortie standard : $(head -c 200 "$racine_tmp/ag.out")"; return 1; }
  [ "$(cat "$racine_tmp/ag.err")" = "$cle invalide : entier entre ${b% et *} et ${b#* et } attendu (voir .factory.conf, .factory.local.conf, FACTORY_$cle)." ] || { echo "message : $(head -c 300 "$racine_tmp/ag.err")"; return 1; }
  [ ! -e "$racine_tmp/ag.html" ] && [ ! -e marque ] || { echo "page ou marque écrite"; return 1; }
}
ag_accepte() { # ag_accepte <clé> <valeur> : code 0, aucune erreur, une page
  ag_lancer "$@"
  [ "$ag_code" -eq 0 ] && [ ! -s "$racine_tmp/ag.err" ] && [ -s "$racine_tmp/ag.html" ] || { echo "code $ag_code, erreur : $(head -c 200 "$racine_tmp/ag.err")"; return 1; }
}
rat_depot
for cle in $ag_cles; do
  for v in $([ "$cle" = HISTORY_DAYS ] && echo "1 3650" || { [ "$cle" = HISTORY_COMMITS ] && echo "1 100000" || echo "0 999"; }); do
    verifier "ca15_${cle}_${v}_acceptée_borne_incluse_code_0_une_page" 0 "" ag_accepte "$cle" "$v"
  done
  for v in '' -1 03 3.5 1e3 0x10 '３' trois '$(touch marque)'; do
    verifier "ca15_${cle}_« ${v} »_refusée_code_64_ligne_de_RG-02_aucune_page" 0 "" ag_refuse "$cle" "$v"
  done
  case "$cle" in
    MAX_AGE_*) verifier "ca15_${cle}_1000_refusée_hors_bornes_code_64_ligne_de_RG-02_aucune_page" 0 "" ag_refuse "$cle" 1000 ;;
    HISTORY_DAYS) for v in 0 3651; do verifier "ca15_${cle}_${v}_refusée_hors_bornes_code_64_ligne_de_RG-02_aucune_page" 0 "" ag_refuse "$cle" "$v"; done ;;
    HISTORY_COMMITS) for v in 0 100001; do verifier "ca15_${cle}_${v}_refusée_hors_bornes_code_64_ligne_de_RG-02_aucune_page" 0 "" ag_refuse "$cle" "$v"; done ;;
  esac
  verifier "ca15_${cle}_« trois »_refusée_au_démarrage_de_--boucle_64_aucune_page" 0 "" ag_refuse "$cle" trois --boucle 1
done
# --- âge d'une carte (RG-16 à RG-18) : dépôts jetables, « maintenant » fixé par un date de substitution, dates de commit déduites de lui ---
ag_now="$(date +%s)"; ag_date_reel="$(command -v date)"; mkdir -p "$racine_tmp/ag-date"
printf '#!/bin/sh\n[ "$*" = "+%%s" ] && { echo "$AG_NOW"; exit 0; }\nexec "%s" "$@"\n' "$ag_date_reel" > "$racine_tmp/ag-date/date"; chmod +x "$racine_tmp/ag-date/date"
ag_page() { PATH="$racine_tmp/ag-date:$PATH" AG_NOW="$ag_now" scripts/dashboard.sh --sortie "$racine_tmp/ag.html" > "$racine_tmp/ag.out" 2> "$racine_tmp/ag.err"; ag_code=$?; }
ag_commit() { # ag_commit <secondes avant maintenant> [message] : valide tout, avec cette date de commit
  garde_ecriture ag_commit || return $?
  local d="$((ag_now - $1)) +0000"
  gd_ add -A; GIT_AUTHOR_DATE="$d" GIT_COMMITTER_DATE="$d" gd_ commit -qm "${2:-c}" --allow-empty
}
ag_commit_brut() { # ag_commit_brut <date « epoch fuseau » ou texte> <message> : valide tout par un objet commit forgé (la date n'est pas contrôlée par git)
  garde_git ag_commit_brut || return $?
  local tree parent sha
  gd_ add -A; tree="$(git write-tree)"; parent="$(git rev-parse -q --verify HEAD || true)"
  sha="$(printf 'tree %s\n%sauthor t <t@t> %s\ncommitter t <t@t> %s\n\n%s\n' "$tree" "${parent:+parent $parent$'\n'}" "$1" "$1" "$2" | git hash-object -t commit -w --stdin --literally)" || return 1
  gd_ update-ref refs/heads/develop "$sha"
}
ag_issue() { # ag_issue <id> <statut> [texte de la ligne commits] : docs/issues/<id>-x.md
  garde_ecriture ag_issue || return $?
  printf -- '---\nid: %s\ntitre: T%s\nbesoin: F-99\nstatut: %s\nbranche:\ndepend_de: []\ncommits: %s\n---\n\n## Objectif\nO.\n' "$1" "$1" "$2" "${3:-[]}" > "docs/issues/$1-x.md"
}
ag_besoins() { # ag_besoins <N|A> <id|statut|décisions>... : backlog.md (A : colonnes dans un autre ordre)
  garde_ecriture ag_besoins || return $?
  local ordre="$1" b id st dec; shift
  if [ "$ordre" = A ]; then printf '# Backlog\n## Besoins fonctionnels\n\n| Statut | ID | Décisions | Besoin | Priorité | PRD |\n|---|---|---|---|---|---|\n' > backlog.md
  else printf '# Backlog\n## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Décisions |\n|----|--------|----------|--------|-----|-----------|\n' > backlog.md; fi
  for b in "$@"; do
    IFS='|' read -r id st dec <<< "$b"
    if [ "$ordre" = A ]; then printf '| %s | %s | %s | B%s | P1 | |\n' "$st" "$id" "$dec" "$id" >> backlog.md; else printf '| %s | B%s | P1 | %s | | %s |\n' "$id" "$id" "$st" "$dec" >> backlog.md; fi
  done
}
ag_age() { # ag_age <id> : le texte de l'âge de la carte (balise « detail age »), vide s'il n'y en a pas
  carte_de "$1" "$racine_tmp/ag.html" | grep -o '<span class="detail age">[^<]*</span>' | sed -e 's/<[^>]*>//g' -e 's/&lt;/</g'
}
ag_attendu() { # ag_attendu <id> <texte attendu> : l'âge de la carte est exactement ce texte, la génération a réussi sans rien écrire sur la sortie d'erreur
  local a; a="$(ag_age "$1")"
  [ "$ag_code" -eq 0 ] && [ ! -s "$racine_tmp/ag.err" ] || { echo "code $ag_code : $(head -c 200 "$racine_tmp/ag.err")"; return 1; }
  [ "$a" = "$2" ] || { echo "carte $1 : « $a » au lieu de « $2 »"; return 1; }
}
# ca16 : le dernier changement du champ statut compte, pas une autre modification du fichier ; les colonnes du backlog se lisent par leur nom
ag_ca16() { # ag_ca16 <N|A> <secondes depuis le passage de l'issue à En cours> <secondes depuis le passage du besoin à Spécifié>
  rat_depot
  ag_besoins "$1" "F-99|À faire|"; ag_issue 016-901 "À faire"; ag_commit $((20 * 86400)) "création"
  ag_besoins "$1" "F-99|Spécifié|"; ag_commit "$3" "besoin spécifié"
  ag_issue 016-901 "En cours"; ag_commit "$2" "issue en cours"
  ag_issue 016-901 "En cours" "[abc1234]"; ag_besoins "$1" "F-99|Spécifié|décision notée"; ag_commit 86400 "autres champs"
  ag_page
  ag_attendu 016-901 "$4" && ag_attendu F-99 "$5"
}
verifier "ca16_age_du_statut_et_non_du_dernier_commit : issue En cours depuis 3 j (commits modifié hier), besoin Spécifié depuis 10 j (Décisions modifiée hier)" 0 "" ag_ca16 N $((3 * 86400)) $((10 * 86400)) "âge : 3 j" "âge : 10 j"
verifier "ca16_colonnes_du_backlog_dans_un_autre_ordre : même résultat" 0 "" ag_ca16 A $((3 * 86400)) $((10 * 86400)) "âge : 3 j" "âge : 10 j"
verifier "ca16_cinq_heures : un changement il y a 5 heures donne « âge : < 1 j »" 0 "" ag_ca16 N $((5 * 3600)) $((5 * 3600)) "âge : < 1 j" "âge : < 1 j"
# ca17 : l'âge d'une issue dont le statut vient de sa branche retenue est lu sur cette branche ; une branche non retenue et un commit de fusion ne sont pas lus
ag_ca17() { # ag_ca17 <base|copie|fusion>
  garde_git ag_ca17 || return $?
  rat_depot
  ag_besoins N "F-99|En cours|"; ag_issue 016-902 "À faire"; ag_commit $((6 * 86400)) "création"
  gd_ switch -q -c feat/016-902-x; ag_issue 016-902 "En cours"; ag_commit 216000 "passage à En cours sur la branche"
  gd_ switch -q develop
  case "$1" in
    copie) gd_ switch -q -c copie/autre feat/016-902-x; ag_issue 016-902 "En cours" "[copie]"; ag_commit 3600 "copie plus récente"; gd_ switch -q develop ;;
    fusion) ag_issue 016-903 "À faire"; ag_commit 86400 "autre issue"; gd_ merge -q --no-ff -m fusion feat/016-902-x; GIT_COMMITTER_DATE="$((ag_now - 7200)) +0000" gd_ commit -q --amend -m fusion --no-edit ;;
  esac
  ag_page
  ag_attendu 016-902 "âge : 2 j" && [ "$(colonne_de 016-902 "$racine_tmp/ag.html")" = "En cours" ] || { echo "colonne : $(colonne_de 016-902 "$racine_tmp/ag.html")"; return 1; }
}
verifier "ca17_age_lu_sur_la_branche : issue À faire au dossier courant, En cours depuis 2 j et demi sur sa branche déduite : « âge : 2 j » dans la colonne En cours" 0 "" ag_ca17 base
verifier "ca17_branche_non_retenue : la même transition copiée sur une branche plus récente non retenue n'est pas lue" 0 "" ag_ca17 copie
verifier "ca17_commit_de_fusion : un commit de fusion (plus récent) ne donne pas l'âge, la transition du commit fusionné oui" 0 "" ag_ca17 fusion
ag_ca17_fusion_seule() { # le changement n'apparaît que dans le commit de fusion (résolution à la main) : jamais lu
  garde_git ag_ca17_fusion_seule || return $?
  rat_depot
  ag_besoins N "F-99|En cours|"; ag_issue 016-902 "À faire"; ag_commit $((6 * 86400)) "création"
  gd_ switch -q -c lateral; ag_issue 016-902 "À faire" "[autre]"; ag_commit $((5 * 86400)) "autre champ sur la branche"
  gd_ switch -q develop; ag_issue 016-903 "À faire"; ag_commit $((4 * 86400)) "autre issue"
  gd_ merge -q --no-ff --no-commit lateral >/dev/null 2>&1; ag_issue 016-902 "En cours" "[autre]"; git add -A
  GIT_AUTHOR_DATE="$((ag_now - 86400)) +0000" GIT_COMMITTER_DATE="$((ag_now - 86400)) +0000" gd_ commit -q -m "fusion qui change le statut"
  ag_page
  ag_attendu 016-902 "âge : < 1 j (statut non commité)"
}
verifier "ca17_fusion_seule : un statut qui n'apparaît que dans le commit de fusion n'est lu comme aucun changement (le dernier changement lu est la création : « statut non commité », pas l'âge de la fusion)" 0 "" ag_ca17_fusion_seule
# ca19 : cas limites
ag_ca19() {
  rat_depot
  ag_besoins N "F-99|En cours|"; ag_issue 016-911 "À faire"; ag_issue 016-913 "En cours"; ag_commit $((120 * 86400)) "ancien"
  ag_issue 016-911 "En cours"; ag_commit $((10 * 86400)) "016-911 passée En cours"
  ag_issue 016-913 "En cours" "[x]"; ag_commit 86400 "autre champ"
  ag_issue 016-914 "En cours"; ag_commit -86400 "commit daté dans le futur"
  ag_issue 016-911 "En revue" # modification sans commit
  ag_issue 016-912 "En cours" # fichier jamais commité
  ag_page
  ag_attendu 016-911 "âge : < 1 j (statut non commité)" && ag_attendu 016-912 "âge inconnu" && ag_attendu 016-913 "âge inconnu" && ag_attendu 016-914 "âge : < 1 j" || return 1
  ! grep -q 'trop vieille' "$racine_tmp/ag.html" || { echo "carte signalée trop vieille"; return 1; }
}
verifier "ca19_cas_limites : statut modifié sans commit, fichier jamais commité, dernier changement à 120 jours, commit dans le futur : textes exacts, aucune carte trop vieille, code 0" 0 "" ag_ca19
ag_ca19_sans_commit() {
  rat_depot
  ag_besoins N "F-99|En cours|"; ag_issue 016-915 "En cours"
  ag_page
  ag_attendu 016-915 "âge inconnu" && ag_attendu F-99 "âge inconnu"
}
verifier "ca19_depot_sans_commit : « âge inconnu » sur toutes les cartes, code 0" 0 "" ag_ca19_sans_commit
# ca18 : carte trop vieille = âge strictement au-dessus du seuil de sa colonne (issues En cours 2 j, En revue 1 j, besoins Spécifié 14 j) ; jamais pour les autres colonnes
ag_ca18_depot() { # dépôt de la fixture de CA-18 : un commit par carte, à son âge
  rat_depot
  ag_besoins N; ag_issue 016-925 "À faire"; ag_commit $((60 * 86400)) "issue À faire de 60 j"
  ag_besoins N "F-92|En cours|"; ag_commit $((30 * 86400)) "besoin En cours de 30 j"
  ag_besoins N "F-92|En cours|" "F-91|Spécifié|"; ag_commit $((15 * 86400)) "besoin Spécifié de 15 j"
  ag_besoins N "F-92|En cours|" "F-91|Spécifié|" "F-93|En revue|"; ag_commit $((10 * 86400)) "besoin En revue de 10 j"
  ag_issue 016-922 "En cours"; ag_commit $((3 * 86400)) "issue En cours de 3 j"
  ag_issue 016-924 "En revue"; ag_commit $((86400 + 3600)) "issue En revue de 1 j et 1 h"
  ag_issue 016-923 "En revue"; ag_issue 016-921 "En cours"; ag_commit 86400 "issue En revue de 1 j exactement, issue En cours de 1 j"
}
ag_vieille() { # ag_vieille <id> : le texte du signal de la carte (balise « marqueur-vieille »), vide sans signal
  carte_de "$1" "$racine_tmp/ag.html" | grep -o '<span class="marqueur marqueur-vieille">[^<]*</span>' | sed 's/<[^>]*>//g'
}
ag_signaux() { # ag_signaux <id=texte attendu (vide : aucun signal)>... : chaque carte porte exactement ce signal
  local c a
  for c in "$@"; do
    a="$(ag_vieille "${c%%=*}")"
    [ "$a" = "${c#*=}" ] || { echo "carte ${c%%=*} : signal « $a » au lieu de « ${c#*=} »"; return 1; }
  done
}
ag_ca18() { # ag_ca18 : seuils par défaut
  ag_ca18_depot; ag_page
  ag_signaux "016-921=" "016-922=trop vieille (seuil 2 j)" "016-923=" "016-924=trop vieille (seuil 1 j)" "016-925=" "F-91=trop vieille (seuil 14 j)" "F-92=" "F-93=" || return 1
  ag_attendu F-92 "âge : 30 j" && ag_attendu F-93 "âge : 10 j" && ag_attendu 016-923 "âge : 1 j" && ag_attendu 016-925 "âge : 60 j" || return 1
  [ "$(grep -c 'marqueur-vieille">' "$racine_tmp/ag.html")" = 3 ] || { echo "nombre de signaux : $(grep -c 'marqueur-vieille">' "$racine_tmp/ag.html")"; return 1; }
  grep -Fx '.marqueur-vieille { background: var(--limite-depassee-fond); color: var(--limite-depassee-texte); }' "$racine_tmp/ag.html" > /dev/null || { echo "règle de style absente"; return 1; }
}
verifier "ca18_seuils_par_defaut : seules l'issue En cours de 3 j, l'issue En revue de 1 j et 1 h et le besoin Spécifié de 15 j sont trop vieilles ; 1 j exactement et les colonnes sans seuil n'ont aucun signal" 0 "" ag_ca18
ag_ca18_zero() { # ag_ca18_zero <clé> <id signalé par défaut> : la clé à 0 supprime le signal de sa colonne, et d'elle seule
  ag_ca18_depot; PATH="$racine_tmp/ag-date:$PATH" AG_NOW="$ag_now" env "FACTORY_$1=0" scripts/dashboard.sh --sortie "$racine_tmp/ag.html" > /dev/null 2>&1 || return 1
  [ -z "$(ag_vieille "$2")" ] || { echo "$2 signalée avec le seuil à 0"; return 1; }
  [ "$(grep -c 'marqueur-vieille">' "$racine_tmp/ag.html")" = 2 ] || { echo "nombre de signaux : $(grep -c 'marqueur-vieille">' "$racine_tmp/ag.html")"; return 1; }
}
verifier "ca18_seuil_0_issues_en_cours : MAX_AGE_ISSUES_IN_PROGRESS=0 : aucun signal dans la colonne, les deux autres signaux restent" 0 "" ag_ca18_zero MAX_AGE_ISSUES_IN_PROGRESS 016-922
verifier "ca18_seuil_0_issues_en_revue : MAX_AGE_ISSUES_IN_REVIEW=0 : aucun signal dans la colonne, les deux autres signaux restent" 0 "" ag_ca18_zero MAX_AGE_ISSUES_IN_REVIEW 016-924
verifier "ca18_seuil_0_besoins_specifie : MAX_AGE_NEEDS_SPECIFIED=0 : aucun signal dans la colonne, les deux autres signaux restent" 0 "" ag_ca18_zero MAX_AGE_NEEDS_SPECIFIED F-91
ag_ca18_seuil_regle() { # le seuil réglé s'applique : 3 j pour les issues En cours = pas de signal à 3 j exactement ; affiché dans le texte
  ag_ca18_depot; PATH="$racine_tmp/ag-date:$PATH" AG_NOW="$ag_now" FACTORY_MAX_AGE_ISSUES_IN_PROGRESS=3 FACTORY_MAX_AGE_NEEDS_SPECIFIED=9 scripts/dashboard.sh --sortie "$racine_tmp/ag.html" > /dev/null 2>&1 || return 1
  ag_signaux "016-922=" "F-91=trop vieille (seuil 9 j)" "016-924=trop vieille (seuil 1 j)"
}
verifier "ca18_seuil_regle : seuil des issues En cours à 3 (3 j exactement : pas de signal), seuil des besoins à 9 (texte « seuil 9 j »)" 0 "" ag_ca18_seuil_regle
# ca20 : un seul appel Git pour l'âge, quelles que soient les tailles ; historique borné en jours et en commits, bornes réglables
ag_git_compteur() { mkdir -p "$racine_tmp/ag-git"; printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s"\nexec "%s" "$@"\n' "$racine_tmp/ag-git.log" "$(command -v git)" > "$racine_tmp/ag-git/git"; chmod +x "$racine_tmp/ag-git/git"; }
ag_commits() { # ag_commits <n> <âge en secondes du premier> <pas en secondes> : n commits (fast-import) qui modifient docs/issues/900-01-x.md, du plus ancien au plus récent ; le dépôt a déjà un commit
  garde_git ag_commits || return $?
  local k=0
  {
    while [ "$k" -lt "$1" ]; do
      k=$((k + 1))
      printf 'commit refs/heads/develop\ncommitter t <t@t> %s +0000\ndata 1\nm\n' "$((ag_now - $2 + (k - 1) * $3))"
      [ "$k" -gt 1 ] || printf 'from refs/heads/develop^0\n'
      printf 'M 100644 inline docs/issues/900-01-x.md\ndata %s\n%s\n' "$((38 + ${#k}))" "$(printf -- '---\nid: 900-01\nstatut: Fait\n---\nrang %s' "$k")"
    done
  } | git fast-import --quiet && git read-tree --reset -u HEAD
}
ag_ca20() { # ag_ca20 <issues> <besoins> <branches retenues> <commits> : écrit « appels de l'historique|appels au total|arguments de l'appel de l'historique » d'une génération
  local n="$1" m="$2" b="$3" k=0 id lignes=()
  rat_depot
  while [ "$k" -lt "$m" ]; do k=$((k + 1)); lignes+=("F-$k|En cours|"); done
  ag_besoins N ${lignes[@]+"${lignes[@]}"}
  k=0; while [ "$k" -lt "$n" ]; do k=$((k + 1)); ag_issue "$(printf '017-%02d' "$k")" "En cours"; done
  ag_commit $((3 * 86400)) "issues et besoins"
  k=0; while [ "$k" -lt "$b" ]; do k=$((k + 1)); gd_ branch "feat/$(printf '017-%02d' "$k")-x"; done
  [ "$4" -le 1 ] || ag_commits "$4" 86400 1
  ag_git_compteur; : > "$racine_tmp/ag-git.log"
  PATH="$racine_tmp/ag-git:$racine_tmp/ag-date:$PATH" AG_NOW="$ag_now" scripts/dashboard.sh --sortie "$racine_tmp/ag.html" > /dev/null 2>&1 || return 1
  printf '%s|%s|%s' "$(grep -c -e '--unified=100000' "$racine_tmp/ag-git.log")" "$(wc -l < "$racine_tmp/ag-git.log" | tr -d ' ')" "$(grep -e '--unified=100000' "$racine_tmp/ag-git.log" | head -1 | sed 's/--since=[0-9]*/--since=N/')"
}
ag_ca20_taille() { # ag_ca20_taille <issues> <besoins> <branches> <commits> : un seul appel de lecture de l'historique, avec HEAD puis les branches retenues, bornes par défaut
  local r refs; r="$(ag_ca20 "$@")" || return 1
  [ "${r%%|*}" = 1 ] || { echo "appels de l'historique : $r"; return 1; }
  refs="$(printf '%s' "$r" | tr ' ' '\n' | grep -c '^refs/heads/feat/017-')"
  [ "$refs" = "$3" ] || { echo "branches retenues passées à git : $refs au lieu de $3"; return 1; }
  case "$r" in *' --max-count=1000 --end-of-options HEAD '*|*' --max-count=1000 --end-of-options HEAD -- backlog.md docs/issues/') ;; *) echo "arguments : $r"; return 1 ;; esac
  printf '  mesure ca20 : %s issues, %s besoins, %s branches retenues, %s commits : %s appels git au total, dont 1 pour l'"'"'historique\n' "$1" "$2" "$3" "$4" "$(printf '%s' "$r" | cut -d'|' -f2)" >&2
}
verifier "ca20_3_issues_20_besoins_0_branche_50_commits : exactement un appel git pour l'historique, HEAD seul, --max-count=1000" 0 "" ag_ca20_taille 3 20 0 50
verifier "ca20_12_issues_20_besoins_3_branches_50_commits : exactement un appel git pour l'historique, HEAD puis les 3 branches retenues" 0 "" ag_ca20_taille 12 20 3 50
verifier "ca20_50_issues_200_besoins_10_branches_2000_commits : exactement un appel git pour l'historique, HEAD puis les 10 branches retenues" 0 "" ag_ca20_taille 50 200 10 2000
ag_ca20_jours() { # un changement de 100 jours n'est pas lu aux bornes par défaut (90 j), l'est avec HISTORY_DAYS=120 ; avec HISTORY_DAYS=7 un changement de 10 jours ne l'est plus
  rat_depot
  ag_besoins N "F-99|En cours|"; ag_issue 017-91 "À faire"; ag_issue 017-92 "À faire"; ag_commit $((101 * 86400)) "créations"
  ag_issue 017-91 "En cours"; ag_commit $((100 * 86400)) "017-91 passée En cours il y a 100 j"
  ag_issue 017-92 "En cours"; ag_commit $((10 * 86400)) "017-92 passée En cours il y a 10 j"
  ag_page; ag_attendu 017-91 "âge inconnu" && ag_attendu 017-92 "âge : 10 j" || return 1
  [ -z "$(ag_vieille 017-91)" ] || { echo "carte sans âge signalée trop vieille"; return 1; }
  FACTORY_HISTORY_DAYS=120 ag_page; ag_attendu 017-91 "âge : 100 j" || return 1
  FACTORY_HISTORY_DAYS=100 ag_page; ag_attendu 017-91 "âge : 100 j" || { echo "limite incluse : 100 jours"; return 1; }
  FACTORY_HISTORY_DAYS=99 ag_page; ag_attendu 017-91 "âge inconnu" || { echo "limite + 1 : 99 jours"; return 1; }
  FACTORY_HISTORY_DAYS=7 ag_page; ag_attendu 017-92 "âge inconnu"
}
verifier "ca20_jours : 100 jours = inconnu et sans signal aux bornes par défaut, lisible avec HISTORY_DAYS=120 et 100, inconnu avec 99 ; 10 jours = inconnu avec HISTORY_DAYS=7" 0 "" ag_ca20_jours
ag_ca20_commits() { # un changement au-delà du 1 000e commit récent n'est pas lu aux bornes par défaut, l'est avec HISTORY_COMMITS=5000 ; borne exacte : 1101 lit, 1100 non
  rat_depot
  ag_besoins N "F-99|En cours|"; ag_issue 017-93 "À faire"; ag_commit $((60 * 86400)) "création"
  ag_issue 017-93 "En cours"; ag_commit $((50 * 86400)) "017-93 passée En cours il y a 50 j"
  ag_commits 1100 $((40 * 86400)) 1000
  ag_page; ag_attendu 017-93 "âge inconnu" || return 1
  [ -z "$(ag_vieille 017-93)" ] || { echo "carte sans âge signalée trop vieille"; return 1; }
  FACTORY_HISTORY_COMMITS=5000 ag_page; ag_attendu 017-93 "âge : 50 j" || return 1
  FACTORY_HISTORY_COMMITS=1101 ag_page; ag_attendu 017-93 "âge : 50 j" || { echo "limite incluse : 1101 commits"; return 1; }
  FACTORY_HISTORY_COMMITS=1100 ag_page; ag_attendu 017-93 "âge inconnu" || { echo "limite + 1 : 1100 commits"; return 1; }
}
verifier "ca20_commits : changement au-delà du 1000e commit récent = inconnu et sans signal ; lisible avec HISTORY_COMMITS=5000 et 1101, inconnu avec 1100" 0 "" ag_ca20_commits
# cs02 : identifiants, statuts d'une version ancienne et nom de branche hostiles : rien n'entre brut dans la page, aucune classe ni couleur ne vient d'une valeur lue
ag_cs02() {
  garde_git ag_cs02 || return $?
  local img='<img src=x onerror=alert(1)>' scr='"><script>alert(1)</script>' amp="&amp;'" cls='x" class="signal' h br b="$racine_tmp/ag.html" classes
  rat_depot
  ag_besoins N "$img|À faire|" "$scr|À faire|" "$amp|À faire|" "$cls|À faire|" "F-98|$scr|"
  ag_issue "$img" "À faire"; ag_issue "$scr" "À faire"; ag_issue "$amp" "À faire"; ag_issue "$cls" "À faire"; ag_issue 016-955 "$scr"
  mv "docs/issues/$img-x.md" docs/issues/016-951-x.md; mv "docs/issues/$scr-x.md" docs/issues/016-952-x.md; mv "docs/issues/$amp-x.md" docs/issues/016-953-x.md; mv "docs/issues/$cls-x.md" docs/issues/016-954-x.md
  ag_commit $((9 * 86400)) "versions anciennes (statuts hostiles)"
  ag_besoins N "$img|En cours|" "$scr|Spécifié|" "$amp|En revue|" "$cls|En cours|" "F-98|En cours|"
  ag_issue "$img" "En cours"; ag_issue "$scr" "En revue"; ag_issue "$amp" "En cours"; ag_issue "$cls" "En cours"; ag_issue 016-955 "En cours"
  mv "docs/issues/$img-x.md" docs/issues/016-951-x.md; mv "docs/issues/$scr-x.md" docs/issues/016-952-x.md; mv "docs/issues/$amp-x.md" docs/issues/016-953-x.md; mv "docs/issues/$cls-x.md" docs/issues/016-954-x.md
  ag_commit $((5 * 86400)) "statuts valides"
  br="feat/016-955-a\"<b>&'c"; gd_ check-ref-format --branch "$br" > /dev/null 2>&1 || br="feat/016-955-a<b>&'c"
  gd_ branch "$br"
  ag_page || true
  [ "$ag_code" -eq 0 ] || { echo "code $ag_code : $(head -c 200 "$racine_tmp/ag.err")"; return 1; }
  [ "$(d5_brut "$b")" = 0 ] || { d5_corps "$b" | grep -i -e '<img' -e '<script' | head -3; return 1; }
  [ "$(d5_corps "$b" | grep -c -F "x\" class=\"signal")" = 0 ] || { echo "attribut forgé brut"; return 1; }
  for h in '&lt;img src=x onerror=alert(1)&gt;' '&quot;&gt;&lt;script&gt;alert(1)&lt;/script&gt;' '&amp;amp;&#39;' 'x&quot; class=&quot;signal' 'feat/016-955-a'; do
    d5_corps "$b" | grep -F -- "$h" > /dev/null || { echo "forme échappée absente : $h"; return 1; }
  done
  [ "$(d5_corps "$b" | grep -c 'style=')" = 0 ] || { echo "attribut style dans la page"; return 1; }
  classes="$(d5_corps "$b" | grep -o 'class="[^"]*"' | sed 's/^class="//; s/"$//' | sort -u | grep -v -E '^(carte( prochaine| bloquee)*|colonne|kanban|detail( desc| age| signal)?|titre|marqueur marqueur-(prochaine|bloquee|empilee|vieille)|statut-[a-z]+( limite-depassee)?|limite|vide|etiquette statut-[a-z]+|signal|constat-(erreur|avis)|agent-actif|agent-sans-nouvelles)$' || true)"
  [ -z "$classes" ] || { echo "classes hors de la liste fixe : $classes"; return 1; }
  [ "$(d5_corps "$b" | grep -o '<[a-zA-Z][a-zA-Z0-9]*' | sort -u | tr '\n' ' ')" = "<body <div <h1 <h2 <h3 <li <main <p <section <span <strong <ul " ] || { echo "balises : $(d5_corps "$b" | grep -o '<[a-zA-Z][a-zA-Z0-9]*' | sort -u | tr '\n' ' ')"; return 1; }
}
verifier "cs02_valeurs_hostiles : identifiants, statuts d'anciennes versions et nom de branche : aucune balise ni attribut brut, cinq caractères échappés, classes d'une liste fixe, aucun attribut style" 0 "" ag_cs02
# cs03 : pilote de diff externe, textconv, versions illisibles, dates extrêmes : rien n'est exécuté, la génération réussit
ag_cs03() {
  garde_git ag_cs03 || return $?
  local lourd
  rat_depot
  git config diff.hostile.command 'touch marque; true'; git config diff.hostile.textconv 'touch marque; cat'
  printf 'backlog.md diff=hostile\ndocs/issues/* diff=hostile\n' > .gitattributes
  ag_besoins N "F-99|En cours|"; ag_issue 016-961 "À faire"; ag_issue 016-962 "À faire"; ag_issue 016-963 "À faire"; ag_issue 016-964 "À faire"; ag_issue 016-965 "À faire"
  ag_commit_brut "notadate +0000" "créations, à la date illisible"
  printf -- '---\nid: 016-961\ntitre: T\nstatut: $(touch marque)\ncommits: []\n---\n' > docs/issues/016-961-x.md
  ag_commit $((8 * 86400)) "i016-961$(printf '\037')1$(printf '\037')Fait"
  printf -- '---\nid: 016-963\ntitre: T\nstatut: En cours\n\0NUL\n---\n' > docs/issues/016-963-x.md
  printf -- '---\nid: 016-964\ntitre: T\nstatut: En cours\ncommits: []\n' > docs/issues/016-964-x.md
  lourd="$(head -c 1048576 /dev/zero | tr '\0' 'x')"; printf -- '---\nid: 016-965\ntitre: %s\nstatut: En cours\n---\n' "$lourd" > docs/issues/016-965-x.md
  ag_commit $((7 * 86400)) "versions illisibles et ligne de 1 Mio"
  printf -- '---\nid: 016-961\ntitre: T\nstatut: En revue\ncommits: []\n---\n' > docs/issues/016-961-x.md
  ag_commit_brut "999999999999 +0000" "date au-delà de l'an 9999" # pose En revue sur 016-961 : changement ignoré
  printf -- '---\nid: 016-962\ntitre: T\nstatut: En cours\n---\n' > docs/issues/016-962-x.md
  ag_commit_brut "4102444800 +0000" "date de l'an 2100" # git refuse cette date en ligne de commande : l'objet est forgé à la main
  ag_page || true
  [ "$ag_code" -eq 0 ] || { echo "code $ag_code : $(head -c 200 "$racine_tmp/ag.err")"; return 1; }
  [ ! -e marque ] || { echo "fichier marque créé : un programme configuré a été exécuté"; return 1; }
  ag_attendu 016-962 "âge : < 1 j" || return 1
  ag_attendu 016-963 "âge inconnu" && ag_attendu 016-964 "âge inconnu" || return 1
  ag_attendu 016-961 "âge : < 1 j (statut non commité)" || return 1 # ni le message imitant une ligne, ni la date au-delà de l'an 9999 ne donnent un changement vers En revue
}
verifier "cs03_pilote_de_diff_textconv_versions_illisibles_dates : marque absent, code 0, version à NUL ou à en-tête non fermé sans changement, an 2100 = « âge : < 1 j », date illisible ignorée, message imitant une ligne sans effet" 0 "" ag_cs03
# cs05 : bornes de l'historique hostiles, dans les trois sources : refusées avant tout appel à Git, rien exécuté, rien recopié ; statuts.sh et etat-issues.sh --prochaine ne lisent pas ces clés
ag_cs05() { # ag_cs05 <clé> <conf|local|env> <valeur> [--boucle 1] : code 64, la ligne de RG-02 exacte, aucune page, aucun « marque », git de comptage jamais appelé
  local cle="$1" source="$2" valeur="$3" b; shift 3
  b="$(ag_bornes "$cle")"
  rm -f .factory.conf .factory.local.conf marque "$racine_tmp/ag.html"; : > "$racine_tmp/ag-git.log"
  case "$source" in conf) printf '%s=%s\n' "$cle" "$valeur" > .factory.conf ;; local) printf '%s=%s\n' "$cle" "$valeur" > .factory.local.conf ;; esac
  if [ "$source" = env ]; then env "FACTORY_$cle=$valeur" PATH="$racine_tmp/ag-git:$PATH" perl -e 'alarm 120; exec @ARGV' scripts/dashboard.sh --sortie "$racine_tmp/ag.html" "$@" > "$racine_tmp/ag.out" 2> "$racine_tmp/ag.err"
  else PATH="$racine_tmp/ag-git:$PATH" perl -e 'alarm 120; exec @ARGV' scripts/dashboard.sh --sortie "$racine_tmp/ag.html" "$@" > "$racine_tmp/ag.out" 2> "$racine_tmp/ag.err"; fi
  ag_code=$?; rm -f .factory.conf .factory.local.conf
  [ "$ag_code" -eq 64 ] || { echo "code $ag_code au lieu de 64"; return 1; }
  [ ! -s "$racine_tmp/ag.out" ] || { echo "sortie standard : $(head -c 200 "$racine_tmp/ag.out")"; return 1; }
  [ "$(cat "$racine_tmp/ag.err")" = "$cle invalide : entier entre ${b% et *} et ${b#* et } attendu (voir .factory.conf, .factory.local.conf, FACTORY_$cle)." ] || { echo "message : $(head -c 300 "$racine_tmp/ag.err")"; return 1; }
  [ ! -e "$racine_tmp/ag.html" ] && [ ! -e marque ] || { echo "page ou marque écrite"; return 1; }
  [ ! -s "$racine_tmp/ag-git.log" ] || { echo "git appelé : $(head -c 200 "$racine_tmp/ag-git.log")"; return 1; }
}
ag_git_compteur
rat_depot
for cle in HISTORY_DAYS HISTORY_COMMITS; do
  for v in '$(touch marque)' '`touch marque`' '90;touch marque' --all -1 +90 1e9 0x5A 090 '９０' 99999999999999999999 100001 3651 ' 90 1' ''; do
    [ "$cle $v" != "HISTORY_COMMITS 3651" ] || continue # 3651 est une valeur valide de HISTORY_COMMITS (1 à 100000)
    for source in conf local env; do
      verifier "cs05_${cle}_${source}_« ${v} »_refusée_64_ligne_de_RG-02_rien_exécuté_git_jamais_appelé" 0 "" ag_cs05 "$cle" "$source" "$v"
    done
    verifier "cs05_${cle}_« ${v} »_refusée_au_démarrage_de_--boucle_64_aucune_page" 0 "" ag_cs05 "$cle" env "$v" --boucle 1
  done
  verifier "cs05_${cle}_env_« 90 retour chariot »_refusée_64_git_jamais_appelé" 0 "" ag_cs05 "$cle" env "$(printf '90\r')"
  verifier "cs05_${cle}_env_« 90 saut de ligne »_refusée_64_git_jamais_appelé" 0 "" ag_cs05 "$cle" env $'90\n'
done
verifier "cs05_HISTORY_COMMITS_3651_valide_hors_bornes_de_HISTORY_DAYS_seulement : 3651 est accepté pour HISTORY_COMMITS" 0 "" ag_accepte HISTORY_COMMITS 3651
ag_cs05_arguments() { # les bornes valides sont les seuls arguments tirés de la configuration passés à git, sous la forme --since=<entier> et --max-count=<entier>
  local attendu='^--no-pager --no-optional-locks -c core.quotePath=false -c diff.suppressBlankEmpty=false -c log.showSignature=false log -p --no-merges --no-color --no-ext-diff --no-textconv --no-renames --relative --unified=100000 --src-prefix=a/ --dst-prefix=b/ --format=%x01%ct --since=[0-9]+ --max-count=100000 --end-of-options HEAD -- backlog.md docs/issues/$' appel
  ag_besoins N "F-99|En cours|"; ag_issue 017-71 "En cours"; ag_commit 86400 "c"
  : > "$racine_tmp/ag-git.log"
  PATH="$racine_tmp/ag-git:$racine_tmp/ag-date:$PATH" AG_NOW="$ag_now" FACTORY_HISTORY_DAYS=3650 FACTORY_HISTORY_COMMITS=100000 scripts/dashboard.sh --sortie "$racine_tmp/ag.html" > /dev/null 2>&1 || return 1
  appel="$(grep -e '--unified=100000' "$racine_tmp/ag-git.log")"
  [ "$(printf '%s\n' "$appel" | grep -c -E "$attendu")" = 1 ] && [ "$(printf '%s\n' "$appel" | grep -c .)" = 1 ] || { echo "appel : $appel"; return 1; }
  [ "$(printf '%s' "$appel" | sed -E 's/.*--since=([0-9]+).*/\1/')" = "$((ag_now - 3650 * 86400))" ] || { echo "date de début : $appel"; return 1; }
}
verifier "cs05_arguments_de_git : avec les bornes maximales, git reçoit exactement les options fixes, --since=<maintenant moins 3650 jours> et --max-count=100000, HEAD, puis les chemins" 0 "" ag_cs05_arguments
ag_cs05_autres_scripts() { # statuts.sh et etat-issues.sh --prochaine ne lisent pas ces clés : sortie et code identiques avec des valeurs hostiles
  local k avant apres
  rat_depot
  ag_besoins N "F-99|En cours|"; ag_issue 017-72 "À faire"; ag_commit 86400 "c"
  avant="$(scripts/statuts.sh 2>&1; echo "code $?"; scripts/etat-issues.sh --prochaine 2>&1; echo "code $?")"
  for k in HISTORY_DAYS HISTORY_COMMITS; do
    printf '%s=$(touch marque)\n' "$k" > .factory.conf
    apres="$(scripts/statuts.sh 2>&1; echo "code $?"; scripts/etat-issues.sh --prochaine 2>&1; echo "code $?")"
    [ "$avant" = "$apres" ] || { printf '%s\n--\n%s\n' "$avant" "$apres"; return 1; }
    apres="$(FACTORY_HISTORY_DAYS='90;touch marque' FACTORY_HISTORY_COMMITS=-1 scripts/statuts.sh 2>&1; echo "code $?"; FACTORY_HISTORY_DAYS='90;touch marque' FACTORY_HISTORY_COMMITS=-1 scripts/etat-issues.sh --prochaine 2>&1; echo "code $?")"
    [ "$avant" = "$apres" ] || { printf '%s\n--\n%s\n' "$avant" "$apres"; return 1; }
  done
  [ ! -e marque ] || { echo "marque créé"; return 1; }
  case "$avant" in *"STATUTS : "*"017-72"*) ;; *) echo "sorties de référence : $avant"; return 1 ;; esac # le cas est réel : un contrôle écrit son récapitulatif, --prochaine désigne l'issue prête
}
verifier "cs05_autres_scripts : statuts.sh et etat-issues.sh --prochaine ne lisent pas HISTORY_DAYS ni HISTORY_COMMITS : sortie et code identiques avec des valeurs hostiles" 0 "" ag_cs05_autres_scripts
fi
pl_base=2a0d25f9e280f89217e6062ee684746c9203aa2b # develop juste avant l'issue 016-01 : « version précédente » de la mesure de surcoût (cs04) et de la non-régression (ca27)
# Aides communes aux deux sections de 016-05 (définies hors section : chacune se lance seule, --section) ; « maintenant » est fixé par un `date` de substitution, les dates de commit s'en déduisent.
pl_now="$(date +%s)"; pl_date_reel="$(command -v date)"; mkdir -p "$racine_tmp/pl-date"
printf '#!/bin/sh\n[ "$*" = "+%%s" ] && { echo "$PL_NOW"; exit 0; }\nexec "%s" "$@"\n' "$pl_date_reel" > "$racine_tmp/pl-date/date"; chmod +x "$racine_tmp/pl-date/date"
pl_page() { PATH="$racine_tmp/pl-date:$PATH" PL_NOW="$pl_now" scripts/dashboard.sh --sortie "$racine_tmp/pl.html" > "$racine_tmp/pl.out" 2> "$racine_tmp/pl.err"; pl_code=$?; }
pl_commit() { # pl_commit <secondes avant maintenant> [message] : valide tout, avec cette date de commit
  garde_ecriture pl_commit || return $?
  local d="$((pl_now - $1)) +0000"
  gd_ add -A; GIT_AUTHOR_DATE="$d" GIT_COMMITTER_DATE="$d" gd_ commit -qm "${2:-c}" --allow-empty
}
pl_issue() { # pl_issue <id> <statut> : docs/issues/<id>-x.md
  garde_ecriture pl_issue || return $?
  printf -- '---\nid: %s\ntitre: T%s\nbesoin: F-99\nstatut: %s\nbranche:\ndepend_de: []\ncommits: []\n---\n\n## Objectif\nO.\n' "$1" "$1" "$2" > "docs/issues/$1-x.md"
}
pl_depot() { # pl_depot : dépôt jetable, un besoin, aucune issue ; on s'y place
  garde_ecriture pl_depot || return $?
  rat_depot
  printf '# Backlog\n## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Décisions |\n|----|--------|----------|--------|-----|-----------|\n| F-99 | B | P1 | En cours | | |\n' > backlog.md
}
pl_serie() { # pl_serie <âge en secondes:id:statut>... : un commit par évènement, du plus ancien au plus récent (un changement de statut par commit)
  local a id st
  while IFS=: read -r a id st; do pl_issue "$id" "$st"; pl_commit "$a" "$id $st"; done < <(printf '%s\n' "$@" | sort -t: -k1,1nr)
}
# PRD 016 / issue 016-05 : section « Pilotage » (temps de cycle, débit), lecture seule de bout en bout, volume borné.
# Dépôts jetables ; « maintenant » est fixé par un `date` de substitution (pl_now), les dates de commit s'en déduisent : les durées et les bornes de semaine sont exactes.
if section "dashboard.sh : section Pilotage, temps de cycle, débit, lecture seule et volume (PRD 016, issue 016-05)" \
  backlog.md docs/issues/ docs/issues/018-01-x.md docs/issues/018-01-y.md docs/issues/018-02-x.md docs/issues/800-* docs/issues/900-01-x.md factory/assets/pico.classless.min.css factory/scripts factory/scripts/tests factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh \
  factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table scripts/dashboard.sh scripts/etat-issues.sh \
  scripts/statuts.sh; then
pl_cycles() { # pl_cycles <âge de fin en secondes> <durée de cycle en secondes>... : une issue par durée, de En cours à Fait, toutes terminées à cet âge
  local fin="$1" k=0 ev=() d id; shift
  for d in "$@"; do k=$((k + 1)); id="$(printf '018-%02d' "$k")"; ev+=("$((fin + d)):$id:En cours" "$fin:$id:Fait"); done
  pl_serie "${ev[@]}"
}
pl_ligne() { # pl_ligne <début du texte> : la ligne (paragraphe) de la page qui commence par ce texte, sans balise
  grep -F "<p>$1" "$racine_tmp/pl.html" | sed -e 's/^<p>//' -e 's/<\/p>$//'
}
pl_attendu() { # pl_attendu <début> <ligne attendue> : la page est écrite sans erreur et la ligne est exactement celle-là, une seule fois
  [ "$pl_code" -eq 0 ] && [ ! -s "$racine_tmp/pl.err" ] || { echo "code $pl_code : $(head -c 200 "$racine_tmp/pl.err")"; return 1; }
  [ "$(pl_ligne "$1" | wc -l | tr -d ' ')" = 1 ] && [ "$(pl_ligne "$1")" = "$2" ] || { echo "ligne « $(pl_ligne "$1" | tr '\n' '|') » au lieu de « $2 »"; return 1; }
}
# ca21 : temps de cycle moyen et médian, au dixième de jour, demi arrondi vers le haut, virgule décimale
pl_ca21() { # pl_ca21 <ligne attendue> <durées en secondes>...
  local attendu="$1"; shift
  pl_depot; pl_cycles $((3 * 86400)) "$@"; pl_page
  pl_attendu "Temps de cycle" "$attendu"
}
verifier "ca21_cinq_issues : durées 1,0 j, 2,0 j, 2,5 j, 4,0 j et 10,0 j : moyen 3,9 j, médian 2,5 j, sur 5 issue(s)" 0 "" pl_ca21 "Temps de cycle (4 semaines) : moyen 3,9 j, médian 2,5 j, sur 5 issue(s)" 86400 172800 216000 345600 864000
verifier "ca21_quatre_issues : durées 1, 2, 3 et 5 jours : moyen 2,8 j (2,75 arrondi vers le haut), médian 2,5 j (moyenne des deux valeurs du milieu)" 0 "" pl_ca21 "Temps de cycle (4 semaines) : moyen 2,8 j, médian 2,5 j, sur 4 issue(s)" 86400 172800 259200 432000
verifier "ca21_demi_arrondi_vers_le_haut : durées 2,2 j et 2,3 j (moyenne 2,25 j) : moyen 2,3 j" 0 "" pl_ca21 "Temps de cycle (4 semaines) : moyen 2,3 j, médian 2,3 j, sur 2 issue(s)" 190080 198720
verifier "ca21_une_issue : une seule durée de 2,5 j : moyen 2,5 j, médian 2,5 j, sur 1 issue(s)" 0 "" pl_ca21 "Temps de cycle (4 semaines) : moyen 2,5 j, médian 2,5 j, sur 1 issue(s)" 216000
verifier "ca21_trois_issues_médiane_du_milieu : durées 10, 1 et 4 jours (non triées) : moyen 5,0 j, médian 4,0 j" 0 "" pl_ca21 "Temps de cycle (4 semaines) : moyen 5,0 j, médian 4,0 j, sur 3 issue(s)" 864000 86400 345600
# ca22 : qui est compté, qui est exclu du temps de cycle ; section présente sans historique
pl_ca22() { # pl_ca22 : les cinq cas du critère, un dépôt
  garde_git pl_ca22 || return $?
  local j=86400
  pl_depot
  pl_serie "$((31 * j)):018-01:En cours" "$((29 * j)):018-01:Fait" "$((12 * j)):018-04:À faire" "$((12 * j)):018-05:En cours" "$((11 * j)):018-03:En cours"
  gd_ switch -q -c feat/018-04-x
  pl_serie "$((10 * j)):018-04:En cours" "$((2 * j)):018-04:Fait" # issue Fait sur sa branche non fusionnée, À faire dans le dossier courant
  gd_ switch -q develop; gd_ switch -q -c feat/018-05-x
  pl_serie "$((9 * j)):018-05:Fait" # même transition vers Fait réécrite sur une autre branche (la plus ancienne)
  gd_ switch -q develop
  pl_serie "$((5 * j)):018-02:Fait" "$((4 * j)):018-03:Abandonnée" "$((3 * j)):018-05:Fait"
  pl_page
  pl_attendu "Temps de cycle" "Temps de cycle (4 semaines) : moyen 5,5 j, médian 5,5 j, sur 2 issue(s)" || return 1
  pl_attendu "Débit" "Débit (issues passées à Fait par semaine, la plus ancienne d'abord) : 0 · 0 · 1 · 2 (total 3)"
}
verifier "ca22_cinq_cas : Fait il y a 29 j non comptée ; Fait sans En cours lu comptée au débit seulement ; Abandonnée non comptée ; Fait sur sa branche non fusionnée comptée ; Fait réécrite sur une autre branche comptée une fois (la plus ancienne)" 0 "" pl_ca22
pl_ca22_doublon() { # deux fichiers d'issue de même identifiant, tous deux Fait : une seule issue comptée
  garde_git pl_ca22_doublon || return $?
  pl_depot; pl_serie "$((3 * 86400)):018-01:En cours" "$((2 * 86400)):018-01:Fait"
  pl_issue 018-01 Fait; sed 's/^titre: .*/titre: copie/' docs/issues/018-01-x.md > docs/issues/018-01-y.md; pl_commit 3600 "copie du fichier"
  pl_page
  [ "$(grep -c '<strong>018-01</strong>' "$racine_tmp/pl.html")" -ge 2 ] || { echo "le cas n'est pas réel : une seule carte 018-01"; return 1; }
  pl_attendu "Temps de cycle" "Temps de cycle (4 semaines) : moyen 1,0 j, médian 1,0 j, sur 1 issue(s)" || return 1
  pl_attendu "Débit" "Débit (issues passées à Fait par semaine, la plus ancienne d'abord) : 0 · 0 · 0 · 1 (total 1)"
}
verifier "ca22_identifiant_en_double : deux fichiers d'issue de même identifiant à Fait : comptés une seule fois" 0 "" pl_ca22_doublon
pl_ca22_duree_negative() { # le passage à En cours (lu) est postérieur au passage à Fait : durée négative, comptée au débit, exclue du temps de cycle
  garde_git pl_ca22_duree_negative || return $?
  pl_depot; pl_serie "$((5 * 86400)):018-01:Fait"
  gd_ branch feat/018-01-x
  pl_serie "$((2 * 86400)):018-01:En cours"
  pl_page
  [ "$(colonne_de 018-01 "$racine_tmp/pl.html")" = "Fait" ] || { echo "statut effectif : $(colonne_de 018-01 "$racine_tmp/pl.html")"; return 1; }
  pl_attendu "Temps de cycle" "Temps de cycle (4 semaines) : aucune issue terminée" || return 1
  pl_attendu "Débit" "Débit (issues passées à Fait par semaine, la plus ancienne d'abord) : 0 · 0 · 0 · 1 (total 1)"
}
verifier "ca22_duree_negative : passage à En cours lu après le passage à Fait : comptée au débit, exclue du temps de cycle" 0 "" pl_ca22_duree_negative
pl_ca22_aucune() {
  pl_depot; pl_issue 018-01 "En cours"; pl_commit $((2 * 86400)) "une issue en cours"; pl_page
  pl_attendu "Temps de cycle" "Temps de cycle (4 semaines) : aucune issue terminée" || return 1
  pl_attendu "Débit" "Débit (issues passées à Fait par semaine, la plus ancienne d'abord) : 0 · 0 · 0 · 0 (total 0)" || return 1
  # la section est juste avant « Contrôle des statuts », présente même sans historique
  [ "$(grep -n -e '<section id="pilotage">' -e '<section id="controle-statuts">' "$racine_tmp/pl.html" | sed 's/^\([0-9]*\):.*id="\([a-z-]*\)".*/\2/' | tr '\n' ' ')" = "pilotage controle-statuts " ] || { echo "ordre des sections"; return 1; }
  [ "$(awk '/<section id="pilotage">/ { s = 1; next } s && /<\/section>/ { exit } s' "$racine_tmp/pl.html" | grep -c '<h2>Pilotage</h2>')" = 1 ] || { echo "titre de la section"; return 1; }
  [ "$(awk '/<section id="pilotage">/ { s = 1 } s && /<\/section>/ { getline; print; exit }' "$racine_tmp/pl.html")" = '<section id="controle-statuts">' ] || { echo "la section n'est pas juste avant le contrôle des statuts"; return 1; }
}
verifier "ca22_aucune_issue_terminée : « aucune issue terminée », débit 0 · 0 · 0 · 0 (total 0), section Pilotage juste avant « Contrôle des statuts » même sans issue terminée" 0 "" pl_ca22_aucune
pl_ca22_sans_historique() { # dépôt sans commit : la section est là
  garde_git pl_ca22_sans_historique || return $?
  local d; d="$(nouveau_projet)"; cd "$d" || return 1
  git init -q -b develop .; printf '# Backlog\n' > backlog.md
  pl_page
  pl_attendu "Temps de cycle" "Temps de cycle (4 semaines) : aucune issue terminée" && pl_attendu "Débit" "Débit (issues passées à Fait par semaine, la plus ancienne d'abord) : 0 · 0 · 0 · 0 (total 0)"
}
verifier "ca22_depot_sans_commit : la section Pilotage est présente, « aucune issue terminée » et débit à 0, code 0" 0 "" pl_ca22_sans_historique
# ca23 : les quatre semaines de 7 jours, la plus ancienne d'abord ; bornes à la minute
pl_debit() { # pl_debit <ligne attendue> <âge en secondes>... : une issue Fait par âge, créée directement à Fait
  local attendu="$1" ev=() k=0 a; shift
  pl_depot
  for a in "$@"; do k=$((k + 1)); ev+=("$a:$(printf '018-%02d' "$k"):Fait"); done
  pl_serie "${ev[@]}"; pl_page
  pl_attendu "Débit" "Débit (issues passées à Fait par semaine, la plus ancienne d'abord) : $attendu"
}
verifier "ca23_quatre_semaines : terminées il y a 27, 20, 15, 8 j, 7 j moins une minute, 3 j 1 h et 1 j : débit 1 · 2 · 1 · 3 (total 7)" 0 "" pl_debit "1 · 2 · 1 · 3 (total 7)" $((27 * 86400)) $((20 * 86400)) $((15 * 86400)) $((8 * 86400)) $((7 * 86400 - 60)) $((3 * 86400 + 3600)) 86400
verifier "ca23_borne_28_j_plus_une_minute : terminée à maintenant moins 28 j plus une minute : semaine 1" 0 "" pl_debit "1 · 0 · 0 · 0 (total 1)" $((28 * 86400 - 60))
verifier "ca23_borne_21_j_plus_une_minute : terminée à maintenant moins 21 j plus une minute : semaine 2" 0 "" pl_debit "0 · 1 · 0 · 0 (total 1)" $((21 * 86400 - 60))
verifier "ca23_borne_21_j_moins_une_minute : terminée à maintenant moins 21 j moins une minute : semaine 1" 0 "" pl_debit "1 · 0 · 0 · 0 (total 1)" $((21 * 86400 + 60))
verifier "ca23_borne_28_j_exact : terminée à maintenant moins 28 j : début de la période, semaine 1" 0 "" pl_debit "1 · 0 · 0 · 0 (total 1)" $((28 * 86400))
verifier "ca23_borne_28_j_moins_une_minute : terminée à maintenant moins 28 j moins une minute : hors période, non comptée" 0 "" pl_debit "0 · 0 · 0 · 0 (total 0)" $((28 * 86400 + 60))
verifier "ca23_borne_14_j_et_7_j_exacts : à maintenant moins 14 j : semaine 3 ; à maintenant moins 7 j : semaine 4 ; maintenant : semaine 4 (borne haute incluse)" 0 "" pl_debit "0 · 0 · 1 · 2 (total 3)" $((14 * 86400)) $((7 * 86400)) 0
verifier "ca23_date_dans_le_futur : terminée dans une minute : hors période, non comptée" 0 "" pl_debit "0 · 0 · 0 · 0 (total 0)" -60
# ca24 : lecture seule de bout en bout : le dashboard, statuts.sh et etat-issues.sh --prochaine n'écrivent que la page (RG-25)
pl_empreinte() { # pl_empreinte : contenu de tous les fichiers du dépôt, de .git compris (refs, index, journaux de références), et de chaque worktree lié, plus la liste des worktrees
  local w
  git worktree list --porcelain
  for w in . $(git worktree list --porcelain | sed -n 's/^worktree //p' | grep -vxF "$PWD"); do (cd "$w" && find . -type f -exec cksum {} + | LC_ALL=C sort -k3); done
  find . -name '*.lock'
}
pl_ca24() {
  garde_git pl_ca24 || return $?
  local j=86400 avant apres
  pl_depot
  gd_ config gc.auto 0; gd_ config maintenance.auto false # pas de compactage automatique de Git pendant le cas : il supprimerait des objets libres sous le find de pl_empreinte
  printf '# Backlog\n## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Décisions |\n|----|--------|----------|--------|-----|-----------|\n' > backlog.md
  printf '| F-%s | B | P1 | %s | | |\n' 91 "En cours" 92 "En cours" 93 "Spécifié" 94 "En revue" >> backlog.md
  pl_serie "$((40 * j)):018-01:En cours" "$((30 * j)):018-01:Fait" "$((25 * j)):018-02:En cours" "$((24 * j)):018-03:En cours" "$((22 * j)):018-04:En cours" "$((20 * j)):018-05:En revue" \
    "$((12 * j)):018-06:À faire" "$((9 * j)):018-07:En cours" "$((5 * j)):018-07:Fait"
  gd_ switch -q -c feat/018-06-x; pl_serie "$((2 * j)):018-06:En cours"; gd_ switch -q develop # En cours sur sa seule branche retenue
  gd_ worktree add -q "$racine_tmp/pl-wt.$$" feat/018-06-x
  printf 'modif\n' >> docs/issues/018-02-x.md # arbre de travail modifié, non commité
  avant="$(pl_empreinte)"
  FACTORY_WIP_LIMIT_ISSUES_IN_PROGRESS=2 FACTORY_WIP_LIMIT_ISSUES_IN_REVIEW=1 FACTORY_WIP_LIMIT_NEEDS_IN_PROGRESS=1 scripts/dashboard.sh --sortie "$racine_tmp/pl.html" > "$racine_tmp/pl.out" 2> "$racine_tmp/pl.err" || { echo "dashboard : code $?"; return 1; }
  FACTORY_WIP_LIMIT_ISSUES_IN_PROGRESS=2 scripts/statuts.sh > /dev/null 2>&1; FACTORY_WIP_LIMIT_ISSUES_IN_PROGRESS=2 scripts/etat-issues.sh --prochaine > /dev/null 2>&1; scripts/etat-issues.sh > /dev/null 2>&1
  apres="$(pl_empreinte)"
  [ "$avant" = "$apres" ] || { echo "écriture dans le dépôt : $(diff <(printf '%s\n' "$avant") <(printf '%s\n' "$apres") | head -5 | tr '\n' '|')"; return 1; }
  [ -z "$(find . "$racine_tmp/pl-wt.$$" -name '*.lock')" ] || { echo "verrou laissé"; return 1; }
  # le cas est réel : dépassement, carte trop vieille, mesures, worktree
  grep -q 'limite dépassée' "$racine_tmp/pl.html" && grep -q 'trop vieille' "$racine_tmp/pl.html" && grep -q 'Temps de cycle (4 semaines) : moyen 4,0 j' "$racine_tmp/pl.html" || { echo "fixtures pauvres"; return 1; }
  [ "$(git worktree list | wc -l | tr -d ' ')" = 2 ] || { echo "worktree absent"; return 1; }
  gd_ worktree remove --force "$racine_tmp/pl-wt.$$"
}
verifier "ca24_lecture_seule : le dashboard, statuts.sh et etat-issues.sh --prochaine sur un dépôt riche (dépassements, cartes vieilles, mesures, branche retenue, worktree, arbre modifié) : fichiers, refs, index, journaux, worktrees identiques avant et après, aucun verrou" 0 "" pl_ca24
# cs04 : volume (300 issues, 200 besoins, 5 000 commits dans la fenêtre) : un seul appel de lecture de l'historique, 1 000 commits lus, coût mesuré et consigné
pl_volume_flux() { # pl_volume_flux <commits> : flux fast-import ; les commits modifient tous docs/issues/900-01-x.md, le premier crée 300 issues et 200 besoins, un sur 25 réécrit le backlog
  local n="$1" k=0 i
  local pos1=$((n - 1000)) pos2=$((n - 999)); [ "$pos1" -ge 2 ] || pos1=2; [ "$pos2" -ge 3 ] || pos2=3 # 800-001 passe à En cours au 1 001e commit le plus récent, 800-002 au 1 000e
  while [ "$k" -lt "$n" ]; do
    k=$((k + 1))
    printf 'commit refs/heads/develop\ncommitter t <t@t> %s +0000\ndata <<M\nm\nM\n' "$((pl_now - 2592000 + (k - 1) * 400))"
    [ "$k" -gt 1 ] || printf 'from refs/heads/develop^0\n'
    printf 'M 100644 inline docs/issues/900-01-x.md\ndata <<E\n---\nid: 900-01\nstatut: Fait\n---\nrang %s\nE\n' "$k"
    if [ "$k" -eq 1 ]; then
      i=0; while [ "$i" -lt 300 ]; do i=$((i + 1)); printf 'M 100644 inline docs/issues/800-%03d-x.md\ndata <<E\n---\nid: 800-%03d\ntitre: T%s\nbesoin: F-001\nstatut: À faire\nbranche:\ndepend_de: []\ncommits: []\n---\n\n## Objectif\nO.\nE\n' "$i" "$i" "$i"; done
    fi
    [ "$k" -ne "$pos1" ] || printf 'M 100644 inline docs/issues/800-001-x.md\ndata <<E\n---\nid: 800-001\ntitre: T1\nbesoin: F-001\nstatut: En cours\nbranche:\ndepend_de: []\ncommits: []\n---\n\n## Objectif\nO.\nE\n'
    [ "$k" -ne "$pos2" ] || printf 'M 100644 inline docs/issues/800-002-x.md\ndata <<E\n---\nid: 800-002\ntitre: T2\nbesoin: F-001\nstatut: En cours\nbranche:\ndepend_de: []\ncommits: []\n---\n\n## Objectif\nO.\nE\n'
    if [ "$k" -eq 1 ] || [ $((k % 25)) -eq 0 ]; then
      printf 'M 100644 inline backlog.md\ndata <<E\n# Backlog\n## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Décisions |\n|----|--------|----------|--------|-----|-----------|\n'
      i=0; while [ "$i" -lt 200 ]; do i=$((i + 1)); printf '| F-%03d | B%s | P1 | À faire | | décision %s |\n' "$i" "$i" "$k"; done
      printf 'E\n'
    fi
  done
}
pl_volume_depot() { # pl_volume_depot <commits> : dépôt jetable de 300 issues, 200 besoins et ce nombre de commits dans la fenêtre ; on s'y place
  garde_git pl_volume_depot || return $?
  rat_depot; printf 'init\n' > init.txt; pl_commit $((40 * 86400)) "init"
  pl_volume_flux "$1" | git fast-import --quiet && git read-tree --reset -u HEAD
}
pl_volume_generer() { # pl_volume_generer <commits> : génère la page ; écrit « appels de l'historique|appels au total|millisecondes » (compteur de git en tête de PATH, date fixée)
  local t0 t1
  mkdir -p "$racine_tmp/pl-git"; printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s"\nexec "%s" "$@"\n' "$racine_tmp/pl-git.log" "$(command -v git)" > "$racine_tmp/pl-git/git"; chmod +x "$racine_tmp/pl-git/git"
  : > "$racine_tmp/pl-git.log"
  t0="$(perl -MTime::HiRes=time -e 'printf "%d", time * 1000')"
  PATH="$racine_tmp/pl-git:$racine_tmp/pl-date:$PATH" PL_NOW="$pl_now" perl -e 'alarm 280; exec @ARGV' scripts/dashboard.sh --sortie "$racine_tmp/pl.html" > "$racine_tmp/pl.out" 2> "$racine_tmp/pl.err" || { echo "code $? : $(head -c 200 "$racine_tmp/pl.err")" >&2; return 1; }
  t1="$(perl -MTime::HiRes=time -e 'printf "%d", time * 1000')"
  printf '%s|%s|%s' "$(grep -c -e '--unified=100000' "$racine_tmp/pl-git.log")" "$(wc -l < "$racine_tmp/pl-git.log" | tr -d ' ')" "$((t1 - t0))"
}
pl_cs04() {
  local r100 r5000 r_avant age1 age2
  pl_volume_depot 100 && r100="$(pl_volume_generer 100)" || return 1
  pl_volume_depot 5000 && r5000="$(pl_volume_generer 5000)" || return 1
  [ "${r100%%|*}" = 1 ] && [ "${r5000%%|*}" = 1 ] || { echo "appels de l'historique : $r100 puis $r5000"; return 1; }
  [ "$(printf '%s' "$r100" | cut -d'|' -f2)" = "$(printf '%s' "$r5000" | cut -d'|' -f2)" ] || { echo "nombre d'appels git : $r100 avec 100 commits, $r5000 avec 5000"; return 1; }
  [ "$(grep -c 'class="carte' "$racine_tmp/pl.html")" -ge 500 ] || { echo "cartes : $(grep -c 'class="carte' "$racine_tmp/pl.html") au lieu d'au moins 500"; return 1; }
  # seuls 1 000 commits sont lus : le changement du 1 001e commit le plus récent est inconnu, celui du 1 000e est lu (commit 4 001 sur 5 000 : 2 592 000 s moins 4 000 pas de 400 s, soit 992 000 s, 11 j)
  age1="$(carte_de 800-001 "$racine_tmp/pl.html" | grep -o '<span class="detail age">[^<]*</span>' | sed 's/<[^>]*>//g')"; age2="$(carte_de 800-002 "$racine_tmp/pl.html" | grep -o '<span class="detail age">[^<]*</span>' | sed 's/<[^>]*>//g')"
  [ "$age1" = "âge inconnu" ] && [ "$age2" = "âge : 11 j" ] || { echo "âges : « $age1 » et « $age2 »"; return 1; }
  # surcoût : la même génération (même dépôt de 5 000 commits) avec les scripts d'avant F-33 et F-34 (develop avant l'issue 016-01), si l'historique Git est là
  r_avant=""
  if depot_git "$depot" && git -C "$depot" cat-file -e "$pl_base^{commit}" 2>/dev/null; then
    rm -rf factory/scripts; git -C "$depot" archive "$pl_base" factory/scripts | tar -x -C . && rm -rf factory/scripts/tests
    r_avant="$(pl_volume_generer 5000)" || return 1
  fi
  printf '%s %s %s\n' "$r100" "$r5000" "$r_avant" > "$racine_tmp/pl-cs04.mesure"
}
verifier "cs04_volume : 300 issues, 200 besoins, 5 000 commits : génération sans échec, un seul appel de lecture de l'historique, même nombre d'appels git qu'avec 100 commits, 1 000 commits lus (le 1 001e inconnu, le 1 000e lu)" 0 "" pl_cs04
if [ -s "$racine_tmp/pl-cs04.mesure" ]; then
  echo "  mesure cs04 (appels de l'historique|appels git au total|durée en ms ; version livrée avec 100 commits, version livrée avec 5 000 commits, version d'avant F-33 et F-34 avec 5 000 commits) : $(cat "$racine_tmp/pl-cs04.mesure")"
fi
fi
# PRD 016 / issue 016-05 : documentation, version, non-régression et tests regroupés (CA-25 à CA-28).
if section "dashboard.sh : kanban de pilotage, documentation, version, non-régression et tests regroupés (PRD 016, issue 016-05)" \
  AGENTS.md README.md backlog.md docs/issues/ docs/issues/017-05-x.md docs/prd/016-kanban-pilotage.md factory/CHANGELOG.md factory/README.md factory/UPGRADE.md factory/VERSION factory/assets/pico.classless.min.css \
  factory/scripts factory/scripts/tests factory/scripts/fin-issue.sh factory/scripts/config-factory.sh factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh \
  factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh \
  factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table factory/templates/.factory.conf factory/templates/AGENTS.md \
  scripts/couverture-prd.sh scripts/criteres-sans-test.sh scripts/dashboard.sh scripts/etat-issues.sh scripts/statuts.sh; then
# ca25 : documentation (RG-28), lue dans HEAD ; backlog.md n'est modifié par aucune branche du besoin
pl_readme="$(lire_depot "$depot" factory/README.md)"
pl_kanban="$(awk '/^### Kanban de pilotage/ { p = 1; print; next } /^##+ / { p = 0 } p' <<<"$pl_readme")"
verifier "ca25_readme_sous_section : factory/README.md a une sous-section « Kanban de pilotage », une seule fois" 0 "" test "$(grep -c '^### Kanban de pilotage' <<<"$pl_readme")" = 1 -a -n "$pl_kanban"
for pl_ligne_cle in 'WIP_LIMIT_ISSUES_IN_PROGRESS|3|0 à 999' 'WIP_LIMIT_ISSUES_IN_REVIEW|3|0 à 999' 'WIP_LIMIT_NEEDS_IN_PROGRESS|3|0 à 999' 'MAX_AGE_ISSUES_IN_PROGRESS|2|0 à 999' \
  'MAX_AGE_ISSUES_IN_REVIEW|1|0 à 999' 'MAX_AGE_NEEDS_SPECIFIED|14|0 à 999' 'HISTORY_DAYS|90|1 à 3650' 'HISTORY_COMMITS|1000|1 à 100000'; do
  IFS='|' read -r pl_k pl_d pl_b <<<"$pl_ligne_cle"
  verifier "ca25_readme_cle_$pl_k : factory/README.md donne la clé, son défaut ($pl_d) et ses bornes ($pl_b)" 0 "" contient_motif "$pl_kanban" "^\| \`$pl_k\` \| $pl_d \| $pl_b \|"
done
for pl_m in 'AVIS A19 colonne <issues|besoins> <statut> : <compte> <issues|besoins> pour une limite de <limite>' \
  '<CLÉ> invalide : entier entre <min> et <max> attendu (voir .factory.conf, .factory.local.conf, FACTORY_<CLÉ>).' 'le code 64' 'sans zéro initial' '`-1`, `03`' 'jamais lue comme 0 ni comme le défaut' \
  'âge : <n> j' 'âge inconnu' 'trop vieille (seuil <s> j)' 'un seul appel Git par génération' 'au-delà de la borne : `âge inconnu`' 'limite atteinte' 'limite dépassée' \
  'section « Pilotage »' 'Temps de cycle (4 semaines) : moyen <x> j, médian <y> j, sur <n> issue(s)' "Débit (issues passées à Fait par semaine, la plus ancienne d'abord) : <S1> · <S2> · <S3> · <S4> (total <t>)" \
  'limite de travail en cours atteinte : <compte> issues En cours pour une limite de <limite>' 'aucune : limite de travail en cours atteinte (<compte>/<limite>)' 'Un fichier d'"'"'issue renommé repart à `âge : < 1 j`'; do
  verifier "ca25_readme : « $pl_m »" 0 "" contient "$pl_kanban" "$pl_m"
done
verifier "ca25_readme_catalogue : le catalogue des messages de factory/README.md a la ligne A19 (objet colonne, texte du compte et de la limite)" 0 "" contient "$pl_readme" '| A19 | avis | `colonne <issues\|besoins> <statut>` | `<compte> <issues\|besoins> pour une limite de <limite>` |'
pl_en_tete() { lire_depot "$depot" "factory/scripts/$1" | sed -n '1,/^set -/p'; } # pl_en_tete <script> : l'en-tête du script
pl_ent_dashboard="$(pl_en_tete dashboard.sh)"; pl_ent_statuts="$(pl_en_tete statuts.sh)"; pl_ent_etat="$(pl_en_tete etat-issues.sh)"; pl_ent_config="$(pl_en_tete config-factory.sh)"
for pl_m in 'Section « Pilotage »' 'Temps de cycle (4 semaines)' 'Débit (issues passées' 'aucun appel à Git de plus' 'Lecture seule de bout en bout' 'trop vieille (seuil <s> j)' 'HISTORY_DAYS' 'HISTORY_COMMITS' 'limite atteinte' 'limite dépassée'; do
  verifier "ca25_en_tete_dashboard : « $pl_m »" 0 "" contient "$pl_ent_dashboard" "$pl_m"
done
for pl_m in 'A01 à A19' 'colonne dont la limite' 'A19' 'WIP_LIMIT_'; do verifier "ca25_en_tete_statuts : « $pl_m »" 0 "" contient "$pl_ent_statuts" "$pl_m"; done
for pl_m in '--prochaine ne désigne aucune issue tant que la limite de travail en cours est atteinte' 'WIP_LIMIT_ISSUES_IN_PROGRESS' 'limite de travail en cours atteinte : <compte> issues En cours pour une limite de <limite>' 'code 1'; do
  verifier "ca25_en_tete_etat_issues : « $pl_m »" 0 "" contient "$pl_ent_etat" "$pl_m"
done
for pl_k in WIP_LIMIT_ISSUES_IN_PROGRESS WIP_LIMIT_ISSUES_IN_REVIEW WIP_LIMIT_NEEDS_IN_PROGRESS MAX_AGE_ISSUES_IN_PROGRESS MAX_AGE_ISSUES_IN_REVIEW MAX_AGE_NEEDS_SPECIFIED HISTORY_DAYS HISTORY_COMMITS; do
  verifier "ca25_en_tete_config_factory : la clé $pl_k" 0 "" contient "$pl_ent_config" "$pl_k"
done
verifier "ca25_en_tete_config_factory : le refus (code 64) est celui de la commande qui lit la clé" 0 "" contient "$pl_ent_config" 'le refus d'"'"'une valeur hors bornes (code 64) est le fait de la commande qui lit la clé'
# les plages de codes citées vont jusqu'à A19 : aucune plage close à A18 ne subsiste dans les documents vivants
for pl_f in README.md AGENTS.md factory/templates/AGENTS.md; do
  verifier "ca25_plage_$pl_f : cite « avis A01 à A19 » et plus aucune plage à A18" 0 "" test "$(lire_depot "$depot" "$pl_f" | grep -c 'avis A01 à A19')|$(lire_depot "$depot" "$pl_f" | grep -c 'A01 à A18')" = "1|0"
done
verifier "ca25_plage_statuts_sh : l'en-tête cite « avis A01 à A19 » et plus aucune plage à A18" 0 "" test "$(grep -c 'avis A01 à A19' <<<"$pl_ent_statuts")|$(grep -c 'A01 à A18' <<<"$pl_ent_statuts")" = "1|0"
# fichiers touchés par les branches du besoin (fusions « feat/016-0x-… » dans develop, plus la branche courante si c'est celle de 016-05, depuis sa base)
pl_fichiers_016() { # fichiers des commits propres aux branches du besoin (hors fusions et hors ce que develop y a apporté) : branches fusionnées « feat/016-0x-… », plus la branche courante si c'est celle de 016-05 ;
  # les commits de la session qui consignent statut, décision ou issue (« docs: besoin … », « docs: D-… », « docs: issue … ») ne comptent pas : le statut et les décisions du backlog sont à la session et à l'utilisateur
  local m; for m in $(git -C "$depot" log --merges --format=%H -E --grep="^Merge branch 'feat/016-0[1-5]-"); do git -C "$depot" log --no-merges --name-only --format=%x01%s "$m^1..$m"; done
  case "$(git -C "$depot" symbolic-ref --short -q HEAD)" in feat/016-05-*) git -C "$depot" log --no-merges --name-only --format=%x01%s develop..HEAD ;; esac
}
pl_fichiers_livraison() { pl_fichiers_016 | awk '/^\001/ { garder = ($0 !~ /^\001docs: (besoin|D-[0-9]|issue|F-[0-9]|constats)/); next } garder && NF'; } # les fichiers touchés par les commits de la livraison
if depot_git "$depot" && git -C "$depot" cat-file -e "$pl_base^{commit}" 2>/dev/null; then
  verifier "ca25_backlog_intact : aucun commit de livraison des branches du besoin (016-01 à 016-05) ne modifie backlog.md, propriété de l'utilisateur ($(pl_fichiers_livraison | sort -u | wc -l | tr -d ' ') fichiers lus)" 0 "" test -n "$(pl_fichiers_livraison)" -a -z "$(pl_fichiers_livraison | grep -x 'backlog.md')"
  verifier "ca27_fin_issue_inchange : aucune branche du besoin (016-01 à 016-05) ne modifie factory/scripts/fin-issue.sh" 0 "" test -n "$(pl_fichiers_livraison)" -a -z "$(pl_fichiers_016 | grep -x 'factory/scripts/fin-issue.sh')"
else
  ok "ca25_backlog_intact : historique Git absent (copie propre) : comparaison non faite"
  ok "ca27_fin_issue_inchange : historique Git absent (copie propre) : comparaison non faite"
fi
# ca26 : version suivante libre, CHANGELOG, UPGRADE (RG-29)
pl_v="$(lire_depot "$depot" factory/VERSION | head -n1)"; pl_cl="$(lire_depot "$depot" factory/CHANGELOG.md)"; pl_up="$(lire_depot "$depot" factory/UPGRADE.md)"
pl_entree="$(awk -v t="## $pl_v" '/^## /{p = ($0 == t)} p' <<<"$pl_cl")"
pl_section_up="$(awk -v v="($pl_v)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p' <<<"$pl_up")"
verifier "ca26_version : factory/VERSION ($pl_v) est au moins 1.32.0 (la suivante libre au moment de la livraison)" 0 "" plus_recente_ou_egale "$pl_v" "1.32.0"
verifier "ca26_version : le CHANGELOG a une entrée $pl_v, une seule fois, à sa place (plus grande que toute version déjà livrée avant elle)" 0 "" test "$(grep -c -x "## $pl_v" <<<"$pl_cl")" = 1 -a "$(titres_de_version <<<"$pl_cl" | head -n1)" = "$pl_v"
verifier "ca26_version : l'entrée 1.32.0 du CHANGELOG est à sa place, au-dessus de 1.31.0" 0 "" version_a_sa_place 1.32.0 "$pl_cl"
verifier "ca26_version : la section 1.32.0 de factory/UPGRADE.md est à sa place" 0 "" version_a_sa_place 1.32.0 "$pl_up"
for pl_m in 'F-33' 'F-34' 'PRD 016' 'A19' 'Pilotage' '`scripts/fin-issue.sh` (aucune ligne modifiée)' 'Migration : remplacer `factory/`' 'Aucune migration de données'; do
  verifier "ca26_changelog : entrée 1.32.0 : « $pl_m »" 0 "" contient "$(awk '/^## /{p = ($0 == "## 1.32.0")} p' <<<"$pl_cl")" "$pl_m"
done
for pl_m in 'remplacez `factory/`' 'aucune migration de données' 'WIP_LIMIT_ISSUES_IN_PROGRESS' 'WIP_LIMIT_ISSUES_IN_REVIEW' 'WIP_LIMIT_NEEDS_IN_PROGRESS' 'MAX_AGE_ISSUES_IN_PROGRESS' 'MAX_AGE_ISSUES_IN_REVIEW' \
  'MAX_AGE_NEEDS_SPECIFIED' 'HISTORY_DAYS' 'HISTORY_COMMITS' 'Huit clés facultatives' '**Changement de comportement**' '`scripts/etat-issues.sh --prochaine` ne désigne plus aucune issue quand 3 issues sont `En cours`' \
  'ou à `0` pour retrouver l'"'"'ancien comportement'; do
  verifier "ca26_upgrade : factory/UPGRADE.md, section 1.32.0 : « $pl_m »" 0 "" contient "$(awk '/^## .*\(1\.32\.0\)$/ { p = 1; print; next } /^## / { p = 0 } p' <<<"$pl_up")" "$pl_m"
done
# ca27 : non-régression : limites et seuils à 0, sans historique de statut puis avec : statuts.sh, etat-issues.sh (sans option et --prochaine) et dashboard (hors âge, section « Pilotage », date,
# lignes de style du signal de dépassement : sans_controle) donnent mêmes sorties et mêmes codes que les scripts d'avant F-33 et F-34 (develop avant l'issue 016-01) ; fin-issue.sh : ca27_fin_issue_inchange
pl_sorties() { # pl_sorties <fichier> : sorties et codes des commandes du projet courant (la page, hors date et ce qui dépend d'elle)
  { scripts/statuts.sh; echo "code $?"; scripts/etat-issues.sh; echo "code $?"; scripts/etat-issues.sh --prochaine; echo "code $?"
    scripts/dashboard.sh --sortie "$racine_tmp/pl-nr.html" > /dev/null 2>&1; echo "code $?"; d5_hors_section "$racine_tmp/pl-nr.html"; } > "$1" 2>&1
}
pl_projet_nr() { # pl_projet_nr <sans|avec> : dépôt jetable, limites et seuils à 0, trois besoins, six issues dont une Fait, une En cours, une En revue ; l'historique des statuts est commité ou non
  garde_git pl_projet_nr || return $?
  pl_depot
  printf 'WIP_LIMIT_ISSUES_IN_PROGRESS=0\nWIP_LIMIT_ISSUES_IN_REVIEW=0\nWIP_LIMIT_NEEDS_IN_PROGRESS=0\nMAX_AGE_ISSUES_IN_PROGRESS=0\nMAX_AGE_ISSUES_IN_REVIEW=0\nMAX_AGE_NEEDS_SPECIFIED=0\n' > .factory.conf
  printf '# Backlog\n## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Décisions |\n|----|--------|----------|--------|-----|-----------|\n| F-91 | B1 | P1 | En cours | | |\n| F-92 | B2 | P2 | Spécifié | | D-1 |\n| F-93 | B3 | P3 | À faire | | |\n' > backlog.md
  pl_issue 017-01 Fait; pl_issue 017-02 "En cours"; pl_issue 017-03 "En revue"; pl_issue 017-04 "À faire"; pl_issue 017-05 "À faire"; pl_issue 017-06 "À faire"
  sed -i.bak 's/^depend_de: \[\]$/depend_de: [017-02]/' docs/issues/017-05-x.md && rm -f docs/issues/*.bak
  if [ "$1" = avec ]; then pl_serie "$((9 * 86400)):017-02:En cours" "$((5 * 86400)):017-01:Fait" "$((1 * 86400)):017-03:En revue"; fi
}
if depot_git "$depot" && git -C "$depot" cat-file -e "$pl_base^{commit}" 2>/dev/null; then
  for pl_cas in sans avec; do
    pl_projet_nr "$pl_cas"; pl_sorties "$racine_tmp/pl-nr.apres"
    rm -rf factory/scripts; git -C "$depot" archive "$pl_base" factory/scripts | tar -x -C . && rm -rf factory/scripts/tests
    pl_sorties "$racine_tmp/pl-nr.avant"
    verifier "ca27_non_regression : limites et seuils à 0, $pl_cas historique de statut : statuts.sh, etat-issues.sh (sans option et --prochaine) et dashboard (hors âge, Pilotage, date, style du signal) identiques à la version d'avant F-33 et F-34" 0 "" test "$(diff "$racine_tmp/pl-nr.avant" "$racine_tmp/pl-nr.apres" | head -c 400)|$(grep -c '^code ' "$racine_tmp/pl-nr.apres")" = "|4"
  done
else
  ok "ca27_non_regression : historique Git absent (copie propre) : comparaison avec la version d'avant non faite"
fi
# ca28 : tests regroupés : un cas par critère, chacun dans un dépôt jetable isolé, sans réseau ; criteres-sans-test.sh répond OK pour les cinq issues du besoin
verifier "ca28_isolement : GIT_CONFIG_GLOBAL et GIT_CONFIG_SYSTEM valent /dev/null, HOME est un dossier jetable de la suite" 0 "" d5_isole
ca28_reseau="$(printf '%s|%s|%s|%s' cu''rl wg''et ss''h n''c)" # les noms sont coupés : le garde-fou « sans réseau » de ca36 (statuts.sh) lit tout ce fichier
verifier "ca28_sans_reseau : les cas de l'issue 016-05 n'appellent aucune commande réseau ni d'échange avec un dépôt distant" 0 "" test "$(suite_sections_precedentes "$suite_plat" "dashboard.sh : section Pilotage, temps de cycle, débit, lecture seule et volume (PRD 016, issue 016-05)" "dashboard.sh : kanban de pilotage, documentation, version, non-régression et tests regroupés (PRD 016, issue 016-05)" | grep -v '^verifier "ca28_sans_reseau' | grep -v '^ca28_reseau=' | grep -c -E -e "(^|[^a-z_-])($ca28_reseau)([^a-z]|\$)" -e 'git[^|;]* (fe''tch|pu''ll|pu''sh|clo''ne|ls-re''mote)')" = 0
for pl_i in 016-01 016-02 016-03 016-04 016-05; do
  verifier "ca28_criteres_de_$pl_i : chaque critère CA/CS de l'issue a un cas de cette suite dont le nom contient son identifiant (criteres-sans-test.sh)" 0 "^OK " gf_dans "$depot" env -u DOSSIER_TESTS -u FACTORY_DOSSIER_TESTS scripts/criteres-sans-test.sh "$pl_i"
done
verifier "ca28_couverture_du_prd : chaque critère du PRD 016 (CA-01 à CA-28, CS-01 à CS-05 : 33) est couvert par exactement une issue (couverture-prd.sh)" 0 "OK .*33 critère" gf_dans "$depot" scripts/couverture-prd.sh docs/prd/016-kanban-pilotage.md
fi

# PRD 017 / issue 017-01 : style « kanban néon » du dashboard (deux palettes, police facultative, forme par statut, contraste et focus mesurés), HTML inchangé.
# Les valeurs sont lues dans la page générée, jamais dans le script ; « maintenant » est fixé par le `date` de substitution de 016-05 (pl_now). La référence (D-106) est le commit de develop d'avant
# la livraison, extrait par git archive : les gardes CA-01, CA-02 et CA-04 à CA-07 doivent l'échouer (preuve avant / après), CA-03 compare son HTML à celui de la page livrée.
kn_base="454fb5714ee2635e364c4e4d8f18da6efb222c23"
kn_import='@import url("https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;600;700&display=swap");'
kn_pile='"JetBrains Mono", ui-monospace, SFMono-Regular, Menlo, monospace'
kn_retirees="vide bord bord-doux bord-gauche ombre-a ombre-b ombre-c st-texte agent-actif agent-sans-nouvelles"
kn_table() { # kn_table : nom|claire|sombre, les 23 variables de RG-04 (valeurs du PRD, section 2.2)
  cat <<'EOF'
fond|#f4f3f8|#07060f
colonne|#ffffff|#0c0b1a
carte|#fbfaff|#0f0e22
texte|#1c1830|#e9e6ff
discret|#5b5675|#a39fc4
accent|#6d28d9|#b794ff
trait|#e2def0|#26234a
st-afaire|#9d4edd|#c026d3
st-clarification|#b7791f|#eab308
st-specifie|#2563eb|#3b82f6
st-encours|#15803d|#22c55e
st-enrevue|#c2410c|#f97316
st-fait|#0f766e|#14b8a6
pastille|#ede9fe|#2e1065
pastille-texte|#5b21b6|#d8b4fe
pastille2|#ccfbf1|#134e4a
pastille2-texte|#0f766e|#5eead4
alerte|#b91c1c|#f87171
st-inconnu|#5b5675|#a39fc4
prochaine|#2563eb|#2563eb
bloquee|#dc2626|#dc2626
empilee|#7c3aed|#7c3aed
marqueur-texte|#fff|#fff
EOF
}
kn_feuille() { awk '/^<style>$/ { n++; next } /^<\/style>$/ { if (n == 2) exit; next } n == 2'; } # kn_feuille < page : la feuille propre au dashboard (le second élément <style>)
kn_styles() { awk '/^<style>$/ { s = 1; next } /^<\/style>$/ { s = 0; next } s'; } # kn_styles < page : le contenu des deux éléments <style>
kn_sans_styles() { sans_feuilles | grep -v '^<p>Généré le '; } # kn_sans_styles < page : la page sans le contenu des <style> ni la ligne « Généré le » (CA-03)
kn_hors_print() { awk '/^@media print \{$/ { skip = 1; d = 0 } skip { d += gsub(/\{/, "{") - gsub(/\}/, "}"); if (d <= 0) skip = 0; next } { print }'; }
kn_print() { awk '/^@media print \{$/ { on = 1; d = 0 } on { d += gsub(/\{/, "{") - gsub(/\}/, "}"); print; if (d <= 0) on = 0 }'; }
kn_palettes() { # kn_palettes < feuille hors impression : une ligne « top|… » ou « dark|… » par bloc :root, les déclarations à la suite
  awk '/^:root \{$/ { on = 1; t = ""; next } on && /^\}$/ { print (dark ? "dark" : "top") "|" t; on = 0; next } on { t = t " " $0; next }
       /^@media \(prefers-color-scheme: dark\) \{$/ { dark = 1; next } dark && /^\}$/ { dark = 0; next }'
}
kn_jetons() { sed 's/^[a-z]*|//' | grep -o -e '--[a-z0-9-]*: [^;]*;'; } # kn_jetons < ligne de palette : « --nom: valeur; » par ligne
kn_palette_exacte() { # kn_palette_exacte <jetons> <colonne 2 claire | 3 sombre> : les 23 variables, valeur exacte, une fois chacune ; aucune des 10 retirées
  local ligne nom val n
  while IFS='|' read -r nom _ _; do
    val="$(kn_table | awk -F'|' -v n="$nom" -v c="$2" '$1 == n { print $c }')"
    [ "$(printf '%s\n' "$1" | grep -c -x -F -e "--$nom: $val;")" = 1 ] && [ "$(printf '%s\n' "$1" | grep -c -e "^--$nom: ")" = 1 ] || { echo "variable --$nom ($val) absente, en double ou d'une autre valeur"; return 1; }
  done < <(kn_table)
  for nom in $kn_retirees; do ! printf '%s\n' "$1" | grep -q -e "^--$nom: " || { echo "variable retirée --$nom présente"; return 1; }; done
}
kn_ca01() { # kn_ca01 <page> <light|dark|auto>
  local page="$1" theme="$2" css pal n
  css="$(kn_feuille < "$page" | kn_hors_print)"; pal="$(printf '%s\n' "$css" | kn_palettes)"; n="$(printf '%s\n' "$pal" | grep -c .)"
  case "$theme" in
    light) [ "$n" = 1 ] && printf '%s\n' "$pal" | grep -q '^top|' && ! printf '%s\n' "$css" | grep -q 'prefers-color-scheme' || { echo "light : $n palette(s)"; return 1; }
      kn_palette_exacte "$(printf '%s\n' "$pal" | kn_jetons)" 2 || return 1
      grep -q '<html lang="fr" data-theme="light">' "$page" && grep -q '<meta name="color-scheme" content="light">' "$page" || { echo "data-theme ou color-scheme"; return 1; } ;;
    dark) [ "$n" = 1 ] && printf '%s\n' "$pal" | grep -q '^top|' && ! printf '%s\n' "$css" | grep -q 'prefers-color-scheme' || { echo "dark : $n palette(s)"; return 1; }
      kn_palette_exacte "$(printf '%s\n' "$pal" | kn_jetons)" 3 || return 1
      grep -q '<html lang="fr" data-theme="dark">' "$page" && grep -q '<meta name="color-scheme" content="dark">' "$page" || { echo "data-theme ou color-scheme"; return 1; } ;;
    auto) [ "$n" = 2 ] && [ "$(printf '%s\n' "$pal" | sed -n 1p | cut -d'|' -f1)" = top ] && [ "$(printf '%s\n' "$pal" | sed -n 2p | cut -d'|' -f1)" = dark ] || { echo "auto : $n palette(s) ou ordre"; return 1; }
      kn_palette_exacte "$(printf '%s\n' "$pal" | sed -n 1p | kn_jetons)" 2 && kn_palette_exacte "$(printf '%s\n' "$pal" | sed -n 2p | kn_jetons)" 3 || return 1
      grep -q '<html lang="fr">' "$page" && grep -q '<meta name="color-scheme" content="light dark">' "$page" && ! grep '^<html' "$page" | grep -q 'data-theme' || { echo "data-theme ou color-scheme"; return 1; } ;;
  esac
}
kn_ca02() { # kn_ca02 <page> : l'impression réécrit une fois la palette claire exacte, sans ombre, et garde la règle d'impression du kanban
  local imp; imp="$(kn_feuille < "$1" | kn_print)"
  [ -n "$imp" ] || { echo "pas de @media print"; return 1; }
  kn_palette_exacte "$(printf '%s\n' "$imp" | kn_jetons)" 2 || return 1
  ! printf '%s\n' "$imp" | grep -qi 'shadow' || { echo "ombre à l'impression"; return 1; }
  printf '%s\n' "$imp" | grep -q -F '.kanban { grid-auto-flow: row; grid-template-columns: repeat(auto-fit, minmax(9rem, 1fr)); overflow: visible; max-height: none; }' || { echo "règle d'impression du kanban absente"; return 1; }
}
kn_ca04() { # kn_ca04 <page>
  local f; f="$(kn_feuille < "$1")"
  [ "$(printf '%s\n' "$f" | grep -v '^[[:space:]]*$' | sed -n 1p)" = "$kn_import" ] || { echo "première règle : $(printf '%s\n' "$f" | sed -n 1p)"; return 1; }
  printf '%s\n' "$f" | grep -q -F "font-family: $kn_pile;" && printf '%s\n' "$f" | grep -F "font-family: $kn_pile;" | grep -q '^body {' || { echo "police du corps"; return 1; }
  ! printf '%s\n' "$f" | grep -qi '@font-face' || { echo "@font-face"; return 1; }
}
kn_contient() { local t="$1" m; shift; for m in "$@"; do grep -q -F -e "$m" <<<"$t" || { echo "absent : $m"; return 1; }; done; } # kn_contient <texte> <motif>... : chaque motif figure dans le texte
kn_ca05() { # kn_ca05 <page>
  local f s v l reste
  f="$(kn_feuille < "$1" | kn_hors_print)"
  for s in afaire clarification specifie encours enrevue fait inconnu; do
    printf '%s\n' "$f" | grep -F -e ".statut-$s" | grep -F -e ".colonne:has(> .statut-$s)" | grep -q -F -e "--c: var(--st-$s);" || { echo "teinte de statut-$s"; return 1; }
  done
  printf '%s\n' "$f" | grep -F '.colonne {' | grep -q -F 'var(--colonne)' || { echo "fond de colonne"; return 1; }
  printf '%s\n' "$f" | grep -F ':has(' | grep -F 'border-color' | grep -q -F 'var(--c)' || { echo "bordure de colonne teintée"; return 1; }
  printf '%s\n' "$f" | grep -F '.colonne h3 {' | grep -F 'text-transform: uppercase' | grep -F 'var(--c)' | grep -q -F 'var(--texte)' || { echo "titre de colonne"; return 1; }
  while IFS='|' read -r sel vars; do
    l="$(printf '%s\n' "$f" | grep -F -e "$sel" | head -n 1)"
    [ -n "$l" ] || { echo "règle absente : $sel"; return 1; }
    for v in $vars; do printf '%s' "$l" | grep -q -F "var(--$v)" || { echo "$sel n'utilise pas --$v"; return 1; }; done
  done <<'EOF'
.detail {|pastille pastille-texte
.detail.signal {|pastille2 pastille2-texte
.carte .detail.desc {|discret trait
.carte strong {|accent
.carte {|carte trait
#agents-actifs,|colonne trait
li.agent-actif::before {|st-encours
li.agent-sans-nouvelles::before {|st-clarification
li.agent-sans-nouvelles {|discret
li.constat-erreur {|alerte
li.constat-avis {|texte st-clarification
.vide {|discret trait
.etiquette {|texte
EOF
  for s in '#agents-actifs' '#en-cours' '#autres-travaux' '#pilotage' '#controle-statuts'; do
    printf '%s\n' "$f" | grep -F -e "$s" | grep -q -F 'var(--colonne)' || { echo "rubrique $s sans bloc"; return 1; }
  done
  ! printf '%s\n' "$f" | grep -F -e '#besoins' -e '#issues' | grep -q -F 'var(--colonne)' || { echo "#besoins ou #issues en bloc"; return 1; }
  # aucune couleur littérale hors des palettes (blocs :root) et de l'@import
  reste="$(printf '%s\n' "$f" | awk '/^:root \{$/ { on = 1; next } on && /^\}$/ { on = 0; next } !on' | grep -v -F '@import')"
  ! printf '%s\n' "$reste" | grep -q -E -i -e '#[0-9a-f]{3,8}([^0-9a-z_-]|$)' -e 'rgba?\(' -e 'hsla?\(' -e '(^|[^a-z-])(white|black|red|green|blue|gray|grey|orange|yellow|purple|violet|teal|pink|brown|cyan|magenta|navy|silver|gold|transparent|currentcolor)([^a-z-]|$)' || { printf '%s\n' "$reste" | grep -E -i -e '#[0-9a-f]{3,8}([^0-9a-z_-]|$)' -e 'rgba?\(' -e 'hsla?\(' | head -n 2; echo "couleur littérale hors des palettes"; return 1; }
}
kn_ratio() { # kn_ratio <#couleur> <#couleur> : rapport de contraste WCAG 2.1 (luminance relative sRGB), quatre décimales
  awk -v a="$1" -v b="$2" '
    function hex(c,  i, v) { v = 0; c = tolower(c); for (i = 1; i <= length(c); i++) v = v * 16 + index("0123456789abcdef", substr(c, i, 1)) - 1; return v }
    function plein(h) { sub(/^#/, "", h); if (length(h) == 3) h = substr(h,1,1) substr(h,1,1) substr(h,2,1) substr(h,2,1) substr(h,3,1) substr(h,3,1); return h }
    function lin(v) { v = v / 255; return v <= 0.03928 ? v / 12.92 : exp(2.4 * log((v + 0.055) / 1.055)) }
    function lum(h) { h = plein(h); return 0.2126 * lin(hex(substr(h,1,2))) + 0.7152 * lin(hex(substr(h,3,2))) + 0.0722 * lin(hex(substr(h,5,2))) }
    BEGIN { x = lum(a); y = lum(b); if (x < y) { t = x; x = y; y = t } printf "%.4f\n", (x + 0.05) / (y + 0.05) }'
}
kn_melange() { # kn_melange <teinte> <fond> : 14 % de la teinte + 86 % du fond, canal par canal (arrondi à l'entier le plus proche)
  awk -v a="$1" -v b="$2" '
    function hex(c,  i, v) { v = 0; c = tolower(c); for (i = 1; i <= length(c); i++) v = v * 16 + index("0123456789abcdef", substr(c, i, 1)) - 1; return v }
    function plein(h) { sub(/^#/, "", h); if (length(h) == 3) h = substr(h,1,1) substr(h,1,1) substr(h,2,1) substr(h,2,1) substr(h,3,1) substr(h,3,1); return h }
    function can(h, i) { return hex(substr(plein(h), i, 2)) }
    function mel(i) { return int(0.14 * can(a, i) + 0.86 * can(b, i) + 0.5) }
    BEGIN { printf "#%02x%02x%02x\n", mel(1), mel(3), mel(5) }'
}
kn_au_moins() { awk -v r="$1" -v s="$2" 'BEGIN { exit !(r + 0 >= s + 0) }'; } # kn_au_moins <rapport> <seuil>
kn_valeur() { printf '%s\n' "$1" | sed -n "s/^--$2: \\(.*\\);\$/\\1/p"; } # kn_valeur <jetons> <nom>
kn_rapports() { # kn_rapports <jetons d'une palette> <nom de palette> : « palette|couple|rapport|seuil|ok » par couple de RG-07 et 3:1 pour --accent sur --fond
  local j="$1" pal="$2" fg bg s col
  _r() { local r; r="$(kn_ratio "$3" "$4")"; if kn_au_moins "$r" "$5"; then echo "$pal|$1 sur $2|$r|$5|ok"; else echo "$pal|$1 sur $2|$r|$5|ECHEC"; fi; }
  for fg in texte discret accent alerte; do for bg in fond colonne carte; do _r "--$fg" "--$bg" "$(kn_valeur "$j" $fg)" "$(kn_valeur "$j" $bg)" 4.5; done; done
  _r --pastille-texte --pastille "$(kn_valeur "$j" pastille-texte)" "$(kn_valeur "$j" pastille)" 4.5
  _r --pastille2-texte --pastille2 "$(kn_valeur "$j" pastille2-texte)" "$(kn_valeur "$j" pastille2)" 4.5
  for bg in prochaine bloquee empilee; do _r --marqueur-texte "--$bg" "$(kn_valeur "$j" marqueur-texte)" "$(kn_valeur "$j" $bg)" 4.5; done
  for s in afaire clarification specifie encours enrevue fait inconnu; do
    col="$(kn_melange "$(kn_valeur "$j" st-$s)" "$(kn_valeur "$j" colonne)")"; _r --texte "en-tête --st-$s ($col)" "$(kn_valeur "$j" texte)" "$col" 4.5
  done
  _r --limite-depassee-texte --limite-depassee-fond "$(kn_valeur "$j" limite-depassee-texte)" "$(kn_valeur "$j" limite-depassee-fond)" 4.5
  _r --accent "--fond (3:1)" "$(kn_valeur "$j" accent)" "$(kn_valeur "$j" fond)" 3
}
kn_ca06() { # kn_ca06 <page auto> : tous les rapports de RG-07 atteignent le seuil, aucune teinte --st-* n'est une couleur de texte
  local page="$1" pal i rap
  pal="$(kn_feuille < "$page" | kn_hors_print | kn_palettes)"
  [ "$(printf '%s\n' "$pal" | grep -c .)" = 2 ] || { echo "deux palettes attendues"; return 1; }
  for i in 1 2; do
    rap="$(kn_rapports "$(printf '%s\n' "$pal" | sed -n "${i}p" | kn_jetons)" "palette $i")"
    [ "$(printf '%s\n' "$rap" | grep -c '|ok$')" -ge 20 ] || { echo "rapports trop peu nombreux"; return 1; }
    ! printf '%s\n' "$rap" | grep -q 'ECHEC$' || { printf '%s\n' "$rap" | grep 'ECHEC$' | head -n 3; return 1; }
  done
  ! kn_feuille < "$page" | grep -q -E '(^|[^-a-z])color: *var\(--st-' || { echo "teinte --st-* en couleur de texte"; return 1; }
}
kn_mutant() { # kn_mutant <page> <sortie> <sed> : copie de la page modifiée ; échoue si rien n'a changé
  sed -e "$3" "$1" > "$2" && ! cmp -s "$1" "$2"
}
kn_ca07() { # kn_ca07 <page>
  local f; f="$(kn_feuille < "$1")"
  printf '%s\n' "$f" | grep -F ':focus-visible' | grep -q -F 'outline: 2px solid var(--accent)' || { echo "règle :focus-visible"; return 1; }
  printf '%s\n' "$f" | grep -F ':focus-visible' | grep -q -F 'outline-offset: 2px' || { echo "décalage du contour"; return 1; }
  ! printf '%s\n' "$f" | grep -q -E 'outline: *(none|0)([^.0-9a-z]|$)' || { echo "contour retiré"; return 1; }
}
kn_ca03_comparer() { # kn_ca03_comparer <thème> : page livrée et page de la référence identiques hors <style> et « Généré le »
  [ -s "$racine_tmp/kn-nouveau-$1.html" ] && [ -s "$racine_tmp/kn-ref-$1.html" ] || { echo "page absente"; return 1; }
  local d; d="$(diff <(kn_sans_styles < "$racine_tmp/kn-nouveau-$1.html") <(kn_sans_styles < "$racine_tmp/kn-ref-$1.html"))"
  [ -z "$d" ] || { printf '%s\n' "$d" | head -c 600; return 1; }
}
kn_cs01() { # kn_cs01 <page> : aucune ressource externe sauf l'@import de RG-05
  local p="$1" url; url="${kn_import#*(\"}"; url="${url%\")*}"
  ! grep -q -E -i '<link|<script|<img|<iframe|@font-face' "$p" || return 1
  [ "$(grep -o -i '@import' "$p" | wc -l | tr -d ' ')" = 1 ] && [ "$(grep -o -i 'url(' "$p" | wc -l | tr -d ' ')" = 1 ] || return 1
  grep -q -F "$kn_import" "$p" || return 1
  [ "$(grep -o -i 'https\{0,1\}://' "$p" | wc -l | tr -d ' ')" = 1 ] && [ "$(grep -o -F "$url" "$p" | wc -l | tr -d ' ')" = 1 ] || return 1
  [ "$(grep -o -E -i '//[a-z0-9.-]+' "$p" | sort -u | tr '\n' ' ')" = "//fonts.googleapis.com " ] || return 1
}
kn_inserer() { awk -v e="$3" '/^<\/head>$/ { print e } { print }' "$1" > "$2" && ! cmp -s "$1" "$2"; } # kn_inserer <page> <sortie> <texte> : le texte juste avant </head>
kn_projet() { # kn_projet : projet jetable riche (tous les statuts, marqueurs, signaux Git, agents, constats) ; on s'y place
  garde_ecriture kn_projet || return $?
  rat_depot
  printf 'WIP_LIMIT_ISSUES_IN_PROGRESS=1\nWIP_LIMIT_ISSUES_IN_REVIEW=0\nWIP_LIMIT_NEEDS_IN_PROGRESS=0\nMAX_AGE_ISSUES_IN_PROGRESS=1\nMAX_AGE_ISSUES_IN_REVIEW=0\nMAX_AGE_NEEDS_SPECIFIED=0\n' > .factory.conf
  av_backlog "F-01=À faire" "F-02=En clarification" "F-03=Spécifié" "F-04=En cours" "F-05=En revue" "F-06=Fait" "F-07=Zorglub"
  issue_b 017-91 "À faire" ""; issue_b 017-92 "À faire" "" "017-93"; issue_b 017-93 "En cours" "feat/017-93-x"; issue_b 017-94 "En cours" "feat/017-94-x"
  issue_b 017-95 "En revue" ""; issue_b 017-96 "Fait" ""; issue_b 017-97 "Inconnu" ""; issue_b 017-98 "À faire" "" "017-99"; issue_b 017-99 "En cours" "feat/017-99-x"
  rat_commit
  sur_branche feat/017-99-x 017-99 "Fait" "feat/017-99-x"
  gd_ branch feat/017-93-x; gd_ worktree add -q "$racine_tmp/kn-wt-93" feat/017-93-x; printf 'x\n' > "$racine_tmp/kn-wt-93/non-suivi.txt"
  gd_ worktree add -q -b feat/autre-x "$racine_tmp/kn-wt-autre"
  { printf 'debut\t%s\tA1\tdeveloper\t\n' "$((pl_now - 120))"; printf 'description\t%s\tA1\tIssue 017-93\n' "$pl_now"
    printf 'debut\t%s\tA2\tcode-reviewer\t\n' "$((pl_now - 3000))"; printf 'description\t%s\tA2\tRelecture\n' "$pl_now"; } > "$(git rev-parse --git-common-dir)/factory-agents.log"
}
kn_ancien() { case "$1" in light) echo clair ;; dark) echo sombre ;; *) echo "$1" ;; esac; } # kn_ancien <thème> : le nom du thème avant le PRD 020 (la référence est le script d'avant)
kn_page() { # kn_page <thème> <sortie> : page du projet courant, à l'instant fixé
  PATH="$racine_tmp/pl-date:$PATH" PL_NOW="$pl_now" scripts/dashboard.sh --theme "$1" --sortie "$2" > "$racine_tmp/kn.out" 2> "$racine_tmp/kn.err" || { head -c 300 "$racine_tmp/kn.err"; return 1; }
}
kn_reel() { # kn_reel : la page du projet de fixtures contient chaque élément que CA-03 demande
  local f="$racine_tmp/kn-nouveau-auto.html" c
  for c in 'class="statut-afaire' 'class="statut-clarification' 'class="statut-specifie' 'class="statut-encours' 'class="statut-enrevue' 'class="statut-fait' 'class="statut-inconnu' 'marqueur-prochaine' 'marqueur-bloquee' 'marqueur-empilee' \
    'class="agent-actif"' 'class="agent-sans-nouvelles"' 'class="detail signal"' 'limite-depassee' '<section id="autres-travaux">' '<section id="pilotage">' 'class="constat-erreur"' 'class="constat-avis"' '<section id="controle-statuts">'; do
    grep -q -F "$c" "$f" || { echo "absent de la page : $c"; return 1; }
  done
  awk '/<section id="autres-travaux">/ { s = 1 } s && /<li>/ { n++ } END { exit !(n >= 1) }' "$f" || { echo "autres travaux vides"; return 1; }
}
kn_non() { ! "$@"; } # kn_non <commande...> : vrai si la commande échoue (une garde qui doit refuser)

if section "dashboard.sh : style kanban néon, palettes, police, forme et accessibilité (PRD 017, issue 017-01)" \
  backlog.md docs/issues docs/issues/ docs/issues/017-01-style-kanban-neon.md docs/issues/017-91-x.md docs/prd/017-style-kanban-neon.md factory/CHANGELOG.md factory/README.md factory/UPGRADE.md factory/VERSION \
  factory/assets factory/assets/pico.classless.min.css factory/scripts factory/scripts/tests factory/scripts/criteres-sans-test.sh factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh \
  factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table scripts/criteres-sans-test.sh scripts/dashboard.sh scripts/statuts.sh; then
kn_statut_avant="$(git -C "$depot" status --porcelain 2>/dev/null)"
kn_projet || exit 1
mkdir -p factory/assets; cp "$factory/assets/pico.classless.min.css" factory/assets/ # le vrai Pico : la garde CS-01 lit la page réelle, commentaires de l'asset compris
for kn_t in light dark auto; do kn_page "$kn_t" "$racine_tmp/kn-nouveau-$kn_t.html" || { echo "génération $kn_t en échec"; exit 1; }; done
verifier "ca03_le_cas_est_réel : la page des fixtures a un statut inconnu, les marqueurs, les agents, les signaux Git, les autres travaux, Pilotage et les deux niveaux de constat" 0 "" kn_reel
# La référence : scripts et feuille Pico du commit d'avant, extraits par git archive dans le projet des fixtures (comme les non-régressions du PRD 011 et 016) ; les pages d'avant servent à CA-03 et aux gardes qui doivent échouer.
if depot_git "$depot" && git -C "$depot" cat-file -e "$kn_base^{commit}" 2>/dev/null; then
  cp -R factory/scripts "$racine_tmp/kn-scripts-livres"
  rm -rf factory/scripts factory/assets; git -C "$depot" archive "$kn_base" factory/scripts factory/assets | tar -x -C . && rm -rf factory/scripts/tests
  for kn_t in light dark auto; do kn_page "$(kn_ancien "$kn_t")" "$racine_tmp/kn-ref-$kn_t.html" || { echo "génération de la référence $kn_t en échec"; exit 1; }; done
  rm -rf factory/scripts; cp -R "$racine_tmp/kn-scripts-livres" factory/scripts; kn_ref=1
else kn_ref=""; fi
for kn_t in light dark auto; do
  if [ -n "$kn_ref" ]; then verifier "ca03_html_inchangé_thème_$kn_t : la page livrée et celle de la référence sont identiques octet pour octet hors <style> et « Généré le » (diff vide)" 0 "" kn_ca03_comparer "$kn_t"
  else ok "ca03_html_inchangé_thème_$kn_t : historique Git absent (copie propre) : comparaison avec la référence non faite"; fi
done
for kn_t in light dark auto; do
  verifier "ca01_palettes_thème_$kn_t : les 23 variables de RG-04 exactes, une fois chacune, aucune des 10 retirées, data-theme et color-scheme d'avant" 0 "" kn_ca01 "$racine_tmp/kn-nouveau-$kn_t.html" "$kn_t"
  verifier "ca02_impression_thème_$kn_t : @media print réécrit une fois la palette claire exacte, sans ombre, et garde la règle d'impression du kanban" 0 "" kn_ca02 "$racine_tmp/kn-nouveau-$kn_t.html"
done
verifier "ca04_police : l'@import de RG-05 est la première règle, la pile du corps est exacte, aucun @font-face" 0 "" kn_ca04 "$racine_tmp/kn-nouveau-auto.html"
verifier "ca05_forme : teinte par statut, colonne, titre, détails, rubriques, agents et constats utilisent les variables de RG-06 ; aucune couleur littérale hors des palettes" 0 "" kn_ca05 "$racine_tmp/kn-nouveau-auto.html"
verifier "ca06_contraste : chaque rapport de RG-07 (et 3:1 pour --accent sur --fond) atteint son seuil dans les deux palettes ; aucune teinte --st-* n'est une couleur de texte" 0 "" kn_ca06 "$racine_tmp/kn-nouveau-auto.html"
kn_mutant "$racine_tmp/kn-nouveau-auto.html" "$racine_tmp/kn-m1.html" 's/--discret: #5b5675;/--discret: #9ca3af;/g'
verifier "ca06_mutation_discret : avec --discret clair à #9ca3af la garde de contraste échoue" 0 "" kn_non kn_ca06 "$racine_tmp/kn-m1.html"
kn_mutant "$racine_tmp/kn-nouveau-auto.html" "$racine_tmp/kn-m2.html" '/constat-avis/s/color: var(--texte)/color: var(--st-clarification)/'
verifier "ca06_mutation_avis : avec .constat-avis en color: var(--st-clarification) la garde de teinte en texte échoue" 0 "" kn_non kn_ca06 "$racine_tmp/kn-m2.html"
verifier "ca07_focus : :focus-visible donne outline: 2px solid var(--accent) et outline-offset: 2px, aucun outline: none ni outline: 0" 0 "" kn_ca07 "$racine_tmp/kn-nouveau-auto.html"
kn_mutant "$racine_tmp/kn-nouveau-auto.html" "$racine_tmp/kn-m3.html" 's/^:focus-visible {.*$/:focus-visible { outline: none; }/'
verifier "ca07_mutation : une règle qui retire le contour fait échouer la garde de focus" 0 "" kn_non kn_ca07 "$racine_tmp/kn-m3.html"
if [ -n "$kn_ref" ]; then
  # Preuve avant : la référence échoue les gardes de palette, d'impression, de police, de forme, de contraste et de focus (RED constaté à la livraison)
  verifier "ca01_la_référence_échoue : la garde de palettes refuse la page d'avant, thème light" 0 "" kn_non kn_ca01 "$racine_tmp/kn-ref-light.html" light
  verifier "ca01_la_référence_échoue_dark : idem pour le thème dark" 0 "" kn_non kn_ca01 "$racine_tmp/kn-ref-dark.html" dark
  verifier "ca01_la_référence_échoue_auto : idem pour le thème auto" 0 "" kn_non kn_ca01 "$racine_tmp/kn-ref-auto.html" auto
  verifier "ca02_la_référence_échoue : la garde d'impression refuse la page d'avant, dans les trois thèmes" 0 "" test "$(for kn_t in light dark auto; do kn_ca02 "$racine_tmp/kn-ref-$kn_t.html" > /dev/null 2>&1 && echo accepté; done | wc -l | tr -d ' ')" = 0
  verifier "ca04_la_référence_échoue : la garde de police refuse la page d'avant" 0 "" kn_non kn_ca04 "$racine_tmp/kn-ref-auto.html"
  verifier "ca05_la_référence_échoue : la garde de forme refuse la page d'avant" 0 "" kn_non kn_ca05 "$racine_tmp/kn-ref-auto.html"
  verifier "ca06_la_référence_échoue : la garde de contraste refuse la page d'avant" 0 "" kn_non kn_ca06 "$racine_tmp/kn-ref-auto.html"
  verifier "ca07_la_référence_échoue : la garde de focus refuse la page d'avant" 0 "" kn_non kn_ca07 "$racine_tmp/kn-ref-auto.html"
fi
for kn_t in light dark auto; do
  verifier "cs01_ressources_thème_$kn_t : ni <link, <script, <img, <iframe ni @font-face ; un seul @import et un seul url( (RG-05) ; aucun autre hôte que fonts.googleapis.com" 0 "" kn_cs01 "$racine_tmp/kn-nouveau-$kn_t.html"
done
kn_inserer "$racine_tmp/kn-nouveau-auto.html" "$racine_tmp/kn-c1.html" '<style>@import url(https://exemple.invalid/x.css);</style>'
kn_inserer "$racine_tmp/kn-nouveau-auto.html" "$racine_tmp/kn-c2.html" '<link rel="stylesheet" href="https://fonts.googleapis.com/x">'
kn_inserer "$racine_tmp/kn-nouveau-auto.html" "$racine_tmp/kn-c3.html" '<style>body { background: url(https://fonts.gstatic.com/x.png); }</style>'
verifier "cs01_mutation_import : un second @import vers un autre hôte fait échouer la garde" 0 "" kn_non kn_cs01 "$racine_tmp/kn-c1.html"
verifier "cs01_mutation_link : un <link rel=\"stylesheet\"> vers Google fait échouer la garde" 0 "" kn_non kn_cs01 "$racine_tmp/kn-c2.html"
verifier "cs01_mutation_image_de_fond : une image de fond url(https://fonts.gstatic.com/…) fait échouer la garde" 0 "" kn_non kn_cs01 "$racine_tmp/kn-c3.html"
if [ -n "$kn_ref" ]; then verifier "cs01_la_référence_échoue : la garde refuse la page d'avant (aucun @import)" 0 "" kn_non kn_cs01 "$racine_tmp/kn-ref-auto.html"; fi
# cs02 : valeurs hostiles dans un titre de besoin, un titre d'issue, un nom de branche et une description d'agent
kn_hostile() { # kn_hostile <valeur ou vide> <sortie> : un besoin, une issue, un agent portant la valeur ; page à l'instant fixé
  garde_ecriture kn_hostile || return $?
  rat_depot
  printf '# Backlog\n## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Décisions |\n|----|--------|----------|--------|-----|-----------|\n| F-01 | Besoin %s | P1 | En cours | | |\n' "$1" > backlog.md
  printf -- '---\nid: 017-91\ntitre: Titre %s\nbesoin: F-01\nstatut: En cours\nbranche: feat/b %s\ndepend_de: []\n---\n' "$1" "$1" > docs/issues/017-91-x.md
  rat_commit
  printf 'debut\t%s\tA1\tdeveloper\t\ndescription\t%s\tA1\tDesc %s\n' "$((pl_now - 60))" "$pl_now" "$1" > "$(git rev-parse --git-common-dir)/factory-agents.log"
  kn_page auto "$2"
}
kn_cs02() { # kn_cs02 <valeur> <forme échappée attendue> [nombre de lignes qui la portent, 4 par défaut : le chargeur de l'en-tête retire l'apostrophe finale d'un titre d'issue]
  local v="$1" e="$2" propre="$racine_tmp/kn-h-propre.html" h="$racine_tmp/kn-h.html"
  kn_hostile "" "$propre" && kn_hostile "$v" "$h" || return 1
  [ "$(grep -c -F -e "$e" "$h")" -ge "${3:-4}" ] || { echo "forme échappée présente sur moins de ${3:-4} lignes"; return 1; }
  if [ "$v" != "$e" ]; then ! grep -q -F -e "$v" "$h" || { echo "valeur brute dans la page"; return 1; }; fi
  [ "$(grep -c -E '<img|<script' "$h")" = 0 ] || { echo "balise issue d'une valeur"; return 1; }
  ! grep -q -F 'x" class="statut-fait' "$h" || { echo "classe issue d'une valeur"; return 1; }
  [ "$(kn_styles < "$propre" | cksum)" = "$(kn_styles < "$h" | cksum)" ] || { echo "feuille de style différente"; return 1; }
}
verifier "cs02_hostile_balise_img : <img src=x onerror=alert(1)> échappé partout, aucune balise, feuille identique" 0 "" kn_cs02 '<img src=x onerror=alert(1)>' '&lt;img src=x onerror=alert(1)&gt;'
verifier "cs02_hostile_fermeture_style : </style><script>alert(1)</script> échappé partout, aucune balise, feuille identique" 0 "" kn_cs02 '</style><script>alert(1)</script>' '&lt;/style&gt;&lt;script&gt;alert(1)&lt;/script&gt;'
verifier "cs02_hostile_classe : x\" class=\"statut-fait échappé partout, aucune classe issue de la valeur, feuille identique" 0 "" kn_cs02 'x" class="statut-fait' 'x&quot; class=&quot;statut-fait'
verifier "cs02_hostile_url : https://exemple.invalid/ présent tel quel, sans balise, feuille identique" 0 "" kn_cs02 'https://exemple.invalid/' 'https://exemple.invalid/'
verifier "cs02_hostile_esperluette : &amp;' échappé partout (&amp;amp;&#39;), feuille identique" 0 "" kn_cs02 "&amp;'" '&amp;amp;&#39;' 2
kn_cs03_vide() { garde_ecriture kn_cs03_vide || return $?; rat_depot; rm -f "$racine_tmp/kn-cs03.html"; scripts/dashboard.sh --theme '' --sortie "$racine_tmp/kn-cs03.html" > /dev/null 2>&1 && grep -q 'data-theme="light"' "$racine_tmp/kn-cs03.html"; }
# cs03 : thème refusé, code 64, message d'avant, aucune page écrite
kn_cs03() { # kn_cs03 <opt|env> <valeur>
  garde_ecriture kn_cs03 || return $?
  rat_depot; rm -f "$racine_tmp/kn-cs03.html"
  if [ "$1" = opt ]; then scripts/dashboard.sh --theme "$2" --sortie "$racine_tmp/kn-cs03.html" > "$racine_tmp/kn.out" 2> "$racine_tmp/kn.err"; else FACTORY_DASHBOARD_THEME="$2" scripts/dashboard.sh --sortie "$racine_tmp/kn-cs03.html" > "$racine_tmp/kn.out" 2> "$racine_tmp/kn.err"; fi
  local code=$?
  [ "$code" = 64 ] || { echo "code $code au lieu de 64"; return 1; }
  [ "$(cat "$racine_tmp/kn.err")" = "DASHBOARD_THEME invalide : light, dark ou auto attendu (voir .factory.conf, .factory.local.conf, FACTORY_DASHBOARD_THEME, --theme)." ] || { echo "message : $(head -c 200 "$racine_tmp/kn.err")"; return 1; }
  [ ! -e "$racine_tmp/kn-cs03.html" ] && [ ! -s "$racine_tmp/kn.out" ] || { echo "page écrite ou sortie standard non vide"; return 1; }
}
verifier "cs03_theme_option_hostile : --theme 'sombre;}</style><script>' : code 64, message d'avant, aucune page" 0 "" kn_cs03 opt 'sombre;}</style><script>'
verifier "cs03_theme_option_Dark : --theme Dark (autre casse) : code 64, message, aucune page" 0 "" kn_cs03 opt Dark
verifier "cs03_theme_option_LIGHT : --theme LIGHT (autre casse) : code 64, message, aucune page" 0 "" kn_cs03 opt LIGHT
verifier "cs03_theme_configuration_hostile : DASHBOARD_THEME 'sombre;}</style><script>' : code 64, message d'avant, aucune page" 0 "" kn_cs03 env 'sombre;}</style><script>'
verifier "cs03_theme_option_vide : --theme '' vaut « non fourni » (thème par défaut) : aucune erreur, page écrite" 0 "" kn_cs03_vide
verifier "cs03_theme_configuration_Dark : DASHBOARD_THEME Dark (autre casse) : code 64, message, aucune page" 0 "" kn_cs03 env Dark
verifier "cs03_theme_configuration_sombre_espace : DASHBOARD_THEME « dark » suivi d'un espace : code 64, message, aucune page" 0 "" kn_cs03 env 'dark '
verifier "cs03_theme_configuration_saut_de_ligne : DASHBOARD_THEME « dark » suivi d'un saut de ligne : code 64, message, aucune page" 0 "" kn_cs03 env $'dark\n' 
verifier "cs03_theme_configuration_vide : DASHBOARD_THEME vide : code 64, message d'avant, aucune page" 0 "" kn_cs03 env ''
# ca09 : documentation et version (RG-09)
kn_phrase='une seule ressource externe, facultative : la feuille de police Google Fonts (fonts.googleapis.com, fonts.gstatic.com) ; sans réseau, police locale'
kn_avert="chaque ouverture et chaque rafraîchissement de la page envoie une requête à Google (adresse IP du poste, en-têtes du navigateur) ; c'est un choix de l'utilisateur de la factory (F-36, Q-01)"
kn_v="$(lire_depot "$depot" factory/VERSION | head -n1)"; kn_cl="$(lire_depot "$depot" factory/CHANGELOG.md)"; kn_up="$(lire_depot "$depot" factory/UPGRADE.md)"
kn_entete="$(lire_depot "$depot" factory/scripts/dashboard.sh | sed -n '1,70p' | grep '^#')"; kn_readme="$(lire_depot "$depot" factory/README.md)"
kn_livree=1.35.0 # version qui a livré le style kanban néon : ses sections du CHANGELOG et de UPGRADE restent lues, la version courante pouvant être plus récente (006-07)
kn_cl_v="$(printf '%s\n' "$kn_cl" | awk -v t="## $kn_livree" '$0 == t { p = 1; next } /^## / { p = 0 } p')"
kn_up_v="$(printf '%s\n' "$kn_up" | awk -v v="($kn_livree)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p')"
verifier "ca09_entete_du_script : style kanban néon, deux palettes, impression claire, une seule ressource externe facultative (Google Fonts)" 0 "" kn_contient "$kn_entete" 'kanban néon' 'deux palettes' 'impression' "$kn_phrase"
verifier "ca09_entete_sans_ancienne_phrase : l'en-tête ne dit plus « aucune ressource externe »" 0 "" kn_non kn_contient "$kn_entete" 'aucune ressource externe'
verifier "ca09_readme : la section du dashboard dit le style kanban néon et la seule ressource externe facultative" 0 "" kn_contient "$kn_readme" 'kanban néon' "$kn_phrase"
verifier "ca09_readme_sans_ancienne_phrase : le README ne dit plus « aucune ressource externe »" 0 "" kn_non kn_contient "$kn_readme" 'aucune ressource externe'
verifier "ca09_version : factory/VERSION ($kn_v) est supérieure à 1.34.0, au-dessus de toute version déjà livrée du CHANGELOG, et en tête de celui-ci" 0 "" bash -c 'plus_grande() { [ "$1" != "$2" ] && [ "$(printf "%s\n%s\n" "$1" "$2" | sort -t. -k1,1n -k2,2n -k3,3n | tail -n1)" = "$1" ]; }; plus_grande "$1" 1.34.0 && [ "$(printf "%s\n" "$2" | sed -n "s/^## //p" | sed -n 1p)" = "$1" ] && [ "$(printf "%s\n" "$2" | sed -n "s/^## \([0-9][0-9.]*\)\$/\1/p" | sort -t. -k1,1n -k2,2n -k3,3n | tail -n1)" = "$1" ]' _ "$kn_v" "$kn_cl"
verifier "ca09_changelog : la section de la version cite F-36, le style kanban néon, la seule ressource externe et la migration" 0 "" kn_contient "$kn_cl_v" 'F-36' 'kanban néon' 'Google Fonts' 'Migration'
verifier "ca09_upgrade : la section de la version dit remplacer factory/, aucune clé ni donnée à migrer, l'aspect changé et l'avertissement sur la requête à Google, mot pour mot" 0 "" kn_contient "$kn_up_v" 'Remplacez `factory/`' 'aucune clé' 'aspect' "$kn_avert"
# ca10 : la suite porte les critères, aucun critère sans test, le dépôt de travail n'est pas modifié par la section
verifier "ca10_criteres : criteres-sans-test.sh 017-01 ne rend aucun critère" 0 "^OK " gf_dans "$depot" env -u TESTS_DIR -u FACTORY_TESTS_DIR -u DOSSIER_TESTS -u FACTORY_DOSSIER_TESTS scripts/criteres-sans-test.sh 017-01
verifier "ca10_depot_inchange : git status --porcelain du dépôt de travail est le même avant et après les cas de cette section" 0 "" test "$kn_statut_avant" = "$(git -C "$depot" status --porcelain 2>/dev/null)"
fi
if section "dashboard.sh : thème, option --theme et minutes aux noms et valeurs anglais (PRD 020, issue 020-02, CA-05, CA-11)" \
  factory/assets/pico.classless.min.css factory/scripts factory/scripts/dashboard.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh \
  factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh \
  factory/scripts/statuts.sh factory/scripts/statuts.table factory/scripts/tests scripts/dashboard.sh scripts/migrer-config.sh; then
v20_base="7bda7ef"                 # le dernier commit d'avant la livraison : la référence est le dashboard.sh de ce commit (pages d'avant, thèmes clair, sombre, auto)
v20_sans_h() { grep -v 'Généré le' "$1"; } # v20_sans_h <page> : la page sans son horodatage
p="$(nouveau_projet)"; cd "$p" || exit 1
git init -q -b develop .
# Pages de référence : les scripts du commit d'avant, extraits par git archive dans le projet jetable (hors historique Git : comparaison sautée, les propriétés restent vérifiées)
v20_ref=""
if depot_git "$depot" && git -C "$depot" cat-file -e "$v20_base^{commit}" 2>/dev/null; then
  cp -R factory/scripts "$racine_tmp/v20-livres"
  rm -rf factory/scripts; git -C "$depot" archive "$v20_base" factory/scripts | tar -x -C . && rm -rf factory/scripts/tests
  for v20_t in clair sombre auto; do scripts/dashboard.sh --sortie "$racine_tmp/v20-ref-$v20_t.html" --theme "$v20_t" > /dev/null 2>&1 || { echo "génération de la référence $v20_t en échec"; exit 1; }; done
  rm -rf factory/scripts; cp -R "$racine_tmp/v20-livres" factory/scripts; v20_ref=1
fi
v20_page() { # v20_page <thème d'avant : clair|sombre|auto> <sortie> [arguments de dashboard.sh] : page du projet, sortie d'erreur dans $racine_tmp/v20.err
  garde_ecriture v20_page || return $?
  local t="$1" sortie="$2"; shift 2
  scripts/dashboard.sh --sortie "$sortie" "$@" > /dev/null 2> "$racine_tmp/v20.err"
}
v20_egale() { # v20_egale <thème d'avant> <page> : la page est celle d'avant la livraison (sans horodatage) ; sans historique, seules les balises du thème sont vérifiées
  if [ -n "$v20_ref" ]; then [ "$(v20_sans_h "$2")" = "$(v20_sans_h "$racine_tmp/v20-ref-$1.html")" ]; return $?; fi
  case "$1" in
    clair) grep -q '<html lang="fr" data-theme="light">' "$2" && grep -q -- '--fond: #f4f3f8;' "$2" ;;
    sombre) grep -q '<html lang="fr" data-theme="dark">' "$2" && grep -q -- '--fond: #07060f;' "$2" ;;
    auto) grep -q '<html lang="fr">' "$2" && grep -q 'prefers-color-scheme: dark' "$2" ;;
  esac
}
v20_cas() { # v20_cas <thème d'avant> <conf|opt|env|vide> <valeur> <ligne d'avertissement attendue ou vide> : page identique à la référence, sortie d'erreur exacte
  garde_ecriture v20_cas || return $?
  local t="$1" mode="$2" v="$3" avert="$4" page="$racine_tmp/v20-page.html"
  rm -f .factory.conf "$page"
  case "$mode" in
    conf) printf 'DASHBOARD_THEME=%s\n' "$v" > .factory.conf; v20_page "$t" "$page" ;;
    opt) v20_page "$t" "$page" --theme "$v" ;;
    env) FACTORY_DASHBOARD_THEME="$v" v20_page "$t" "$page" ;;
    vide) v20_page "$t" "$page" ;;
  esac || { echo "dashboard.sh en échec : $(head -c 300 "$racine_tmp/v20.err")"; return 1; }
  rm -f .factory.conf
  [ "$(cat "$racine_tmp/v20.err")" = "$avert" ] || { echo "sortie d'erreur : $(head -c 300 "$racine_tmp/v20.err")"; return 1; }
  v20_egale "$t" "$page" || { echo "page différente de la référence ($t)"; return 1; }
}
for v20_nouveau in "clair light" "sombre dark" "auto auto"; do
  read -r v20_ancien v20_n <<< "$v20_nouveau"
  verifier "ca11_--theme $v20_n : la page d'avant ($v20_ancien), sans avertissement" 0 "" v20_cas "$v20_ancien" opt "$v20_n" ""
  verifier "ca11_DASHBOARD_THEME=$v20_n dans .factory.conf : la page d'avant ($v20_ancien), sans avertissement" 0 "" v20_cas "$v20_ancien" conf "$v20_n" ""
  verifier "ca11_FACTORY_DASHBOARD_THEME=$v20_n : la page d'avant ($v20_ancien), sans avertissement" 0 "" v20_cas "$v20_ancien" env "$v20_n" ""
done
verifier "ca11_sans réglage : le thème est light, la page d'avant (clair), sans avertissement" 0 "" v20_cas clair vide "" ""
for v20_ancien in clair sombre; do
  case "$v20_ancien" in clair) v20_n=light ;; sombre) v20_n=dark ;; esac
  v20_avert="AVERTISSEMENT : valeur $v20_ancien obsolète pour DASHBOARD_THEME : écrivez $v20_n"
  verifier "ca11_--theme $v20_ancien (ancienne valeur) : la page d'avant, avertissement de RG-09" 0 "" v20_cas "$v20_ancien" opt "$v20_ancien" "$v20_avert"
  verifier "ca11_DASHBOARD_THEME=$v20_ancien (ancienne valeur) dans .factory.conf : la page d'avant, avertissement de RG-09" 0 "" v20_cas "$v20_ancien" conf "$v20_ancien" "$v20_avert"
  verifier "ca11_FACTORY_DASHBOARD_THEME=$v20_ancien (ancienne valeur) : la page d'avant, avertissement de RG-09" 0 "" v20_cas "$v20_ancien" env "$v20_ancien" "$v20_avert"
done

# CA-05 : minutes et thème réglés sous leurs nouveaux noms
v20_agents() { # v20_agents <silence> <retrait> : une page avec un agent démarré il y a 3 minutes ; le bandeau est écrit dans $racine_tmp/v20-bandeau.txt
  garde_ecriture v20_agents || return $?
  local maintenant T=$'\t'; maintenant=$(date +%s)
  printf 'debut%s%s%sQ1%sdeveloper%s\n' "$T" "$((maintenant - 180))" "$T" "$T" "$T" > .git/factory-agents.log
  printf 'description%s%s%sQ1%sEssai\n' "$T" "$maintenant" "$T" "$T" >> .git/factory-agents.log
  printf 'AGENTS_SILENCE_MINUTES=%s\nAGENTS_REMOVAL_MINUTES=%s\nDASHBOARD_THEME=dark\n' "$1" "$2" > .factory.conf
  v20_page clair "$racine_tmp/v20-agents.html" || return 1
  awk '/<section id="agents-actifs">/ { s = 1 } s { print } s && /<\/section>/ { exit }' "$racine_tmp/v20-agents.html" > "$racine_tmp/v20-bandeau.txt"
  rm -f .factory.conf; [ ! -s "$racine_tmp/v20.err" ]
}
v20_agents 1 60 && grep -qF 'sans nouvelles depuis 3 min' "$racine_tmp/v20-bandeau.txt" && ok "ca05_AGENTS_SILENCE_MINUTES=1 : l'agent de 3 minutes est « sans nouvelles »" || ko "ca05_AGENTS_SILENCE_MINUTES=1" "$(cat "$racine_tmp/v20-bandeau.txt" "$racine_tmp/v20.err" 2>&1 | head -5)"
v20_agents 10 60 && grep -qF 'class="agent-actif"' "$racine_tmp/v20-bandeau.txt" && ! grep -qF 'sans nouvelles' "$racine_tmp/v20-bandeau.txt" && ok "ca05_AGENTS_SILENCE_MINUTES=10 : l'agent de 3 minutes est actif" || ko "ca05_AGENTS_SILENCE_MINUTES=10" "$(cat "$racine_tmp/v20-bandeau.txt" 2>&1 | head -5)"
v20_agents 1 2 && grep -qF 'Aucun agent signalé' "$racine_tmp/v20-bandeau.txt" && ok "ca05_AGENTS_REMOVAL_MINUTES=2 : l'agent de 3 minutes n'est plus affiché" || ko "ca05_AGENTS_REMOVAL_MINUTES=2" "$(cat "$racine_tmp/v20-bandeau.txt" 2>&1 | head -5)"
v20_agents 5 60 && grep -q 'data-theme="dark"' "$racine_tmp/v20-agents.html" && ok "ca05_DASHBOARD_THEME=dark : la page est du thème sombre" || ko "ca05_DASHBOARD_THEME=dark"
v20_msg() { printf '%s invalide : entier entre 1 et 999999 attendu (voir .factory.conf, .factory.local.conf, FACTORY_%s).' "$1" "$1"; }
verifier_exact "ca05_AGENTS_REMOVAL_MINUTES=0 : refusé (64), le message nomme le nouveau nom" 64 "$(v20_msg AGENTS_REMOVAL_MINUTES)" env FACTORY_AGENTS_REMOVAL_MINUTES=0 scripts/dashboard.sh --sortie "$racine_tmp/v20-refus.html"
verifier_exact "ca05_AGENTS_RETRAIT_MINUTES=0 (ancien nom) : refusé (64), avertissement de RG-05 puis message au nouveau nom" 64 "AVERTISSEMENT : clé AGENTS_RETRAIT_MINUTES obsolète (variable FACTORY_AGENTS_RETRAIT_MINUTES) : renommez-la AGENTS_REMOVAL_MINUTES (scripts/migrer-config.sh)
$(v20_msg AGENTS_REMOVAL_MINUTES)" env FACTORY_AGENTS_RETRAIT_MINUTES=0 scripts/dashboard.sh --sortie "$racine_tmp/v20-refus.html"
rm -f .factory.conf
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
