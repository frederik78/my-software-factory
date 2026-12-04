#!/usr/bin/env bash
# Démarrage d'une issue (PRD 021, issue 021-02 ; D-124, D-125) : refuse une issue non démarrable, crée son dossier de travail, consigne son démarrage (et celui du besoin pour la
# première issue) en un commit, et donne le dossier, la branche et la base de revue. Réservé à la session (un sous-agent ne le lance jamais).
#
# Usage : scripts/demarrer-issue.sh <issue>          (<issue> : <3 chiffres>-<2 chiffres>, fichier docs/issues/<issue>-*.md unique)
# Démarrable (RG-06) : statut « À faire » et chaque dépendance « Fait » et fusionnée dans develop (statuts lus par scripts/etat-issues.sh, dans le dossier où le script est lancé,
#   normalement celui de develop). Une issue « En cours » dont le dossier de travail existe : « DEMARRAGE DÉJÀ FAIT », rien modifié (reprise). Une issue empilée sur une branche
#   non fusionnée se démarre à la main (D-125).
# Enchaînement (RG-07) : scripts/worktree-issue.sh creer <issue> (base develop), puis, dans le dossier créé, scripts/consigner.sh demarrer <issue> <branche> (statuts de l'issue et du
#   besoin, statuts.sh, un commit). Un refus de l'un ou de l'autre est recopié ; le dossier créé est alors retiré avec sa branche (git worktree remove et git branch -d, jamais --force,
#   aucun commit) : aucun dossier, aucune branche, develop inchangée. Ce script n'écrit ni backlog.md ni les issues : c'est consigner.sh qui consigne.
# Sortie (RG-08) : « Dossier : <chemin absolu> », « Branche : <branche> », « Base : develop (<sha court>) » (borne de revue : git log <base>..HEAD), puis « DEMARRAGE OK <issue> : <fin de la
#   ligne CONSIGNE> ». Refus : « DEMARRAGE REFUSÉ <issue> : <motif> » ; reprise : « DEMARRAGE DÉJÀ FAIT <issue> : <dossier> ».
# Aucun texte lu (fichier d'issue, sortie d'un script, nom de branche) n'est évalué ni passé à un shell ; les lignes recopiées sont neutralisées ; le champ « branche: » n'est jamais lu ici
#   (worktree-issue.sh le valide et le crée). Aucun push, aucun distant, aucun --force.
# Code de sortie : 0 (démarrée ou reprise) ; 1 refus ; 64 usage.
set -uo pipefail
export LC_ALL=C

racine="$(cd "$(dirname "$0")/.." && pwd)"
dossier_scripts="$(cd "$(dirname "$0")" && pwd)"
cd "$racine" || exit 1
# shellcheck source=lib-issues.sh
. "$dossier_scripts/lib-issues.sh"

usage() { echo "Usage : scripts/demarrer-issue.sh <issue>   (<issue> : <3 chiffres>-<2 chiffres>)" >&2; exit 64; }
[ "$#" -eq 1 ] || usage
issue="$1"
case "$issue" in [0-9][0-9][0-9]-[0-9][0-9]) ;; *) usage ;; esac
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "Pas un dépôt Git." >&2; exit 64; }

neutraliser() { tr '\t\r\n' '   ' | tr -d '\000-\010\013\014\016-\037\177'; } # donnée recopiée : contrôles retirés, une seule ligne
refus() { printf 'DEMARRAGE REFUSÉ %s : %s\n' "$issue" "$(printf '%s' "$1" | neutraliser)"; exit 1; }
derniere_ligne() { printf '%s\n' "$1" | awk 'NF { l = $0 } END { print l }'; }

# L'issue : un seul fichier docs/issues/<issue>[-…].md, jamais un lien symbolique.
fichier=""; nombre=0
while IFS= read -r f; do
  case "$f" in "docs/issues/$issue.md"|"docs/issues/$issue-"*.md) fichier="$f"; nombre=$((nombre + 1)) ;; esac
done < <(issue_fichiers "$issue")
{ [ "$nombre" -eq 1 ] && [ ! -L "$fichier" ] && [ ! -L docs/issues ]; } || refus "issue introuvable"

# Dossier de travail où la branche donnée est sortie (git worktree list --porcelain, lu comme des données) : rien si elle n'est sortie nulle part.
dossier_de_branche() { # dossier_de_branche <branche>
  git worktree list --porcelain | awk -v b="refs/heads/$1" '
    /^worktree / { chemin = substr($0, 10); next }
    $0 == "branch " b { print chemin; exit }'
}

statut="$(issue_champ "$fichier" statut)"
case "$statut" in
  "À faire") ;;
  "En cours")
    existante="$(issue_champ "$fichier" branche)"
    if [ -n "$existante" ]; then dossier_existant="$(dossier_de_branche "$existante")"; else dossier_existant="$(dossier_de_branche "feat/$(basename "$fichier" .md)")"; fi
    if [ -n "$dossier_existant" ] && [ -d "$dossier_existant" ]; then
      printf 'DEMARRAGE DÉJÀ FAIT %s : %s\n' "$issue" "$(printf '%s' "$dossier_existant" | neutraliser)"; exit 0
    fi
    refus "statut En cours (attendu : À faire)" ;;
  *) refus "statut $statut (attendu : À faire)" ;;
esac

# Dépendances : statuts du tableau de etat-issues.sh (statut local : « Fait » ici = fusionné dans le dossier de develop). Colonnes lues depuis la droite : Dépend de, Statut.
tableau="$("$dossier_scripts/etat-issues.sh" 2>/dev/null)" || refus "issue non démarrable (etat-issues.sh ne rend pas l'état des issues)"
dependances="$(issue_liste "$fichier" depend_de)"
while IFS= read -r dep; do
  [ -n "$dep" ] || continue
  etat_dep="$(printf '%s\n' "$tableau" | awk -F'|' -v id="$dep" '{ g = $2; gsub(/^ +| +$/, "", g); if (g == id) { s = $(NF - 3); gsub(/^ +| +$/, "", s); print s; exit } }')"
  [ -n "$etat_dep" ] || refus "issue non démarrable (dépendance $dep introuvable)"
  [ "$etat_dep" = "Fait" ] || refus "issue non démarrable (dépendance $dep : statut $etat_dep, attendu : Fait et fusionnée dans develop)"
done <<< "$dependances"

# Retour à l'état d'avant : retire les dossiers et les branches apparus depuis le relevé, sans --force.
branches_avant="$(git for-each-ref --format='%(refname)' refs/heads)"
retour_arriere() {
  local ref nom dossier_r
  while IFS= read -r ref; do
    [ -n "$ref" ] || continue
    printf '%s\n' "$branches_avant" | grep -qxF -- "$ref" && continue
    nom="${ref#refs/heads/}"
    dossier_r="$(dossier_de_branche "$nom")"
    if [ -n "$dossier_r" ]; then git worktree remove "$dossier_r" >/dev/null 2>&1 || echo "Retour à l'état d'avant incomplet : dossier non retiré ($(printf '%s' "$dossier_r" | neutraliser))."; fi
    git branch -d "$nom" >/dev/null 2>&1 || echo "Retour à l'état d'avant incomplet : branche non supprimée ($(printf '%s' "$nom" | neutraliser))."
  done < <(git for-each-ref --format='%(refname)' refs/heads)
}

sortie_creer="$("$dossier_scripts/worktree-issue.sh" creer "$issue" 2>&1)"; code=$?
if [ "$code" -ne 0 ]; then
  retour_arriere
  refus "$(derniere_ligne "$sortie_creer")"
fi
dossier="$(printf '%s\n' "$sortie_creer" | sed -n 's/^dossier : //p' | head -n 1)"
branche="$(printf '%s\n' "$sortie_creer" | sed -n 's/^branche : //p' | head -n 1)"
ligne_base="$(printf '%s\n' "$sortie_creer" | sed -n 's/^base    : //p' | head -n 1)"
base_sha="${ligne_base%% *}"; base_ref="${ligne_base##*(}"; base_ref="${base_ref%)}"
valide=1
case "$dossier" in /*) [ -d "$dossier" ] || valide=0 ;; *) valide=0 ;; esac
case "$branche" in ''|-*) valide=0 ;; *) git check-ref-format "refs/heads/$branche" 2>/dev/null || valide=0 ;; esac
git rev-parse --verify --quiet "$base_sha^{commit}" >/dev/null 2>&1 || valide=0
if [ "$valide" -ne 1 ]; then retour_arriere; refus "sortie inattendue de worktree-issue.sh"; fi

sortie_consigner="$(cd "$dossier" && scripts/consigner.sh demarrer "$issue" "$branche" 2>&1)"; code=$?
derniere="$(derniere_ligne "$sortie_consigner")"
if [ "$code" -ne 0 ]; then
  retour_arriere
  refus "$derniere"
fi
fin="${derniere#CONSIGNE "$issue" demarrer : }"
if [ "$fin" = "$derniere" ]; then refus "consignation inattendue : $derniere"; fi

printf 'Dossier : %s\n' "$(printf '%s' "$dossier" | neutraliser)"
printf 'Branche : %s\n' "$(printf '%s' "$branche" | neutraliser)"
printf 'Base : %s (%s)\n' "$(printf '%s' "$base_ref" | neutraliser)" "$(git rev-parse --short "$base_sha")"
printf 'DEMARRAGE OK %s : %s\n' "$issue" "$(printf '%s' "$fin" | neutraliser)"
