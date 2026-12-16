# En-tête commun de la suite (PRD 022, RG-02) : chargé par run.sh et par chaque fichier de tests, jamais lancé seul ; isolement, dossier temporaire,
# garde-fous du PRD 014, compteurs, verifier, options et sections du PRD 013. Aucune vérification.
if [ "${BASH_SOURCE[0]}" = "$0" ] && [ "${0##*/}" = entete.sh ]; then # exécuté comme script, et non chargé (PRD 022, RG-13) : rien d'autre
  echo "lib/entete.sh : bibliothèque de la suite, chargée par run.sh et les fichiers de tests" >&2; exit 64
fi
set -uo pipefail
unset suite_initialisee; suite_initialisee=$$ # une seule initialisation par processus (PRD 022, RG-11) : marque propre à ce processus, jamais héritée
# Refus en administrateur (PRD 035, RG-03), avant toute écriture, pour run.sh et un fichier de tests lancé seul : root passe outre les droits que des
# vérifications retirent. Échec fermé : seul un entier non nul sans zéro initial, rendu par un « id -u » qui réussit, est accepté (« command » : jamais une fonction héritée).
suite_uid="$(command id -u 2>/dev/null)" || suite_uid=""
case "$suite_uid" in
  ""|0*|*[!0123456789]*) echo "Suite refusée : lancer en utilisateur non administrateur (les vérifications de droits ne sont pas fiables en administrateur)." >&2; exit 64 ;;
esac
# Isolement de l'environnement appelant : verify-clean.sh donne la priorité à COMMANDE_VERIFY, et les bouchons lisent STUB_CODE ;
# hérités (par exemple quand cette suite est elle-même lancée par verify-clean.sh avec COMMANDE_VERIFY), ils fausseraient les cas.
unset COMMANDE_VERIFY STUB_CODE
# Garde-fou : une commande de build qui relancerait cette suite (COMMANDE_VERIFY ou .factory-verify mal résolus) bouclerait sans fin.
if [ -n "${FACTORY_TESTS_EN_COURS:-}" ]; then
  echo "run.sh : déjà en cours dans ce processus ou un ancêtre (relance récursive refusée, voir COMMANDE_VERIFY et .factory-verify)"; exit 1
fi
export FACTORY_TESTS_EN_COURS=1
# Idem pour la configuration de la factory (lue par config-factory.sh et notifier.sh) : une valeur personnelle ne doit pas fausser les cas.
unset FACTORY_AGENT_MODELE FACTORY_AGENT_EFFORT FACTORY_MODE_REVUE FACTORY_AGENT_MODELE_CONFORMITE FACTORY_AGENT_EFFORT_CONFORMITE FACTORY_AGENT_MODELE_QUALITE FACTORY_AGENT_EFFORT_QUALITE FACTORY_AGENT_MODELE_SECURITE FACTORY_AGENT_EFFORT_SECURITE FACTORY_AGENTS_SILENCE_MINUTES FACTORY_AGENTS_RETRAIT_MINUTES FACTORY_DASHBOARD_THEME FACTORY_WIP_LIMIT_ISSUES_IN_PROGRESS FACTORY_WIP_LIMIT_ISSUES_IN_REVIEW FACTORY_WIP_LIMIT_NEEDS_IN_PROGRESS FACTORY_MAX_AGE_ISSUES_IN_PROGRESS FACTORY_MAX_AGE_ISSUES_IN_REVIEW FACTORY_MAX_AGE_NEEDS_SPECIFIED FACTORY_HISTORY_DAYS FACTORY_HISTORY_COMMITS FACTORY_MAX_ITERATIONS_REVUE FACTORY_MAX_CRITERES_ISSUE FACTORY_NETTOYAGE_APRES_FUSION FACTORY_BESOIN_FAIT_AUTO FACTORY_DEMARRAGE_AUTO FACTORY_NOTIFICATION_COMMANDE FACTORY_NOTIFICATION_DESTINATAIRE FACTORY_NOTIFICATION_EXPEDITEUR FACTORY_TESTS_BASH_FONCTIONS FACTORY_DOSSIER_TESTS DOSSIER_TESTS
unset FACTORY_AGENT_MODEL FACTORY_AGENT_MODEL_COMPLIANCE FACTORY_AGENT_EFFORT_COMPLIANCE FACTORY_AGENT_MODEL_QUALITY FACTORY_AGENT_EFFORT_QUALITY FACTORY_AGENT_MODEL_SECURITY FACTORY_AGENT_EFFORT_SECURITY FACTORY_REVIEW_MODE FACTORY_MAX_REVIEW_ITERATIONS FACTORY_MAX_CRITERIA_PER_ISSUE FACTORY_CLEANUP_AFTER_MERGE FACTORY_AUTO_CLOSE_NEED FACTORY_AUTO_START FACTORY_NOTIFICATION_COMMAND FACTORY_NOTIFICATION_RECIPIENT FACTORY_NOTIFICATION_SENDER FACTORY_END_ISSUE_BUILD_ARGUMENTS FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS FACTORY_AGENTS_REMOVAL_MINUTES FACTORY_BASH_TEST_FUNCTIONS FACTORY_TESTS_DIR TESTS_DIR # noms anglais (PRD 020)
unset FACTORY_VERSION_FILE # clé VERSION_FILE (PRD 019) : une valeur personnelle ne doit pas fausser les cas
unset FACTORY_CONTAINER_SUITE FACTORY_CONTAINER_SUITE_CPUS FACTORY_CONTAINER_SUITE_MEMORY FACTORY_CONTAINER_SUITE_TIMEOUT FACTORY_CONTAINER_SUITE_ENGINE FACTORY_CONTAINER_SUITE_MAX FACTORY_CONTAINER_SUITE_SPLIT FACTORY_CONTAINER_SUITE_PARTS # suite en conteneur (PRD 035) : idem
unset FACTORY_EN_CONTENEUR LANCER_SUITE_COPIE LANCER_SUITE_CRENEAU LANCER_SUITE_PID # posées par la suite en conteneur et par lancer-suite.sh qui lancent cette suite : ses cas les règlent eux-mêmes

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
ok()  { total=$((total + 1)); neutre "$1"; printf '  ok   %s\n' "$neutre_texte"; }
ko()  {
  total=$((total + 1)); echecs=$((echecs + 1))
  local nom raison; neutre "$1"; nom="$neutre_texte"; neutre "${2:-}"; raison="$neutre_texte"
  printf '  ECHEC %s\n        %s\n' "$nom" "$raison" # au fil de l'eau : nom et raison neutralisés, une ligne chacun (RG-04, D-80)
  [ -n "${raison// /}" ] || raison="(raison non précisée)" # raison vide ou faite seulement d'espaces une fois neutralisée (RG-02, D-80)
  recapitulatif="$recapitulatif  - $nom : $raison"$'\n'
}
# neutraliser <texte> : le texte sur une seule ligne, sans caractère de contrôle (retour chariot, saut de ligne et tabulation remplacés par une espace,
# autres codes 0 à 31 et 127 retirés), comme la règle RG-21 du PRD 004, puis sans caractère C1 encodé en UTF-8 (octets C2 80 à C2 9F, PRD 012, D-80) ; le retrait
# se répète tant qu'il en reste (« C2 C2 80 80 » laisse « C2 80 » après un premier passage).
neutre_borne=4000 # longueur maximale (octets) d'un texte avant le retrait des C1, dont le coût est quadratique ; la coupure ne tombe jamais dans un caractère multioctet
neutraliser() {
  printf '%s' "$1" | LC_ALL=C tr '\r\n\t' '   ' | LC_ALL=C tr -d '\000-\037\177' | LC_ALL=C awk -v borne="$neutre_borne" 'BEGIN { ORS = "" } {
    t = $0
    if (length(t) > borne) { p = borne; while (p > 0 && substr(t, p + 1, 1) ~ /[\200-\277]/) p--; t = substr(t, 1, p) }
    while (gsub(/\302[\200-\237]/, "", t)) ; print t }'
}
# neutre <texte> : comme neutraliser, rendu dans $neutre_texte ; sans processus quand le texte n'a ni octet de contrôle ni octet C2 (presque tous les noms : la suite écrit des milliers de lignes)
neutre() {
  local LC_ALL=C
  case "$1" in *[$'\001'-$'\037\177']*|*$'\302'*) neutre_texte="$(neutraliser "$1")" ;; *) if [ "${#1}" -gt "$neutre_borne" ]; then neutre_texte="$(neutraliser "$1")"; else neutre_texte="$1"; fi ;; esac
}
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
garde_introuvable() { # garde_introuvable <code> <ligne> <commande> <codes du pipeline> [fichier] : sur 127, ligne fixe avec le nom de la commande (garde_nom_commande), exit 2
  [ "$1" -eq 127 ] || return 0
  local commande="$3" codes=(${4:-127}) i=0 parties fichier="${5:-}"
  case "$fichier" in /*) ;; *) fichier="$garde_script" ;; esac # <ligne> est relative au fichier de la commande (PRD 022, RG-10) : chargé par un chemin absolu, sinon ce script
  if [ "${codes[${#codes[@]}-1]}" != 127 ]; then # pipeline dont la dernière commande n'est pas l'introuvable : <commande> est cette dernière, on lit sa partie sur la ligne
    while [ "${codes[i]}" != 127 ]; do i=$((i + 1)); done
    IFS='|' read -r -a parties <<<"$(sed -n "${2}p" "$fichier" 2>/dev/null)"
    [ "${#parties[@]}" -ne "${#codes[@]}" ] || commande="${parties[i]}" # à défaut (ligne coupée autrement, « || »), la dernière commande du pipeline
  fi
  printf 'GARDE-FOU : commande introuvable (%s, ligne %s) : arrêt de la suite\n' "$(garde_nom_commande "$commande")" "$2" >&2; exit 2
}
trap 'garde_introuvable "$?" "$LINENO" "$BASH_COMMAND" "${PIPESTATUS[*]}" "${BASH_SOURCE[0]:-}"' ERR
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
# touchées depuis <base> (fichiers modifiés et lignes de run.sh et des fichiers de tests, RG-04 ; PRD 022, RG-15) ; --lister-sections : une ligne « <n> | <titre> | <fichiers> » par section, rien lancé.
# --partie <k>/<N> (PRD 043, N = 2 ou 3 ; option de la suite découpée, absente du message d'usage) : les sections de la partie k, chacune suivie à sa fin
# d'une ligne « SECTION MENÉE : <titre> », le compte rendu que lit --controler-parties.
# --controler-parties <sortie de partie>... (PRD 043, RG-15) : compare les sections menées d'après ces sorties à l'index ; rien n'est lancé. Couverture exacte
# et résumés lisibles : aucune ligne, code 0 (ce n'est pas le verdict de la suite) ; sinon code 1 et les lignes de la section 4 du PRD 043.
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
function cites(l,   reste, m, mot, suivant, avant, liste, g) { # chemins cités dans le texte l, séparés par des espaces (RG-35)
  liste = ""; reste = l
  while (match(reste, /[A-Za-z0-9._\/-]+/)) {
    mot = substr(reste, RSTART, RLENGTH); suivant = substr(reste, RSTART + RLENGTH, 1); avant = RSTART > 1 ? substr(reste, RSTART - 1, 1) : ""
    reste = substr(reste, RSTART + RLENGTH)
    if (suivant == "$" || suivant == "`" || avant == "$" || index(mot, "/..")) continue # chemin construit (variable avant ou après) ou qui remonte : non relevé
    sub(/[.]$/, "", mot)
    if (mot !~ /^(docs|factory|scripts)\// && mot != "AGENTS.md" && mot != "CLAUDE.md" && mot != "backlog.md") continue
    if (mot == "factory/scripts/tests/run.sh" || index(mot, "factory/scripts/tests/lib/") == 1) continue # fichiers de la suite (PRD 022, RG-16) : run.sh, bibliothèque
    for (g = 2; g <= nf && mot != "factory/scripts/tests/" f_nom[g]; g++); if (g <= nf) continue # et fichiers de tests
    if (index(" " liste " ", " " mot " ") == 0) liste = liste (liste == "" ? "" : " ") mot
  }
  return liste
}
BEGIN { # fichiers de la suite (run.sh, puis ceux de sa liste de chargement), puis le fichier des entrées, tous lus ici : un fichier vide garde son rang
  for (a = 1; a < ARGC - 1; a++) { nf++; f_nom[nf] = ARGV[a]; sub(/.*\//, "", f_nom[nf]); n = 0; while ((getline l < ARGV[a]) > 0) ligne[nf, ++n] = l; nl[nf] = n; close(ARGV[a]) }
  while ((getline l < ARGV[ARGC - 1]) > 0) entree[++ne] = l
  apostrophe = sprintf("%c", 39); ns = 0
  ouvre = "if section \""; ferme = "; then" # une ligne de section : ouvre, titre, guillemet, fichiers couverts, ferme
  for (f = 1; f <= nf; f++) { # sections de chaque fichier dans l ordre de chargement ; dans run.sh, jusqu à sa liste de chargement ou au repère de fin
    fin[f] = nl[f] + 1; premiere[f] = ns + 1
    for (i = 1; i <= nl[f]; i++) {
      l = ligne[f, i]
      if (f == 1 && (index(l, "# Fin de la suite :") == 1 || l == "suite_fichiers=(")) { fin[f] = i; break }
      if (index(l, ouvre) != 1) continue
      debut = i; texte = l
      while (texte ~ /\\$/ && i < nl[f]) texte = substr(texte, 1, length(texte) - 1) " " ligne[f, ++i]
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
      ns++; s_debut[ns] = debut; s_titre[ns] = titre; s_decl[ns] = decl; s_fichier[ns] = f
    }
    derniere[f] = ns # sections premiere[f] à derniere[f] (aucune si premiere[f] > derniere[f])
  }
  for (k = 1; k <= ns; k++) s_fin[k] = k < ns && s_fichier[k + 1] == s_fichier[k] ? s_debut[k + 1] - 1 : fin[s_fichier[k]] - 1
  commun = premiere[1] <= derniere[1] ? s_debut[premiere[1]] - 1 : fin[1] - 1 # partie commune de run.sh : avant sa première section, et à partir de fin[1]
  if (mode == "lister") for (k = 1; k <= ns; k++) print k " | " s_titre[k] " | " s_decl[k]
  if (mode == "index") { print ns; for (k = 1; k <= ns; k++) print s_titre[k] }
  if (mode == "fichier") for (f = 2; f <= nf; f++) if (f_nom[f] == cible) { # lancement seul : sections passées avant ce fichier, puis les siennes
    liste = ""; for (k = premiere[f]; k <= derniere[f]; k++) liste = liste " " k
    print premiere[f] - 1 " |" liste
  }
  if (mode == "touchees") {
    tout = ""; commune = 0
    for (e = 1; e <= ne; e++) {
      if (entree[e] == "C") { commune = 1; continue } # fichier de la bibliothèque modifié
      v = substr(entree[e], 3)
      if (substr(entree[e], 1, 1) == "L") { # « L <fichier de la suite> <ligne> »
        nom = v; sub(/ .*/, "", nom); v = substr(v, length(nom) + 2) + 0
        for (f = 1; f <= nf && f_nom[f] != nom; f++);
        if (f > nf || (f == 1 && (v <= commun || v >= fin[1]))) { commune = 1; continue }
        for (k = premiere[f]; k <= derniere[f]; k++) if (v < s_debut[premiere[f]] || (v >= s_debut[k] && v <= s_fin[k])) touchee[k] = 1 # avant la première section du fichier : toutes ses sections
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
  if (mode == "citations" || mode == "annotees") for (k = 1; k <= ns; k++) for (i = s_debut[k]; i <= s_fin[k]; i++) { # <i> : ligne dans le fichier de la section
    l = ligne[s_fichier[k], i]; annotee = (l ~ /(^|[ \t])# hors-index : .*[^ \t]$/)
    if (mode == "annotees") { if (annotee) { sub(/(^|[ \t])# hors-index : .*$/, "", l); print s_titre[k] " : " cites(l) }; continue }
    if (annotee) continue
    nc = split(cites(l), c, " ")
    for (j = 1; j <= nc; j++) if (!couvre(s_decl[k], c[j])) print "Index des sections : " s_titre[k] " cite " c[j] " sans le couvrir (ligne " i ")"
  }
}'
suite_charges() { # suite_charges <run.sh> : les fichiers qu'il charge (PRD 022), relatifs au dossier des tests : bibliothèque (lignes finies par
  # « # chargement : lib/<nom>.sh »), puis liste de chargement (de « suite_fichiers=( » à « ) », un nom par ligne) ; un par ligne, seuls les noms permis
  LC_ALL=C awk '/^suite_fichiers=\($/ { bloc = 1; next } bloc && /^\)/ { bloc = 0; next } bloc { if ($0 ~ /^[a-z0-9][a-z0-9-]*\.sh$/) print; next }
    /^[^#]*# chargement : lib\/[a-z0-9][a-z0-9-]*\.sh$/ { f = $0; sub(/.*# chargement : /, "", f); print f }' "$1"
}
sections_lire() { # sections_lire <mode> <run.sh> [entrées] [fichier] : le programme ci-dessus en mode lister, index, fichier (sections du fichier de tests <fichier>),
  # touchees, non_couverts, non_couverts_nommes, citations ou annotees, sur run.sh puis les fichiers de sa liste de chargement, dans l'ordre (PRD 022, RG-14)
  local d n fichiers=("$2"); d="$(dirname "$2")"
  for n in $(suite_charges "$2"); do case "$n" in lib/*) ;; *) fichiers+=("$d/$n") ;; esac; done
  LC_ALL=C awk -v mode="$1" -v hors="${sections_hors_suite[*]}" -v cible="${4:-}" "$sections_programme" "${fichiers[@]}" "${3:-/dev/null}"
}
sel_neutraliser() { # sel_neutraliser <nom de fichier> : neutraliser, puis retrait des contrôles C1 (C2 80 à C2 9F) et bidirectionnels (E2 80 8E/8F/AA à AE, E2 81 A6 à A9), comme constat_neutraliser
  neutraliser "$1" | LC_ALL=C awk 'BEGIN { ORS = "" } { gsub(/\302[\200-\237]|\342\200[\216\217\252-\256]|\342\201[\246-\251]/, ""); print }'
}
partie_programme='
BEGIN { # ARGV[1] : index (nombre de sections, puis les titres) ; ARGV[2..] : sorties de parties. Titres et lignes comparés en texte exact, jamais évalués
  getline m < ARGV[1]; while ((getline l < ARGV[1]) > 0) titre[++nt] = l
  marque = "SECTION MENÉE : "
  for (a = 2; a < ARGC; a++) {
    fin = ""
    while ((getline l < ARGV[a]) > 0) { fin = l; if (index(l, marque) == 1) menee[substr(l, length(marque) + 1)]++ }
    close(ARGV[a])
    x = ""
    if (fin ~ /^TESTS PARTIELS OK : [0-9]+ vérifications, [0-9]+ section\(s\) sur [0-9]+$/) { split(fin, c, " "); x = 0; t = c[5] }
    else if (fin ~ /^TESTS PARTIELS EN ECHEC : [0-9]+ sur [0-9]+, [0-9]+ section\(s\) sur [0-9]+$/) { split(fin, c, " "); x = c[6]; t = c[8]; sub(/,$/, "", t) }
    if (x == "" || length(x) > 9 || length(t) > 9 || x + 0 > t + 0) { illisible = 1; continue }
    echecs += x; total += t
  }
  for (k = 1; k <= nt; k++) { connue[titre[k]] = 1; if (!(titre[k] in menee)) perdues++; else if (menee[titre[k]] > 1) doubles++ }
  for (s in menee) if (!(s in connue)) inconnues++
  if (perdues + doubles + inconnues > 0) {
    printf "SUITE ECHEC : découpage incohérent (%d section(s) non menée(s), %d en double, %d inconnue(s))\n", perdues, doubles, inconnues
    printf "TESTS PARTIELS : découpage incohérent, %.0f échec(s) sur %.0f vérifications lues\n", echecs, total
    exit 1
  }
  if (illisible) { print "TESTS PARTIELS : résumé de partie absent ou illisible"; exit 1 }
}'
partie_controler() { # partie_controler <index> <sortie de partie>... : chaque sortie est un fichier ordinaire et lisible, jamais un lien, contrôlé avant toute lecture
  local index="$racine_tmp/partie-index" f sorties=(); printf '%s\n' "$1" > "$index"; shift
  for f in "$@"; do
    [ ! -L "$f" ] && [ -f "$f" ] && [ -r "$f" ] || { echo "run.sh : sortie de partie absente ou illisible"; return 1; }
    case "$f" in /*) sorties+=("$f") ;; *) sorties+=("./$f") ;; esac # ni « - » (entrée standard) ni option pour awk
  done
  LC_ALL=C awk "$partie_programme" "$index" "${sorties[@]}"
}
sel_usage() { # sel_usage <raison> : refus d'usage (RG-03), code 64, rien lancé ; la raison est un texte fixe, jamais la valeur reçue
  printf 'run.sh : %s\nusage : run.sh [--section <texte>]... | --touchees <base> | --lister-sections\n' "$1" >&2; exit 64
}
# Fichiers de tests (PRD 022) : run.sh déclare la liste de chargement ; un fichier de tests chargé finit par « suite_fichier_fini=<son nom> », sinon son
# chargement s'est interrompu (RG-09). Lancé seul (RG-11 à RG-13), un fichier de tests (suite_seul : son nom ; vide pour run.sh, une suite factice ou un
# extrait, qui s'appellent run.sh) n'accepte aucun argument et ne lance que ses sections, avec le résumé partiel.
suite_orchestrateur="$ici/run.sh" suite_fichier_fini="" suite_seul=""
case "${0##*/}" in run.sh) ;; *) suite_seul="${0##*/}" ;; esac
suite_arret() { printf 'GARDE-FOU : fichier de tests %s (%s) : arrêt de la suite\n' "$1" "$(sel_neutraliser "$2")" >&2; exit 2; } # suite_arret <raison> <nom> (RG-08, RG-09)
if [ -n "$suite_seul" ] && [ "$#" -gt 0 ]; then
  printf 'Usage : factory/scripts/tests/%s (sans argument ; sélection fine : factory/scripts/tests/run.sh --section <texte>)\n' "$(sel_neutraliser "$suite_seul")" >&2; exit 64
fi
sel_mode="" sel_textes=() sel_base="" sel_partie="" sel_sorties=() sel_i=1 # les arguments restent en place : un extrait de cette suite lit ses propres arguments positionnels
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
    --partie)
      [ -z "$sel_mode" ] || sel_usage "options incompatibles"
      case "$sel_v" in 1/2|2/2|1/3|2/3|3/3) ;; *) sel_usage "partie invalide" ;; esac
      sel_mode=partie; sel_partie="$sel_v"; sel_i=$((sel_i + 2)) ;;
    --controler-parties) # tout ce qui suit est une sortie de partie
      [ -z "$sel_mode" ] || sel_usage "options incompatibles"
      [ "$sel_i" -lt "$#" ] || sel_usage "--controler-parties sans fichier"
      sel_mode=controler; sel_sorties=("${@:sel_n}"); break ;;
    --lister-sections)
      [ -z "$sel_mode" ] || sel_usage "options incompatibles"
      sel_mode=lister; sel_i=$((sel_i + 1)) ;;
    -*) sel_usage "option inconnue" ;;
    *) break ;;
  esac
done
sel_racine="$(cd "$factory/.." && pwd)" # dépôt de la suite
if [ "$sel_mode" = touchees ]; then # <base> : jamais une option, un commit existant (CS-01) ; la suite ne lit ensuite que son SHA
  case "$sel_base" in -*) sel_usage "base invalide" ;; esac
  sel_base="$(git -C "$sel_racine" rev-parse -q --verify "$sel_base^{commit}" 2>/dev/null)" || sel_usage "base invalide"
fi
# Contrôle de la liste de chargement (PRD 022, RG-08, RG-09), avant toute vérification, quel que soit le mode : chaque fichier de la liste a un nom permis
# (ni run.sh ni un outil), n'est pas un lien, existe, est ordinaire et lisible, sans « return » en début de ligne (qui interromprait son chargement) ; chaque
# *.sh de ce dossier est listé ou outil déclaré ; si run.sh déclare une liste (ou pour un fichier lancé seul), chaque fichier de la bibliothèque qu'il charge
# n'est pas un lien, existe, est ordinaire et lisible. Les noms lus sont des données : jamais évalués, recopiés neutralisés.
[ -f "$suite_orchestrateur" ] && [ -r "$suite_orchestrateur" ] || suite_arret "absent ou illisible" run.sh
suite_declaration="$(LC_ALL=C awk '/^suite_fichiers=\($/ { print "D"; bloc = 1; next } bloc && /^\)/ { bloc = 0; next } bloc { if ($0 != "") print "F " $0; next }
  /^suite_outils=\([a-z0-9. -]*\)( #.*)?$/ { o = $0; sub(/^suite_outils=\(/, "", o); sub(/\).*$/, "", o); n = split(o, t, " "); for (i = 1; i <= n; i++) print "O " t[i] }
  /^[^#]*# chargement : lib\/[a-z0-9][a-z0-9-]*\.sh$/ { f = $0; sub(/.*# chargement : /, "", f); print "B " f }' "$suite_orchestrateur")"
suite_fichiers=() suite_outils=() suite_bibliotheque=() suite_declaree="" suite_motif='^[a-z0-9][a-z0-9-]*\.sh$'
while IFS= read -r suite_l; do
  case "$suite_l" in D) suite_declaree=1 ;; "F "*) suite_fichiers+=("${suite_l#F }") ;; "O "*) suite_outils+=("${suite_l#O }") ;; "B "*) suite_bibliotheque+=("${suite_l#B }") ;; esac
done <<<"$suite_declaration"
for suite_f in ${suite_fichiers[@]+"${suite_fichiers[@]}"}; do
  [[ $suite_f =~ $suite_motif ]] && [ "$suite_f" != run.sh ] || suite_arret "absent ou illisible" "$suite_f"
  for suite_o in ${suite_outils[@]+"${suite_outils[@]}"}; do [ "$suite_f" != "$suite_o" ] || suite_arret "absent ou illisible" "$suite_f"; done
  [ ! -L "$ici/$suite_f" ] || suite_arret "lien symbolique" "$suite_f"
  [ -f "$ici/$suite_f" ] && [ -r "$ici/$suite_f" ] || suite_arret "absent ou illisible" "$suite_f"
  ! LC_ALL=C grep -Eq '^return([[:space:];]|$)' "$ici/$suite_f" || suite_arret "chargement interrompu" "$suite_f" # limite : signale aussi un return en colonne 0 dans une fonction ou un document ici (faux arrêt, sens sûr)
done
for suite_f in "$ici"/*.sh; do
  [ -e "$suite_f" ] || [ -L "$suite_f" ] || continue # aucun *.sh : le motif reste tel quel
  suite_n="${suite_f##*/}" suite_vu=""; [ "$suite_n" != run.sh ] || continue
  for suite_o in ${suite_fichiers[@]+"${suite_fichiers[@]}"} ${suite_outils[@]+"${suite_outils[@]}"}; do [ "$suite_n" != "$suite_o" ] || suite_vu=1; done
  [ -n "$suite_vu" ] || suite_arret "non chargé" "$suite_n"
done
if [ -n "$suite_declaree" ] || [ -n "$suite_seul" ]; then
  for suite_f in ${suite_bibliotheque[@]+"${suite_bibliotheque[@]}"}; do
    [ ! -L "$ici/$suite_f" ] || suite_arret "lien symbolique" "$suite_f"
    [ -f "$ici/$suite_f" ] && [ -r "$ici/$suite_f" ] || suite_arret "absent ou illisible" "$suite_f"
  done
fi
sel_titres=() sel_m=0 sel_liste="" sel_k=0 sel_partiel="" section_n=0 sel_fin=0 sel_debut=0
[ -z "$suite_seul" ] || sel_mode=fichier
if [ "$sel_mode" = lister ]; then
  sections_lire lister "$suite_orchestrateur" || { echo "run.sh : index des sections illisible"; exit 1; }
  exit 0
fi
if [ -n "$sel_mode" ]; then # index lu une fois (titres dans l'ordre du fichier), puis sélection ; la ligne « Sélection : … » précède toute vérification
  sel_index="$(sections_lire index "$suite_orchestrateur")" || { printf '%s\n' "${sel_index%%$'\n'*}"; echo "run.sh : index des sections illisible"; exit 1; }
  sel_m="${sel_index%%$'\n'*}"; [ "$sel_m" -eq 0 ] || while IFS= read -r sel_t; do sel_titres+=("$sel_t"); done <<<"${sel_index#*$'\n'}"
  [ "$sel_mode" != controler ] || { partie_controler "$sel_index" "${sel_sorties[@]}"; exit $?; }
  sel_partiel=1 sel_choix="" sel_i=1
  if [ "$sel_mode" = fichier ]; then # lancement seul (RG-12) : les sections de ce fichier, numérotées comme dans la suite complète
    sel_choix="$(sections_lire fichier "$suite_orchestrateur" "" "$suite_seul")"; [ -n "$sel_choix" ] || suite_arret "non chargé" "$suite_seul"
    sel_debut="${sel_choix%% |*}" sel_liste="${sel_choix#*|}"
  elif [ "$sel_mode" = section ]; then
    while [ "$sel_i" -le "$sel_m" ]; do
      for sel_t in "${sel_textes[@]}"; do case "${sel_titres[sel_i - 1]}" in *"$sel_t"*) sel_liste="$sel_liste $sel_i"; break ;; esac; done
      sel_i=$((sel_i + 1))
    done
  elif [ "$sel_mode" = partie ]; then # partie k sur N (PRD 043, RG-14) : la section i va à la partie ((i - 1) modulo N) + 1 ; aucune partie vide
    [ "$sel_m" -ge "${sel_partie#*/}" ] || { echo "run.sh : découpage impossible : $sel_m section(s) pour ${sel_partie#*/} parties"; exit 1; }
    sel_i="${sel_partie%/*}"
    while [ "$sel_i" -le "$sel_m" ]; do sel_liste="$sel_liste $sel_i"; sel_i=$((sel_i + ${sel_partie#*/})); done
  else # fichiers modifiés : <base>..HEAD, index, arbre, non suivis non ignorés, sans détection de renommage (les deux chemins) ; lignes changées de run.sh
    # et des fichiers de tests (« L <fichier> <ligne> ») ; un fichier de la bibliothèque modifié : partie commune (« C », PRD 022, RG-15)
    sel_suite=(run.sh); for sel_f in $(suite_charges "$suite_orchestrateur"); do case "$sel_f" in lib/*) ;; *) sel_suite+=("$sel_f") ;; esac; done
    sel_noms="$racine_tmp/sel-noms" sel_entrees="$racine_tmp/sel-entrees" sel_lignes="$racine_tmp/sel-lignes"
    { git -C "$sel_racine" diff --no-renames --name-only -z "$sel_base" HEAD -- && git -C "$sel_racine" diff --no-renames --name-only -z --cached -- &&
      git -C "$sel_racine" diff --no-renames --name-only -z -- && git -C "$sel_racine" ls-files -z --others --exclude-standard; } > "$sel_noms" &&
      git -C "$sel_racine" diff --text -U0 --no-renames --no-color --no-ext-diff "$sel_base" -- "${sel_suite[@]/#/factory/scripts/tests/}" > "$sel_lignes" ||
      { echo "run.sh : fichiers modifiés illisibles"; exit 1; }
    while IFS= read -r -d '' sel_f; do
      case "$sel_f" in
        factory/scripts/tests/lib/*) echo C ;;
        factory/scripts/tests/*) case " ${sel_suite[*]} " in *" ${sel_f#factory/scripts/tests/} "*) ;; *) printf 'F %s\n' "$(sel_neutraliser "$sel_f")" ;; esac ;;
        *) printf 'F %s\n' "$(sel_neutraliser "$sel_f")" ;;
      esac
    done < "$sel_noms" > "$sel_entrees"
    LC_ALL=C awk '/^diff --git / { f = $NF; sub(/.*\//, "", f); next } /^@@ / { n = split($3, p, ","); c = substr(p[1], 2) + 0; d = n > 1 ? p[2] + 0 : 1
      if (d == 0) { print "L " f " " c; print "L " f " " (c + 1) } else for (j = c; j < c + d; j++) print "L " f " " j }' "$sel_lignes" >> "$sel_entrees"
    sel_choix="$(sections_lire touchees "$suite_orchestrateur" "$sel_entrees")"
    case "$sel_choix" in
      "TOUT "*) sel_partiel=""; while [ "$sel_i" -le "$sel_m" ]; do sel_liste="$sel_liste $sel_i"; sel_i=$((sel_i + 1)); done
                echo "Sélection : toute la suite (${sel_choix#TOUT })" ;;
      SEL) echo "Sélection : aucune section touchée" ;;
      "SEL "*) sel_liste="${sel_choix#SEL}" ;;
      *) echo "run.sh : sections touchées illisibles"; exit 1 ;;
    esac
  fi
  sel_k=0; for sel_i in $sel_liste; do sel_k=$((sel_k + 1)); done
  sel_fin="$sel_m"; [ "$sel_mode" != fichier ] || { section_n="$sel_debut"; sel_fin=$((sel_debut + sel_k)); } # numéro de la dernière section attendue (lib/fin.sh)
  [ -z "$sel_partiel" ] || [ "$sel_choix" = SEL ] || echo "Sélection : $sel_k section(s) sur $sel_m ($(printf '%s' "${sel_liste# }" | sed 's/ /, /g'))"
fi
# Durée des sections (PRD 038, RG-01, RG-05) : une information, jamais un seuil. Une section lancée se ferme à l'ouverture de la suivante ou à la fin des
# sections (lib/fin.sh) : une suite arrêtée n'a écrit que les durées des sections terminées. Horloge : SECONDS (bash), aucun programme lancé ; les tests de la
# suite remplacent duree_horloge. Une horloge qui recule donne 0 s.
duree_titres=() duree_secondes=() duree_en_cours="" duree_titre="" duree_debut=0 duree_maintenant=0
duree_horloge() { duree_maintenant=$SECONDS; } # duree_horloge : dans duree_maintenant, l'instant courant en secondes entières
duree_ouvrir() { duree_horloge; duree_debut=$duree_maintenant duree_titre="$1" duree_en_cours=1; } # duree_ouvrir <titre>
duree_fermer() { # duree_fermer : écrit la ligne de durée de la section lancée en cours, s'il y en a une
  [ -n "$duree_en_cours" ] || return 0
  local s; duree_horloge; s=$((duree_maintenant - duree_debut)); [ "$s" -ge 0 ] || s=0
  duree_titres+=("$duree_titre"); duree_secondes+=("$s"); duree_en_cours=""
  printf '  durée de la section : %s s\n' "$s"
  [ -z "$sel_partie" ] || printf 'SECTION MENÉE : %s\n' "$duree_titre" # compte rendu d'une partie (PRD 043, RG-15) : la section est allée à sa fin
}
duree_liste() { # duree_liste : après la dernière section, les 10 sections lancées les plus lentes au plus, à durée égale dans l'ordre d'exécution (RG-02) ; rien sans section lancée
  local m=${#duree_secondes[@]} t=0 k=10 rang=0 i choix prises=" "
  [ "$m" -gt 0 ] || return 0
  [ "$m" -ge "$k" ] || k=$m
  for i in "${duree_secondes[@]}"; do t=$((t + i)); done
  printf 'Sections les plus lentes (%s sur %s lancée(s), %s s au total) :\n' "$k" "$m" "$t"
  while [ "$rang" -lt "$k" ]; do
    choix=""; i=0
    while [ "$i" -lt "$m" ]; do
      case "$prises" in *" $i "*) ;; *) [ -n "$choix" ] && [ "${duree_secondes[i]}" -le "${duree_secondes[choix]}" ] || choix=$i ;; esac
      i=$((i + 1))
    done
    prises="$prises$choix " rang=$((rang + 1)); neutre "${duree_titres[choix]}"
    printf '  %s. %s s : %s\n' "$rang" "${duree_secondes[choix]}" "$neutre_texte"
  done
}
section() { # section <titre> [fichiers couverts...] : ouvre une section (RG-01) ; vrai si elle tourne, après avoir écrit son titre
  duree_fermer
  section_n=$((section_n + 1))
  cd "$racine_tmp" || exit 1 # chaque section part du dossier temporaire de la suite, seule ou dans la suite complète (RG-02)
  if [ -n "$sel_mode" ]; then # le titre lu à l'exécution est celui de l'index, sinon la sélection ne vaut rien : arrêt
    [ "$1" = "${sel_titres[section_n - 1]:-}" ] || { echo "GARDE-FOU : section $section_n absente de l'index des sections : arrêt de la suite" >&2; exit 2; }
    case "$sel_liste " in *" $section_n "*) ;; *) return 1 ;; esac
  fi
  duree_ouvrir "$1"
  echo "$1"
}
# Lancé seul, un fichier de tests charge ici les autres fichiers de la bibliothèque que run.sh charge (fonctions communes), les mêmes, dans l'ordre (RG-11)
if [ -n "$suite_seul" ]; then for suite_b in $(suite_charges "$suite_orchestrateur"); do case "$suite_b" in lib/entete.sh|lib/fin.sh) ;; lib/*) . "$ici/$suite_b" ;; esac; done; fi
