#!/usr/bin/env bash
# Consignation d'une étape de livraison (PRD 013, issues 013-04, 013-06 et 013-07) : écrit le statut de l'issue (et le fichier de revue) ou la transition d'un besoin ou une décision dans backlog.md,
# lance statuts.sh, fait UN commit.
#
# Usage : scripts/consigner.sh demarrer <issue> <branche>
#         scripts/consigner.sh en-revue <issue>
#         scripts/consigner.sh revue <issue> <n> unique <rapport> [options]
#         scripts/consigner.sh revue <issue> <n> parallele <conformité> <qualité> <sécurité> [options]   (« - » : relecteur non relancé, son dernier verdict retenu est gardé)
#         scripts/consigner.sh cloturer <issue> <sortie de fin-issue.sh>
#         scripts/consigner.sh besoin <id> cadrage | specifie <prd> | en-cours | en-revue | fait | abandonner <raison>
#         scripts/consigner.sh decision <texte> <besoin>...
#         scripts/consigner.sh passation <issue> contexte <note> | consigne <faits>
#   Lignes de gravité de « ## Constats » : une ligne qui dit une absence (« BLOQUANT : aucun. », « MINEUR (aucune action requise) : ») n'est pas un constat (liste fermée aucun, aucune, néant ; PRD 026) ;
#   chaque ligne ignorée écrit une note sur la sortie d'erreur (« consigner.sh : ligne de gravité sans constat ignorée : <GRAVITÉ> <extrait> », extrait neutralisé, 40 caractères au plus puis « ... »), jamais au tableau, au fichier de revue ni au commit ; la phrase « Aucun constat. » n'est pas une ligne de gravité.
#   Options de revue : --suivi <num>=corrigé | --suivi <num>=refusé:<raison> (répétable) ; --fusion <num>+<num> (mode parallele, répétable).
# Étapes : demarrer = transition de démarrage (statut d'arrivée de statuts.table, champ branche:) ; en-revue = mise en revue ; revue = fichier de revue docs/reviews/<issue>.md
#   (ligne de tête VERDICT:, tableau « Suivi des constats », section « Itération <n> », « Commit relu : <sha> ») et, si le verdict est CHANGEMENTS DEMANDÉS, retour en corrections
#   (sauf à la revue n° MAX_ITERATIONS_REVUE : l'issue reste En revue, « limite atteinte ») ; cloturer = clôture (exige FIN-ISSUE OK <issue> en dernière ligne de la sortie donnée, un fichier de revue
#   APPROUVÉ sans BLOQUANT ni IMPORTANT ouvert ; écrit statut, revue:, commits: et la ligne FIN-ISSUE OK dans les Notes ; le recueil docs/constats-recurrents.md, s'il est modifié, est dans le même commit).
#   besoin = transition d'un besoin de backlog.md (cadrage : ouverture du cadrage ; specifie <prd> : PRD validé, colonne PRD ; en-cours, en-revue, fait ; abandonner <raison> : raison dans la colonne Décisions) ;
#   decision = ligne D-<n+1> ajoutée au tableau des décisions, juste après la ligne du plus grand numéro. <id> et <besoin> : F-<n> ou NF-<n>. Seule la cellule visée de la ligne visée change (colonnes lues par
#   leur nom, comme statuts.sh) ; le texte d'une décision et la raison d'un abandon sont des données (neutralisés, 2 000 caractères au plus, « | » écrit « \| », jamais recopiés dans le message ni la sortie).
#   passation = texte ajouté aux Notes de l'issue (statut En cours exigé, statut inchangé, un commit qui ne contient que le fichier d'issue) : contexte <note> = note de passation du developer dont le contexte dépasse 60 %
#   (RG-27 : 40 lignes au plus, 300 caractères au plus par ligne, cinq rubriques dans cet ordre, lignes seules aux titres exacts « Fait : », « Décisions : », « Pièges : », « Fichiers et tests clés : », « Reste à faire : »,
#   rien avant la première), section « ### Note de passation (<date>) » ; consigne <faits> = faits relevés par la session après une sortie de consigne du developer (mêmes limites de lignes, aucune rubrique : une note du
#   developer est refusée, code 64), section « ### Faits relevés par la session (<date>, sortie de consigne) ». Le texte est une donnée (RG-30) : contrôles et C1 retirés, jamais évalué ni lu comme une option, toute ligne qui
#   commence par « VERDICT: » (casse comprise) ou par « # » (espaces de tête permis) refusée ; refus : « CONSIGNATION ECHEC : <raison> » (code 1), rien écrit ; la note et les faits ne sont jamais recopiés dans la sortie.
#   Enchaînement (RG-39) : demarrer d'une issue dont le besoin est Spécifié écrit aussi son passage à En cours, cloturer de la dernière issue d'un besoin En cours son passage à En revue (même commit, backlog.md
#   compris) ; jamais Fait ni Abandonnée. Le script consigne, il ne décide pas : fait et abandonner sont lancés sur décision de l'utilisateur (fait aussi quand BESOIN_FAIT_AUTO vaut oui, lu par la session).
#   Les statuts d'arrivée sont lus dans l'ordre du cycle de statuts.table et vérifiés contre ses transitions légales : aucun nom de statut n'est écrit ici.
# Règles : refus AVANT toute écriture (code 1, « CONSIGNATION ECHEC : <raison> ») sur main, master ou develop, HEAD détachée, autre fichier modifié ou non suivi, issue introuvable ou illisible, statut de départ inattendu ;
#   statuts.sh est lancé après l'écriture : une erreur qui vise l'issue ou son besoin remet les fichiers à l'identique, sans commit (erreur recopiée, code 1). Un seul commit, limité aux fichiers de l'étape.
#   Aucun push, aucune opération distante. Le script consigne, il ne décide pas : statuts des constats (--suivi) et fusion des doublons (--fusion) viennent de la session. Pour une étape de besoin ou une décision, une erreur de statuts.sh qui vise
#   le besoin nommé ou le backlog remet backlog.md à l'identique (pour en-cours et en-revue, l'avis A12 aussi) ; le commit ne contient que backlog.md.
# Sortie : dernière ligne « CONSIGNE <issue> <étape> : <statut> (<sha court>) » (code 0 ; suivie de « ; besoin <id> : <statut> » si le besoin a changé avec l'issue), « CONSIGNE <besoin> <transition> : <statut> (<sha court>) »,
#   « CONSIGNE D-<n> decision : <besoins> (<sha court>) », « CONSIGNE <issue> revue : CHANGEMENTS DEMANDÉS, limite atteinte (<statut>) »,
#   « CONSIGNATION ECHEC : <raison> » (code 1), « CONSIGNATION INCONNU : <rôle> » (rapport au verdict illisible, code 1, rien écrit) ; usage : code 64.
# Un rapport, une note, un fichier de revue sont des données non fiables : jamais évalués, caractères de contrôle retirés, marqueurs de structure préfixés de « > », 1 Mio au plus.
set -uo pipefail
export LC_ALL=C

racine="$(cd "$(dirname "$0")/.." && pwd)"
dossier_scripts="$(cd "$(dirname "$0")" && pwd)"
cd "$racine" || exit 1
# shellcheck source=lib-issues.sh
. "$dossier_scripts/lib-issues.sh"
# shellcheck source=lib-constats.sh
. "$dossier_scripts/lib-constats.sh"
# shellcheck source=lib-verdict.sh
. "$dossier_scripts/lib-verdict.sh" # lecture du verdict d'un rapport : les règles de verdict-revue.sh, jamais récrites ici
# shellcheck source=lib-besoins.sh
. "$dossier_scripts/lib-besoins.sh" # lecture et écriture de backlog.md : jamais d'autre lecteur du backlog ici

usage() { echo "Usage : $0 demarrer <issue> <branche> | en-revue <issue> | revue <issue> <n> unique <rapport> | revue <issue> <n> parallele <conformité> <qualité> <sécurité> | cloturer <issue> <sortie de fin-issue> | besoin <id> cadrage|specifie <prd>|en-cours|en-revue|fait|abandonner <raison> | decision <texte> <besoin>... | passation <issue> contexte <note> | passation <issue> consigne <faits>" >&2; exit 64; }
echec() { printf 'CONSIGNATION ECHEC : %s\n' "$1"; exit 1; }

# --- Besoins et décisions : formes acceptées, textes (RG-36, RG-43) ---------------------------------------------------------------------------------------
# besoin_id_valide <id> : F-<n> ou NF-<n>, chiffres seulement (9 au plus) : jamais une option, jamais un chemin.
besoin_id_valide() {
  local n
  case "$1" in F-*) n="${1#F-}" ;; NF-*) n="${1#NF-}" ;; *) return 1 ;; esac
  case "$n" in ''|*[!0-9]*) return 1 ;; esac
  [ "${#n}" -le 9 ]
}
# donnee_assainir <texte> : met dans $donnee le texte neutralisé (contrôles retirés, une seule ligne), sans espaces de bord, « | » écrit « \| » ; code 1 s'il est vide, 2 s'il dépasse 2 000 caractères
# (les octets de suite UTF-8 ne comptent pas). Le texte est une donnée : jamais évalué, jamais utilisé comme option ni comme motif.
donnee_assainir() {
  local CONSTAT_VALEUR_MAX=100000000 longueur
  constat_neutraliser "$1"; donnee="$neutre"
  donnee="${donnee#"${donnee%%[![:space:]]*}"}"; donnee="${donnee%"${donnee##*[![:space:]]}"}"
  [ -n "$donnee" ] || return 1
  longueur=$(( $(printf '%s' "$donnee" | tr -d '\200-\277' | wc -c) ))
  [ "$longueur" -le 2000 ] || return 2
  donnee="${donnee//|/\\|}"
}
donnee_verifier() { # donnee_verifier <texte> : $donnee ; texte vide : usage (code 64) ; texte trop long : refus
  donnee_assainir "$1"
  case $? in 1) usage ;; 2) echec "texte trop long" ;; esac
}

# --- Passation : note du developer et faits de la session (RG-27, RG-30, RG-31) -------------------------------------------------------------------------------
PASSATION_LIGNES_MAX=40; PASSATION_LIGNE_CARACTERES_MAX=300
IFS=';' read -r -a passation_titres <<< "Fait :;Décisions :;Pièges :;Fichiers et tests clés :;Reste à faire :" # les cinq rubriques de RG-27, dans l'ordre
# passation_preparer <contexte|consigne> <texte> : met dans $passation_corps les lignes neutralisées ; texte vide, ou rubrique dans des faits : usage (code 64) ; tout autre refus : CONSIGNATION ECHEC (rien n'est écrit).
passation_preparer() {
  local CONSTAT_VALEUR_MAX=100000000 sous="$1" texte="$2" ligne t avant esp i n=0 vide=1 rang=0 titre trouve
  texte="${texte%"${texte##*[!$'\n']}"}" # les sauts de ligne finaux ne comptent pas
  [ "${#texte}" -le 100000 ] || echec "texte trop long"
  passation_corps=""
  while IFS= read -r ligne || [ -n "$ligne" ]; do
    n=$((n + 1)); [ "$n" -le "$PASSATION_LIGNES_MAX" ] || echec "note de passation de plus de $PASSATION_LIGNES_MAX lignes"
    constat_neutraliser "$ligne"; ligne="$neutre"
    [ "$(printf '%s' "$ligne" | tr -d '\200-\277' | wc -c)" -le "$PASSATION_LIGNE_CARACTERES_MAX" ] || echec "ligne de la note de plus de $PASSATION_LIGNE_CARACTERES_MAX caractères"
    t="$ligne"; avant=""
    while [ "$t" != "$avant" ]; do # espaces ASCII et espaces Unicode de tête (NBSP, U+1680, U+2000 à U+200A, U+202F, U+205F, U+3000)
      avant="$t"; t="${t#"${t%%[![:space:]]*}"}"
      for esp in $'\302\240' $'\341\232\200' $'\342\200\200' $'\342\200\201' $'\342\200\202' $'\342\200\203' $'\342\200\204' $'\342\200\205' $'\342\200\206' $'\342\200\207' $'\342\200\210' $'\342\200\211' $'\342\200\212' $'\342\200\257' $'\342\201\237' $'\343\200\200'; do t="${t#"$esp"}"; done
    done
    case "$t" in "#"*) echec "ligne de la note qui commence par VERDICT: ou #" ;; esac
    [ "$(printf '%s' "${t:0:8}" | tr 'a-z' 'A-Z')" != "VERDICT:" ] || echec "ligne de la note qui commence par VERDICT: ou #"
    [ -z "$t" ] || vide=0
    passation_corps="$passation_corps${passation_corps:+$'\n'}$ligne"
  done <<< "$texte"
  [ "$vide" -eq 0 ] || usage
  trouve=0
  while IFS= read -r ligne; do
    for titre in "${passation_titres[@]}"; do
      [ "$ligne" = "$titre" ] || continue
      [ "$sous" = contexte ] || usage # les faits de la session n'acceptent aucune note du developer
      [ "$rang" -lt "${#passation_titres[@]}" ] && [ "${passation_titres[$rang]}" = "$titre" ] || echec "rubriques de la note de passation absentes ou dans le désordre"
      rang=$((rang + 1)); trouve=1
    done
    if [ "$trouve" -eq 0 ] && [ "$sous" = contexte ]; then
      t="${ligne#"${ligne%%[![:space:]]*}"}"; [ -z "$t" ] || echec "texte de la note avant la première rubrique"
    fi
  done <<< "$passation_corps"
  [ "$sous" = consigne ] || [ "$rang" -eq "${#passation_titres[@]}" ] || echec "rubriques de la note de passation absentes ou dans le désordre"
}

# --- Arguments ---------------------------------------------------------------------------------------------------------------------------
[ $# -ge 1 ] || usage
etape="$1"; shift
case "$etape" in demarrer|en-revue|revue|cloturer|besoin|decision|passation) ;; *) usage ;; esac
pos=(); suivi=(); fusion=()
case "$etape" in besoin|decision|passation) pos=("$@"); set -- ;; esac # texte, raison, note et faits sont des données : jamais lus comme des options
while [ $# -gt 0 ]; do
  case "$1" in
    --suivi|--fusion) { [ "$etape" = revue ] && [ $# -ge 2 ]; } || usage
      if [ "$1" = --suivi ]; then suivi+=("$2"); else fusion+=("$2"); fi; shift 2 ;;
    -) pos+=("$1"); shift ;;
    -*) usage ;;
    *) pos+=("$1"); shift ;;
  esac
done
[ "${#pos[@]}" -ge 1 ] || usage
id="${pos[0]}"
case "$etape" in besoin|decision) ;; *) case "$id" in ''|*[!A-Za-z0-9._-]*|*..*) usage ;; esac ;; esac
case "$etape" in
  demarrer) [ "${#pos[@]}" -eq 2 ] || usage; branche="${pos[1]}"
    case "$branche" in ''|-*|/*|*[!A-Za-z0-9._/-]*|*..*) usage ;; esac
    { [ "${#branche}" -le 200 ] && git check-ref-format "refs/heads/$branche"; } || usage ;;
  en-revue) [ "${#pos[@]}" -eq 1 ] || usage ;;
  cloturer) [ "${#pos[@]}" -eq 2 ] || usage ;;
  besoin) [ "${#pos[@]}" -ge 2 ] && besoin_id_valide "$id" || usage
    transition="${pos[1]}"
    case "$transition" in
      cadrage|en-cours|en-revue|fait) [ "${#pos[@]}" -eq 2 ] || usage ;;
      specifie) [ "${#pos[@]}" -eq 3 ] || usage; prd="${pos[2]}"; prd_chemin_valide "$prd" || usage; case "$prd" in *..*) usage ;; esac ;;
      abandonner) [ "${#pos[@]}" -eq 3 ] || usage; donnee_verifier "${pos[2]}" ;; # la raison est la donnée
      *) usage ;;
    esac ;;
  passation) [ "${#pos[@]}" -eq 3 ] || usage; passation_sous="${pos[1]}"
    case "$passation_sous" in contexte|consigne) ;; *) usage ;; esac
    passation_preparer "$passation_sous" "${pos[2]}" ;;
  decision) [ "${#pos[@]}" -ge 2 ] || usage
    donnee_verifier "${pos[0]}"; id=""
    besoins=()
    for b in "${pos[@]:1}"; do
      besoin_id_valide "$b" || usage
      case " ${besoins[*]-} " in *" $b "*) ;; *) besoins+=("$b") ;; esac # doublons retirés, ordre conservé
    done ;;
  revue) [ "${#pos[@]}" -ge 4 ] || usage; n="${pos[1]}"; mode="${pos[2]}"
    case "$n" in ''|0*|*[!0-9]*) usage ;; esac
    [ "${#n}" -le 3 ] || usage
    case "$mode" in
      unique) [ "${#pos[@]}" -eq 4 ] && [ "${pos[3]}" != "-" ] || usage ;; # le seul rapport est obligatoire
      parallele) [ "${#pos[@]}" -eq 6 ] && { [ "${pos[3]}" != "-" ] || [ "${pos[4]}" != "-" ] || [ "${pos[5]}" != "-" ]; } || usage ;; # au moins un rapport
      *) usage ;;
    esac ;;
esac

# --suivi <num>=corrigé | <num>=refusé:<raison> ; la raison est neutralisée plus loin (vide après neutralisation : usage).
for v in ${suivi[@]+"${suivi[@]}"}; do
  num="${v%%=*}"
  case "$num" in ''|*[!0-9]*) usage ;; esac
  { [ "${#v}" -le 600 ] && [ "${#num}" -le 6 ]; } || usage
  case "${v#*=}" in corrigé|refusé:?*) ;; *) usage ;; esac
done

# --fusion <num>+<num> : deux numéros distincts, en mode parallele seulement.
for v in ${fusion[@]+"${fusion[@]}"}; do
  [ "${#v}" -le 13 ] || usage
  case "$v" in *[!0-9+]*|+*|*+|*+*+*) usage ;; esac
  case "$v" in *+*) ;; *) usage ;; esac
  [ "${v%%+*}" != "${v#*+}" ] || usage
  [ "${pos[2]:-}" = parallele ] || usage
done

# --- Table des statuts : les noms d'arrivée viennent de l'ordre du cycle, jamais d'un texte écrit ici ------------------------------------------
table_exiger
[ "${#statuts_issues[@]}" -ge 4 ] || echec "table des statuts incompatible (le cycle d'une issue a moins de quatre statuts)"
{ [ "$etape" != besoin ] || [ "${#statuts_besoins[@]}" -ge 6 ]; } || echec "table des statuts incompatible (le cycle d'un besoin a moins de six statuts)"

# transition_legale <de> <vers> [issue|besoin] : vrai si statuts.table autorise la transition (d'une issue par défaut).
transition_legale() {
  local i
  for i in "${!tr_de[@]}"; do
    [ "${tr_entite[$i]}" = "${3:-issue}" ] && [ "${tr_de[$i]}" = "$1" ] && [ "${tr_vers[$i]}" = "$2" ] && return 0
  done
  return 1
}

# --- Refus avant toute écriture : branche, arbre -----------------------------------------------------------------------------------------------
branche_courante="$(git symbolic-ref --short -q HEAD 2>/dev/null)" || echec "HEAD détachée : aucune branche de travail"
case "$branche_courante" in main|master|develop) echec "branche protégée" ;; esac
# Seul le recueil des constats récurrents peut être modifié avant la clôture (il part dans son commit) ; tout autre fichier modifié ou non suivi est refusé.
fichier_permis=""; [ "$etape" != cloturer ] || fichier_permis="docs/constats-recurrents.md"
autres="$(git --no-optional-locks status --porcelain=v1 -z --untracked-files=all 2>/dev/null | tr '\0' '\n'; exit "${PIPESTATUS[0]}")" || echec "dépôt Git illisible"
while IFS= read -r ligne; do
  [ -n "$ligne" ] || continue
  [ -n "$fichier_permis" ] && [ "${ligne:3}" = "$fichier_permis" ] || echec "l'arbre contient d'autres modifications"
done <<< "$autres"

# --- Issue ---------------------------------------------------------------------------------------------------------------------------------
besoin=""; besoins_vises=(); avis_a12=0
# issue_charger : l'issue de l'étape (idx, fichier_issue, statut_courant, besoin) ; refus si elle est introuvable, en double ou illisible. Les étapes de besoin et de décision n'ont pas d'issue.
issue_charger() {
  issues_en_tetes_charger
  idx=-1; trouvees=0
  for i in "${!ent_ids[@]}"; do
    [ "${ent_ids[$i]}" = "$id" ] || continue
    idx="$i"; trouvees=$((trouvees + 1))
  done
  [ "$trouvees" -ge 1 ] || echec "issue introuvable"
  [ "$trouvees" -eq 1 ] || echec "identifiant d'issue en double"
  fichier_issue="${ent_fichiers[$idx]}"
  { [ -z "${ent_refus[$idx]}" ] && [ "${ent_ok[$idx]}" -eq 1 ]; } || echec "fichier d'issue illisible"
  statut_courant="${ent_statuts[$idx]}"
  besoin="${ent_besoins[$idx]}"
  table_nettoyer "$besoin"; [ -z "$nettoye" ] || besoins_vises=("$nettoye")
}
case "$etape" in besoin|decision) ;; *) issue_charger ;; esac

tmp="$(mktemp -d "${TMPDIR:-/tmp}/consigner.XXXXXX")" || echec "dossier temporaire impossible"
trap 'rm -rf "$tmp"' EXIT

# statut_requis <rang> : refuse si le statut courant de l'issue n'est pas le statut de ce rang du cycle.
statut_requis() {
  [ "$statut_courant" = "${statuts_issues[$1]}" ] || { constat_neutraliser "$statut_courant"; echec "statut de l'issue « $neutre » au lieu de « ${statuts_issues[$1]} »"; }
}

# transition_issue <rang de départ> <rang d'arrivée> : refuse si le statut courant n'est pas celui du rang de départ ou si la table n'autorise pas la transition ; met le statut d'arrivée dans $arrivee.
transition_issue() {
  local de="${statuts_issues[$1]}" vers="${statuts_issues[$2]}"
  statut_requis "$1"
  transition_legale "$de" "$vers" || echec "transition « $de » vers « $vers » absente de statuts.table"
  arrivee="$vers"
}

# entete_ecrire <source> <sortie> <clé=valeur>... : copie le fichier d'issue en remplaçant ces champs de l'en-tête (un champ absent est une erreur, rien n'est écrit) ; la liste en tirets d'un champ
# remplacé est retirée. Si $note_notes n'est pas vide, cette ligne est ajoutée à la fin de la section « ## Notes » (section créée si elle manque).
note_notes=""
entete_ecrire() {
  local src="$1" sortie="$2" paires="" p; shift 2
  for p in "$@"; do paires="$paires${paires:+$'\002'}${p%%=*}"$'\001'"${p#*=}"; done
  PAIRES="$paires" NOTE="$note_notes" awk '
    function fin_notes() { if (notes) { print note; printf "%s", blancs; blancs = ""; notes = 0; note_fait = 1 } }
    BEGIN { note = ENVIRON["NOTE"]; n = split(ENVIRON["PAIRES"], p, "\002"); for (i = 1; i <= n; i++) { split(p[i], kv, "\001"); cle[i] = kv[1]; val[i] = kv[2] } }
    NR == 1 { if ($0 != "---") exit 3; print; entete = 1; next }
    entete && $0 == "---" { for (i = 1; i <= n; i++) if (!(i in fait)) exit 4; entete = 0; print; next }
    entete {
      if (saut) { if ($0 ~ /^[[:space:]]*-[[:space:]]+/) next; saut = 0 }
      for (i = 1; i <= n; i++) if (!(i in fait) && index($0, cle[i] ":") == 1) {
        v = $0; sub(/^[^:]*:[[:space:]]*/, "", v); print cle[i] ": " val[i]; fait[i] = 1; if (v == "") saut = 1; next }
      print; next }
    {
      if (note != "" && !note_fait) {
        if (notes && $0 ~ /^##?[[:space:]]/) fin_notes()
        if ($0 ~ /^##[[:space:]]+Notes[[:space:]]*$/) { print; notes = 1; next }
        if (notes) { if ($0 ~ /^[[:space:]]*$/) { blancs = blancs $0 "\n"; next } printf "%s", blancs; blancs = "" }
      }
      print
    }
    END {
      if (entete) exit 5
      if (note != "" && !note_fait) { if (notes) fin_notes(); else { print ""; print "## Notes"; print note } }
    }
  ' "$src" > "$sortie" || echec "champ absent ou en-tête illisible dans le fichier d'issue"
}

# --- Revue : fichier de revue, tableau de suivi, verdict ----------------------------------------------------------------------------------------
fichier_revue="docs/reviews/$id.md"
revue_existait=0; revue_ecrite=0; issue_modifiee=0
CONSTATS_PAR_RAPPORT_MAX=200 # au-delà, le rapport est refusé (borne du tableau)
RESUME_MAX=200               # caractères d'un résumé de constat (RG-20)

# Tableau « Suivi des constats » : tableaux parallèles, une case par ligne ; t_new = rapports (rangs) qui ont ajouté ou fusionné la ligne dans cette étape.
t_num=(); t_grav=(); t_txt=(); t_rel=(); t_stat=(); t_iter=(); t_new=()
t_colonnes=0          # 5 (mode unique) ou 6 (mode parallele : colonne « Relecteurs ») ; t_ligne_entete, t_ligne_fin : bornes du tableau dans rv_lignes
rv_lignes=()          # lignes du fichier de revue existant
cel=()

# cellules <ligne de tableau> : met dans cel les cellules, sans espaces de bord ; « \| » reste écrit « \| » (barre littérale).
cellules() {
  local l="$1" k c
  l="${l//\\|/$'\001'}"
  l="${l#"${l%%[![:space:]]*}"}"; l="${l%"${l##*[![:space:]]}"}"
  l="${l#|}"; l="${l%|}"
  IFS='|' read -r -a cel <<< "$l|x"
  cel=("${cel[@]:0:${#cel[@]}-1}")
  for k in "${!cel[@]}"; do
    c="${cel[$k]//$'\001'/\\|}"
    c="${c#"${c%%[![:space:]]*}"}"; cel[$k]="${c%"${c##*[![:space:]]}"}"
  done
}

# revue_lire : lit le fichier de revue existant dans rv_lignes et son tableau dans t_* ; code 1 si le tableau est absent ou illisible.
revue_lire() {
  local l i=-1 k n
  rv_lignes=(); t_num=(); t_grav=(); t_txt=(); t_rel=(); t_stat=(); t_iter=(); t_new=()
  while IFS= read -r l || [ -n "$l" ]; do rv_lignes+=("$l"); done < "$fichier_revue"
  n="${#rv_lignes[@]}"
  for k in "${!rv_lignes[@]}"; do [ "${rv_lignes[$k]}" = "## Suivi des constats" ] && { i="$k"; break; }; done
  [ "$i" -ge 0 ] || return 1
  i=$((i + 1))
  while [ "$i" -lt "$n" ]; do
    case "${rv_lignes[$i]}" in "|"*) break ;; "## "*) return 1 ;; esac
    i=$((i + 1))
  done
  [ "$i" -lt "$n" ] || return 1
  t_ligne_entete="$i"
  cellules "${rv_lignes[$i]}"; t_colonnes="${#cel[@]}"
  case "$t_colonnes" in 5) ;; 6) [ "${cel[3]}" = "Relecteurs" ] || return 1 ;; *) return 1 ;; esac
  i=$((i + 1))
  case "${rv_lignes[$i]:-}" in "|"*) ;; *) return 1 ;; esac
  i=$((i + 1))
  while [ "$i" -lt "$n" ]; do
    case "${rv_lignes[$i]}" in "|"*) ;; *) break ;; esac
    cellules "${rv_lignes[$i]}"
    [ "${#cel[@]}" -eq "$t_colonnes" ] || return 1
    t_num+=("${cel[0]}"); t_grav+=("${cel[1]}"); t_txt+=("${cel[2]}")
    if [ "$t_colonnes" -eq 5 ]; then t_rel+=(""); t_stat+=("${cel[3]}"); t_iter+=("${cel[4]}"); else t_rel+=("${cel[3]}"); t_stat+=("${cel[4]}"); t_iter+=("${cel[5]}"); fi
    t_new+=("")
    i=$((i + 1))
  done
  t_ligne_fin="$i"
}

# revue_derniere_iteration : met dans $rv_derniere le plus grand n des lignes « ## Itération <n> (… » du fichier existant (0 s'il n'y en a pas).
revue_derniere_iteration() {
  local l k
  rv_derniere=0
  for l in "${rv_lignes[@]}"; do
    case "$l" in
      "## Itération "[0-9]*" ("*) k="${l#"## Itération "}"; k="${k%% (*}"; case "$k" in *[!0-9]*) ;; *) [ "$k" -le "$rv_derniere" ] || rv_derniere="$k" ;; esac ;;
    esac
  done
}

# table_ajouter <gravité> <résumé déjà neutralisé et échappé> <relecteur> <rang du rapport> : ajoute une ligne « ouvert », numérotée à la suite du plus grand numéro entier du tableau.
table_ajouter() {
  local k max=0
  for k in "${t_num[@]+"${t_num[@]}"}"; do case "$k" in ''|*[!0-9]*) ;; *) [ "$k" -le "$max" ] || max="$k" ;; esac; done
  t_num+=("$((max + 1))"); t_grav+=("$1"); t_txt+=("$2"); t_rel+=("$3"); t_stat+=("ouvert"); t_iter+=("-"); t_new+=(" $4 ")
}

# table_ligne <rang> : la ligne de tableau (sur la sortie standard).
table_ligne() {
  if [ "$t_colonnes" -eq 5 ]; then printf '| %s | %s | %s | %s | %s |\n' "${t_num[$1]}" "${t_grav[$1]}" "${t_txt[$1]}" "${t_stat[$1]}" "${t_iter[$1]}"
  else printf '| %s | %s | %s | %s | %s | %s |\n' "${t_num[$1]}" "${t_grav[$1]}" "${t_txt[$1]}" "${t_rel[$1]}" "${t_stat[$1]}" "${t_iter[$1]}"; fi
}

# mot_absence_debut <texte> <aucun|néant> : vrai si le texte commence par « aucune » ou « aucun » (avec « néant » si le second argument est « neant »), casse ignorée (lettres ASCII et É/é seulement),
# et que le mot est suivi d'une fin de texte ou d'un caractère qui n'est ni lettre ASCII ni lettre accentuée. Comparaison littérale (patrons de `case` fixes, jamais le texte lu comme motif ni évalué).
mot_absence_debut() {
  local t="$1" apres=""
  case "$t" in
    [Aa][Uu][Cc][Uu][Nn][Ee]*) apres="${t#[Aa][Uu][Cc][Uu][Nn][Ee]}" ;;
    [Aa][Uu][Cc][Uu][Nn]*) apres="${t#[Aa][Uu][Cc][Uu][Nn]}" ;;
    [Nn]é[Aa][Nn][Tt]*) [ "$2" = neant ] || return 1; apres="${t#[Nn]é[Aa][Nn][Tt]}" ;;
    [Nn]É[Aa][Nn][Tt]*) [ "$2" = neant ] || return 1; apres="${t#[Nn]É[Aa][Nn][Tt]}" ;;
    *) return 1 ;;
  esac
  case "$apres" in
    ''|[!A-Za-z]*) ;;
    *) return 1 ;;
  esac
  case "$apres" in
    à*|â*|ä*|ç*|é*|è*|ê*|ë*|î*|ï*|ô*|ö*|ù*|û*|ü*|ÿ*|œ*|æ*|À*|Â*|Ä*|Ç*|É*|È*|Ê*|Ë*|Î*|Ï*|Ô*|Ö*|Ù*|Û*|Ü*|Ÿ*|Œ*|Æ*) return 1 ;;
  esac
  return 0
}

# ligne_absence <reste de la ligne après la gravité> : vrai si la ligne ne dit qu'une absence (PRD 026, RG-01 à RG-03) : la parenthèse de gravité (directement après la gravité) commence par aucun ou aucune,
# ou le texte (après la parenthèse éventuelle, espaces, « : », « . » et « - » de tête retirés) commence par aucun, aucune ou néant (liste fermée). Tout le reste est un constat, y compris un texte vide (RG-04).
ligne_absence() {
  local r="${1#"${1%%[![:space:]]*}"}" dans
  case "$r" in
    "("*) dans="${r#(}"; mot_absence_debut "$dans" aucun && return 0; r="${dans#*)}"; [ "$r" != "$dans" ] || r="" ;;
  esac
  r="${r#"${r%%[![:space:]:.-]*}"}"
  mot_absence_debut "$r" neant
}

# note_absence_ignoree <gravité> <reste de la ligne> : une note sur la sortie d'erreur, une seule ligne, pour une ligne de gravité ignorée (PRD 026, RG-12) : l'extrait (parenthèse et texte, espaces, « : », « . » et « - » de tête
# retirés) est une donnée non fiable : neutralisé comme un résumé (contrôles, C1, bidirectionnels), séparateurs de ligne Unicode U+2028 et U+2029 remplacés par une espace, 40 caractères au plus puis « ... » si la ligne est coupée.
# Rien n'est évalué ; la note n'est écrite ni au tableau, ni au fichier de revue, ni dans le commit ; elle ne change ni le code de sortie ni la sortie standard.
note_absence_ignoree() {
  local x="$2" court long
  x="${x#"${x%%[![:space:]:.-]*}"}"
  x="$(LC_ALL=C; x="${x//$'\xe2\x80\xa8'/ }"; printf '%s' "${x//$'\xe2\x80\xa9'/ }")"
  CONSTAT_VALEUR_MAX=41; constat_neutraliser "$x"; long="$neutre"
  CONSTAT_VALEUR_MAX=40; constat_neutraliser "$x"; court="$neutre"
  [ "$court" = "$long" ] || court="${court%…}..."
  printf 'consigner.sh : ligne de gravité sans constat ignorée : %s %s\n' "$1" "$court" >&2
}

# constats_ajouter <rapport assaini> <relecteur> <rang> : une ligne du tableau par constat (BLOQUANT, IMPORTANT ou MINEUR en tête de ligne dans « ## Constats »), résumé neutralisé, tronqué, « | » échappé.
# Une ligne de gravité qui dit une absence (« BLOQUANT : aucun. », « MINEUR (aucune action requise) : », liste fermée aucun, aucune, néant : ligne_absence) n'est pas un constat : ni ligne de tableau, ni numéro,
# ni compte dans CONSTATS_PAR_RAPPORT_MAX (PRD 026, RG-05) ; elle reste dans le texte du rapport recopié au fichier de revue, et une note sur la sortie d'erreur la signale (RG-12 : note_absence_ignoree). Un constat dont « aucun » vient plus loin reste un constat.
constats_ajouter() {
  local ligne grav reste n=0
  while IFS= read -r ligne; do
    grav="${ligne%%[!A-Z]*}"; reste="${ligne#"$grav"}"
    if ligne_absence "$reste"; then note_absence_ignoree "$grav" "$reste"; continue; fi
    n=$((n + 1)); [ "$n" -le "$CONSTATS_PAR_RAPPORT_MAX" ] || echec "plus de $CONSTATS_PAR_RAPPORT_MAX constats dans un rapport"
    reste="${reste#"${reste%%[![:space:]:.-]*}"}"
    CONSTAT_VALEUR_MAX="$RESUME_MAX"; constat_neutraliser "$reste"
    table_ajouter "$grav" "${neutre//|/\\|}" "$2" "$3"
  done < <(awk '
    /^##[ \t]+Constats[ \t]*$/ { dans = 1; next }
    /^##[ \t]/ { dans = 0 }
    dans && match($0, /^(BLOQUANT|IMPORTANT|MINEUR)/) { if (substr($0, RLENGTH + 1, 1) !~ /[A-Za-z]/) print }' "$1")
}

# suivi_appliquer : applique les options --suivi (statut et itération n sur la ligne nommée) ; un numéro absent du tableau ou une raison vide après neutralisation est une erreur d'usage (code 64).
suivi_appliquer() {
  local v num val k trouve
  for v in ${suivi[@]+"${suivi[@]}"}; do
    num="${v%%=*}"; val="${v#*=}"; trouve=-1
    for k in "${!t_num[@]}"; do [ "${t_num[$k]}" = "$num" ] && { trouve="$k"; break; }; done
    [ "$trouve" -ge 0 ] || { echo "Usage : --suivi $num : ce numéro n'est pas au tableau de suivi" >&2; exit 64; }
    case "$val" in
      refusé:*) CONSTAT_VALEUR_MAX="$RESUME_MAX"; constat_neutraliser "${val#refusé:}"; neutre="${neutre#"${neutre%%[![:space:]]*}"}"; neutre="${neutre%"${neutre##*[![:space:]]}"}"
        [ -n "$neutre" ] || { echo "Usage : --suivi $num : raison vide" >&2; exit 64; }
        val="refusé (${neutre//|/\\|})" ;;
    esac
    t_stat[$trouve]="$val"; t_iter[$trouve]="$n"
  done
}

# constat_bi_ouvert : vrai si une ligne BLOQUANT ou IMPORTANT du tableau est ouverte ; met son rang dans $bi (la première, dans l'ordre du tableau).
constat_bi_ouvert() {
  local k
  for k in "${!t_num[@]}"; do
    case "${t_grav[$k]}" in BLOQUANT|IMPORTANT) case "${t_stat[$k]}" in ouvert*) bi="$k"; return 0 ;; esac ;; esac
  done
  return 1
}

# constat_bi_nouveau <rang du rapport> : vrai si ce rapport a ajouté une ligne BLOQUANT ou IMPORTANT (même fermée par --suivi) ; met son rang dans $bi.
constat_bi_nouveau() {
  local k
  for k in "${!t_num[@]}"; do
    case "${t_grav[$k]}" in BLOQUANT|IMPORTANT) case "${t_new[$k]}" in *" $1 "*) bi="$k"; return 0 ;; esac ;; esac
  done
  return 1
}

# assainir <fichier> : le texte sans caractère de contrôle (ASCII hors saut de ligne, tabulation remplacée par une espace, C1 U+0080 à U+009F, contrôles bidirectionnels), comme constat_neutraliser (lib-constats.sh).
assainir() {
  tr -d '\000-\010\013-\037\177' < "$1" | tr '\011' ' ' | awk '{ gsub(/\302[\200-\237]|\342\200[\216\217\252-\256]|\342\201[\246-\251]/, ""); print }'
}

# corps_rapport : sur l'entrée standard (rapport assaini), le rapport sans sa première ligne (VERDICT:) ni les lignes vides de tête ; toute ligne qui imiterait une structure du fichier de revue
# (ligne VERDICT:, titre d'itération, de relecteur, de suivi ou de carte, verdict de l'itération ou du relecteur, commit relu, note de la session) est préfixée de « > » (CS-08).
corps_rapport() {
  awk '
    NR == 1 { next }
    { l = tolower($0); sub(/^[ \t]+/, "", l) }
    l ~ /^verdict/ || l ~ /^#+[ \t]*it..?ration/ || l ~ /^#+[ \t]*relecteur/ || l ~ /^#+[ \t]*pour[ \t]+l.*humain/ || l ~ /^#+[ \t]*suivi[ \t]+des[ \t]+constats/ || l ~ /^commit[ \t]+relu/ || l ~ /^note[ \t]+de[ \t]+la[ \t]+session/ { $0 = "> " $0 }
    debut || NF { debut = 1; print }'
}

# verdict_rapport <fichier> : met dans $verdict_rapport le verdict de la première ligne du rapport (APPROUVÉ ou CHANGEMENTS DEMANDÉS) ; code 1 pour INCONNU (fichier refusé, trop gros, illisible, première ligne invalide).
# La première ligne seule est lue (copie d'une ligne dans un fichier temporaire, lue par lib-verdict.sh) : une ligne « VERDICT: » citée plus bas dans le rapport est recopiée préfixée de « > » (CS-08), elle ne rend pas le verdict ambigu.
verdict_rapport() {
  verdict_rapport=""
  fichier_motif_refus "$1"
  [ -z "$motif_refus" ] || return 1
  head -n 1 "$1" > "$tmp/premiere-ligne" 2>/dev/null || return 1
  verdict_lire "$tmp/premiere-ligne" || return 1
  verdict_rapport="$verdict"
}

# iteration_max : met dans $max_iterations la valeur de MAX_ITERATIONS_REVUE (config-factory.sh, jamais relue ici).
iteration_max() {
  max_iterations="$("$dossier_scripts/config-factory.sh" --max-iterations 2>/dev/null)" || echec "MAX_ITERATIONS_REVUE invalide"
  case "$max_iterations" in ''|*[!0-9]*) echec "MAX_ITERATIONS_REVUE invalide" ;; esac
}

# retenu_relecteur <titre de section> : met dans $retenu le dernier verdict retenu du relecteur (valeur de sa ligne « Verdict du relecteur » dans sa dernière section, CHANGEMENTS DEMANDÉS si une
# note d'abaissement de la session suit dans cette section) ; code 1 s'il n'a aucune section lisible. Les lignes du fichier qui imitent ces marqueurs ont été préfixées de « > » à l'écriture.
retenu_relecteur() {
  local k trouve=-1 n_lignes="${#rv_lignes[@]}"
  for k in "${!rv_lignes[@]}"; do [ "${rv_lignes[$k]}" = "### Relecteur : $1" ] && trouve="$k"; done
  [ "$trouve" -ge 0 ] || return 1
  case "${rv_lignes[$((trouve + 1))]:-}" in
    "Verdict du relecteur : APPROUVÉ") retenu="APPROUVÉ" ;;
    "Verdict du relecteur : CHANGEMENTS DEMANDÉS") retenu="CHANGEMENTS DEMANDÉS" ;;
    *) return 1 ;;
  esac
  for ((k = trouve + 2; k < n_lignes; k++)); do
    case "${rv_lignes[$k]}" in
      "## "*|"### "*) break ;;
      "Note de la session : verdict abaissé ("*) retenu="CHANGEMENTS DEMANDÉS" ;;
    esac
  done
}

# gravite_rang <gravité> : 3 BLOQUANT, 2 IMPORTANT, 1 MINEUR, 0 sinon (dans $rang_gravite).
gravite_rang() { case "$1" in BLOQUANT) rang_gravite=3 ;; IMPORTANT) rang_gravite=2 ;; MINEUR) rang_gravite=1 ;; *) rang_gravite=0 ;; esac; }

# fusion_appliquer : fusionne les lignes nommées par --fusion <a>+<b> (décidées par la session) : la ligne de rang le plus bas reste, à la gravité la plus haute, relecteurs réunis, ouverte si l'une des deux l'est ;
# l'autre disparaît. Un numéro absent du tableau, ou déjà fusionné, est une erreur d'usage (code 64).
fusion_appliquer() {
  local f a b ia ib k garde retire ga gb item reste
  local n_num n_grav n_txt n_rel n_stat n_iter n_new
  for f in ${fusion[@]+"${fusion[@]}"}; do
    a="${f%%+*}"; b="${f#*+}"; ia=-1; ib=-1
    for k in "${!t_num[@]}"; do [ "${t_num[$k]}" = "$a" ] && ia="$k"; [ "${t_num[$k]}" = "$b" ] && ib="$k"; done
    { [ "$ia" -ge 0 ] && [ "$ib" -ge 0 ]; } || { echo "Usage : --fusion $a+$b : numéro absent du tableau de suivi" >&2; exit 64; }
    if [ "$ia" -lt "$ib" ]; then garde="$ia"; retire="$ib"; else garde="$ib"; retire="$ia"; fi
    gravite_rang "${t_grav[$garde]}"; ga="$rang_gravite"; gravite_rang "${t_grav[$retire]}"; gb="$rang_gravite"
    [ "$gb" -le "$ga" ] || t_grav[$garde]="${t_grav[$retire]}"
    reste="${t_rel[$retire]}"
    while [ -n "$reste" ]; do
      item="${reste%%, *}"; case "$reste" in *", "*) reste="${reste#*, }" ;; *) reste="" ;; esac
      case ", ${t_rel[$garde]}, " in *", $item, "*) ;; *) t_rel[$garde]="${t_rel[$garde]:+${t_rel[$garde]}, }$item" ;; esac
    done
    case "${t_stat[$retire]}" in ouvert*) t_stat[$garde]="ouvert"; t_iter[$garde]="-" ;; esac
    t_new[$garde]="${t_new[$garde]}${t_new[$retire]}"
    t_num[$retire]="" # la ligne retirée est reconnue à son numéro vide, puis les tableaux sont reconstruits
    n_num=(); n_grav=(); n_txt=(); n_rel=(); n_stat=(); n_iter=(); n_new=()
    for k in "${!t_num[@]}"; do
      [ -n "${t_num[$k]}" ] || continue
      n_num+=("${t_num[$k]}"); n_grav+=("${t_grav[$k]}"); n_txt+=("${t_txt[$k]}"); n_rel+=("${t_rel[$k]}"); n_stat+=("${t_stat[$k]}"); n_iter+=("${t_iter[$k]}"); n_new+=("${t_new[$k]}")
    done
    t_num=("${n_num[@]}"); t_grav=("${n_grav[@]}"); t_txt=("${n_txt[@]}"); t_rel=("${n_rel[@]}"); t_stat=("${n_stat[@]}"); t_iter=("${n_iter[@]}"); t_new=("${n_new[@]}")
  done
}

etape_revue() {
  local nb_rapports date_jour k s rapport derniere_ligne corps_vide
  local agents=(code-reviewer-conformite code-reviewer-qualite code-reviewer-securite)
  local titres=("conformité et tests" "qualité" "sécurité") courts=(conformité qualité sécurité)
  local v_script=() v_retenu=() v_note=() donne=()
  titre="$(issue_champ "$fichier_issue" titre)"; constat_neutraliser "$titre"; titre="$neutre"
  if [ "$mode" = unique ]; then nb_rapports=1; agents=(code-reviewer); titres=(""); courts=(""); colonnes=5; else nb_rapports=3; colonnes=6; fi
  # Verdicts des rapports donnés (un rapport illisible ou trop gros : INCONNU, rien n'est écrit) ; « - » = relecteur non relancé.
  for ((s = 0; s < nb_rapports; s++)); do
    rapport="${pos[$((3 + s))]}"; v_script+=(""); v_retenu+=(""); v_note+=(""); donne+=(0)
    [ "$rapport" != "-" ] || continue
    verdict_rapport "$rapport" || { printf 'CONSIGNATION INCONNU : %s\n' "${agents[$s]}"; exit 1; }
    v_script[$s]="$verdict_rapport"; v_retenu[$s]="$verdict_rapport"; donne[$s]=1
  done
  iteration_max
  t_colonnes="$colonnes"
  if [ "$n" -eq 1 ]; then
    [ ! -e "$fichier_revue" ] || echec "fichier de revue déjà présent"
  else
    [ -f "$fichier_revue" ] && [ ! -L "$fichier_revue" ] || echec "fichier de revue absent"
    fichier_motif_refus "$fichier_revue"; [ -z "$motif_refus" ] || echec "fichier de revue illisible ($motif_refus)"
    verdict_lire "$fichier_revue" 1 || echec "fichier de revue existant illisible (ligne VERDICT:)"
    revue_lire || echec "tableau de suivi du fichier de revue illisible"
    [ "$t_colonnes" -eq "$colonnes" ] || echec "fichier de revue d'un autre mode (colonne Relecteurs)"
    revue_derniere_iteration
    [ "$n" -eq $((rv_derniere + 1)) ] || echec "itération attendue : $((rv_derniere + 1))"
  fi
  for ((s = 0; s < nb_rapports; s++)); do
    [ "${donne[$s]}" -eq 0 ] || continue
    { [ "$n" -gt 1 ] && retenu_relecteur "${titres[$s]}"; } || echec "aucun verdict retenu pour le relecteur ${titres[$s]}"
    v_retenu[$s]="$retenu"
  done
  date_jour="$(date +%Y-%m-%d)"; commit_relu="$(git rev-parse HEAD)"
  for ((s = 0; s < nb_rapports; s++)); do
    [ "${donne[$s]}" -eq 1 ] || continue
    assainir "${pos[$((3 + s))]}" > "$tmp/assaini$s"
    constats_ajouter "$tmp/assaini$s" "${courts[$s]}" "$s"
  done
  suivi_appliquer
  fusion_appliquer
  # Règle 6 (RG-21) : un APPROUVÉ est abaissé quand le rapport porte un BLOQUANT ou IMPORTANT (même clos par --suivi) ; jamais l'inverse, un CHANGEMENTS DEMANDÉS n'est jamais relevé.
  note=""; verdict_global="APPROUVÉ"
  for ((s = 0; s < nb_rapports; s++)); do
    if [ "${donne[$s]}" -eq 1 ] && [ "${v_retenu[$s]}" = "APPROUVÉ" ] && constat_bi_nouveau "$s"; then
      v_retenu[$s]="CHANGEMENTS DEMANDÉS"; v_note[$s]="Note de la session : verdict abaissé (constat ${t_num[$bi]}, ${t_grav[$bi]})"
    fi
    [ "${v_retenu[$s]}" = "APPROUVÉ" ] || verdict_global="CHANGEMENTS DEMANDÉS"
  done
  if [ "$verdict_global" = "APPROUVÉ" ] && constat_bi_ouvert; then verdict_global="CHANGEMENTS DEMANDÉS"; note="Note de la session : verdict abaissé (constat ${t_num[$bi]}, ${t_grav[$bi]})"; fi
  if [ "$mode" = unique ] && [ -z "$note" ] && [ -n "${v_note[0]}" ]; then note="${v_note[0]}"; fi
  {
    if [ "$n" -eq 1 ]; then
      printf 'VERDICT: %s\n\n# Revue %s : %s\n\n## Suivi des constats\n' "$verdict_global" "$id" "$titre"
      if [ "$colonnes" -eq 5 ]; then printf '| # | Gravité | Constat | Statut | Itération |\n|---|---|---|---|---|\n'
      else printf '| # | Gravité | Constat | Relecteurs | Statut | Itération |\n|---|---|---|---|---|---|\n'; fi
      for k in "${!t_num[@]}"; do table_ligne "$k"; done
    else
      printf 'VERDICT: %s\n' "$verdict_global"
      for ((k = 1; k < t_ligne_entete + 2; k++)); do printf '%s\n' "${rv_lignes[$k]}"; done
      for k in "${!t_num[@]}"; do table_ligne "$k"; done
      derniere_ligne=$((${#rv_lignes[@]} - 1))
      while [ "$derniere_ligne" -ge "$t_ligne_fin" ] && [ -z "${rv_lignes[$derniere_ligne]}" ]; do derniere_ligne=$((derniere_ligne - 1)); done
      for ((k = t_ligne_fin; k <= derniere_ligne; k++)); do printf '%s\n' "${rv_lignes[$k]}"; done
    fi
    printf "\n## Itération %s (%s)\nVerdict de l'itération : %s\nCommit relu : %s\n" "$n" "$date_jour" "$verdict_global" "$commit_relu"
    [ -z "$note" ] || printf '%s\n' "$note"
    for ((s = 0; s < nb_rapports; s++)); do
      [ "${donne[$s]}" -eq 1 ] || continue
      corps_rapport < "$tmp/assaini$s" > "$tmp/corps"
      if [ "$mode" = parallele ]; then
        printf '\n### Relecteur : %s\nVerdict du relecteur : %s\n' "${titres[$s]}" "${v_script[$s]}"
        [ -z "${v_note[$s]}" ] || printf '%s\n' "${v_note[$s]}"
      fi
      if [ -s "$tmp/corps" ]; then printf '\n'; cat "$tmp/corps"; fi
    done
  } > "$tmp/revue.neuve"
  [ "$(wc -c < "$tmp/revue.neuve")" -le "$FICHIER_OCTETS_MAX" ] || echec "fichier de revue de plus de 1 Mio"
  revue_ecrite=1
  fichiers_etape=("$fichier_revue")
  message="docs: revue $id itération $n"; sortie_statut="$statut_courant"; sortie_limite=0
  if [ "$verdict_global" = "CHANGEMENTS DEMANDÉS" ]; then
    if [ "$n" -ge "$max_iterations" ]; then sortie_limite=1
    else transition_issue 2 1; entete_ecrire "$fichier_issue" "$tmp/issue.neuve" "statut=$arrivee"; issue_modifiee=1; fichiers_etape=("$fichier_issue" "$fichier_revue"); sortie_statut="$arrivee"; fi
  fi
}

# etape_cloturer : clôture (RG-19) : exige la ligne FIN-ISSUE OK <id> en dernière ligne de la sortie donnée, un fichier de revue APPROUVÉ sans BLOQUANT ni IMPORTANT ouvert ; écrit statut, revue:, commits: et la ligne dans les Notes.
etape_cloturer() {
  local sortie="${pos[1]}" fin shas liste derniere=$((${#statuts_issues[@]} - 1))
  fichier_motif_refus "$sortie"; [ -z "$motif_refus" ] || echec "sortie de fin-issue illisible"
  fin="$(assainir "$sortie" | awk 'NF { l = $0 } END { print l }')"
  case "$fin" in "FIN-ISSUE OK $id "*) ;; *) echec "ligne FIN-ISSUE OK $id absente en dernière ligne de la sortie donnée" ;; esac
  statut_requis $((derniere - 1))
  [ -f "$fichier_revue" ] && [ ! -L "$fichier_revue" ] || echec "fichier de revue absent"
  fichier_motif_refus "$fichier_revue"; [ -z "$motif_refus" ] || echec "fichier de revue illisible ($motif_refus)"
  verdict_lire "$fichier_revue" 1 || echec "fichier de revue illisible (ligne VERDICT:)"
  [ "$verdict" = "APPROUVÉ" ] || echec "revue non approuvée"
  revue_lire || echec "tableau de suivi du fichier de revue illisible"
  ! constat_bi_ouvert || echec "constat BLOQUANT ou IMPORTANT ouvert au tableau de suivi"
  git rev-parse --verify -q refs/heads/develop >/dev/null || echec "branche develop introuvable"
  shas="$(git log --reverse --format=%h refs/heads/develop..HEAD)"
  [ -n "$shas" ] || echec "aucun commit sur la branche"
  liste="${shas//$'\n'/, }"
  transition_issue $((derniere - 1)) "$derniere"
  CONSTAT_VALEUR_MAX=1000; constat_neutraliser "$fin"
  note_notes="- $(date +%Y-%m-%d) : $neutre"
  entete_ecrire "$fichier_issue" "$tmp/issue.neuve" "statut=$arrivee" "revue=$fichier_revue" "commits=[$liste]"; issue_modifiee=1
  fichiers_etape=("$fichier_issue")
  if [ -n "$fichier_permis" ] && [ -n "$(git --no-optional-locks status --porcelain=v1 -- "$fichier_permis")" ]; then fichiers_etape+=("$fichier_permis"); fi
  if besoin_derniere_issue "${besoins_vises[0]:-}"; then besoin_enchainer 3 4; fi # RG-39 : la dernière issue du besoin le passe En revue
  message="docs: issue $id $(printf '%s' "$arrivee" | tr 'A-Z' 'a-z')"; sortie_statut="$arrivee"
}

# etape_passation : ajoute la note ou les faits aux Notes de l'issue (RG-31) ; l'issue doit être En cours, son statut ne change pas.
etape_passation() {
  local titre
  statut_requis 1
  if [ "$passation_sous" = contexte ]; then titre="### Note de passation ($(date +%Y-%m-%d))"; message="docs: issue $id note de passation"
  else titre="### Faits relevés par la session ($(date +%Y-%m-%d), sortie de consigne)"; message="docs: issue $id faits relevés (sortie de consigne)"; fi
  note_notes="$(printf '\n%s\n%s' "$titre" "$passation_corps")"
  entete_ecrire "$fichier_issue" "$tmp/issue.neuve"; issue_modifiee=1
  sortie_statut="$statut_courant"
}

# --- Backlog : lecture (lib-besoins.sh) et écriture de la cellule visée (RG-37, RG-38) ---------------------------------------------------------------------
backlog_modifie=0; sortie_suffixe=""
# backlog_lisible : vrai si backlog.md est un fichier régulier lisible, de 1 Mio au plus, sans octet NUL (les lectures coupent la ligne au NUL : l'écriture ne les verrait pas) ; sinon $backlog_motif.
backlog_lisible() {
  fichier_motif_refus backlog.md
  [ -z "$motif_refus" ] || { backlog_motif="backlog.md illisible ($motif_refus)"; return 1; }
  [ $(( $(LC_ALL=C tr -d '\000' < backlog.md | wc -c) )) -eq $(( $(wc -c < backlog.md) )) ] || { backlog_motif="backlog.md illisible (octet NUL)"; return 1; }
}

# besoin_chercher <id> : lit le tableau des besoins (besoins_lire) : bl_table (1 si un tableau est reconnu), bl_nb (lignes dont la cellule ID vaut <id>), bl_type (R lisible, L illisible),
# bl_statut, bl_ligne (numéro de la ligne dans le fichier), rangs des colonnes Statut, PRD et Décisions (0 si absente).
besoin_chercher() {
  local typ a b c d e f g h i
  bl_table=0; bl_nb=0; bl_type=""; bl_statut=""; bl_ligne=0; bl_cstatut=0; bl_cprd=0; bl_cdec=0
  while IFS="$CONSTAT_SEP" read -r typ a b c d e f g h i; do
    case "$typ" in
      H) bl_table=1; bl_cstatut="$d"; bl_cprd="$e"; bl_cdec="$f" ;;
      R|L) [ "$a" = "$1" ] || continue
        bl_nb=$((bl_nb + 1)); bl_type="$typ"; bl_statut="$b"; bl_ligne="$i" ;;
    esac
  done < <(besoins_lire 2>/dev/null)
}

# besoin_statut_hors_cycle : met dans $hors_cycle le premier statut de besoin hors du cycle de la table (Abandonnée).
besoin_statut_hors_cycle() {
  local i
  hors_cycle=""
  for i in "${!table_nom[@]}"; do
    [ "${table_entite[$i]}" = besoin ] && [ "${table_portee[$i]}" = hors-cycle ] || continue
    hors_cycle="${table_nom[$i]}"; return 0
  done
  return 1
}

# etape_besoin : transition d'un besoin (RG-36 à RG-38, RG-41) ; écrit $tmp/backlog.neuf, la ligne visée seule changeant dans les cellules visées.
etape_besoin() {
  local rang vers raison_ecrite=""
  case "$transition" in cadrage) rang=1 ;; specifie) rang=2 ;; en-cours) rang=3 ;; en-revue) rang=4 ;; fait) rang=5 ;; *) rang=-1 ;; esac
  if [ "$rang" -ge 0 ]; then vers="${statuts_besoins[$rang]}"
  else besoin_statut_hors_cycle || echec "table des statuts incompatible (aucun statut de besoin hors cycle)"; vers="$hors_cycle"; fi
  backlog_lisible || echec "$backlog_motif"
  besoin_chercher "$id"
  [ "$bl_table" -eq 1 ] || echec "tableau des besoins introuvable"
  [ "$bl_nb" -ge 1 ] || echec "besoin introuvable"
  [ "$bl_nb" -eq 1 ] || echec "identifiant de besoin en double"
  [ "$bl_type" = R ] || echec "ligne du besoin illisible"
  if ! transition_legale "$bl_statut" "$vers" besoin; then constat_neutraliser "$bl_statut"; echec "transition illégale ($neutre vers $vers)"; fi
  case "$transition" in
    specifie) besoins_cellules_ecrire "$tmp/backlog.neuf" "$bl_ligne" "$bl_cstatut" "=$vers" "$bl_cprd" "=\`$prd\`" ;;
    abandonner) [ "$bl_cdec" -gt 0 ] || echec "colonne Décisions absente"
      besoins_cellules_ecrire "$tmp/backlog.neuf" "$bl_ligne" "$bl_cstatut" "=$vers" "$bl_cdec" "+Abandonné le $(date +%Y-%m-%d) : $donnee" ;;
    *) besoins_cellules_ecrire "$tmp/backlog.neuf" "$bl_ligne" "$bl_cstatut" "=$vers" ;;
  esac || echec "écriture de backlog.md impossible"
  backlog_modifie=1; fichiers_etape=(backlog.md); besoins_vises=("$id")
  case "$transition" in en-cours|en-revue) avis_a12=1 ;; esac # transitions qui suivent les issues : l'avis A12 (preuve absente) refuse aussi
  message="docs: besoin $id $(printf '%s' "$vers" | tr 'A-Z' 'a-z')"; sortie_id="$id"; sortie_nom="$transition"; sortie_statut="$vers"
}

# etape_decision : ajoute la décision D-<n+1> au tableau des décisions, juste après la ligne du plus grand numéro (RG-42).
etape_decision() {
  local b connus typ ncol ci cd ce cb max ligne_max numero liste="" ligne k cellule
  backlog_lisible || echec "$backlog_motif"
  connus=$'\n'"$(besoins_ids_connus)"$'\n'
  for b in "${besoins[@]}"; do
    case "$connus" in *$'\n'"$b"$'\n'*) ;; *) echec "besoin introuvable" ;; esac
    liste="$liste${liste:+, }$b"
  done
  IFS="$CONSTAT_SEP" read -r typ ncol ci cd ce cb max ligne_max < <(decisions_lire 2>/dev/null)
  [ "$typ" = T ] || echec "tableau des décisions introuvable"
  numero="$(printf 'D-%02d' $((max + 1)))"
  ligne="|"
  for ((k = 1; k <= ncol; k++)); do
    if [ "$k" -eq "$ci" ]; then cellule="$numero"; elif [ "$k" -eq "$cd" ]; then cellule="$(date +%Y-%m-%d)"
    elif [ "$k" -eq "$ce" ]; then cellule="$donnee"; elif [ "$k" -eq "$cb" ]; then cellule="$liste"; else cellule=""; fi
    ligne="$ligne $cellule |"
  done
  decision_inserer "$tmp/backlog.neuf" "$ligne_max" "$ligne" || echec "écriture de backlog.md impossible"
  backlog_modifie=1; fichiers_etape=(backlog.md); besoins_vises=("${besoins[@]}")
  message="docs: décision $numero"; sortie_id="$numero"; sortie_nom="decision"; sortie_statut="$liste"
}

# besoin_enchainer <rang de départ> <rang d'arrivée> : (RG-39) écrit aussi la transition du besoin de l'issue, dans le même commit, si son statut est celui du rang de départ et que la table autorise
# la transition ; sinon rien (statuts.sh juge ensuite). Jamais Fait ni Abandonnée : les rangs viennent des appelants.
besoin_enchainer() {
  local de="${statuts_besoins[$1]:-}" vers="${statuts_besoins[$2]:-}" cible="${besoins_vises[0]:-}"
  { [ -n "$cible" ] && [ -n "$de" ] && [ -n "$vers" ] && backlog_lisible; } || return 0
  besoin_chercher "$cible"
  { [ "$bl_table" -eq 1 ] && [ "$bl_nb" -eq 1 ] && [ "$bl_type" = R ] && [ "$bl_statut" = "$de" ] && transition_legale "$de" "$vers" besoin; } || return 0
  besoins_cellules_ecrire "$tmp/backlog.neuf" "$bl_ligne" "$bl_cstatut" "=$vers" || echec "écriture de backlog.md impossible"
  backlog_modifie=1; fichiers_etape+=(backlog.md)
  sortie_suffixe=" ; besoin $cible : $vers"
}

# besoin_derniere_issue <besoin> : vrai si toutes les autres issues de ce besoin sont terminées (Fait ou Abandonnée, statut effectif comme statuts.sh : la branche de l'issue compte).
besoin_derniere_issue() {
  local j f ref effectif
  [ -n "$1" ] || return 1
  rattachements_charger
  for j in "${!ent_ids[@]}"; do
    [ "$j" -ne "$idx" ] || continue
    [ -z "${ent_refus[$j]}" ] && [ "${ent_ok[$j]}" -eq 1 ] || continue
    table_nettoyer "${ent_besoins[$j]}"; [ "$nettoye" = "$1" ] || continue
    f="${ent_fichiers[$j]}"; ref="$(issue_ref_branche "$f" "$j")"
    effectif="$(issue_statut_effectif "$f" "$ref" "${ent_statuts[$j]}")"
    statut_termine issue "$effectif" || return 1
  done
}

# --- Étapes ----------------------------------------------------------------------------------------------------------------------------------
sortie_id="$id"; sortie_nom="$etape"
case "$etape" in besoin|decision) fichiers_etape=(backlog.md) ;; *) fichiers_etape=("$fichier_issue") ;; esac
case "$etape" in
  demarrer) transition_issue 0 1; entete_ecrire "$fichier_issue" "$tmp/issue.neuve" "statut=$arrivee" "branche=$branche"; issue_modifiee=1
    message="docs: issue $id $(printf '%s' "$arrivee" | tr 'A-Z' 'a-z')"; sortie_statut="$arrivee"
    besoin_enchainer 2 3 ;; # RG-39 : la première issue du besoin le passe En cours
  en-revue) transition_issue 1 2; entete_ecrire "$fichier_issue" "$tmp/issue.neuve" "statut=$arrivee"; issue_modifiee=1
    message="docs: issue $id $(printf '%s' "$arrivee" | tr 'A-Z' 'a-z')"; sortie_statut="$arrivee" ;;
  revue) statut_requis 2; etape_revue ;;
  cloturer) etape_cloturer ;;
  passation) etape_passation ;;
  besoin) etape_besoin ;;
  decision) etape_decision ;;
  *) usage ;;
esac

# --- Écriture, contrôle des statuts, commit --------------------------------------------------------------------------------------------------
[ "$issue_modifiee" -eq 0 ] || cp -p "$fichier_issue" "$tmp/issue.sauvee"
[ "$backlog_modifie" -eq 0 ] || cp -p backlog.md "$tmp/backlog.sauve"
if [ "$revue_ecrite" -eq 1 ] && [ -e "$fichier_revue" ]; then revue_existait=1; cp -p "$fichier_revue" "$tmp/revue.sauvee"; fi
# restaurer : fichiers remis à l'identique octet pour octet (le fichier de revue créé par l'étape est retiré).
restaurer() {
  [ "$issue_modifiee" -eq 0 ] || cat "$tmp/issue.sauvee" > "$fichier_issue"
  [ "$backlog_modifie" -eq 0 ] || cat "$tmp/backlog.sauve" > backlog.md
  [ "$revue_ecrite" -eq 0 ] || { if [ "$revue_existait" -eq 1 ]; then cat "$tmp/revue.sauvee" > "$fichier_revue"; else rm -f "$fichier_revue"; fi; }
}

# statuts_refus : met dans $statuts_lignes les erreurs de statuts.sh qui visent l'issue de l'étape, les besoins visés ou, pour une étape de besoin ou de décision, le backlog (une ligne chacune, déjà
# neutralisées par statuts.sh) ; avec $avis_a12 à 1, l'avis A12 d'un besoin visé compte aussi. Code 0 s'il y en a.
statuts_refus() {
  local sortie ligne b motif motifs=() avis=() trouvees=""
  case "$etape" in besoin|decision) ;; *) constat_neutraliser "$id"; motifs+=(" issue $neutre : ") ;; esac
  for b in ${besoins_vises[@]+"${besoins_vises[@]}"}; do
    constat_neutraliser "$b"; motifs+=(" besoin $neutre : ")
    [ "$avis_a12" -eq 0 ] || avis+=(" besoin $neutre : ")
  done
  sortie="$("$dossier_scripts/statuts.sh" 2>&1)"
  while IFS= read -r ligne; do
    case "$etape:$ligne" in besoin:"ERREUR E"[0-9][0-9]" backlog : "*|decision:"ERREUR E"[0-9][0-9]" backlog : "*) trouvees="$trouvees$ligne"$'\n' ;; esac # le backlog : l'objet est au début de la ligne
    case "$ligne" in "ERREUR "*) for motif in "${motifs[@]}"; do case "$ligne" in *"$motif"*) trouvees="$trouvees$ligne"$'\n'; break ;; esac; done ;; esac
    case "$ligne" in "AVIS A12 "*) for motif in ${avis[@]+"${avis[@]}"}; do case "$ligne" in "AVIS A12$motif"*) trouvees="$trouvees$ligne"$'\n'; break ;; esac; done ;; esac
  done <<< "$sortie"
  statuts_lignes="${trouvees%$'\n'}"
  [ -n "$statuts_lignes" ]
}

# Une interruption pendant l'écriture remet les fichiers à l'identique (RG-18) ; un signal après le commit ne défait rien.
ecriture_en_cours=1
trap 'if [ "$ecriture_en_cours" -eq 1 ]; then restaurer; git --literal-pathspecs reset -q -- "${fichiers_etape[@]}" 2>/dev/null; fi; rm -rf "$tmp"; exit 1' INT TERM HUP
[ "$issue_modifiee" -eq 0 ] || cat "$tmp/issue.neuve" > "$fichier_issue"
[ "$revue_ecrite" -eq 0 ] || cat "$tmp/revue.neuve" > "$fichier_revue"
[ "$backlog_modifie" -eq 0 ] || cat "$tmp/backlog.neuf" > backlog.md
if statuts_refus; then
  restaurer
  while IFS= read -r ligne; do printf 'CONSIGNATION ECHEC : %s\n' "$ligne"; done <<< "$statuts_lignes"
  exit 1
fi
{ git --literal-pathspecs add -- "${fichiers_etape[@]}" && git --literal-pathspecs commit -q -m "$message" -- "${fichiers_etape[@]}"; } \
  || { restaurer; git --literal-pathspecs reset -q -- "${fichiers_etape[@]}"; echec "commit impossible"; }
ecriture_en_cours=0
if [ "${sortie_limite:-0}" -eq 1 ]; then printf 'CONSIGNE %s %s : CHANGEMENTS DEMANDÉS, limite atteinte (%s)\n' "$id" "$etape" "$sortie_statut"
else printf 'CONSIGNE %s %s : %s (%s)%s\n' "$sortie_id" "$sortie_nom" "$sortie_statut" "$(git rev-parse --short HEAD)" "$sortie_suffixe"; fi
