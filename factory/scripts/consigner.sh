#!/usr/bin/env bash
# Consignation d'une étape de livraison (PRD 013, issue 013-04) : écrit le statut de l'issue (et le fichier de revue), lance statuts.sh, fait UN commit.
#
# Usage : scripts/consigner.sh demarrer <issue> <branche>
#         scripts/consigner.sh en-revue <issue>
#         scripts/consigner.sh revue <issue> <n> unique <rapport> [options]
#         scripts/consigner.sh revue <issue> <n> parallele <conformité> <qualité> <sécurité> [options]   (« - » : relecteur non relancé, son dernier verdict retenu est gardé)
#         scripts/consigner.sh cloturer <issue> <sortie de fin-issue.sh>
#   Options de revue : --suivi <num>=corrigé | --suivi <num>=refusé:<raison> (répétable) ; --fusion <num>+<num> (mode parallele, répétable).
# Étapes : demarrer = transition de démarrage (statut d'arrivée de statuts.table, champ branche:) ; en-revue = mise en revue ; revue = fichier de revue docs/reviews/<issue>.md
#   (ligne de tête VERDICT:, tableau « Suivi des constats », section « Itération <n> », « Commit relu : <sha> ») et, si le verdict est CHANGEMENTS DEMANDÉS, retour en corrections
#   (sauf à la revue n° MAX_ITERATIONS_REVUE : l'issue reste En revue, « limite atteinte ») ; cloturer = clôture (exige FIN-ISSUE OK <issue> en dernière ligne de la sortie donnée, un fichier de revue
#   APPROUVÉ sans BLOQUANT ni IMPORTANT ouvert ; écrit statut, revue:, commits: et la ligne FIN-ISSUE OK dans les Notes ; le recueil docs/constats-recurrents.md, s'il est modifié, est dans le même commit).
#   Les statuts d'arrivée sont lus dans l'ordre du cycle de statuts.table et vérifiés contre ses transitions légales : aucun nom de statut n'est écrit ici.
# Règles : refus AVANT toute écriture (code 1, « CONSIGNATION ECHEC : <raison> ») sur main, master ou develop, HEAD détachée, autre fichier modifié ou non suivi, issue introuvable ou illisible, statut de départ inattendu ;
#   statuts.sh est lancé après l'écriture : une erreur qui vise l'issue ou son besoin remet les fichiers à l'identique, sans commit (erreur recopiée, code 1). Un seul commit, limité aux fichiers de l'étape.
#   Aucun push, aucune opération distante. Le script consigne, il ne décide pas : statuts des constats (--suivi) et fusion des doublons (--fusion) viennent de la session ; jamais de besoin ni de décision (013-07).
# Sortie : dernière ligne « CONSIGNE <issue> <étape> : <statut> (<sha court>) » (code 0), « CONSIGNE <issue> revue : CHANGEMENTS DEMANDÉS, limite atteinte (<statut>) »,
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

usage() { echo "Usage : $0 demarrer <issue> <branche> | en-revue <issue> | revue <issue> <n> unique <rapport> | revue <issue> <n> parallele <conformité> <qualité> <sécurité> | cloturer <issue> <sortie de fin-issue>" >&2; exit 64; }
echec() { printf 'CONSIGNATION ECHEC : %s\n' "$1"; exit 1; }

# --- Arguments ---------------------------------------------------------------------------------------------------------------------------
[ $# -ge 1 ] || usage
etape="$1"; shift
case "$etape" in demarrer|en-revue|revue|cloturer) ;; *) usage ;; esac
pos=(); suivi=(); fusion=()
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
case "$id" in ''|*[!A-Za-z0-9._-]*|*..*) usage ;; esac
case "$etape" in
  demarrer) [ "${#pos[@]}" -eq 2 ] || usage; branche="${pos[1]}"
    case "$branche" in ''|-*|/*|*[!A-Za-z0-9._/-]*|*..*) usage ;; esac
    { [ "${#branche}" -le 200 ] && git check-ref-format "refs/heads/$branche"; } || usage ;;
  en-revue) [ "${#pos[@]}" -eq 1 ] || usage ;;
  cloturer) [ "${#pos[@]}" -eq 2 ] || usage ;;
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

# transition_legale <de> <vers> : vrai si statuts.table autorise la transition d'une issue.
transition_legale() {
  local i
  for i in "${!tr_de[@]}"; do
    [ "${tr_entite[$i]}" = issue ] && [ "${tr_de[$i]}" = "$1" ] && [ "${tr_vers[$i]}" = "$2" ] && return 0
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

# constats_ajouter <rapport assaini> <relecteur> <rang> : une ligne du tableau par constat (BLOQUANT, IMPORTANT ou MINEUR en tête de ligne dans « ## Constats »), résumé neutralisé, tronqué, « | » échappé.
constats_ajouter() {
  local ligne grav reste n=0
  while IFS= read -r ligne; do
    n=$((n + 1)); [ "$n" -le "$CONSTATS_PAR_RAPPORT_MAX" ] || echec "plus de $CONSTATS_PAR_RAPPORT_MAX constats dans un rapport"
    grav="${ligne%%[!A-Z]*}"; reste="${ligne#"$grav"}"; reste="${reste#"${reste%%[![:space:]:.-]*}"}"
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
  message="docs: issue $id $(printf '%s' "$arrivee" | tr 'A-Z' 'a-z')"; sortie_statut="$arrivee"
}

# --- Étapes ----------------------------------------------------------------------------------------------------------------------------------
fichiers_etape=("$fichier_issue")
case "$etape" in
  demarrer) transition_issue 0 1; entete_ecrire "$fichier_issue" "$tmp/issue.neuve" "statut=$arrivee" "branche=$branche"; issue_modifiee=1
    message="docs: issue $id $(printf '%s' "$arrivee" | tr 'A-Z' 'a-z')"; sortie_statut="$arrivee" ;;
  en-revue) transition_issue 1 2; entete_ecrire "$fichier_issue" "$tmp/issue.neuve" "statut=$arrivee"; issue_modifiee=1
    message="docs: issue $id $(printf '%s' "$arrivee" | tr 'A-Z' 'a-z')"; sortie_statut="$arrivee" ;;
  revue) statut_requis 2; etape_revue ;;
  cloturer) etape_cloturer ;;
  *) usage ;;
esac

# --- Écriture, contrôle des statuts, commit --------------------------------------------------------------------------------------------------
[ "$issue_modifiee" -eq 0 ] || cp -p "$fichier_issue" "$tmp/issue.sauvee"
if [ "$revue_ecrite" -eq 1 ] && [ -e "$fichier_revue" ]; then revue_existait=1; cp -p "$fichier_revue" "$tmp/revue.sauvee"; fi
# restaurer : fichiers remis à l'identique octet pour octet (le fichier de revue créé par l'étape est retiré).
restaurer() {
  [ "$issue_modifiee" -eq 0 ] || cat "$tmp/issue.sauvee" > "$fichier_issue"
  [ "$revue_ecrite" -eq 0 ] || { if [ "$revue_existait" -eq 1 ]; then cat "$tmp/revue.sauvee" > "$fichier_revue"; else rm -f "$fichier_revue"; fi; }
}

# statuts_refus : met dans $statuts_lignes les erreurs de statuts.sh qui visent l'issue ou son besoin (une ligne chacune, déjà neutralisées par statuts.sh) ; code 0 s'il y en a.
statuts_refus() {
  local sortie ligne objet_issue objet_besoin trouvees=""
  constat_neutraliser "$id"; objet_issue=" issue $neutre : "
  constat_neutraliser "$besoin"; objet_besoin=" besoin $neutre : "
  sortie="$("$dossier_scripts/statuts.sh" 2>&1)"
  while IFS= read -r ligne; do
    case "$ligne" in
      "ERREUR "*"$objet_issue"*) trouvees="$trouvees$ligne"$'\n' ;;
      "ERREUR "*"$objet_besoin"*) [ -z "$besoin" ] || trouvees="$trouvees$ligne"$'\n' ;;
    esac
  done <<< "$sortie"
  statuts_lignes="${trouvees%$'\n'}"
  [ -n "$statuts_lignes" ]
}

[ "$issue_modifiee" -eq 0 ] || cat "$tmp/issue.neuve" > "$fichier_issue"
[ "$revue_ecrite" -eq 0 ] || cat "$tmp/revue.neuve" > "$fichier_revue"
if statuts_refus; then
  restaurer
  while IFS= read -r ligne; do printf 'CONSIGNATION ECHEC : %s\n' "$ligne"; done <<< "$statuts_lignes"
  exit 1
fi
{ git --literal-pathspecs add -- "${fichiers_etape[@]}" && git --literal-pathspecs commit -q -m "$message" -- "${fichiers_etape[@]}"; } \
  || { restaurer; git --literal-pathspecs reset -q -- "${fichiers_etape[@]}"; echec "commit impossible"; }
if [ "${sortie_limite:-0}" -eq 1 ]; then printf 'CONSIGNE %s %s : CHANGEMENTS DEMANDÉS, limite atteinte (%s)\n' "$id" "$etape" "$sortie_statut"
else printf 'CONSIGNE %s %s : %s (%s)\n' "$id" "$etape" "$sortie_statut" "$(git rev-parse --short HEAD)"; fi
