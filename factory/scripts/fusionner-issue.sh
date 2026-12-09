#!/usr/bin/env bash
# Fusion d'une issue (PRD 021, issue 021-03, partie préparation ; D-86, D-124, D-126). Réservé à la session (un sous-agent ne le lance jamais).
# Ce fichier porte la préparation (RG-15 à RG-18) ; la clôture, la fusion contrôlée dans develop et ce qui suit (RG-19 à RG-22) s'y ajoutent à la suite (issue 021-04).
#
# Usage : scripts/fusionner-issue.sh <issue>          (<issue> : <3 chiffres>-<2 chiffres>, fichier docs/issues/<issue>-*.md unique)
# Commande rejouable, sans état caché (RG-17) : chaque appel relit tout (fichier de revue, dépôt, journal de la suite) et fait l'étape suivante ; la session la relance tant qu'elle rend 3.
# Préconditions (RG-15), avant toute écriture ; refus « FUSION REFUSÉE <issue> : <motif> », code 1 :
#   issue introuvable ; branche protégée (main, master, develop) ; statut autre que « En revue » (lu dans le dernier commit de la branche) ; dossier de l'issue ou de develop absent ou non propre
#   (fichiers non suivis non ignorés compris) ; ligne de tête du fichier de revue autre que APPROUVÉ (lue par lib-verdict.sh, comme scripts/verdict-revue.sh) ; verdict de la dernière itération autre
#   que APPROUVÉ ; constat BLOQUANT ou IMPORTANT « ouvert » au tableau « Suivi des constats » (statut lu dans sa colonne) ; commit relu absent ou non ancêtre de HEAD ; commit de code après le
#   commit relu : un commit de <commit relu>..HEAD (première filiation) qui modifie autre chose que les fichiers de suivi de l'issue (son fichier d'issue, son fichier de revue, backlog.md) et qui
#   n'est pas une fusion de develop faite par ce script ; une fusion dont chaque parent secondaire est dans develop est tolérée sans regarder son contenu (limite connue : une fusion qui y glisse un changement de code n'est pas détectée). La branche déjà dans develop, issue à « Fait » : « FUSION DÉJÀ FAITE <issue> : <branche> est déjà dans develop », code 0, rien fait.
# Develop dans la branche (RG-16) : si develop n'est pas un ancêtre de HEAD, elle y est fusionnée (git merge --no-ff, dans le dossier de l'issue). Conflit : git merge --abort (branche, index et arbre
#   comme avant), « FUSION CONFLIT <issue> : develop ne se fusionne pas dans <branche>, fusion annulée » puis « Fichiers en conflit : <liste> » (noms neutralisés, 20 au plus puis « … et <m> autre(s) »), code 2.
# Suite (RG-17, RG-18) : l'état de la suite avant-fusion sur le HEAD est lu par scripts/lancer-suite.sh etat ; aucune suite : lancée par lancer-suite.sh lancer avant-fusion <issue> (fin-issue.sh puis la suite
#   avec l'historique, sous un même verrou) ; « FUSION EN ATTENTE <issue> : suite avant-fusion lancée sur <sha court> » (code 3) ; suite en cours ou verrou pris par une autre suite : « FUSION EN ATTENTE »
#   (code 3) ; suite en échec : « FUSION ECHEC <issue> : suite en échec (avant-fusion, <état>) ; journal : <chemin> » (code 1), rien d'autre fait, l'issue reste « En revue ». Suite OK sur ce HEAD :
#   « FUSION PRÊTE <issue> : suite avant-fusion OK sur <sha court> » (code 0), la clôture et la fusion contrôlée viennent ensuite (021-04). Ce script ne pousse pas, ne touche ni main ni develop.
# Aucun texte lu (fichier d'issue, de revue, journal, sortie d'un script, nom de fichier, nom de branche) n'est évalué ni passé à un shell ; les lignes recopiées sont neutralisées ; le fichier de revue
#   est une donnée non fiable (seuls des mots fixes en sortent). Dernière ligne de la sortie : la ligne « FUSION … » (sauf après un conflit : « Fichiers en conflit : … »).
# Code de sortie : 0 (prête, déjà faite) ; 1 refus ou échec ; 2 conflit ; 3 en attente ; 64 usage.
set -uo pipefail
export LC_ALL=C

racine="$(cd "$(dirname "$0")/.." && pwd)"
dossier_scripts="$(cd "$(dirname "$0")" && pwd)"
cd "$racine" || exit 1
# shellcheck source=lib-issues.sh
. "$dossier_scripts/lib-issues.sh"
# shellcheck source=lib-verdict.sh
. "$dossier_scripts/lib-verdict.sh"

usage() { echo "Usage : scripts/fusionner-issue.sh <issue>   (<issue> : <3 chiffres>-<2 chiffres>)" >&2; exit 64; }
[ "$#" -eq 1 ] || usage
issue="$1"
case "$issue" in [0-9][0-9][0-9]-[0-9][0-9]) ;; *) usage ;; esac
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "Pas un dépôt Git." >&2; exit 64; }

neutraliser() { tr '\t\r\n' '   ' | tr -d '\000-\010\013\014\016-\037\177'; } # donnée recopiée : contrôles retirés, une seule ligne
refus() { printf 'FUSION REFUSÉE %s : %s\n' "$issue" "$(printf '%s' "$1" | neutraliser)"; exit 1; }
echec() { printf 'FUSION ECHEC %s : %s\n' "$issue" "$(printf '%s' "$1" | neutraliser)"; exit 1; }
attente() { printf 'FUSION EN ATTENTE %s : %s\n' "$issue" "$(printf '%s' "$1" | neutraliser)"; exit 3; }
derniere_ligne() { printf '%s\n' "$1" | awk 'NF { l = $0 } END { print l }'; }
propre() { [ -z "$(git -C "$1" status --porcelain --untracked-files=normal 2>/dev/null)" ]; } # propre <dossier> : aucun changement, fichiers non suivis non ignorés compris

# L'issue : un seul fichier docs/issues/<issue>[-…].md, jamais un lien symbolique.
fichier=""; nombre=0
while IFS= read -r f; do
  case "$f" in "docs/issues/$issue.md"|"docs/issues/$issue-"*.md) fichier="$f"; nombre=$((nombre + 1)) ;; esac
done < <(issue_fichiers "$issue")
{ [ "$nombre" -eq 1 ] && [ ! -L "$fichier" ] && [ ! -L docs/issues ]; } || refus "issue introuvable"
nom_fichier="$(basename "$fichier")"

# La branche : le champ « branche: » (une donnée), à défaut feat/<nom du fichier>, comme demarrer-issue.sh. Branche protégée, nom hors liste blanche ou absent : refus.
branche="$(issue_champ "$fichier" branche)"
[ -n "$branche" ] || branche="feat/${nom_fichier%.md}"
case "$(printf '%s' "$branche" | tr 'A-Z' 'a-z')" in main|master|develop) refus "branche protégée" ;; esac
case "$branche" in -*|*[!A-Za-z0-9._/-]*) refus "dossier de l'issue absent ou non propre" ;; esac
git check-ref-format "refs/heads/$branche" 2>/dev/null && git rev-parse --verify --quiet "refs/heads/$branche^{commit}" >/dev/null 2>&1 || refus "dossier de l'issue absent ou non propre"
git rev-parse --verify --quiet refs/heads/develop >/dev/null 2>&1 || refus "dossier de develop absent ou non propre"

# Statut dans le dernier commit de la branche (le fichier de develop n'a pas encore celui de la revue). Déjà dans develop avec « Fait » : rien à faire.
statut="$(issue_champ <(git show "refs/heads/$branche:docs/issues/$nom_fichier" 2>/dev/null) statut)"
if [ "$statut" = "Fait" ] && git merge-base --is-ancestor "refs/heads/$branche" refs/heads/develop; then
  printf 'FUSION DÉJÀ FAITE %s : %s est déjà dans develop\n' "$issue" "$(printf '%s' "$branche" | neutraliser)"; exit 0
fi
[ "$statut" = "En revue" ] || refus "statut ${statut:-inconnu} (attendu : En revue)"

# Dossiers de travail : celui de l'issue et celui de develop, sortis et propres.
dossier="$(dossier_de_branche "$branche")"
{ [ -n "$dossier" ] && [ -d "$dossier" ] && propre "$dossier"; } || refus "dossier de l'issue absent ou non propre"
dossier_develop="$(dossier_de_branche develop)"
{ [ -n "$dossier_develop" ] && [ -d "$dossier_develop" ] && propre "$dossier_develop"; } || refus "dossier de develop absent ou non propre"

# Fichier de revue : docs/reviews/<issue>.md du dossier de l'issue, lu comme une donnée (ni lien symbolique, ni plus de 1 Mio, jamais évalué).
revue="$dossier/docs/reviews/$issue.md"
fichier_motif_refus "$revue"
if [ -n "$motif_refus" ]; then verdict="INCONNU"; else verdict_lire "$revue" 1 >/dev/null 2>&1; fi
[ "$verdict" = "APPROUVÉ" ] || refus "verdict de la revue : $verdict (attendu : APPROUVÉ)"

# Dernière itération : les deux lignes qui suivent le dernier titre « ## Itération <n> (… » ; puis le tableau des constats, statut lu dans sa colonne.
iteration="$(awk '
  /^## Itération [0-9]+ \(/ { h = NR; v = ""; c = ""; next }
  h && NR == h + 1 { v = $0 }
  h && NR == h + 2 { c = $0 }
  END { print v; print c }' "$revue")"
verdict_iteration="$(printf '%s\n' "$iteration" | sed -n 1p)"
commit_relu="$(printf '%s\n' "$iteration" | sed -n 2p)"
[ "$verdict_iteration" = "Verdict de l'itération : APPROUVÉ" ] || refus "dernière itération non approuvée"

constat="$(awk '
  function rogner(x) { gsub(/^[ \t]+|[ \t]+$/, "", x); return x }
  /^## Suivi des constats$/ { dans = 1; next }
  dans && /^## / { exit }
  dans && /^\|/ {
    l = $0; gsub(/\\\|/, "\001", l); sub(/^[ \t]*\|/, "", l); sub(/\|[ \t]*$/, "", l)
    n = split(l, c, "|")
    if (!entete) {
      entete = 1; cols = n
      for (i = 1; i <= n; i++) if (rogner(c[i]) == "Statut") col = i
      if (!col || (n != 5 && n != 6)) { print "ILLISIBLE"; exit }
      next
    }
    if (!separe) { separe = 1; next }
    if (n != cols) { print "ILLISIBLE"; exit }
    g = toupper(rogner(c[2])); s = rogner(c[col])
    if ((g == "BLOQUANT" || g == "IMPORTANT") && substr(s, 1, 6) == "ouvert") { print "OUVERT " rogner(c[1]) " " g; exit }
  }
  END { if (!entete) print "ILLISIBLE" }' "$revue")"
case "$constat" in
  "") ;;
  ILLISIBLE) refus "tableau des constats illisible" ;;
  OUVERT\ *) numero_gravite="${constat#OUVERT }"; refus "constat ouvert (${numero_gravite%% *}, ${numero_gravite#* })" ;;
esac

# Commit relu : un identifiant hexadécimal, un commit présent et ancêtre de HEAD ; rien d'autre que du suivi (ou une fusion de develop) ensuite, dans la première filiation de la branche.
re_relu='^Commit relu : ([0-9a-f]{4,40})$'
[[ "$commit_relu" =~ $re_relu ]] || refus "commit relu absent ou illisible"
commit_relu="${BASH_REMATCH[1]}"
{ git -C "$dossier" rev-parse --verify --quiet "$commit_relu^{commit}" >/dev/null 2>&1 && git -C "$dossier" merge-base --is-ancestor "$commit_relu" HEAD; } || refus "commit relu absent ou illisible"

fichier_de_suivi() { # fichier_de_suivi <chemin> : un fichier que la revue et la clôture de cette issue modifient
  case "$1" in "docs/issues/$issue.md"|"docs/issues/$issue-"*.md|"docs/reviews/$issue.md"|backlog.md) return 0 ;; esac
  return 1
}
while IFS= read -r c; do
  [ -n "$c" ] || continue
  parents="$(git -C "$dossier" rev-list --parents -n 1 "$c" | cut -d' ' -f2-)"
  case "$parents" in
    *" "*) # fusion : chaque parent après le premier est dans develop
      secondaires="${parents#* }"; de_develop=1
      for parent in $secondaires; do git merge-base --is-ancestor "$parent" refs/heads/develop || de_develop=0; done
      [ "$de_develop" -eq 1 ] || refus "commit de code après le commit relu ($(git -C "$dossier" rev-parse --short "$c"))"
      continue ;;
  esac
  while IFS= read -r -d '' chemin; do
    fichier_de_suivi "$chemin" || refus "commit de code après le commit relu ($(git -C "$dossier" rev-parse --short "$c"))"
  done < <(git -C "$dossier" diff-tree --root --no-commit-id --name-only -r -z "$c")
done < <(git -C "$dossier" rev-list --first-parent --reverse "$commit_relu..HEAD")

# Develop dans la branche (RG-16).
if ! git -C "$dossier" merge-base --is-ancestor refs/heads/develop HEAD; then
  if ! git -C "$dossier" merge --no-ff --no-edit -m "Merge branch 'develop' into $branche" refs/heads/develop >/dev/null 2>&1; then
    liste=""; nb=0
    while IFS= read -r -d '' chemin; do
      nb=$((nb + 1))
      [ "$nb" -gt 20 ] || liste="$liste${liste:+, }$(printf '%s' "$chemin" | neutraliser)"
    done < <(git -C "$dossier" diff --name-only --diff-filter=U -z)
    [ "$nb" -le 20 ] || liste="$liste, … et $((nb - 20)) autre(s)"
    git -C "$dossier" merge --abort >/dev/null 2>&1
    [ "$nb" -gt 0 ] || echec "fusion de develop dans la branche impossible, fusion annulée"
    printf 'FUSION CONFLIT %s : develop ne se fusionne pas dans %s, fusion annulée\n' "$issue" "$(printf '%s' "$branche" | neutraliser)"
    printf 'Fichiers en conflit : %s\n' "$liste"
    exit 2
  fi
fi

# Suite avant-fusion sur le HEAD (RG-17) : l'état est lu par lancer-suite.sh ; aucune suite pour ce commit : elle est lancée.
court="$(git -C "$dossier" rev-parse --short HEAD)"
suite="$dossier_scripts/lancer-suite.sh"
sortie_etat="$("$suite" etat avant-fusion "$issue" 2>&1)"; code_etat=$?
ligne_etat="$(derniere_ligne "$sortie_etat")"
case "$code_etat" in
  0) # terminée OK pour ce HEAD
    re_ok="^SUITE TERMINÉE : avant-fusion $issue sur $court : OK ; journal : "
    [[ "$ligne_etat" =~ $re_ok ]] || echec "état de la suite inattendu : $ligne_etat"
    printf 'FUSION PRÊTE %s : suite avant-fusion OK sur %s\n' "$issue" "$court"; exit 0 ;;
  1) # échec (ou refus de lancer-suite.sh) : rien d'autre n'est fait
    re_echec="^SUITE TERMINÉE : avant-fusion $issue sur $court : (ECHEC \((code [0-9]{1,3}|interrompue)\)) ; journal : (.*)$"
    if [[ "$ligne_etat" =~ $re_echec ]]; then echec "suite en échec (avant-fusion, ${BASH_REMATCH[1]}) ; journal : ${BASH_REMATCH[3]}"; fi
    echec "$ligne_etat" ;;
  3) attente "suite en cours (avant-fusion $issue)" ;;
  4) ;; # aucune suite pour ce HEAD : lancée ci-dessous
  *) echec "état de la suite inattendu : $ligne_etat" ;;
esac
sortie_suite="$("$suite" lancer avant-fusion "$issue" 2>&1)"; code_suite=$?
ligne_suite="$(derniere_ligne "$sortie_suite")"
[ "$code_suite" -ne 0 ] || attente "suite avant-fusion lancée sur $court"
re_prise="^SUITE REFUSÉE : une suite tourne déjà \(([a-z-]+ [A-Za-z0-9./-]+) sur "
if [[ "$ligne_suite" =~ $re_prise ]]; then attente "une autre suite tourne (${BASH_REMATCH[1]})"; fi
echec "$ligne_suite"
