#!/usr/bin/env bash
# Tests des scripts de la factory (sans dépendance : bash, git, rsync). À lancer depuis n'importe où :
#     factory/scripts/tests/run.sh
# Chaque cas travaille dans un dépôt jetable ; rien n'est écrit dans le dépôt courant. Compatible bash 3.2 (macOS).
# Avec au moins un échec, la suite écrit juste avant sa ligne de résumé un récapitulatif : une ligne « - <nom> : <raison> » par échec, neutralisée, sans borne (PRD 012).
set -uo pipefail
# Isolement de l'environnement appelant : verify-clean.sh donne la priorité à COMMANDE_VERIFY, et les bouchons lisent STUB_CODE ;
# hérités (par exemple quand cette suite est elle-même lancée par verify-clean.sh avec COMMANDE_VERIFY), ils fausseraient les cas.
unset COMMANDE_VERIFY STUB_CODE
# Garde-fou : une commande de build qui relancerait cette suite (COMMANDE_VERIFY ou .factory-verify mal résolus) bouclerait sans fin.
if [ -n "${FACTORY_TESTS_EN_COURS:-}" ]; then
  echo "run.sh : déjà en cours dans ce processus ou un ancêtre (relance récursive refusée, voir COMMANDE_VERIFY et .factory-verify)"; exit 1
fi
export FACTORY_TESTS_EN_COURS=1
# Idem pour la configuration de la factory (lue par config-factory.sh et notifier.sh) : une valeur personnelle ne doit pas fausser les cas.
unset FACTORY_AGENT_MODELE FACTORY_AGENT_EFFORT FACTORY_MODE_REVUE FACTORY_AGENT_MODELE_CONFORMITE FACTORY_AGENT_EFFORT_CONFORMITE FACTORY_AGENT_MODELE_QUALITE FACTORY_AGENT_EFFORT_QUALITE FACTORY_AGENT_MODELE_SECURITE FACTORY_AGENT_EFFORT_SECURITE FACTORY_AGENTS_SILENCE_MINUTES FACTORY_AGENTS_RETRAIT_MINUTES FACTORY_DASHBOARD_THEME FACTORY_MAX_ITERATIONS_REVUE FACTORY_MAX_CRITERES_ISSUE FACTORY_NETTOYAGE_APRES_FUSION FACTORY_BESOIN_FAIT_AUTO FACTORY_DEMARRAGE_AUTO FACTORY_NOTIFICATION_COMMANDE FACTORY_NOTIFICATION_DESTINATAIRE FACTORY_NOTIFICATION_EXPEDITEUR FACTORY_TESTS_BASH_FONCTIONS FACTORY_DOSSIER_TESTS DOSSIER_TESTS

ici="$(cd "$(dirname "$0")" && pwd)"
factory="$(cd "$ici/../.." && pwd)"
racine_tmp="$(mktemp -d "${TMPDIR:-/tmp}/factory-tests.XXXXXX")"
trap 'rm -rf "$racine_tmp"' EXIT
# Environnement Git isolé : ni configuration globale ou système de l'utilisateur, ni son HOME ; les dépôts de test sont créés sous $racine_tmp.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null HOME="$racine_tmp/home"; mkdir -p "$HOME"

total=0; echecs=0
recapitulatif="" # une ligne « - <nom> : <raison> » par échec compté, dans l'ordre, écrite avant le résumé (PRD 012)
ok()  { total=$((total + 1)); printf '  ok   %s\n' "$1"; }
ko()  {
  total=$((total + 1)); echecs=$((echecs + 1)); printf '  ECHEC %s\n        %s\n' "$1" "${2:-}"
  local raison; raison="$(neutraliser "${2:-}")"
  [ -n "${raison// /}" ] || raison="(raison non précisée)" # raison vide ou faite seulement d'espaces une fois neutralisée (RG-02, D-80)
  recapitulatif="$recapitulatif  - $(neutraliser "$1") : $raison"$'\n'
}
# neutraliser <texte> : le texte sur une seule ligne, sans caractère de contrôle (retour chariot, saut de ligne et tabulation remplacés par une espace,
# autres codes 0 à 31 et 127 retirés), comme la règle RG-21 du PRD 004
neutraliser() { printf '%s' "$1" | LC_ALL=C tr '\r\n\t' '   ' | LC_ALL=C tr -d '\000-\037\177'; }
# verifier <description> <code attendu> <sortie attendue (motif grep -E, vide = ignoré)> <commande...>
verifier() {
  local desc="$1" attendu="$2" motif="$3"; shift 3
  local sortie code
  sortie="$("$@" 2>&1)"; code=$?
  if [ "$code" -ne "$attendu" ]; then ko "$desc" "code $code au lieu de $attendu ; sortie : $(printf '%s' "$sortie" | head -5 | tr '\n' '|')"; return; fi
  if [ -n "$motif" ] && ! printf '%s' "$sortie" | grep -Eq "$motif"; then ko "$desc" "motif « $motif » absent ; sortie : $(printf '%s' "$sortie" | head -5 | tr '\n' '|')"; return; fi
  ok "$desc"
}
# verifier_exact <description> <code attendu> <sortie exacte attendue (stdout et stderr mêlés)> <commande...>
verifier_exact() {
  local desc="$1" attendu="$2" texte="$3"; shift 3
  local sortie code
  sortie="$("$@" 2>&1)"; code=$?
  if [ "$code" -ne "$attendu" ] || [ "$sortie" != "$texte" ]; then ko "$desc" "code $code (attendu $attendu) ; sortie : $(printf '%s' "$sortie" | head -5 | tr '\n' '|')"; return; fi
  ok "$desc"
}

# Vérifications de documentation sur ce dépôt (racine de la factory) : elles lisent le dépôt par lire_depot / chercher_depot.
# (Le début de la ligne ci-dessus est un repère lu par r12_suite, PRD 012 : fin de l'en-tête recopié dans la suite factice ; unique, ne pas le changer.)
# Dépôt git : lecture depuis HEAD, pour que la suite ne dépende pas de l'arbre de travail (un agent qui modifie un fichier ou change
# de branche pendant la suite ne la fait plus échouer au hasard). Conséquence voulue : une modification NON COMMITÉE d'un fichier
# n'est pas vue par ces vérifications ; commitez avant de lancer la suite. Hors dépôt git (copie de verify-clean.sh, sans .git) :
# lecture des fichiers de la copie.
depot="$(cd "$factory/.." && pwd)"
depot_git() { # depot_git <racine> : vrai si <racine> est la racine d'un dépôt git qui a un HEAD
  local haut; haut="$(git -C "$1" rev-parse --show-toplevel 2>/dev/null)" || return 1
  [ "$(cd "$haut" && pwd -P)" = "$(cd "$1" && pwd -P)" ] && git -C "$1" rev-parse -q --verify HEAD >/dev/null
}
est_depot_factory() { [ -f "$1/.factory-depot" ]; } # le marqueur est à la racine, hors de factory/ : un projet ne le reçoit jamais
lire_depot() { # lire_depot <racine> <chemin relatif> : contenu du fichier (HEAD ou fichier, voir ci-dessus)
  if depot_git "$1"; then git -C "$1" show "HEAD:$2" 2>/dev/null; else cat "$1/$2" 2>/dev/null; fi
  return 0
}
chercher_depot() { # chercher_depot <racine> [-i] <motif grep -E> [chemins exclus (motifs de chemin)...] : lignes « fichier:ligne:texte »
  local racine="$1" casse="" motif x; shift
  if [ "$1" = "-i" ]; then casse="-i"; shift; fi
  motif="$1"; shift
  if depot_git "$racine"; then
    local specs=(.); for x in "$@"; do specs+=(":!$x"); done
    git -C "$racine" grep -n -I -E $casse -e "$motif" HEAD -- "${specs[@]}" 2>/dev/null
  else
    (cd "$racine" && find . -type f ! -path './.git/*' | sed 's|^\./||' | while IFS= read -r f; do
      for x in "$@"; do case "$f" in $x) continue 2 ;; esac; done
      grep -n -I -E $casse -e "$motif" "$f" 2>/dev/null | awk -v f="$f" '{ print f ":" $0 }'
    done)
  fi
  return 0
}

# Dépôt jetable avec les scripts liés comme dans un vrai projet.
nouveau_projet() {
  local d; d="$(mktemp -d "$racine_tmp/p.XXXXXX")"
  mkdir -p "$d/factory" "$d/scripts" "$d/docs/issues" "$d/src/test"
  cp -R "$factory/scripts" "$d/factory/scripts"; rm -rf "$d/factory/scripts/tests"
  local s; for s in "$d"/factory/scripts/*.sh; do ln -s "../factory/scripts/$(basename "$s")" "$d/scripts/$(basename "$s")"; done
  printf '%s' "$d"
}
issue_id() { # issue_id <projet> <id> <statut> <prd> <criteres> <depend_de>
  printf -- '---\nid: %s\ntitre: T%s\nprd: %s\nstatut: %s\ndepend_de: %s\ncriteres: %s\nbranche:\n---\n' "$2" "$2" "$4" "$3" "$6" "$5" > "$1/docs/issues/$2-x.md"
}

critere_fichier() {
  rm -rf src/test; mkdir -p "$(dirname "src/test/$3")"; cat > "src/test/$3"
  if [ "$2" -eq 0 ]; then verifier "$1" 0 "OK .*1 critère" scripts/criteres-sans-test.sh 001-01
  else verifier "$1" 1 "MANQUE .*1/1 sans test : CA-10" scripts/criteres-sans-test.sh 001-01; fi
}
verdict_cas() {
  local iss="${4:-002-01}"
  rm -rf src/test; mkdir -p "$(dirname "src/test/$3")"; cat > "src/test/$3"
  if [ "$2" -eq 0 ]; then verifier "$1" 0 "^OK " scripts/criteres-sans-test.sh "$iss"
  else verifier "$1" 1 "^MANQUE " scripts/criteres-sans-test.sh "$iss"; fi
}
refuse_f() { # refuse_f <description> <valeur>
  verifier_exact "$1" 64 "$invalide_f" env FACTORY_TESTS_BASH_FONCTIONS="$2" DOSSIER_TESTS=absent scripts/criteres-sans-test.sh 002-01
}
accepte_f() { printf 'cas "ca10_x" 0\n' > src/test/t.sh; verifier "$1" 0 "^OK " env FACTORY_TESTS_BASH_FONCTIONS="$2" scripts/criteres-sans-test.sh 002-01; }
manque_f() { # manque_f <critère lu> : ligne attendue quand seul ce critère est couvert
  local c lus=""
  for c in CA-10 CA-11 CA-12 CA-13 CA-14; do [ "$c" = "$1" ] || lus="$lus $c"; done
  printf 'MANQUE 002-11-x.md: 4/5 sans test :%s' "$lus"
}
colonnes() { awk -v id="$1" 'index($0, "<section id=\"" id "\"") { dedans = 1 } dedans && /<\/section>/ { dedans = 0 } dedans && /<h3/ { gsub(/<[^>]*>/, ""); printf "%s|", $0 }' dashboard.html; }
carte() { grep -F "<strong>$1</strong>" dashboard.html | grep -F 'class="carte'; } # carte <id> : la ligne de la carte
sans_horodatage() { grep -v 'Généré le' "$1"; }
droits() { ls -l "$1" | cut -c1-10; }
gd_() { git -c user.name=t -c user.email=t@t "$@"; }
issue_b() { # issue_b <id> <statut> <branche> [dépendances] : écrit l'issue
  printf -- '---\nid: %s\ntitre: T%s\nbesoin: F-01\nstatut: %s\nbranche: %s\ndepend_de: [%s]\n---\n' "$1" "$1" "$2" "$3" "${4:-}" > "${DOSSIER_B:-docs/issues}/$1-x.md"
}
sur_branche() { # sur_branche <branche> <id> <statut> <branche de l'en-tête> : crée la branche avec ce statut d'issue
  git branch "$1" >/dev/null || return 1
  git worktree add -q "$racine_tmp/wt-$2" "$1" >/dev/null 2>&1
  DOSSIER_B="$racine_tmp/wt-$2/docs/issues" issue_b "$2" "$3" "$4"
  gd_ -C "$racine_tmp/wt-$2" add -A; gd_ -C "$racine_tmp/wt-$2" commit -qm "statut $2"
  git worktree remove --force "$racine_tmp/wt-$2"
}
colonne_de() { awk -v id="<strong>$1</strong>" '/<section id="issues"/ { s = 1 } s && /<h3/ { c = $0; sub(/<\/h3>.*/, "", c); sub(/.*>/, "", c); sub(/ \([0-9]+\)$/, "", c) } s && /class="carte/ && index($0, id) { print c; exit }' "$2"; }
carte_de() { grep -F "<strong>$1</strong>" "$2" | grep -F 'class="carte'; }
sans_controle() { # sans_controle : filtre (entrée standard) qui retire la section « Contrôle des statuts » (PRD 004, 004-05) : les non-régressions comparent la page hors cette section
  awk 'index($0, "<section id=\"controle-statuts\"") { on = 1 } !on { print } on && /<\/section>/ { on = 0 }'
}
date_t() { date -r "$1" +%Y%m%d%H%M.%S 2>/dev/null || date -d "@$1" +%Y%m%d%H%M.%S; } # date_t <epoch> : format de touch -t (BSD puis GNU)
bandeau() { awk '/<section id="agents-actifs">/ { s = 1 } s { print } s && /<\/section>/ { exit }' "${1:-dashboard.html}"; }
issue_s() { printf -- '---\nid: %s\ntitre: T%s\nbesoin: F-01\nstatut: %s\nbranche: %s\ndepend_de: []\n---\n' "$1" "$1" "$2" "$3" > "docs/issues/$1-x.md"; }
carte_s() { grep -F "<strong>$1</strong>" dashboard.html | grep -F 'class="carte'; }
issue_a() { printf -- '---\nid: %s\ntitre: T%s\nbesoin: F-01\nstatut: En cours\nbranche: %s\ndepend_de: []\n---\n\n## Objectif\nObjectif non vide : la branche lue ne doit pas absorber le descriptif.\n' "$1" "$1" "$2" > "docs/issues/$1-x.md"; }
autres() { awk '/<section id="autres-travaux">/ { s = 1 } s { print } s && /<\/section>/ { exit }' "$1"; }
json_debut() { # json_debut <agent_id (JSON brut)> <type (JSON brut)> [transcript] : entrée de SubagentStart
  printf '{"session_id":"s1","transcript_path":"%s","cwd":"/x","agent_id":"%s","agent_type":"%s","hook_event_name":"SubagentStart"}' "${3:-$trans}" "$1" "$2"
}
hook_muet() { # hook_muet <description> <entrée> <arguments...> : code 0 et aucune sortie
  local desc="$1" entree="$2" sortie code; shift 2
  sortie="$(printf '%s' "$entree" | "$@" 2>&1)"; code=$?
  [ "$code" -eq 0 ] && [ -z "$sortie" ] && ok "$desc" || ko "$desc" "code $code ; sortie : $sortie"
}
lignes_h() { [ -f "$journal_h" ] && wc -l < "$journal_h" | tr -d ' ' || echo 0; }
attendre_ligne() { # attendre_ligne <motif awk> : vrai dès qu'une ligne du journal y répond (5 s au plus)
  local n=0
  while [ "$n" -lt 50 ]; do awk -F'\t' "$1 { t = 1 } END { exit !t }" "$journal_h" 2>/dev/null && return 0; sleep 0.1; n=$((n + 1)); done
  return 1
}
fin_projet() { # dépôt git propre ; .factory-verify = <commande> ; un test ca10 dans src/test
  printf '%s\n' "$1" > .factory-verify; printf 'void ca10_x() {}\n' > src/test/A.java
  git add -A >/dev/null; git -c user.name=t -c user.email=t@t commit -qm "etat $RANDOM" --allow-empty
}
maven() { printf "echo '[INFO] Tests run: %s, Failures: 0, Errors: 0, Skipped: %s'" "$1" "$2"; }
commit_tout() { git add -A >/dev/null; git -c user.name=t -c user.email=t@t commit -qm "etat $RANDOM" --allow-empty; }
gc() { git -c user.name=t -c user.email=t@t "$@"; }
grosse() { # grosse <n> : l'issue 001-01 porte CA-1..n, l'issue 001-02 le reste
  local i liste1="" liste2=""
  for i in 1 2 3 4 5 6 7 8 9 10 11 12; do if [ "$i" -le "$1" ]; then liste1="$liste1, CA-$i"; else liste2="$liste2, CA-$i"; fi; done
  issue_id "$p" 001-01 "À faire" docs/prd/001-m.md "[${liste1#, }]" "[]"
  issue_id "$p" 001-02 "À faire" docs/prd/001-m.md "[${liste2#, }]" "[]"
}
justifie() { sed -i.bak "2a\\
criteres_justification: $1
" docs/issues/001-01-x.md; rm -f docs/issues/*.bak; }
r12_suite() { # r12_suite [source, défaut run.sh] : lit les cas sur l'entrée standard, lance la suite factice ; sortie et code de la suite
  local source="${1:-$ici/run.sh}" debut='# Vérifications de documentation sur ce dépôt' fin='# Fin de la suite :' repere n d
  for repere in "$debut" "$fin"; do
    n="$(grep -c "^$repere" "$source")"
    [ "$n" -eq 1 ] || { echo "r12_suite : repère « $repere » présent $n fois (attendu 1), suite factice non lancée"; return 1; }
  done
  d="$(mktemp -d "$racine_tmp/r12.XXXXXX")"; mkdir -p "$d/factory/scripts/tests"
  { sed -n "1,/^$debut/p" "$source" | sed '$d'; cat; sed -n "/^$fin/,\$p" "$source"; } > "$d/factory/scripts/tests/run.sh"
  (cd "$d" && perl -e 'alarm 60; exec @ARGV' env -u FACTORY_TESTS_EN_COURS bash factory/scripts/tests/run.sh)
}
r12_garde() { # r12_garde <fichier> : r12_suite sur une source fabriquée (lignes passées sur l'entrée standard), sans aucun cas
  local f="$racine_tmp/r12_garde.$1"; cat > "$f"; r12_suite "$f" < /dev/null
}
r12_garde_debut_absent() { printf '%s\n' 'echo lancé' '# Fin de la suite : x' 'echo fin' | r12_garde debut_absent; }
r12_garde_fin_double() { printf '%s\n' 'echo lancé' '# Vérifications de documentation sur ce dépôt' '# Fin de la suite : x' 'echo fin' '# Fin de la suite : y' | r12_garde fin_double; }
r12_recapitulatif() { sed -n '/^Récapitulatif des échecs (/,$p' | sed '$d'; } # r12_recapitulatif : lignes du récapitulatif (filtre), sans la ligne de résumé
r12_ca01() {
  r12_suite <<'EOF'
verifier "a_ok" 0 "" true
verifier "echec_avec_raison" 0 "" sh -c 'echo boum; exit 1'
ko "echec_sans_raison"
EOF
}
r12_ca02() {
  r12_suite <<'EOF'
verifier "a_ok" 0 "" true
ok "b_ok"
EOF
}
r12_ca03() {
  r12_suite <<'EOF'
verifier "double" 0 "" sh -c 'echo un; exit 2'
verifier "a_ok" 0 "" true
verifier "double" 0 "^attendu$" echo autre
ko "direct"
EOF
}
r12_ca03_fin() { r12_ca03 | tail -n 5; } # code de la suite (pipefail)
r12_cs01() { # nom et raison avec ESC[31m, retour chariot, saut de ligne, tabulation, BEL et DEL, par ko direct et par verifier
  r12_suite <<'EOF'
ko $'n\e[31mo\rm\n1\t2\a3\1774' $'r\e[0m\ra\nb\tc\ad\177e'
verifier $'v\e[31m\a' 1 "" printf $'s\e[31m\r\ty\a\177\nz'
ko "blanche" $' \t\r\n \a\t '
ko "bel" $'\a\a'
EOF
}
r12_cs01_recapitulatif() { r12_cs01 | r12_recapitulatif; } # code de la suite (pipefail)
d5_liens() { local f cible manque=""; for f in factory/scripts/statuts.sh factory/scripts/lib-*.sh; do cible="scripts/$(basename "$f")"; { [ -L "$cible" ] && [ "$(readlink "$cible")" = "../$f" ] && [ -f "$cible" ]; } || manque="$manque $cible"; done; [ -x scripts/statuts.sh ] || manque="$manque (scripts/statuts.sh non exécutable)"; [ -z "$manque" ] || { echo "liens manquants :$manque"; return 1; }; }
depot_sync() { # depot_sync <nom> : copie de la factory dans un dépôt vide
  local d="$p/$1"; mkdir "$d"; cp -R "$factory" "$d/factory"; rm -rf "$d/factory/scripts/tests"; git -C "$d" init -q .; printf '%s' "$d"
}
instantane() { (cd "$1" && find .claude .agents -type l -exec sh -c 'printf "L %s -> %s\n" "$1" "$(readlink "$1")"' _ {} \; 2>/dev/null; find .claude/agents -type f -exec sh -c 'echo "F $1"; cat "$1"' _ {} \; 2>/dev/null | cat) | sort; }
entete_agent() { sed -n '/^---$/,/^---$/p' ".claude/agents/$1.md"; }
a_champ() { entete_agent "$1" | grep -qx "$2"; }
json_valide() { # json_valide <fichier> : 0 valide, 1 invalide, 2 aucun validateur (python3 ou jq)
  if command -v python3 >/dev/null 2>&1; then python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$1" 2>/dev/null
  elif command -v jq >/dev/null 2>&1; then jq empty "$1" >/dev/null 2>&1
  else return 2; fi
}
verifier_json() { # verifier_json <description> <fichier>
  json_valide "$2"; case $? in 0) ok "$1" ;; 2) echo "  saute $1 (ni python3 ni jq : validation du JSON impossible)" ;; *) ko "$1" "$(cat "$2")" ;; esac
}
mode_de() { stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1" 2>/dev/null; }
restes_anciens_noms() { chercher_depot "$1" "$anciens" factory/CHANGELOG.md factory/init-projet.sh factory/scripts/tests/run.sh; }
mots_sujet() { awk '/^Subject:/ { sub(/^Subject: /, ""); print; s = 1; next } s && /^ / { sub(/^ /, ""); print; next } { s = 0 }' outils/message.txt; }
lignes_entete() { awk -v n="$1" 'index($0, n ": ") == 1 { print; s = 1; next } s && /^ / { print; next } { s = 0 }' outils/message.txt; } # lignes brutes (pliage compris)
plus_longue() { lignes_entete "$1" | awk '{ if (length($0) > m) m = length($0) } END { print m + 0 }'; }
decoder_mot() { local b="${1#=?UTF-8?B?}"; printf '%s' "${b%?=}" | base64 --decode; }
echo "dashboard.sh : dépendances entre besoins sur la carte, documentation, version et non-régression (PRD 011, issue 011-03)"
dd_page() { scripts/dashboard.sh --sortie "$racine_tmp/dd.html" > "$racine_tmp/dd.out" 2> "$racine_tmp/dd.err"; dd_code=$?; } # dd_page : dashboard du projet courant ; code dans $dd_code
dd_carte() { awk -v id="<strong>$1</strong>" '/<section id="besoins"/ { s = 1 } s && /<\/section>/ { exit } s && /class="carte/ && index($0, id) { print; exit }' "${2:-$racine_tmp/dd.html}"; } # dd_carte <id> [page] : la ligne de la carte du besoin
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

# ca17 : la description est « Décisions », jamais « Dépend de » ; colonnes lues par leur nom
st_depot
printf '%s\n' '| F-01 | B | P1 | À faire | | F-02 |' '| F-02 | B | P1 | À faire | | - |' | dp_backlog '| ID | Besoin | Priorité | Statut | PRD | Dépend de |'
dd_page
verifier "ca17_jamais_depend_de : sans colonne « Décisions », la colonne « Dépend de » (dernière) n'est pas la description : aucune description, la ligne « dépend de » seule" 0 "" test "$dd_code|$(dd_carte F-01 | grep -c 'detail desc')|$(dd_carte F-02 | grep -c 'detail desc')|$(dd_liens F-01)" = "0|0|0|dépend de F-02 (À faire)"
dd_permuter() { # dd_permuter : réécrit les lignes des tableaux de « ## Besoins fonctionnels » de backlog.md, cellules dans l'ordre inverse (même contenu, autres positions)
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
dd_base="368a460"
if depot_git "$depot" && git -C "$depot" cat-file -e "$dd_base^{commit}" 2>/dev/null; then
  dd_avant="$racine_tmp/dd-avant"; rm -rf "$dd_avant"; mkdir -p "$dd_avant"; cp -R "$p/." "$dd_avant/"
  rm -rf "$dd_avant/factory/scripts"; mkdir -p "$dd_avant/factory/scripts"
  git -C "$depot" archive "$dd_base" factory/scripts | tar -x -C "$dd_avant" && rm -rf "$dd_avant/factory/scripts/tests"
  (cd "$dd_avant" && lire_depot "$depot" backlog.md > backlog.md && scripts/dashboard.sh --sortie "$racine_tmp/dd.avant.html" > /dev/null 2>&1); dd_c3=$?
  dd_sans_liens() { dd_sans_date "$1" | sans_controle | sed 's|<span class="detail">dépend de [^<]*</span>||g'; }
  verifier "ca17_avant_la_livraison : page d'avant 011-03 et page d'aujourd'hui identiques sur le backlog réel, hors lignes « dépend de », date et section de contrôle (code $dd_c3)" 0 "" test "$dd_c3|$(diff <(dd_sans_liens "$racine_tmp/dd.avant.html") <(dd_sans_liens "$racine_tmp/dd.reel.html") | head -c 400)" = "0|"
else
  ok "ca17_avant_la_livraison : historique Git absent (copie propre) : comparaison avec la version d'avant non faite"
fi

# ca18 : E15 et A18 dans la section de contrôle, code 0, un cycle ne fait pas boucler, 64 lignes « dépend de » au plus
bs_depot
dd_65="$(seq -f 'X-%02g' 1 65 | paste -sd, - | sed 's/,/, /g')"
{ a18_ligne F-01 "En cours" 'F-02, F-99'; a18_ligne F-02 "À faire" '-'; a18_ligne F-03 "À faire" 'F-04'; a18_ligne F-04 "À faire" 'F-03'; a18_ligne F-05 "À faire" "$dd_65"; } | dp_backlog
bs_issue 011-71 "En cours" F-01 feat/b
perl -e 'alarm 60; exec @ARGV' scripts/dashboard.sh --sortie "$racine_tmp/dd.html" > "$racine_tmp/dd.out" 2> "$racine_tmp/dd.err"; dd_code=$?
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
for dd_m in 'Dépend de' 'E15' 'A18' 'E01 à E15' 'A01 à A18'; do
  verifier "ca19_en-tête de statuts.sh : « $dd_m »" 0 "" contient "$dd_st" "$dd_m"
done
for dd_m in 'dépend de <id> (<statut>)' 'lues par leur nom' 'jamais la colonne « Dépend de »' 'E15' 'A18' 'inconnu'; do
  verifier "ca19_en-tête de dashboard.sh : « $dd_m »" 0 "" contient "$dd_db" "$dd_m"
done
for dd_f in AGENTS.md factory/templates/AGENTS.md; do
  verifier "ca19_plages : $dd_f, commande scripts/statuts.sh : « erreurs E01 à E15, avis A01 à A18 »" 0 "" contient "$(lire_depot "$depot" "$dd_f" | grep -F -e '- `scripts/statuts.sh')" "(erreurs E01 à E15, avis A01 à A18)"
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
for dd_m in 'Dépend de' 'E15' 'A18' 'dépend de <id> (<statut>)' 'lues par leur nom' 'scripts/dashboard.sh' 'fin-issue.sh' 'Migration : remplacer `factory/`' 'aucune migration de données'; do
  verifier "ca20_changelog : entrée 1.27.0 : « $dd_m »" 0 "" contient "$dd_entree" "$dd_m"
done
for dd_m in 'remplacez `factory/`' 'aucune migration de données' 'E15' 'A18' 'dépend de <id> (<statut>)' 'pas encore contrôlée'; do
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
dd_suite() { awk '/^echo "statuts.sh : colonne « Dépend de » et erreur E15/ { p = 1 } /^# PRD 006, issue 006-04/ { p = 0 } /^echo "statuts.sh : avis A18, besoin démarré/ { p = 1 } /^echo$/ { p = 0 } p' "$ici/run.sh"; }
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
dd_projet() { # dd_projet <absente|tirets|non-terminees> : dépôt jetable à trois besoins et cinq issues (dépendances d'issues, une issue Fait, une En cours)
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
# Fin de la suite : récapitulatif des échecs (s'il y en a) juste avant la ligne de résumé, que lisent verify-clean.sh et fin-issue.sh (PRD 012).
# (Le début de la ligne ci-dessus est un repère lu par r12_suite : d'ici à la fin, recopié dans la suite factice ; unique, ne pas le changer.)
echo
[ "$echecs" -eq 0 ] || printf 'Récapitulatif des échecs (%s) :\n%s' "$echecs" "$recapitulatif"
if [ "$echecs" -eq 0 ]; then echo "TESTS OK : $total vérifications"; else echo "TESTS EN ECHEC : $echecs sur $total"; fi
[ "$echecs" -eq 0 ]
