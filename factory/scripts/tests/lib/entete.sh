# En-tête commun de la suite (PRD 022, RG-02) : chargé par run.sh et par chaque fichier de tests, jamais lancé seul ; isolement, dossier temporaire,
# garde-fous du PRD 014, compteurs, verifier, options et sections du PRD 013. Aucune vérification.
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
# Variables qui désignent un dépôt (GIT_DIR, GIT_WORK_TREE, GIT_INDEX_FILE…) : héritées, elles feraient écrire git ailleurs. Git ne remonte pas au-dessus
# du dossier temporaire (le plafond est son parent : un TMPDIR placé dans un dépôt ne fait pas commiter dans ce dépôt) (PRD 014).
garde_variables_git="$(git rev-parse --local-env-vars)"; unset $garde_variables_git; export GIT_CEILING_DIRECTORIES="$(cd "$racine_tmp/.." && pwd -P)"
# Garde-fou d'écriture (PRD 014) : une fonction d'aide qui crée un dépôt de test, écrit backlog.md, docs/issues/ ou docs/reviews/, ou commite, commence par
# « garde_ecriture <son nom> [dossier visé...] || return $? » (une enveloppe de git : « garde_git <son nom> "$@" || return $? »). Si le dossier courant ou un
# dossier visé n'est pas sous le dossier temporaire : rien écrit, ligne fixe sur la sortie d'erreur, code 2 (exit : le shell appelant s'arrête). Dans un extrait
# sans cet en-tête, le garde-fou est introuvable (127) et « || return $? » fait rendre la fonction sans rien écrire (fermé par défaut, bash 3.2 compris).
garde_lancement="$(pwd -P)" garde_depot="$(cd "$factory/.." && pwd -P)" garde_chemin="" # dossier de lancement et dépôt de la factory, jamais sous le dossier temporaire
garde_physique() { # garde_physique <dossier> : dans garde_chemin, le chemin physique (liens et .. résolus) du dossier ou, s'il n'existe pas, de son plus proche ancêtre ; faux si impossible
  local d="$1" retour="$PWD" ancien="${OLDPWD:-}" # cd dans ce shell plutôt qu'un sous-shell (coût) : dossier courant et OLDPWD rétablis
  [ -n "$d" ] || return 1
  while [ ! -d "$d" ]; do
    case "$d" in .|/|..|*/..) return 1 ;; */*) d="${d%/*}"; d="${d:-/}" ;; *) d=. ;; esac # chaque tour raccourcit d ; . ou / illisible, .. sous un absent : refusé
  done
  CDPATH= cd -P -- "$d" 2>/dev/null || return 1
  garde_chemin="$PWD"
  CDPATH= cd -- "$retour" 2>/dev/null || return 1
  OLDPWD="$ancien"
}
garde_sous() { case "$1/" in "$2"/*) return 0 ;; esac; return 1; } # garde_sous <chemin> <dossier> (physiques) : égal au dossier ou dessous, composant par composant
garde_ecriture() { # garde_ecriture <fonction> [dossier visé...] : rend 0 si le dossier courant et chaque dossier visé sont sous le dossier temporaire, sinon refus
  local nom="$1" racine cible; shift
  garde_racine && racine="$garde_chemin" || garde_refus "$nom"
  for cible in . "$@"; do garde_physique "$cible" && garde_sous "$garde_chemin" "$racine" || garde_refus "$nom"; done
}
garde_racine() { # garde_racine : dans garde_chemin, le chemin physique du dossier temporaire s'il est reconnu (RG-02 du PRD 014) ; faux sinon
  [ -d "${racine_tmp:-}" ] && garde_physique "$racine_tmp" || return 1 # variable absente ou vide, dossier inexistant
  case "${garde_chemin##*/}" in factory-tests.?*) ;; *) return 1 ;; esac # nom de mktemp ; « / » n'a pas de nom et tombe ici
  [ -n "${garde_lancement:-}" ] && [ -n "${garde_depot:-}" ] && ! garde_sous "$garde_lancement" "$garde_chemin" && ! garde_sous "$garde_depot" "$garde_chemin"
}
garde_refus() { printf 'GARDE-FOU : écriture refusée hors du dossier temporaire de la suite (%s)\n' "$1" >&2; exit 2; }
garde_git() { # garde_git <fonction> [arguments de git...] : garde_ecriture sur les dossiers que git va lire ou modifier (-C cumulés, --git-dir, --work-tree, GIT_DIR,
  # GIT_WORK_TREE), puis sur le dépôt qu'il trouvera (un fichier .git peut désigner un dépôt ailleurs). Une fonction qui lance git elle-même : « garde_git <son nom> ».
  local nom="$1" base="" depot="${GIT_DIR:-.}" arbre="${GIT_WORK_TREE:-.}" options=() explicite="" racine vises chemin v vu; shift
  for v in ${garde_variables_git:-GIT_DIR}; do [ -z "${!v+x}" ] || explicite=1; done # une variable de dépôt définie (GIT_COMMON_DIR…) : voie lente
  while [ "$#" -gt 0 ]; do # options globales seulement, avant la sous-commande (« commit -C <commit> » n'est pas un dossier)
    case "$1" in
      -C) [ "$#" -ge 2 ] || break; case "$2" in /*) base="$2" ;; ?*) base="${base:-.}/$2" ;; esac; options+=("$1" "$2"); shift 2 ;;
      -c|--namespace) [ "$#" -ge 2 ] || break; options+=("$1" "$2"); shift 2 ;;
      --git-dir=*) depot="${1#*=}"; explicite=1; options+=("$1"); shift ;;
      --work-tree=*) arbre="${1#*=}"; explicite=1; options+=("$1"); shift ;;
      --git-dir|--work-tree) [ "$#" -ge 2 ] || break; if [ "$1" = --git-dir ]; then depot="$2"; else arbre="$2"; fi; explicite=1; options+=("$1" "$2"); shift 2 ;;
      --bare) explicite=1; options+=("$1"); shift ;;
      --namespace=*|-P|--no-pager|-p|--paginate|--no-replace-objects|--literal-pathspecs|--glob-pathspecs|--noglob-pathspecs|--icase-pathspecs|--no-optional-locks)
        options+=("$1"); shift ;;
      -*) garde_refus "$nom" ;; # autre option globale (une valeur à part pourrait masquer un -C) : fermé par défaut
      *) break ;;
    esac
  done
  case "$depot" in /*) ;; *) depot="${base:-.}/$depot" ;; esac # relatifs à -C, comme pour git
  case "$arbre" in /*) ;; *) arbre="${base:-.}/$arbre" ;; esac
  garde_ecriture "$nom" "${base:-.}" "$depot" "$arbre" || return $?
  garde_racine && racine="$garde_chemin" || garde_refus "$nom"
  # Voie rapide (sans processus) : sans dépôt désigné, git remonte de ${base:-.} jusqu'au dossier temporaire compris (le plafond est son parent), et passe
  # un .git vide ou invalide. Elle n'est prise que si, sur tout ce chemin, le seul dossier marqué (.git, HEAD ou commondir) est un dossier .git ordinaire
  # (ni lien ni commondir), ou s'il n'y en a aucun (hors dépôt : git échouera comme avant). Sinon (fichier .git, dossier d'administration, autre .git
  # au-dessus d'un .git qui pourrait être invalide), voie lente.
  if [ -z "$explicite" ] && [ "${GIT_CEILING_DIRECTORIES:-}" = "${racine%/*}" ] && garde_physique "${base:-.}"; then
    chemin="$garde_chemin"; vu=""
    while :; do
      if [ -e "$chemin/.git" ] || [ -L "$chemin/.git" ] || [ -e "$chemin/HEAD" ] || [ -e "$chemin/commondir" ]; then
        [ -z "$vu" ] && [ ! -e "$chemin/HEAD" ] && [ ! -e "$chemin/commondir" ] && [ -d "$chemin/.git" ] && [ ! -L "$chemin/.git" ] && [ ! -e "$chemin/.git/commondir" ] || break
        vu=1
      fi
      [ "$chemin" != "$racine" ] || return 0
      chemin="${chemin%/*}"
    done
  fi
  # Sinon (fichier .git, lien, worktree, dépôt désigné), git dit où il écrira, avec les mêmes options : ses dossiers sous le dossier temporaire, ou hors dépôt.
  vises="$(git ${options[@]+"${options[@]}"} rev-parse --path-format=absolute --absolute-git-dir --git-common-dir 2>/dev/null)" || return 0
  for chemin in "${vises%%$'\n'*}" "${vises#*$'\n'}"; do garde_physique "$chemin" && garde_sous "$garde_chemin" "$racine" || garde_refus "$nom"; done
}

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
# Arrêt sur commande introuvable (RG-06 du PRD 014). bash 3.2 n'a pas de gestionnaire de commande introuvable : le piège ERR reçoit le code 127 de la commande
# du shell principal et arrête la suite (code 2 ; le piège EXIT supprime le dossier temporaire). Sans set -E, ce piège ne s'applique ni dans une condition
# (if, while, &&, ||, !), ni dans le corps d'une fonction, d'une substitution ou d'un sous-shell : la commande testée par verifier, verifier_exact ou verdict_cas
# garde son code (RG-07). Une fonction ou une affectation p="$(x)" qui rend 127 au shell principal l'arrête ; un sous-shell ( x ) aussi en bash 4 et plus,
# pas en bash 3.2, dont le piège ERR ignore les sous-shells.
garde_script="$ici/${0##*/}" # ce script, chemin absolu : garde_introuvable y relit la ligne d'un pipeline
garde_nom_commande() { # garde_nom_commande <texte de commande> : le nom de la commande lancée, sans parenthèse, affectation en tête, « $( », chemin, guillemet, argument ni caractère de contrôle
  local t="$1" affectation='^[A-Za-z_][A-Za-z0-9_]*='
  while :; do # chaque tour retire au moins un caractère : « $( », « "$( » ou une affectation NOM=valeur
    t="${t#"${t%%[![:space:](]*}"}"
    case "$t" in
      \"\$\(*) t="${t#???}" ;;
      \$\(*) t="${t#??}" ;;
      *) [[ $t =~ $affectation ]] || break
         t="${t#*=}"
         case "$t" in \"\$\(*|\$\(*) continue ;; \"*) t="${t#\"}"; t="${t#*\"}" ;; \'*) t="${t#\'}"; t="${t#*\'}" ;; esac
         t="${t#"${t%%[[:space:]]*}"}" ;;
    esac
  done
  case "$t" in \"*) t="${t#\"}"; t="${t%%\"*}" ;; \'*) t="${t#\'}"; t="${t%%\'*}" ;; *) t="${t%%[[:space:]\)\;\|\&\<\>]*}" ;; esac # premier mot, tel qu'écrit
  neutraliser "${t##*/}" | LC_ALL=C tr -d "\"'"
}
garde_introuvable() { # garde_introuvable <code> <ligne> <commande> <codes du pipeline> : sur 127, ligne fixe avec le nom de la commande (garde_nom_commande), exit 2
  [ "$1" -eq 127 ] || return 0
  local commande="$3" codes=(${4:-127}) i=0 parties
  if [ "${codes[${#codes[@]}-1]}" != 127 ]; then # pipeline dont la dernière commande n'est pas l'introuvable : <commande> est cette dernière, on lit sa partie sur la ligne
    while [ "${codes[i]}" != 127 ]; do i=$((i + 1)); done
    IFS='|' read -r -a parties <<<"$(sed -n "${2}p" "$garde_script" 2>/dev/null)"
    [ "${#parties[@]}" -ne "${#codes[@]}" ] || commande="${parties[i]}" # à défaut (ligne coupée autrement, « || »), la dernière commande du pipeline
  fi
  printf 'GARDE-FOU : commande introuvable (%s, ligne %s) : arrêt de la suite\n' "$(garde_nom_commande "$commande")" "$2" >&2; exit 2
}
trap 'garde_introuvable "$?" "$LINENO" "$BASH_COMMAND" "${PIPESTATUS[*]}"' ERR
# verifier <description> <code attendu> <sortie attendue (motif grep -E, vide = ignoré)> <commande...>
verifier() {
  local desc="$1" attendu="$2" motif="$3"; shift 3
  local sortie code
  sortie="$("$@" 2>&1)"; code=$?
  if [ "$code" -ne "$attendu" ]; then ko "$desc" "code $code au lieu de $attendu ; sortie : $(printf '%s' "$sortie" | head -5 | tr '\n' '|')"; return; fi
  if [ -n "$motif" ] && ! printf '%s' "$sortie" | grep_entier -E "$motif"; then ko "$desc" "motif « $motif » absent ; sortie : $(printf '%s' "$sortie" | head -5 | tr '\n' '|')"; return; fi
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
# grep_entier [options de grep] <motif> : grep sur l'entrée standard, qu'il lit en entier avant de chercher.
# Un « grep -q » qui sort dès la première correspondance ferme le tube ; sous Linux (SIGPIPE ignoré, GNU sed), le sed qui l'alimente
# échoue alors en écrivant (code 4, « couldn't flush stdout: Broken pipe ») et, avec pipefail, la vérification rend un faux verdict.
# La sentinelle « x » garde les sauts de ligne finaux (une substitution de commande les retire) ; entrée vide : aucun motif ne correspond.
grep_entier() { local t; t="$(cat; printf x)"; t="${t%x}"; [ -n "$t" ] && grep -q "$@" <<<"$t"; }

# Sections (PRD 013, RG-01 à RG-05, D-91). Une section s'ouvre par une ligne « if section "<titre>" [fichiers couverts...]; then » écrite en début de ligne
# (la liste peut se poursuivre sur les lignes suivantes, chacune finie par « \ ») et se ferme par « fi » avant la section suivante. Le titre est unique,
# sans « " », « $ », « ` », « \ » ni « | » ; un fichier couvert est un chemin du dépôt ou un motif (« * » : toute suite de caractères, « / » compris, donc tous les sous-dossiers ;
# « ? » : un caractère), entre apostrophes s'il contient un motif.
# Avant la première section et à partir de « # Fin de la suite : », la partie commune : aucune vérification. Sans option, toutes les sections tournent,
# sortie inchangée. --section <texte> (répétable) : les sections dont le titre contient ce texte (comparé littéralement) ; --touchees <base> : les sections
# touchées depuis <base> (fichiers modifiés et lignes de run.sh, RG-04) ; --lister-sections : une ligne « <n> | <titre> | <fichiers> » par section, rien lancé.
# Une exécution partielle écrit d'abord « Sélection : … », et en dernière ligne « TESTS PARTIELS … », que verify-clean.sh et fin-issue.sh ne reconnaissent pas.
# Index des sections (RG-35, D-104) : les chemins du dépôt cités dans le texte d'une section (mots qui commencent par docs/, factory/ ou scripts/, et
# AGENTS.md, CLAUDE.md, backlog.md) sont couverts par ses déclarations ; un cas de la suite le contrôle. Une ligne qui ne cite un chemin que comme texte
# attendu finit par « # hors-index : <raison> » (raison non vide) et n'est pas relevée ; la liste de ces lignes est dans docs/issues/013-01-sections-suite.md.
# Limite : un chemin construit par une variable (mot suivi de « $ » ou d'une apostrophe inverse) n'est pas relevé ; la section le couvre par un motif.
# Fichiers « hors suite » (RG-01), lus par aucune section sauf ceux qu'une section déclare (des PRD, issues ou revues lus comme données) : une modification
# de ces seuls fichiers ne lance aucune section.
sections_hors_suite=('docs/prd/*' 'docs/issues/*' 'docs/reviews/*' 'docs/maquettes/*' .factory-version)
sections_programme='
function motif_re(g,   r, i, c) { r = "^"; for (i = 1; i <= length(g); i++) { c = substr(g, i, 1); r = r (c == "*" ? ".*" : c == "?" ? "." : c == "." ? "[.]" : c) }; return r "$" }
function couvre(liste, chemin,   d, nd, k) {
  nd = split(liste, d, " ")
  for (k = 1; k <= nd; k++) {
    if (chemin ~ motif_re(d[k])) return 1
    if (substr(chemin, length(chemin)) == "/" && index(d[k], chemin) == 1) return 1 # dossier cité : une déclaration désigne un fichier ou un motif dessous
  }
  return 0
}
function erreur(n, texte) { print "ERREUR ligne " n " : " texte; exit 3 }
function cites(l,   reste, m, mot, suivant, avant, liste) { # chemins cités dans le texte l, séparés par des espaces (RG-35)
  liste = ""; reste = l
  while (match(reste, /[A-Za-z0-9._\/-]+/)) {
    mot = substr(reste, RSTART, RLENGTH); suivant = substr(reste, RSTART + RLENGTH, 1); avant = RSTART > 1 ? substr(reste, RSTART - 1, 1) : ""
    reste = substr(reste, RSTART + RLENGTH)
    if (suivant == "$" || suivant == "`" || avant == "$" || index(mot, "/..")) continue # chemin construit (variable avant ou après) ou qui remonte : non relevé
    sub(/[.]$/, "", mot)
    if (mot !~ /^(docs|factory|scripts)\// && mot != "AGENTS.md" && mot != "CLAUDE.md" && mot != "backlog.md") continue
    if (mot == "factory/scripts/tests/run.sh") continue
    if (index(" " liste " ", " " mot " ") == 0) liste = liste (liste == "" ? "" : " ") mot
  }
  return liste
}
NR == FNR { ligne[FNR] = $0; nl = FNR; next }
{ entree[++ne] = $0 }
END {
  apostrophe = sprintf("%c", 39); ns = 0; fin = nl + 1
  ouvre = "if section \""; ferme = "; then" # une ligne de section : ouvre, titre, guillemet, fichiers couverts, ferme
  for (i = 1; i <= nl; i++) {
    l = ligne[i]
    if (index(l, "# Fin de la suite :") == 1) { fin = i; break }
    if (index(l, ouvre) != 1) continue
    debut = i; texte = l
    while (texte ~ /\\$/ && i < nl) texte = substr(texte, 1, length(texte) - 1) " " ligne[++i]
    if (substr(texte, length(texte) - length(ferme) + 1) != ferme) erreur(debut, "section sans « ; then »")
    texte = substr(texte, length(ouvre) + 1, length(texte) - length(ouvre) - length(ferme)); p = index(texte, "\"") # entre ouvre et ferme
    titre = substr(texte, 1, p - 1); reste = substr(texte, p + 1)
    if (p < 2 || titre ~ /[$`\\|]/) erreur(debut, "titre de section illisible")
    if (reste != "" && reste !~ /^[ \t]/) erreur(debut, "titre de section illisible")
    if (titre in vu) erreur(debut, "titre de section en double")
    vu[titre] = 1; gsub(apostrophe, "", reste); nm = split(reste, mots, /[ \t]+/); decl = ""
    for (j = 1; j <= nm; j++) {
      if (mots[j] == "") continue
      if (mots[j] !~ /^[A-Za-z0-9._\/*?-]+$/) erreur(debut, "fichier couvert illisible")
      decl = decl (decl == "" ? "" : " ") mots[j]
    }
    ns++; s_debut[ns] = debut; s_titre[ns] = titre; s_decl[ns] = decl
  }
  for (k = 1; k < ns; k++) s_fin[k] = s_debut[k + 1] - 1
  s_fin[ns] = fin - 1; commun = ns ? s_debut[1] - 1 : fin - 1
  if (mode == "lister") for (k = 1; k <= ns; k++) print k " | " s_titre[k] " | " s_decl[k]
  if (mode == "index") { print ns; for (k = 1; k <= ns; k++) print s_titre[k] }
  if (mode == "touchees") {
    tout = ""; commune = 0
    for (e = 1; e <= ne; e++) {
      v = substr(entree[e], 3)
      if (substr(entree[e], 1, 1) == "L") {
        v += 0; if (v <= commun || v >= fin) { commune = 1; continue }
        for (k = 1; k <= ns; k++) if (v >= s_debut[k] && v <= s_fin[k]) touchee[k] = 1
        continue
      }
      trouve = 0
      for (k = 1; k <= ns; k++) if (couvre(s_decl[k], v)) { touchee[k] = 1; trouve = 1 }
      if (!trouve && !couvre(hors, v) && tout == "") tout = v " n" apostrophe "est couvert par aucune section"
    }
    if (tout == "" && commune) tout = "partie commune de run.sh modifiée"
    if (tout != "") { print "TOUT " tout; exit }
    liste = ""; for (k = 1; k <= ns; k++) if (k in touchee) liste = liste " " k
    print "SEL" liste
  }
  if (mode == "non_couverts" || mode == "non_couverts_nommes") for (e = 1; e <= ne; e++) { # nommes : seule compte une déclaration sans motif
    trouve = 0; for (k = 1; k <= ns; k++) if (mode == "non_couverts" ? couvre(s_decl[k], entree[e]) : index(" " s_decl[k] " ", " " entree[e] " ")) trouve = 1
    if (!trouve) print entree[e]
  }
  if (mode == "citations" || mode == "annotees") for (k = 1; k <= ns; k++) for (i = s_debut[k]; i <= s_fin[k]; i++) {
    l = ligne[i]; annotee = (l ~ /(^|[ \t])# hors-index : .*[^ \t]$/)
    if (mode == "annotees") { if (annotee) { sub(/(^|[ \t])# hors-index : .*$/, "", l); print s_titre[k] " : " cites(l) }; continue }
    if (annotee) continue
    nc = split(cites(l), c, " ")
    for (j = 1; j <= nc; j++) if (!couvre(s_decl[k], c[j])) print "Index des sections : " s_titre[k] " cite " c[j] " sans le couvrir (ligne " i ")"
  }
}'
suite_charges() { # suite_charges <run.sh> : les fichiers qu'il charge (PRD 022), relatifs au dossier des tests : bibliothèque (lignes finies par
  # « # chargement : lib/<nom>.sh »), puis liste de chargement (de « suite_fichiers=( » à « ) », un nom par ligne) ; un par ligne, seuls les noms permis
  LC_ALL=C awk '/^suite_fichiers=\(/ { bloc = 1; next } bloc && /^\)/ { bloc = 0; next } bloc { if ($0 ~ /^[a-z0-9][a-z0-9-]*\.sh$/) print; next }
    /^[^#]*# chargement : lib\/[a-z0-9][a-z0-9-]*\.sh$/ { f = $0; sub(/.*# chargement : /, "", f); print f }' "$1"
}
sections_lire() { # sections_lire <mode> <fichier de la suite> [entrées] : le programme ci-dessus en mode lister, index, touchees, non_couverts, non_couverts_nommes, citations ou annotees
  LC_ALL=C awk -v mode="$1" -v hors="${sections_hors_suite[*]}" "$sections_programme" "$2" "${3:-/dev/null}"
}
sel_neutraliser() { # sel_neutraliser <nom de fichier> : neutraliser, puis retrait des contrôles C1 (C2 80 à C2 9F) et bidirectionnels (E2 80 8E/8F/AA à AE, E2 81 A6 à A9), comme constat_neutraliser
  neutraliser "$1" | LC_ALL=C awk 'BEGIN { ORS = "" } { gsub(/\302[\200-\237]|\342\200[\216\217\252-\256]|\342\201[\246-\251]/, ""); print }'
}
sel_usage() { # sel_usage <raison> : refus d'usage (RG-03), code 64, rien lancé ; la raison est un texte fixe, jamais la valeur reçue
  printf 'run.sh : %s\nusage : run.sh [--section <texte>]... | --touchees <base> | --lister-sections\n' "$1" >&2; exit 64
}
sel_mode="" sel_textes=() sel_base="" sel_i=1 # les arguments restent en place : un extrait de cette suite lit ses propres arguments positionnels
while [ "$sel_i" -le "$#" ]; do # options en tête ; le premier argument qui n'est pas une option arrête la lecture
  sel_a="${!sel_i}" sel_v="" sel_n=$((sel_i + 1))
  [ "$sel_i" -lt "$#" ] && sel_v="${!sel_n}"
  case "$sel_a" in
    --section)
      [ "$sel_i" -lt "$#" ] && [ -n "$sel_v" ] || sel_usage "--section sans texte"
      case "$sel_mode" in ""|section) ;; *) sel_usage "options incompatibles" ;; esac
      sel_mode=section; sel_textes+=("$sel_v"); sel_i=$((sel_i + 2)) ;;
    --touchees)
      [ "$sel_i" -lt "$#" ] && [ -n "$sel_v" ] || sel_usage "--touchees sans base"
      [ -z "$sel_mode" ] || sel_usage "options incompatibles"
      sel_mode=touchees; sel_base="$sel_v"; sel_i=$((sel_i + 2)) ;;
    --lister-sections)
      [ -z "$sel_mode" ] || sel_usage "options incompatibles"
      sel_mode=lister; sel_i=$((sel_i + 1)) ;;
    -*) sel_usage "option inconnue" ;;
    *) break ;;
  esac
done
sel_racine="$(cd "$factory/.." && pwd)" sel_script_rel="factory/scripts/tests/${0##*/}" # dépôt de la suite et chemin de ce script dans le dépôt
if [ "$sel_mode" = touchees ]; then # <base> : jamais une option, un commit existant (CS-01) ; la suite ne lit ensuite que son SHA
  case "$sel_base" in -*) sel_usage "base invalide" ;; esac
  sel_base="$(git -C "$sel_racine" rev-parse -q --verify "$sel_base^{commit}" 2>/dev/null)" || sel_usage "base invalide"
fi
sel_titres=() sel_m=0 sel_liste="" sel_k=0 sel_partiel="" section_n=0
if [ "$sel_mode" = lister ]; then
  sections_lire lister "$garde_script" || { echo "run.sh : index des sections illisible"; exit 1; }
  exit 0
fi
if [ -n "$sel_mode" ]; then # index lu une fois (titres dans l'ordre du fichier), puis sélection ; la ligne « Sélection : … » précède toute vérification
  sel_index="$(sections_lire index "$garde_script")" || { printf '%s\n' "${sel_index%%$'\n'*}"; echo "run.sh : index des sections illisible"; exit 1; }
  sel_m="${sel_index%%$'\n'*}"; [ "$sel_m" -eq 0 ] || while IFS= read -r sel_t; do sel_titres+=("$sel_t"); done <<<"${sel_index#*$'\n'}"
  sel_partiel=1 sel_choix="" sel_i=1
  if [ "$sel_mode" = section ]; then
    while [ "$sel_i" -le "$sel_m" ]; do
      for sel_t in "${sel_textes[@]}"; do case "${sel_titres[sel_i - 1]}" in *"$sel_t"*) sel_liste="$sel_liste $sel_i"; break ;; esac; done
      sel_i=$((sel_i + 1))
    done
  else # fichiers modifiés : <base>..HEAD, index, arbre, non suivis non ignorés, sans détection de renommage (les deux chemins) ; lignes changées de ce script
    sel_noms="$racine_tmp/sel-noms" sel_entrees="$racine_tmp/sel-entrees" sel_lignes="$racine_tmp/sel-lignes"
    { git -C "$sel_racine" diff --no-renames --name-only -z "$sel_base" HEAD -- && git -C "$sel_racine" diff --no-renames --name-only -z --cached -- &&
      git -C "$sel_racine" diff --no-renames --name-only -z -- && git -C "$sel_racine" ls-files -z --others --exclude-standard; } > "$sel_noms" &&
      git -C "$sel_racine" diff --text -U0 --no-renames --no-color --no-ext-diff "$sel_base" -- "$sel_script_rel" > "$sel_lignes" ||
      { echo "run.sh : fichiers modifiés illisibles"; exit 1; }
    while IFS= read -r -d '' sel_f; do [ "$sel_f" = "$sel_script_rel" ] || printf 'F %s\n' "$(sel_neutraliser "$sel_f")"; done < "$sel_noms" > "$sel_entrees"
    LC_ALL=C awk '/^@@ / { n = split($3, p, ","); c = substr(p[1], 2) + 0; d = n > 1 ? p[2] + 0 : 1
      if (d == 0) { print "L " c; print "L " c + 1 } else for (j = c; j < c + d; j++) print "L " j }' "$sel_lignes" >> "$sel_entrees"
    sel_choix="$(sections_lire touchees "$garde_script" "$sel_entrees")"
    case "$sel_choix" in
      "TOUT "*) sel_partiel=""; while [ "$sel_i" -le "$sel_m" ]; do sel_liste="$sel_liste $sel_i"; sel_i=$((sel_i + 1)); done
                echo "Sélection : toute la suite (${sel_choix#TOUT })" ;;
      SEL) echo "Sélection : aucune section touchée" ;;
      "SEL "*) sel_liste="${sel_choix#SEL}" ;;
      *) echo "run.sh : sections touchées illisibles"; exit 1 ;;
    esac
  fi
  sel_k=0; for sel_i in $sel_liste; do sel_k=$((sel_k + 1)); done
  [ -z "$sel_partiel" ] || [ "$sel_choix" = SEL ] || echo "Sélection : $sel_k section(s) sur $sel_m ($(printf '%s' "${sel_liste# }" | sed 's/ /, /g'))"
fi
section() { # section <titre> [fichiers couverts...] : ouvre une section (RG-01) ; vrai si elle tourne, après avoir écrit son titre
  section_n=$((section_n + 1))
  cd "$racine_tmp" || exit 1 # chaque section part du dossier temporaire de la suite, seule ou dans la suite complète (RG-02)
  if [ -n "$sel_mode" ]; then # le titre lu à l'exécution est celui de l'index, sinon la sélection ne vaut rien : arrêt
    [ "$1" = "${sel_titres[section_n - 1]:-}" ] || { echo "GARDE-FOU : section $section_n absente de l'index des sections : arrêt de la suite" >&2; exit 2; }
    case "$sel_liste " in *" $section_n "*) ;; *) return 1 ;; esac
  fi
  echo "$1"
}
