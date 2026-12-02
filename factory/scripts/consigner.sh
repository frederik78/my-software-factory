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

usage() { echo "Usage : $0 demarrer <issue> <branche> | en-revue <issue> | revue <issue> <n> unique <rapport> | revue <issue> <n> parallele <conformité> <qualité> <sécurité> | cloturer <issue> <sortie de fin-issue>" >&2; exit 64; }
echec() { printf 'CONSIGNATION ECHEC : %s\n' "$1"; exit 1; }

# --- Arguments ---------------------------------------------------------------------------------------------------------------------------
[ $# -ge 1 ] || usage
etape="$1"; shift
case "$etape" in demarrer|en-revue|revue|cloturer) ;; *) usage ;; esac
pos=()
while [ $# -gt 0 ]; do
  case "$1" in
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
esac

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

# transition_issue <rang de départ> <rang d'arrivée> : refuse si le statut courant n'est pas celui du rang de départ ou si la table n'autorise pas la transition ; met le statut d'arrivée dans $arrivee.
transition_issue() {
  local de="${statuts_issues[$1]}" vers="${statuts_issues[$2]}"
  [ "$statut_courant" = "$de" ] || { constat_neutraliser "$statut_courant"; echec "statut de l'issue « $neutre » au lieu de « $de »"; }
  transition_legale "$de" "$vers" || echec "transition « $de » vers « $vers » absente de statuts.table"
  arrivee="$vers"
}

# entete_ecrire <source> <sortie> <clé=valeur>... : copie le fichier d'issue en remplaçant ces champs de l'en-tête (un champ absent est une erreur, rien n'est écrit).
entete_ecrire() {
  local src="$1" sortie="$2" paires="" p; shift 2
  for p in "$@"; do paires="$paires${paires:+$'\002'}${p%%=*}"$'\001'"${p#*=}"; done
  PAIRES="$paires" awk '
    BEGIN { n = split(ENVIRON["PAIRES"], p, "\002"); for (i = 1; i <= n; i++) { split(p[i], kv, "\001"); cle[i] = kv[1]; val[i] = kv[2] } }
    NR == 1 { if ($0 != "---") exit 3; print; entete = 1; next }
    entete && $0 == "---" { for (i = 1; i <= n; i++) if (!(i in fait)) exit 4; entete = 0; print; next }
    entete {
      if (saut) { if ($0 ~ /^[[:space:]]*-[[:space:]]+/) next; saut = 0 }
      for (i = 1; i <= n; i++) if (!(i in fait) && index($0, cle[i] ":") == 1) {
        print cle[i] ": " val[i]; fait[i] = 1; if (cle[i] == "commits" && val[i] == "") saut = 1; next }
      print; next }
    { print }
    END { if (entete) exit 5 }
  ' "$src" > "$sortie" || echec "champ absent ou en-tête illisible dans le fichier d'issue"
}

# --- Étapes ----------------------------------------------------------------------------------------------------------------------------------
fichiers_etape=("$fichier_issue")
case "$etape" in
  demarrer) transition_issue 0 1; entete_ecrire "$fichier_issue" "$tmp/issue.neuve" "statut=$arrivee" "branche=$branche"
    message="docs: issue $id $(printf '%s' "$arrivee" | tr 'A-Z' 'a-z')"; sortie_statut="$arrivee" ;;
  en-revue) transition_issue 1 2; entete_ecrire "$fichier_issue" "$tmp/issue.neuve" "statut=$arrivee"
    message="docs: issue $id $(printf '%s' "$arrivee" | tr 'A-Z' 'a-z')"; sortie_statut="$arrivee" ;;
  *) usage ;;
esac

# --- Écriture, contrôle des statuts, commit --------------------------------------------------------------------------------------------------
cp -p "$fichier_issue" "$tmp/issue.sauvee"
restaurer() { cat "$tmp/issue.sauvee" > "$fichier_issue"; }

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

cat "$tmp/issue.neuve" > "$fichier_issue"
if statuts_refus; then
  restaurer
  while IFS= read -r ligne; do printf 'CONSIGNATION ECHEC : %s\n' "$ligne"; done <<< "$statuts_lignes"
  exit 1
fi
{ git --literal-pathspecs add -- "${fichiers_etape[@]}" && git --literal-pathspecs commit -q -m "$message" -- "${fichiers_etape[@]}"; } \
  || { restaurer; git --literal-pathspecs reset -q -- "${fichiers_etape[@]}"; echec "commit impossible"; }
printf 'CONSIGNE %s %s : %s (%s)\n' "$id" "$etape" "$sortie_statut" "$(git rev-parse --short HEAD)"
