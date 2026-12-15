#!/usr/bin/env bash
# Relance d'un tour de revue (PRD 021, issue 021-07 ; D-127, RG-35 à RG-38) : dit quel tour de revue vient, sur quelle plage et avec quels relecteurs, d'après le fichier de revue et la configuration.
# Les règles de plage et de tour final sont celles du PRD 013 (RG-32, RG-33) et de D-55 : ce script les applique, il ne les change pas. Réservé à la session ; il ne lance AUCUN agent (la session lance les relecteurs).
#
# Usage : scripts/relancer-revue.sh <issue> [--base <commit>]      (<issue> : <3 chiffres>-<2 chiffres>)
#   <base> = base de l'issue (`git merge-base HEAD <base par défaut de worktree-issue.sh>` : develop, origin/develop, origin/HEAD, main, master) ; --base la remplace (branches empilées) :
#   un commit existant, ancêtre de HEAD, écrit avec les seuls caractères [A-Za-z0-9._/-] et jamais lu comme une option ; sinon usage, code 64.
# Lecture seule : aucun fichier écrit, aucune référence créée. Sont lus : docs/reviews/<issue>.md dans le commit HEAD (le fichier consigné, pas l'arbre de travail), la configuration
#   (scripts/config-factory.sh --mode-revue et --max-iterations) et le classement de scripts/taille-revue.sh <base>.
# Tour suivant (RG-36) : n = nombre de sections « ## Itération » (0 si le fichier est absent).
#   n = 0 : itération 1, plage <base>..HEAD. Dernière itération CHANGEMENTS DEMANDÉS : tour intermédiaire n + 1, plage <commit relu de n>..HEAD, repli sur <base>..HEAD si ce commit est absent, illisible,
#   non ancêtre de HEAD ou non descendant de <base> ; si n atteint MAX_REVIEW_ITERATIONS : « RELANCE REFUSÉE … limite atteinte », code 1. Dernière itération APPROUVÉ : si elle a relu toute la branche
#   (n = 1, l'itération n - 1 était aussi APPROUVÉ, ou son commit relu n'était pas descendant de celui de n - 1) et qu'aucun commit de <commit relu>..HEAD ne touche autre chose que les fichiers de suivi
#   (fichier de l'issue, docs/reviews/<issue>.md, docs/constats-recurrents.md, backlog.md) : « RELANCE AUCUNE », code 4 ; sinon tour final n + 1 sur <base>..HEAD (D-55).
# Relecteurs (RG-37) : mode single (ancien « unique »), ou mode parallel (ancien « parallele ») en revue réduite (REVUE REDUITE) tant que le fichier n'a aucune section « ### Relecteur » : code-reviewer.
#   Mode parallel en revue complète : itération 1 et tour final, les trois relecteurs ; tour intermédiaire, ceux dont le verdict retenu est CHANGEMENTS DEMANDÉS (note d'abaissement de la session comprise),
#   dans l'ordre conformité, qualité, sécurité (les trois si aucun ne l'est). Une autre section « ### Relecteur : … » est ignorée et signalée. Les libellés de sortie gardent les noms du PRD 021 : unique, parallele.
# Sortie (RG-38) : « Tour : … », « Mode : … », « Plage : … », « Relecteurs : … », « Constats ouverts : … », puis « RELANCE <issue> tour <n> : <relecteurs> sur <court>..<court> » (code 0) ;
#   « RELANCE AUCUNE <issue> : revue terminée (APPROUVÉ sur <court>) » (code 4) ; « RELANCE REFUSÉE <issue> : <motif> » (code 1 ; motifs : issue introuvable, fichier de revue illisible,
#   limite atteinte (<n> itérations sur <max>), mode de revue invalide) ; usage ou argument invalide : code 64.
# Le fichier de revue est une donnée non fiable : jamais évalué ; seules les lignes écrites au début de ligne comptent (une ligne préfixée de « > », celle d'un rapport recopié, ne compte jamais comme une itération,
#   un verdict, un commit relu ou une section) ; 1 Mio au plus, sans octet NUL ; première ligne « VERDICT: … » exigée. Tout ce qui est écrit vient d'une liste blanche (chiffres, sha hexadécimaux, noms de relecteurs
#   fixes, verdicts) : aucune ligne du fichier n'est recopiée.
set -uo pipefail
export LC_ALL=C

racine="$(cd "$(dirname "$0")/.." && pwd)"
dossier_scripts="$(cd "$(dirname "$0")" && pwd)"
cd "$racine" || exit 1
# shellcheck source=lib-issues.sh
. "$dossier_scripts/lib-issues.sh"

usage() { echo "Usage : scripts/relancer-revue.sh <issue> [--base <commit>]   (<issue> : <3 chiffres>-<2 chiffres>)" >&2; exit 64; }
echoue() { echo "$1" >&2; usage; }

[ $# -eq 1 ] || [ $# -eq 3 ] || usage
issue="$1"
case "$issue" in [0-9][0-9][0-9]-[0-9][0-9]) ;; *) usage ;; esac
base_arg=""
if [ $# -eq 3 ]; then
  [ "$2" = "--base" ] || usage
  base_arg="$3"
  case "$base_arg" in ''|-*|*[!A-Za-z0-9._/-]*) usage ;; esac
fi
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "Pas un dépôt Git." >&2; exit 64; }
head_sha="$(git rev-parse --verify --quiet 'HEAD^{commit}')" || { echo "Aucun commit." >&2; exit 64; }

if [ -n "$base_arg" ]; then
  base="$(git rev-parse --verify --quiet "$base_arg^{commit}")" || echoue "Base introuvable : un commit est attendu."
  git merge-base --is-ancestor "$base" "$head_sha" || echoue "Base non ancêtre de HEAD."
else
  base_ref="$(base_par_defaut)" && base="$(git merge-base "$head_sha" "$base_ref" 2>/dev/null)" || echoue "Base de l'issue introuvable : passez --base."
fi

refus() { printf 'RELANCE REFUSÉE %s : %s\n' "$issue" "$1"; exit 1; }
court() { git rev-parse --short "$1"; }

# L'issue : un seul fichier docs/issues/<issue>[-…].md dans le commit HEAD.
fichier_issue=""; nombre=0
while IFS= read -r f; do
  case "$f" in "docs/issues/$issue.md"|"docs/issues/$issue-"*.md) fichier_issue="$f"; nombre=$((nombre + 1)) ;; esac
done < <(git ls-tree --name-only HEAD -- docs/issues/ 2>/dev/null)
[ "$nombre" -eq 1 ] || refus "issue introuvable"

# Configuration : le mode (single/parallel ; config-factory.sh traduit les anciens unique/parallele) et la limite ; la sortie d'erreur (avertissements, message de refus) n'est jamais recopiée.
mode_lu="$("$dossier_scripts/config-factory.sh" --mode-revue 2>/dev/null)" || refus "mode de revue invalide"
case "$mode_lu" in single) mode="unique" ;; parallel) mode="parallele" ;; *) refus "mode de revue invalide" ;; esac
max="$("$dossier_scripts/config-factory.sh" --max-iterations 2>/dev/null)" || { echo "Limite d'itérations invalide (voir scripts/config-factory.sh --max-iterations)." >&2; exit 64; }
case "$max" in ''|*[!0-9]*) echo "Limite d'itérations invalide (voir scripts/config-factory.sh --max-iterations)." >&2; exit 64 ;; esac

# Le fichier de revue du commit HEAD : fichier ordinaire (pas un lien), 1 Mio au plus, sans octet NUL, première ligne « VERDICT: … ». Absent : aucune itération.
chemin_revue="docs/reviews/$issue.md"
lecture=""; n=0; verdicts=(); relus=(); ret_conf="-"; ret_qual="-"; ret_sec="-"; sections=0; inconnue=0; ouverts=""
entree="$(git ls-tree HEAD -- "$chemin_revue" 2>/dev/null)"
if [ -n "$entree" ]; then
  case "$entree" in "100644 blob "*|"100755 blob "*) ;; *) refus "fichier de revue illisible" ;; esac
  taille="$(git cat-file -s "HEAD:$chemin_revue" 2>/dev/null)"
  case "$taille" in ''|*[!0-9]*) refus "fichier de revue illisible" ;; esac
  [ "$taille" -le 1048576 ] || refus "fichier de revue illisible"
  sans_nul="$(git show "HEAD:$chemin_revue" 2>/dev/null | tr -d '\000' | wc -c | tr -d ' ')"
  [ "$sans_nul" = "$taille" ] || refus "fichier de revue illisible"
  lecture="$(git show "HEAD:$chemin_revue" 2>/dev/null | awk '
    function rogner(x) { sub(/\r$/, "", x); return x }
    function fermer() {
      if (cur != "" && cur != "x") { ret[cur] = (cd[cur] || ab[cur] || !vu[cur]) ? "CD" : "AP" }
      cur = ""
    }
    NR == 1 { l = rogner($0); tete = (toupper(substr(l, 1, 8)) == "VERDICT:") }
    {
      l = rogner($0)
      if (l ~ /^## Itération [0-9]+( |$)/) { fermer(); it++; vit[it] = "-"; cit[it] = "-"; next }
      if (l ~ /^### Relecteur : /) {
        fermer(); sections = 1
        if (l == "### Relecteur : conformité et tests") cur = "conf"
        else if (l == "### Relecteur : qualité") cur = "qual"
        else if (l == "### Relecteur : sécurité") cur = "sec"
        else { inconnue = 1; cur = "x"; next }
        if (it == 0) { cur = "x"; next }
        vu[cur] = 0; cd[cur] = 0; ab[cur] = 0
        next
      }
      if (l ~ /^## /) { fermer(); next }
      if (cur != "" && cur != "x") {
        if (!vu[cur] && l ~ /^Verdict du relecteur : /) {
          if (l == "Verdict du relecteur : APPROUVÉ") { vu[cur] = 1 } else if (l == "Verdict du relecteur : CHANGEMENTS DEMANDÉS") { vu[cur] = 1; cd[cur] = 1 }
          next
        }
        if (l ~ /^Note de la session : .*abaiss/) ab[cur] = 1
        next
      }
      if (it > 0 && cur == "") {
        if (vit[it] == "-" && l ~ /^Verdict de l.itération : /) {
          if (l == "Verdict de l\047itération : APPROUVÉ") vit[it] = "AP"; else if (l == "Verdict de l\047itération : CHANGEMENTS DEMANDÉS") vit[it] = "CD"; else vit[it] = "?"
          next
        }
        if (cit[it] == "-" && l ~ /^Commit relu : /) {
          s = substr(l, 15)
          if (s ~ /^[0-9a-f]+$/ && length(s) >= 7 && length(s) <= 64) cit[it] = s; else cit[it] = "?"
          next
        }
      }
      if (it == 0 && substr(l, 1, 1) == "|") {
        t = l; gsub(/\\\|/, "\001", t); m = split(t, c, "|")
        for (j = 1; j <= m; j++) { g = c[j]; gsub(/^[ \t]+|[ \t]+$/, "", g); c[j] = g }
        for (j = 2; j <= m; j++) if (c[j] == "Statut" && c[2] == "#") col = j
        if (col > 0 && c[2] ~ /^[0-9]+$/ && c[col] == "ouvert") ouv = ouv (ouv == "" ? "" : ", ") c[2]
      }
    }
    END {
      fermer()
      print "TETE " (tete ? 1 : 0); print "N " it + 0
      for (i = 1; i <= it; i++) { print "V " i " " vit[i]; print "C " i " " cit[i] }
      print "RET conf " (ret["conf"] == "" ? "-" : ret["conf"]); print "RET qual " (ret["qual"] == "" ? "-" : ret["qual"]); print "RET sec " (ret["sec"] == "" ? "-" : ret["sec"])
      print "SECT " sections + 0; print "INCONNUE " inconnue + 0; print "OUV " ouv
    }')"
  tete=0
  while IFS= read -r ligne; do
    case "$ligne" in
      "TETE "*) tete="${ligne#TETE }" ;;
      "N "*) n="${ligne#N }" ;;
      "V "*) read -r _ indice valeur <<< "$ligne"; verdicts[$indice]="$valeur" ;;
      "C "*) read -r _ indice valeur <<< "$ligne"; relus[$indice]="$valeur" ;;
      "RET conf "*) ret_conf="${ligne#RET conf }" ;;
      "RET qual "*) ret_qual="${ligne#RET qual }" ;;
      "RET sec "*) ret_sec="${ligne#RET sec }" ;;
      "SECT "*) sections="${ligne#SECT }" ;;
      "INCONNUE "*) inconnue="${ligne#INCONNUE }" ;;
      "OUV "*) ouverts="${ligne#OUV }" ;;
    esac
  done <<< "$lecture"
  [ "$tete" = "1" ] || refus "fichier de revue illisible"
fi
case "$n" in ''|*[!0-9]*) refus "fichier de revue illisible" ;; esac

# relu_motif <sha> : vide si le commit relu est utilisable (existe, ancêtre de HEAD, descendant de <base>), sinon la raison du repli.
relu_motif() {
  local sha
  case "$1" in ''|-) echo "commit relu absent"; return ;; '?') echo "commit relu illisible"; return ;; esac
  sha="$(git rev-parse --verify --quiet "$1^{commit}")" || { echo "commit relu absent"; return; }
  git merge-base --is-ancestor "$sha" "$head_sha" || { echo "commit relu non ancêtre de HEAD"; return; }
  git merge-base --is-ancestor "$base" "$sha" || { echo "commit relu non descendant de la base"; return; }
}
relu_sha() { git rev-parse --verify --quiet "$1^{commit}"; }

nature=""; debut="$base"; qualification="toute la branche"
if [ "$n" -eq 0 ]; then
  tour=1; nature="première"
else
  dernier="${verdicts[$n]:-?}"
  case "$dernier" in
    CD)
      [ "$n" -lt "$max" ] || refus "limite atteinte ($n itérations sur $max)"
      tour=$((n + 1)); nature="intermédiaire"
      motif="$(relu_motif "${relus[$n]:--}")"
      if [ -z "$motif" ]; then debut="$(relu_sha "${relus[$n]}")"; qualification="corrections depuis le commit relu"
      else qualification="toute la branche, repli : $motif"; fi ;;
    AP)
      complet=0
      if [ "$n" -eq 1 ]; then complet=1
      elif [ "${verdicts[$((n - 1))]:-?}" = "AP" ]; then complet=1
      else
        # Itération intermédiaire approuvée : elle n'a relu toute la branche que si son commit relu ne descend pas de celui de l'itération précédente (repli).
        complet=1
        if [ -z "$(relu_motif "${relus[$n]:--}")" ] && [ -z "$(relu_motif "${relus[$((n - 1))]:--}")" ] \
           && git merge-base --is-ancestor "$(relu_sha "${relus[$((n - 1))]}")" "$(relu_sha "${relus[$n]}")"; then complet=0; fi
      fi
      if [ "$complet" -eq 1 ] && [ -z "$(relu_motif "${relus[$n]:--}")" ]; then
        relu="$(relu_sha "${relus[$n]}")"
        code_touche=0
        while IFS= read -r nom; do
          [ -n "$nom" ] || continue
          case "$nom" in "$fichier_issue"|"$chemin_revue"|docs/constats-recurrents.md|backlog.md) ;; *) code_touche=1; break ;; esac
        done < <(git log -m --format= --name-only -z "$relu..$head_sha" 2>/dev/null | tr '\000' '\n'; [ "${PIPESTATUS[0]}" -eq 0 ] || echo "?")
        if [ "$code_touche" -eq 0 ]; then
          printf 'RELANCE AUCUNE %s : revue terminée (APPROUVÉ sur %s)\n' "$issue" "$(court "$relu")"; exit 4
        fi
      fi
      tour=$((n + 1)); nature="finale" ;;
    *) refus "fichier de revue illisible" ;;
  esac
fi

# Relecteurs (RG-37).
libelle_mode="$mode"
if [ "$mode" = "unique" ]; then
  relecteurs="code-reviewer"
else
  classement="$("$dossier_scripts/taille-revue.sh" "$base" 2>/dev/null | head -n 1)"
  case "$classement" in
    "REVUE REDUITE"*) reduite=1 ;;
    *) reduite=0 ;;
  esac
  if [ "$reduite" -eq 1 ] && [ "$sections" -eq 0 ]; then
    relecteurs="code-reviewer"; libelle_mode="parallele, revue réduite"
  else
    relecteurs=""
    if [ "$nature" = "intermédiaire" ]; then
      [ "$ret_conf" != "CD" ] || relecteurs="code-reviewer-conformite"
      [ "$ret_qual" != "CD" ] || relecteurs="${relecteurs:+$relecteurs, }code-reviewer-qualite"
      [ "$ret_sec" != "CD" ] || relecteurs="${relecteurs:+$relecteurs, }code-reviewer-securite"
    fi
    [ -n "$relecteurs" ] || relecteurs="code-reviewer-conformite, code-reviewer-qualite, code-reviewer-securite"
  fi
fi

plage="$(court "$debut")..$(court "$head_sha")"
printf 'Tour : %s (%s)\n' "$tour" "$nature"
printf 'Mode : %s\n' "$libelle_mode"
printf 'Plage : %s (%s)\n' "$plage" "$qualification"
printf 'Relecteurs : %s\n' "$relecteurs"
printf 'Constats ouverts : %s\n' "${ouverts:-aucun}"
[ "$inconnue" -eq 0 ] || echo "Section de relecteur inconnue ignorée"
printf 'RELANCE %s tour %s : %s sur %s\n' "$issue" "$tour" "$relecteurs" "$plage"
