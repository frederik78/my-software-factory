#!/usr/bin/env bash
# Isolation d'une issue dans un `git worktree` (un dossier de travail à part, sur sa propre branche) : plusieurs agents peuvent travailler
# en parallèle sans se marcher dessus, et rien n'est jamais construit sur `main` ni sur `develop`.
#
# Usage : scripts/worktree-issue.sh creer <issue> [--base <référence>]
#         scripts/worktree-issue.sh nettoyer <issue> [--branche] [--force]
#         scripts/worktree-issue.sh lister
#         scripts/worktree-issue.sh initialiser <source> <conteneur>
#   <issue> = id (ex. 001-03) ; la branche est le champ `branche:` de l'issue s'il est rempli (ex. refactor/001-22-x ; nom invalide = 64),
#   sinon `feat/<nom du fichier d'issue sans .md>` (ex. feat/001-03-formatage).
#   Structure recommandée : clone bare dans <conteneur>/.git et un worktree par issue, au même niveau, dans <conteneur>/<branche avec / remplacé par -> ;
#   `creer` y lance aussi factory/sync.sh. Dépôt classique : `../<dépôt>-<id>`, sans sync.sh, avec un avertissement.
#   initialiser  crée le conteneur depuis un dépôt existant (clone bare, origin vers l'URL de la source, refspec de suivi, fetch). Refuse un conteneur existant ;
#             ne modifie jamais la source. Les fichiers non suivis (.env, .factory.local.conf) ne sont ni lus ni copiés.
#   creer     crée le dossier sur une branche neuve partant de la base (défaut : develop si elle existe, sinon origin/develop, sinon origin/HEAD, sinon main, sinon master ;
#             pour des branches empilées, `--base feat/001-01-…`). Affiche le dossier, la branche et la base (borne de `git log <base>..HEAD`).
#   nettoyer  supprime le dossier de travail une fois la branche FUSIONNÉE dans la base (refus sinon, sauf --force) ; `--branche` supprime
#             aussi la branche (`git branch -d`, sûr : refuse une branche non fusionnée). Après la fusion, par l'utilisateur, ou par la session quand `NETTOYAGE_APRES_FUSION=oui`.
#   lister    liste les worktrees du dépôt.
#   creer fait un fetch si possible et avertit si la base locale est en retard ; nettoyer reconnaît une fusion faite sur origin.
#   nettoyer refuse, sauf --force, un dossier sorti de sa branche ou contenant des fichiers ignorés hors artefacts connus (liste affichée, contenu jamais lu).
# Protection : nettoyer refuse toujours `main`, `master` et `develop`, même avec --force (champ `branche:` hostile, quelle que soit la casse ; tout nom hors ASCII `[A-Za-z0-9._/-]` aussi),
#   refuse un dossier cible où l'une d'elles (ou un nom hors ASCII) est active, et refuse d'être lancé depuis le dossier de l'issue (code 1, rien supprimé) ;
#   creer refuse de même `main`, `master` et `develop` quelle que soit la casse, et tout nom hors ASCII (code 1, rien créé ni déplacé : sous APFS, `MASTER` ou `maſter` désigne `master`).
# Refus (code 1, rien n'est créé, déplacé ni supprimé, même avec --force) ; les messages ne recopient pas le champ `branche:` :
#   - creer : une branche locale existante ne diffère de celle de l'issue que par la casse (la branche exacte existante garde « existe déjà ») ;
#   - nettoyer : seule une branche qui n'en diffère que par la casse existe ;
#   - creer et nettoyer : le dossier cible est un lien symbolique (même pendant) ;
#   - nettoyer : un worktree détaché est enregistré sous un autre chemin que le dossier attendu.
# Un champ `branche:` qui commence par `refs/` ou `heads/` (casse ignorée) est invalide (code 64).
# Fusion vue sur origin : un système de fichiers peut confondre `origin/MASTER` ou `origin/maſter` avec `origin/master` ; nettoyer ne lit origin/<base> qu'après un fetch de cette seule branche, réécrite avec le commit reçu ;
#   distant injoignable ou branche absente du distant : aucune conclusion à partir d'origin. Une base locale (develop, ou main et master sans origin/HEAD) reste lue ; quand la base est « origin/… » (origin/develop sans develop locale, ou la branche d'origin/HEAD), il faut le réseau ou --force.
#   Une base « origin/… » qui imite main, master ou develop (casse, ſ, ﬅ, ﬆ), par exemple une branche par défaut `Master`, `Main` ou `Develop`, n'est jamais lue : seul --force passe.
# Limite : une branche locale existante au nom hors ASCII que le système de fichiers confond avec un nom ASCII (`feat/ſy` et `feat/sy` sous APFS) n'est pas détectée.
# Limite : `nettoyer --branche` lancé depuis un HEAD qui ne contient pas la branche supprime le dossier, puis échoue (code 1) et laisse la branche : lancez-le sur la branche où la fusion a eu lieu.
# Code de sortie : 0 ; 1 si l'opération est refusée ; 64 en cas d'erreur d'usage.
set -uo pipefail

dossier_appel="$PWD"
racine="$(cd "$(dirname "$0")/.." && pwd)"
cd "$racine" || exit 1
# shellcheck source=lib-issues.sh
. "$(dirname "$0")/lib-issues.sh"

usage() { sed -n 2,36p "$0" | sed 's/^# \{0,1\}//' >&2; exit 64; }
if [ "${1:-}" = "initialiser" ]; then
  [ $# -eq 3 ] || usage
  absolu() { case "$1" in /*) printf '%s' "$1" ;; *) printf '%s/%s' "$dossier_appel" "$1" ;; esac; }
  source_depot="$(absolu "$2")"; conteneur="$(absolu "$3")"
  git -C "$source_depot" rev-parse --git-dir >/dev/null 2>&1 || { echo "Pas un dépôt Git : $2" >&2; exit 64; }
  [ ! -e "$conteneur" ] || { echo "Le conteneur existe déjà : $conteneur" >&2; exit 1; }
  source_abs="$(cd "$source_depot" && pwd -P)"
  parent="$(dirname "$conteneur")"
  while [ ! -d "$parent" ]; do parent="$(dirname "$parent")"; done
  parent_abs="$(cd "$parent" && pwd -P)"
  case "$parent_abs/" in "$source_abs"/*) echo "Le conteneur ne peut pas être dans la source : $conteneur" >&2; exit 64 ;; esac
  if url="$(git -C "$source_abs" remote get-url origin 2>/dev/null)"; then sans_origin=0; else url="$source_abs"; sans_origin=1; fi
  git clone -q --bare "$source_abs" "$conteneur/.git" || exit 1
  git --git-dir="$conteneur/.git" remote set-url origin "$url" || exit 1
  git --git-dir="$conteneur/.git" config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*' || exit 1
  url_affichee="$(printf '%s' "$url" | sed -E 's#://[^/@]+@#://***@#')"
  git --git-dir="$conteneur/.git" fetch -q origin 2>/dev/null || { echo "Clone créé, mais git fetch a échoué depuis $url_affichee : relancez-le." >&2; exit 1; }
  # Suivi amont : git pull fonctionne dans un worktree de ces branches.
  git --git-dir="$conteneur/.git" for-each-ref --format='%(refname:short)' refs/heads | while IFS= read -r b; do
    if git --git-dir="$conteneur/.git" show-ref --verify --quiet "refs/remotes/origin/$b"; then
      git --git-dir="$conteneur/.git" config "branch.$b.remote" origin
      git --git-dir="$conteneur/.git" config "branch.$b.merge" "refs/heads/$b"
    fi
  done
  echo "conteneur : $conteneur"
  echo "origin    : $url_affichee"
  [ "$sans_origin" -eq 0 ] || echo "Avertissement : la source n'a pas d'origin ; origin vise le chemin local $url_affichee. Corrigez-le : git --git-dir=\"$conteneur/.git\" remote set-url origin <URL>."
  echo "Les fichiers non suivis (.env, .factory.local.conf...) ne sont pas copiés : recréez-les vous-même dans chaque worktree qui en a besoin."
  echo "Premier dossier : git --git-dir=\"$conteneur/.git\" worktree add \"$conteneur/develop\" develop"
  exit 0
fi
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "Pas un dépôt Git." >&2; exit 64; }

commande="${1:-}"; [ -n "$commande" ] || usage
shift

branche_de() { # branche_de <id> : champ « branche » de l'issue, sinon feat/<nom du fichier d'issue> ; code 1 = introuvable, 2 = branche invalide
  local f b
  f="$(issue_fichiers "$1" | grep -E "/$1(-[^/]*)?\.md$")"
  # Identifiant exact : un préfixe (« 00 ») pourrait viser une autre issue.
  [ -n "$f" ] && [ "$(printf '%s\n' "$f" | wc -l)" -eq 1 ] || return 1
  b="$(issue_champ "$f" branche)"
  if [ -n "$b" ]; then
    # Le dashboard et etat-issues suivent ce champ : la branche créée doit être celle-là, jamais un nom reconstruit.
    case "$b" in -*|*..*) return 2 ;; esac
    # « refs/… » et « heads/… » (casse ignorée) désignent une référence complète, pas un nom de branche : refusés en texte littéral.
    case "$(printf '%s' "${b%%/*}" | LC_ALL=C tr 'A-Z' 'a-z')" in refs|heads) return 2 ;; esac
    git check-ref-format "refs/heads/$b" 2>/dev/null || return 2
    printf '%s' "$b"; return 0
  fi
  printf 'feat/%s' "$(basename "$f" .md)"
}
branche_ou_sortir() { # branche_ou_sortir <id> : la branche de l'issue, ou sortie 64 avec le motif
  local b code
  b="$(branche_de "$1")"; code=$?
  case "$code" in
    0) printf '%s' "$b" ;;
    2) echo "Branche invalide dans l'en-tête de l'issue $1 (champ « branche »)." >&2; exit 64 ;;
    *) echo "Issue introuvable : $1" >&2; exit 64 ;;
  esac
}

# Fonctionne depuis n'importe quel worktree : le conteneur se déduit du dossier Git commun, jamais de $racine.
conteneur_bare() { # affiche le conteneur si la structure est bare ; code 1 sinon
  local commun
  commun="$(cd "$(git rev-parse --git-common-dir)" && pwd -P)" || return 1
  [ "$(basename "$commun")" = ".git" ] && [ "$(git config --bool core.bare)" = "true" ] || return 1
  dirname "$commun"
}

fetch_averti=""
avertir_fetch() { # une seule fois par commande
  [ -n "$fetch_averti" ] || echo "Avertissement : fetch impossible, références distantes peut-être anciennes." >&2
  fetch_averti=1
}
mise_a_jour() { # fetch si possible, sans bloquer hors réseau
  git remote get-url origin >/dev/null 2>&1 || return 0
  GIT_TERMINAL_PROMPT=0 git fetch -q origin 2>/dev/null || avertir_fetch
}

# Un nom qui n'est pas exactement main, master ou develop mais que le système de fichiers peut confondre avec l'un d'eux : casse, et les trois caractères
# qu'APFS tient pour des lettres ASCII de ces noms (ſ, ﬅ, ﬆ ; mesuré sur tout Unicode). Les autres noms accentués n'imitent rien.
imite_base_protegee() { # imite_base_protegee <nom>
  case "$1" in main|master|develop) return 1 ;; esac
  local n="${1//ſ/s}"
  n="${n//ﬅ/st}"
  branche_protegee "${n//ﬆ/st}"
}

# Sur un système de fichiers qui confond MASTER (ou maſter) avec master, le fetch écrit refs/remotes/origin/MASTER, qui se lit ensuite comme origin/master (PRD 027, RG-13, mesuré).
# Le contrôle de fusion refait donc le fetch de la seule branche et réécrit origin/<nom> avec le commit reçu : git, qui croit la référence à jour, ne le ferait pas seul.
# Le commit est reçu dans une référence propre à ce processus et la fusion se juge sur lui : FETCH_HEAD comme origin/<nom> peuvent être réécrits
# par un fetch concurrent (IDE, autre session). Le corps est un sous-shell : la référence temporaire est supprimée même s'il est arrêté.
branche_distante_recue() ( # branche_distante_recue <nom> [option de fetch]... : affiche le commit de la branche <nom> du distant et en réécrit origin/<nom> ; code 1 si elle n'est pas reçue
  nom="$1"; shift
  temporaire="refs/factory/reception-$$"
  trap 'git update-ref -d "$temporaire" 2>/dev/null' EXIT
  GIT_TERMINAL_PROMPT=0 git fetch -q --no-tags "$@" origin "+refs/heads/$nom:$temporaire" 2>/dev/null || exit 1
  recu="$(git rev-parse -q --verify "$temporaire^{commit}")" || exit 1
  git update-ref --no-deref "refs/remotes/origin/$nom" "$recu" 2>/dev/null
  printf '%s' "$recu"
)

base_distante_recue() { # base_distante_recue <nom> : comme branche_distante_recue, pour le contrôle de fusion
  # Une imitation, par exemple visée par origin/HEAD, n'est jamais une base de fusion.
  imite_base_protegee "$1" && return 1
  branche_distante_recue "$1"
}

# Pour creer (PRD 042, RG-05 à RG-07). --refmap= : le fetch n'écrit que la référence temporaire ; la mise à jour d'office d'origin/<nom> échouerait quand son fichier
# porte la valeur d'une variante de casse (verrou refusé), et la branche ne serait pas reçue. Le nom est comparé en texte à la liste du distant : un fetch qui échoue ne dit pas, seul, que la branche manque.
recevoir_base() { # recevoir_base <nom> : positionne base_recue ; code 0 = branche reçue, 1 = le distant répond sans cette branche exacte, 2 = aucune conclusion
  local liste
  base_recue=""
  git remote get-url origin >/dev/null 2>&1 || return 2
  base_recue="$(branche_distante_recue "$1" --refmap=)" && return 0
  if liste="$(GIT_TERMINAL_PROMPT=0 git ls-remote origin 2>/dev/null)"; then
    case $'\n'"$liste"$'\n' in *$'\t'"refs/heads/$1"$'\n'*) ;; *) return 1 ;; esac
  fi
  avertir_fetch
  return 2
}

# Fichiers ignorés hors artefacts régénérables : leurs noms seulement, jamais leur contenu.
ignores_a_proteger() { # ignores_a_proteger <dossier>
  git -C "$1" ls-files -oi --exclude-standard --directory | grep -vE '(^|/)(target|build|node_modules|dist|\.claude|\.agents|\.factory|__pycache__|\.pytest_cache|\.mypy_cache|\.ruff_cache|\.gradle|\.venv|coverage|\.cache)(/|$)'
}

# Sans tenir compte de la casse : sur un système de fichiers insensible à la casse (macOS), `Develop` désigne le dossier et la branche de `develop`.
branche_protegee() { # branche_protegee <branche> : code 0 si c'est main, master ou develop, quelle que soit la casse
  case "$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')" in main|master|develop) return 0 ;; *) return 1 ;; esac
}

# APFS confond aussi des lettres hors ASCII avec leur forme ASCII (« maſter », U+017F, ou la ligature « maﬆer » désignent le fichier de `master`) :
# creer et nettoyer n'acceptent que des noms ASCII, comparés octet par octet (locale C), plutôt qu'une liste d'équivalences Unicode toujours incomplète.
branche_ascii() { # branche_ascii <branche> : code 0 si le nom n'a que des caractères [A-Za-z0-9._/-]
  local LC_ALL=C # case, sans tube ni fichier temporaire : un échec de l'un ferait accepter le nom
  case "$1" in *[!A-Za-z0-9._/-]*) return 1 ;; esac
  return 0
}

dossier_sur_branche_protegee() { # dossier_sur_branche_protegee <dossier> : code 0 si un worktree de ce dossier (même inode) a une branche protégée, ou hors ASCII, active
  local ligne chemin="" active
  while IFS= read -r ligne; do
    case "$ligne" in
      "worktree "*) chemin="${ligne#worktree }" ;;
      "branch refs/heads/"*)
        active="${ligne#branch refs/heads/}"
        # Hors ASCII : peut-être un alias de master sous APFS (worktree fait à la main), traité comme protégé.
        [ "$chemin" -ef "$1" ] && { branche_protegee "$active" || ! branche_ascii "$active"; } && return 0 ;;
    esac
  done < <(git worktree list --porcelain)
  return 1
}

# Comparaison littérale (jamais un motif, jamais une option), sur la liste des références locales (fichiers ou compactées) : sur un système de fichiers
# insensible à la casse (macOS), `git show-ref` lit le fichier d'une branche voisine ; le refus est le même sous Linux, où elles pourraient coexister.
etat_branche() { # etat_branche <branche> : code 0 = la branche exacte existe, 1 = seule une variante de casse existe, 2 = aucune
  local ref nom voulu variante=2
  voulu="$(printf '%s' "$1" | LC_ALL=C tr 'A-Z' 'a-z')"
  while IFS= read -r ref; do
    nom="${ref#refs/heads/}"
    if [ "$nom" = "$1" ]; then return 0; fi
    [ "$(printf '%s' "$nom" | LC_ALL=C tr 'A-Z' 'a-z')" = "$voulu" ] && variante=1
  done < <(git for-each-ref --format='%(refname)' refs/heads)
  return "$variante"
}

# Appartenance exacte à la liste des références (fichiers ou compactées), en texte littéral : ni motif, ni tube, ni here-string. Liste illisible : la référence est absente.
ref_exacte() { # ref_exacte <référence complète> : code 0 si la référence existe sous ce nom exact
  local liste
  liste="$(git for-each-ref --format='%(refname)' refs/heads refs/remotes refs/tags)" || return 1
  case $'\n'"$liste"$'\n' in *$'\n'"$1"$'\n'*) return 0 ;; esac
  return 1
}

# Sur un système de fichiers insensible à la casse, git lit refs/heads/develop dans le fichier de DEVELOP : la référence se lit sans exister sous ce nom.
ref_confondue() { # ref_confondue <référence complète> : code 0 si git la lit alors qu'elle n'existe pas sous ce nom exact
  git show-ref --verify --quiet "$1" && ! ref_exacte "$1"
}

# Une référence en fichier l'emporte sur packed-refs : sur un système de fichiers insensible à la casse, git lit refs/heads/develop dans le fichier de DEVELOP
# même quand develop existe, compactée. La liste, elle, donne le commit de chaque nom exact : en cas d'écart, la base est ce commit.
lire_exacte() { # lire_exacte <référence complète existante> : positionne base_ref et, pour un suivi d'origin lu par son commit, base_amont
  local nom="$1" cible liste objet
  if cible="$(git symbolic-ref -q "$nom")"; then nom="$cible"; fi
  liste="$(git for-each-ref --format='%(refname) %(objectname)' refs/heads refs/remotes refs/tags)" || return 1
  liste=$'\n'"$liste"
  case "$liste" in *$'\n'"$nom "*) ;; *) return 1 ;; esac
  objet="${liste#*$'\n'"$nom "}"; objet="${objet%%$'\n'*}"
  base_ref="$1"
  [ "$(git rev-parse -q --verify "$nom")" != "$objet" ] || return 0
  base_ref="$objet"
  case "$nom" in refs/remotes/origin/*) base_amont="${nom#refs/remotes/origin/}" ;; esac
}

# Expression de révision (develop^, develop~1, develop@{0}) : laissée à git, sauf si son nom de tête n'existe qu'en une autre casse (code 1)
# ou si git lirait ce nom dans le fichier d'une autre casse (elle part alors du commit de la liste ; @{…} lit un journal : code 1).
resoudre_expression() { # resoudre_expression <valeur de --base> : positionne base_ref
  local tete suffixe ref
  tete="${1%%[~^:]*}"; tete="${tete%%@\{*}"; suffixe="${1#"$tete"}"
  [ -n "$tete" ] && [ -n "$suffixe" ] || return 0
  for ref in "refs/heads/$tete" "refs/remotes/$tete" "$tete" "refs/$tete"; do
    case "$ref" in refs/heads/*|refs/remotes/*) ;; *) continue ;; esac
    if ref_exacte "$ref"; then
      lire_exacte "$ref" || return 1
      if [ "$base_ref" = "$ref" ]; then base_ref="$1"; return 0; fi
      case "$suffixe" in @*) return 1 ;; esac
    else
      ref_confondue "$ref" || continue
      ref_exacte "refs/tags/$tete" && lire_exacte "refs/tags/$tete" || return 1
    fi
    base_ref="$base_ref$suffixe"; base_amont=""
    return 0
  done
}

# Un suivi d'origin que git sait lire (le sien, ou le fichier d'une autre casse) n'est une base que reçu du distant.
recevoir_suivi() { # recevoir_suivi <référence complète> : positionne base_ref (commit reçu) et base_suivi ; codes de recevoir_base
  local code
  recevoir_base "${1#refs/remotes/origin/}"; code=$?
  [ "$code" -eq 0 ] || return "$code"
  base_suivi="$1"; base_ref="$base_recue"
}

suivi_de_la_valeur() { # suivi_de_la_valeur <valeur de --base> : affiche le suivi d'origin que la valeur nomme (origin/HEAD : la branche visée) ; code 1 sinon
  local ref cible
  for ref in "refs/remotes/$1" "$1" "refs/$1"; do
    case "$ref" in refs/remotes/origin/?*) ;; *) continue ;; esac
    git show-ref --verify --quiet "$ref" || continue
    cible="$(git symbolic-ref -q "$ref")" || cible="$ref"
    case "$cible" in refs/remotes/origin/HEAD) return 1 ;; refs/remotes/origin/?*) printf '%s' "$cible"; return 0 ;; esac
  done
  return 1
}

# Retard de la branche locale exacte de la base sur la branche exacte du distant (RG-09). Sans origin, le suivi posé en local est lu comme une base.
avertir_retard() { # avertir_retard <nom de la base> <ce que git lit de la base>
  local suivi="refs/remotes/origin/$1" amont retard
  ref_exacte "refs/heads/$1" && git show-ref --verify --quiet "$suivi" || return 0
  if git remote get-url origin >/dev/null 2>&1; then
    recevoir_base "$1" || return 0
    amont="$base_recue"
  else
    ref_exacte "$suivi" || return 0
    amont="$(lire_exacte "$suivi" && printf '%s' "$base_ref")"
  fi
  retard="$(git rev-list --count "$2..$amont")"
  [ "$retard" -eq 0 ] || echo "Avertissement : $1 a $retard commit(s) de retard sur origin/$1 ; mettez-la à jour (git pull dans son worktree)." >&2
}

# Base de creer, lue par nom complet : un nom court peut désigner une étiquette homonyme (PRD 042, RG-01).
# Positionne base (nom affiché), base_ref (ce qui est lu par git) et, pour une base reçue du distant, base_suivi. Sans valeur : la chaîne de base_par_defaut ; code 1 si aucun maillon n'existe.
# Avec une valeur : code 1 si git n'y lirait qu'une branche ou un suivi distant d'une autre casse.
resoudre_base() { # resoudre_base [valeur de --base]
  local ref code
  base="${1:-}"; base_ref="$base"; base_amont=""; base_suivi=""
  if [ -n "$base" ]; then
    # Jamais une option de git, même si une référence de ce nom a été posée à la main.
    case "$base" in -*) return 1 ;; esac
    # --base : une branche locale puis un suivi distant de ce nom exact l'emportent sur une étiquette ; toute autre valeur est laissée à git.
    for ref in "refs/heads/$base" "refs/remotes/$base"; do
      if [ "$ref" = "refs/remotes/$base" ]; then break; fi
      if ref_exacte "$ref"; then lire_exacte "$ref"; return; fi
    done
    if ref="$(suivi_de_la_valeur "$base")"; then
      recevoir_suivi "$ref"; code=$?
      case "$code" in 0|1) return "$code" ;; esac
    fi
    if ref_exacte "refs/remotes/$base"; then lire_exacte "refs/remotes/$base"; return; fi
    # « $base » et « refs/$base » : une référence complète, ou abrégée en heads/… ou remotes/….
    for ref in "refs/heads/$base" "refs/remotes/$base" "$base" "refs/$base"; do
      case "$ref" in refs/heads/*|refs/remotes/*) ;; *) continue ;; esac
      if ref_exacte "$ref"; then lire_exacte "$ref"; return; fi
      ref_confondue "$ref" || continue
      # Une étiquette de ce nom exact reste une base, lue par son nom complet : le nom court serait ambigu.
      ref_exacte "refs/tags/$base" || return 1
      lire_exacte "refs/tags/$base"; return
    done
    resoudre_expression "$base"; return
  fi
  if ref_exacte refs/heads/develop; then base=develop; lire_exacte refs/heads/develop; return; fi
  ref=refs/remotes/origin/develop; code=2
  if git show-ref --verify --quiet "$ref"; then recevoir_suivi "$ref"; code=$?; fi
  case "$code" in
    0) base=origin/develop; return 0 ;;
    2) if ref_exacte "$ref"; then base=origin/develop; lire_exacte "$ref"; return; fi ;;
  esac
  if ref="$(git symbolic-ref --quiet refs/remotes/origin/HEAD 2>/dev/null)"; then
    code=2
    case "$ref" in refs/remotes/origin/?*) recevoir_suivi "$ref"; code=$? ;; esac
    if [ "$code" -eq 0 ]; then base="${ref#refs/remotes/}"; return 0; fi
    if [ "$code" -eq 2 ] && ! ref_confondue "$ref"; then
      base="${ref#refs/remotes/}"; base_ref="$ref"
      # Une cible absente reste la base : elle sera « Base inconnue ».
      ! ref_exacte "$ref" || lire_exacte "$ref"
      return
    fi
  fi
  for ref in refs/heads/main refs/heads/master; do
    if ref_exacte "$ref"; then base="${ref#refs/heads/}"; lire_exacte "$ref"; return; fi
  done
  return 1
}

# Dossier réel attendu d'un dossier cible : le dossier du conteneur, résolu, suivi du nom.
chemin_attendu() { # chemin_attendu <dossier>
  printf '%s/%s' "$(cd "$(dirname "$1")" && pwd -P)" "$(basename "$1")"
}

dossier_detache_inattendu() { # dossier_detache_inattendu <dossier> : code 0 si un worktree détaché, enregistré pour le même dossier, l'est sous un autre chemin que le chemin réel attendu
  local ligne chemin="" attendu
  attendu="$(chemin_attendu "$1")"
  while IFS= read -r ligne; do
    case "$ligne" in
      "worktree "*) chemin="${ligne#worktree }" ;;
      detached) [ "$chemin" -ef "$1" ] && [ "$chemin" != "$attendu" ] && return 0 ;;
    esac
  done < <(git worktree list --porcelain)
  return 1
}

dossier_de() { # dossier_de <id> <branche>
  local c
  if c="$(conteneur_bare)"; then printf '%s/%s' "$c" "$(printf '%s' "$2" | tr '/' '-')"; return; fi
  printf '%s/%s-%s' "$(dirname "$racine")" "$(basename "$racine")" "$1"
}

case "$commande" in
  creer)
    id="${1:-}"; [ -n "$id" ] || usage; shift
    base=""
    while [ $# -gt 0 ]; do
      case "$1" in
        --base) base="${2:?--base attend une référence}"; shift ;;
        *) usage ;;
      esac
      shift
    done
    branche="$(branche_ou_sortir "$id")" || exit 64
    # Mêmes gardes que nettoyer : sous APFS, créer refs/heads/MASTER (ou maſter) quand master est compactée déplacerait master.
    if branche_protegee "$branche"; then
      echo "Branche protégée dans l'en-tête de l'issue $id (champ « branche ») : rien n'est créé ni déplacé." >&2; exit 1
    fi
    if ! branche_ascii "$branche"; then
      echo "Branche hors ASCII (lettres, chiffres, « . », « _ », « / », « - ») dans l'en-tête de l'issue $id (champ « branche ») : elle pourrait désigner main, master ou develop sur ce système de fichiers ; rien n'est créé ni déplacé." >&2; exit 1
    fi
    mise_a_jour
    if ! resoudre_base "$base"; then
      if [ -n "$base" ]; then echo "Base inconnue : $base" >&2; else echo "Aucune base trouvée (develop, origin/develop, origin/HEAD, main, master) : passez --base." >&2; fi
      exit 64
    fi
    git rev-parse --verify --quiet "$base_ref^{commit}" >/dev/null || { echo "Base inconnue : $base" >&2; exit 64; }
    etat_branche "$branche"; etat=$?
    if [ "$(git rev-parse --abbrev-ref HEAD)" = "$branche" ] || [ "$etat" -eq 0 ]; then
      echo "La branche $branche existe déjà : reprenez-la (git worktree add <dossier> $branche) ou supprimez-la." >&2; exit 1
    fi
    if [ "$etat" -eq 1 ]; then
      echo "Branche de l'en-tête de l'issue $id : une branche existante n'en diffère que par la casse ; rien n'est créé ni déplacé." >&2; exit 1
    fi
    dossier="$(dossier_de "$id" "$branche")"
    # Un lien symbolique (même pendant, que -e laisserait passer) n'est ni lu, ni suivi, ni modifié.
    if [ -L "$dossier" ]; then
      echo "Le dossier cible de l'issue $id est un lien symbolique : rien n'est créé ni supprimé." >&2; exit 1
    fi
    [ ! -e "$dossier" ] || { echo "Le dossier existe déjà : $dossier" >&2; exit 1; }
    avertir_retard "$base" "$base_ref"
    # Base reçue du distant : git part du suivi (et pose lui-même le suivi amont) tant qu'il vaut le commit reçu, sinon du commit.
    depart="$base_ref"
    if [ -n "$base_suivi" ]; then
      if [ "$(git rev-parse -q --verify "$base_suivi")" = "$base_ref" ]; then depart="$base_suivi"; else base_amont="${base_suivi#refs/remotes/origin/}"; fi
    fi
    git worktree add -q -b "$branche" "$dossier" "$depart" || exit 1
    # Parti du commit d'un suivi d'origin : git ne pose pas de lui-même le suivi amont qu'il aurait posé depuis la référence.
    if [ -n "$base_amont" ] && [ "$(git config branch.autoSetupMerge)" != false ]; then
      git config "branch.$branche.remote" origin && git config "branch.$branche.merge" "refs/heads/$base_amont"
    fi
    if conteneur_bare >/dev/null; then
      if [ -x "$dossier/factory/sync.sh" ]; then
        "$dossier/factory/sync.sh" >/dev/null || { echo "factory/sync.sh a échoué dans $dossier." >&2; exit 1; }
      else
        echo "Pas de factory/sync.sh exécutable dans $dossier : alias non créés." >&2
      fi
    else
      echo "Avertissement : structure bare recommandée (scripts/worktree-issue.sh initialiser <source> <conteneur>)." >&2
    fi
    echo "dossier : $dossier"
    echo "branche : $branche"
    echo "base    : $(git rev-parse "$base_ref")  ($base)"
    ;;
  nettoyer)
    id="${1:-}"; [ -n "$id" ] || usage; shift
    avec_branche=0; force=0
    while [ $# -gt 0 ]; do
      case "$1" in
        --branche) avec_branche=1 ;;
        --force) force=1 ;;
        *) usage ;;
      esac
      shift
    done
    branche="$(branche_ou_sortir "$id")" || exit 64
    # Branches protégées : jamais supprimées, même avec --force, quelle que soit la casse ; le message ne recopie pas le champ de l'issue.
    if branche_protegee "$branche"; then
      echo "Branche protégée dans l'en-tête de l'issue $id (champ « branche ») : rien n'est supprimé, même avec --force." >&2; exit 1
    fi
    if ! branche_ascii "$branche"; then
      echo "Branche hors ASCII (lettres, chiffres, « . », « _ », « / », « - ») dans l'en-tête de l'issue $id (champ « branche ») : elle pourrait désigner main, master ou develop sur ce système de fichiers ; rien n'est supprimé, même avec --force." >&2; exit 1
    fi
    dossier="$(dossier_de "$id" "$branche")"
    if [ -L "$dossier" ]; then
      echo "Le dossier cible de l'issue $id est un lien symbolique : rien n'est créé ni supprimé." >&2; exit 1
    fi
    # Seule la branche exacte est supprimée : une variante de casse (autre branche, ou fichier de référence confondu par le système de fichiers) n'est jamais touchée.
    etat_branche "$branche"
    if [ $? -eq 1 ]; then
      echo "Branche de l'en-tête de l'issue $id : seule une branche qui n'en diffère que par la casse existe ; rien n'est supprimé, même avec --force." >&2; exit 1
    fi
    # Worktree détaché enregistré sous un autre chemin que le dossier attendu (lien symbolique dans le chemin, develop en rebase interrompu) : jamais supprimé.
    if [ -d "$dossier" ] && dossier_detache_inattendu "$dossier"; then
      echo "Le dossier de l'issue $id est un worktree détaché dont le chemin réel n'est pas celui attendu : rien n'est supprimé, même avec --force." >&2; exit 1
    fi
    # Le dossier cible lui-même : refusé si une branche protégée y est active, quel que soit le nom qui y mène.
    if [ -d "$dossier" ] && dossier_sur_branche_protegee "$dossier"; then
      echo "Le dossier $dossier est sur une branche protégée : rien n'est supprimé, même avec --force." >&2; exit 1
    fi
    # Lancé depuis le dossier de l'issue, git worktree remove supprimerait le dossier courant avant l'échec de git branch -d.
    if [ -d "$dossier" ]; then
      case "$(cd "$dossier_appel" && pwd -P)/" in
        "$(cd "$dossier" && pwd -P)"/*) echo "Lancé depuis le dossier de l'issue $id : rien n'est supprimé ; relancez-le depuis un autre dossier." >&2; exit 1 ;;
      esac
    fi
    base="$(base_par_defaut)" || { echo "Aucune base trouvée : impossible de vérifier la fusion." >&2; exit 64; }
    # Nom court ambigu (une branche locale ou une étiquette « origin/… ») : git rend « remotes/origin/… », qui est toujours la référence distante.
    base="${base#refs/}"; base="${base#remotes/}"
    mise_a_jour
    fusionnee=0
    # Noms complets : un nom court désigne d'abord une étiquette. Une base « origin/… » n'est lue que par le chemin distant, ci-dessous.
    case "$base" in
      origin/*) ;;
      *) git merge-base --is-ancestor "refs/heads/$branche" "refs/heads/$base" 2>/dev/null && fusionnee=1 ;;
    esac
    recu="$(base_distante_recue "${base#origin/}")" && git merge-base --is-ancestor "refs/heads/$branche" "$recu" 2>/dev/null && fusionnee=1
    if [ "$fusionnee" -ne 1 ] && [ "$force" -ne 1 ]; then
      echo "La branche $branche n'est pas fusionnée dans $base : rien n'est supprimé (--force pour passer outre)." >&2; exit 1
    fi
    if [ -d "$dossier" ]; then
      if [ "$force" -ne 1 ]; then
        tete="$(git -C "$dossier" symbolic-ref -q HEAD || echo détaché)"; tete="${tete#refs/heads/}"
        if [ "$tete" != "$branche" ]; then
          echo "Le dossier $dossier n'est pas sur la branche $branche ($tete) : ses commits seraient perdus, rien n'est supprimé (--force pour passer outre)." >&2; exit 1
        fi
        proteges="$(ignores_a_proteger "$dossier")"
        if [ -n "$proteges" ]; then
          { echo "Fichiers ignorés qui disparaîtraient, rien n'est supprimé (--force pour passer outre) :"; printf '%s\n' "$proteges"; } >&2; exit 1
        fi
      fi
      if [ "$force" -eq 1 ]; then git worktree remove --force "$dossier" || exit 1; else git worktree remove "$dossier" || exit 1; fi
      echo "supprimé : $dossier"
    else
      echo "Pas de dossier de travail pour $id ($dossier)."
    fi
    if [ "$avec_branche" -eq 1 ]; then
      git branch -d "$branche" || exit 1
    fi
    ;;
  lister)
    git worktree list
    ;;
  *) usage ;;
esac
