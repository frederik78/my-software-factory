#!/usr/bin/env bash
# Taille de la revue (PRD 013, F-26, D-94) : classe la plage <base>..HEAD en REVUE REDUITE ou REVUE COMPLETE.
#
# Usage : scripts/taille-revue.sh <base>        <base> = un commit (SHA, branche, tag) ; jamais une option (un argument qui commence par « - » est refusé)
# Sortie standard : une seule ligne, sans caractère de contrôle ni hors ASCII (chaque octet hors ASCII imprimable devient « ? » ; un chemin est borné à 100 caractères) :
#   REVUE REDUITE : documentation et tests seulement
#   REVUE REDUITE : <n> lignes modifiées
#   REVUE COMPLETE : fichier sensible (<catégorie>) : <chemin>
#   REVUE COMPLETE : fichier binaire
#   REVUE COMPLETE : <n> lignes modifiées
#   REVUE COMPLETE : base non ancêtre de HEAD
#   REVUE COMPLETE : plage illisible
# Code de sortie : 0 pour tout classement ; 64 pour un mauvais usage (argument absent, en trop, qui commence par « - » ou vide) ou une base qui n'est pas un commit existant,
#   ou un dossier de tests configuré introuvable, absolu ou qui remonte (« .. »). Le dernier mot est toujours le plus prudent : dans le doute, REVUE COMPLETE.
#
# Règles (RG-23, Q-04 option A), évaluées dans cet ordre :
#   1. Un fichier sensible est touché : REVUE COMPLETE. Sensibles (catégorie affichée) : permissions des agents (.claude/, factory/claude/), CI (.github/), dépendances
#      (manifestes et verrous : pom.xml, build.gradle*, settings.gradle*, libs.versions.toml, package.json, package-lock.json, npm-shrinkwrap.json, yarn.lock, pnpm-lock.yaml,
#      requirements*.txt, Pipfile, Pipfile.lock, poetry.lock, pyproject.toml, go.mod, go.sum, Cargo.toml, Cargo.lock, Gemfile, Gemfile.lock, composer.json, composer.lock,
#      gradle.lockfile), configuration de la factory (.factory.conf, .factory-verify), skill owasp-check (factory/skills/owasp-check/), prompts de relecteur
#      (factory/prompts/code-reviewer*.md, factory/prompts/briefs/relecteurs.md et reviewer.md). La comparaison ignore la casse.
#   2. Chaque fichier modifié est de la documentation (tout fichier .md, hors liste sensible) ou un test (sous le dossier des tests ou sous factory/scripts/tests/) : REVUE REDUITE
#      (au moins un fichier ; le nombre de lignes ne compte pas).
#   3. Un fichier binaire : REVUE COMPLETE. 4. Au moins 50 lignes ajoutées et retirées au total : REVUE COMPLETE. 5. Sinon (moins de 50 lignes) : REVUE REDUITE.
#   Un renommage compte ses deux chemins. <base> qui n'est pas un ancêtre de HEAD : REVUE COMPLETE. Seule la plage de commits est lue, jamais l'arbre de travail.
# Dossier des tests : DOSSIER_TESTS résolu par config_dossier_tests (lib-config.sh), exactement comme criteres-sans-test.sh (variable, FACTORY_DOSSIER_TESTS, .factory.local.conf,
#   .factory.conf, sinon détection de src/test, tests, test). La valeur est un chemin relatif sans « .. » (jamais évalué ni passé comme option) ; un dossier configuré absent : code 64.
# Ce que le classement ne voit pas : une entrée externe nouvelle (option, argument, clé, variable lue, lecture de fichier, appel réseau) dans moins de 50 lignes ; la session lit
#   alors le diff (skill deliver, annexe du mode parallèle, RG-24). Le rapport du developer n'est jamais une preuve de classement.
# Sûreté : lecture seule ; <base> est résolue en SHA avant tout usage ; les noms de fichiers sont lus séparés par NUL, comparés comme du texte, jamais évalués ni sourcés.
set -uo pipefail
export LC_ALL=C # octets : les classes de caractères ne dépendent pas de la locale

racine="$(cd "$(dirname "$0")/.." && pwd)"
cd "$racine" || exit 1
# shellcheck source=lib-config.sh
. "$(dirname "$0")/lib-config.sh"

usage() { echo "Usage : scripts/taille-revue.sh <base>" >&2; exit 64; }
[ $# -eq 1 ] || usage
case "$1" in ''|-*) usage ;; esac

# La base : un commit existant, résolu en SHA (jamais l'argument lui-même pour la suite).
sha="$(git rev-parse --verify --quiet "$1^{commit}" 2>/dev/null)" || { echo "Base introuvable : un commit est attendu." >&2; exit 64; }
case "$sha" in *[!0-9a-f]*|'') echo "Base introuvable : un commit est attendu." >&2; exit 64 ;; esac

# Le dossier des tests, résolu comme criteres-sans-test.sh.
tests="$(config_dossier_tests)" || exit 64
if [ -z "$tests" ]; then
  for d in src/test tests test; do [ -d "$d" ] && { tests="$d"; break; }; done
  tests="${tests:-src/test}"
elif [ ! -d "$tests" ]; then
  echo "Dossier de tests introuvable." >&2; exit 64
fi
case "$tests" in /*|..|../*|*/..|*/../*|*[[:cntrl:]]*) echo "Dossier de tests invalide : chemin relatif sans « .. » attendu." >&2; exit 64 ;; esac
while :; do case "$tests" in ./*) tests="${tests#./}" ;; */) tests="${tests%/}" ;; *) break ;; esac; done

# neutraliser <texte> : une ligne imprimable (tout octet hors ASCII imprimable devient « ? »), 100 caractères au plus.
neutraliser() { printf '%s' "$1" | tr -c ' -~' '?' | cut -c1-100; }
sortir() { printf '%s\n' "$1"; exit 0; } # sortir <ligne> : la ligne de classement, code 0

git merge-base --is-ancestor "$sha" HEAD 2>/dev/null || sortir "REVUE COMPLETE : base non ancêtre de HEAD"

# categorie_sensible <chemin> : affiche la catégorie si le fichier est sensible (liste de RG-23), vide sinon ; la casse est ignorée.
categorie_sensible() {
  local bas nom
  bas="$(printf '%s' "$1" | tr 'A-Z' 'a-z')"; nom="${bas##*/}"
  case "$bas" in
    .claude/*|factory/claude/*) echo "permissions des agents"; return ;;
    .github/*) echo "CI"; return ;;
    .factory.conf|.factory-verify) echo "configuration de la factory"; return ;;
    factory/skills/owasp-check/*) echo "skill owasp-check"; return ;;
    factory/prompts/code-reviewer*.md|factory/prompts/briefs/relecteurs.md|factory/prompts/briefs/reviewer.md) echo "prompt de relecteur"; return ;;
  esac
  case "$nom" in
    pom.xml|build.gradle|build.gradle.kts|settings.gradle|settings.gradle.kts|libs.versions.toml|package.json|package-lock.json|npm-shrinkwrap.json|yarn.lock|pnpm-lock.yaml \
      |pipfile|pipfile.lock|poetry.lock|pyproject.toml|go.mod|go.sum|cargo.toml|cargo.lock|gemfile|gemfile.lock|composer.json|composer.lock|gradle.lockfile) echo "dépendances"; return ;;
    requirements*.txt) echo "dépendances"; return ;;
  esac
}

# est_doc_ou_test <chemin> : vrai pour un .md ou un fichier sous le dossier des tests (les fichiers sensibles sont écartés avant).
est_doc_ou_test() {
  case "$1" in
    *.md|factory/scripts/tests/*) return 0 ;;
    "$tests"/*) return 0 ;;
  esac
  return 1
}

total=0; binaire=0; fichiers=0; hors_doc_test=0; sensible_cat=""; sensible_chemin=""

# examiner <chemin> : classe un chemin de la plage (sensible, documentation ou test, autre).
examiner() {
  local cat
  fichiers=$((fichiers + 1))
  if [ -z "$sensible_cat" ]; then
    cat="$(categorie_sensible "$1")"
    if [ -n "$cat" ]; then sensible_cat="$cat"; sensible_chemin="$1"; fi
  fi
  est_doc_ou_test "$1" || hors_doc_test=1
}

# La plage : lignes ajoutées et retirées par fichier, noms séparés par NUL (aucun guillemet ni échappement), renommages détectés.
# Un enregistrement : « <ajoutées>\t<retirées>\t<chemin> » ; pour un renommage « <ajoutées>\t<retirées>\t » puis l'ancien et le nouveau chemin, chacun terminé par NUL.
# Une erreur de git ajoute un enregistrement illisible : la plage est alors classée complète.
attente=0; illisible=0
while IFS= read -r -d '' rec; do
  if [ "$attente" -gt 0 ]; then examiner "$rec"; attente=$((attente - 1)); continue; fi
  case "$rec" in *$'\t'*$'\t'*) ;; *) illisible=1; break ;; esac
  ajoutes="${rec%%$'\t'*}"; reste="${rec#*$'\t'}"; retires="${reste%%$'\t'*}"; chemin="${reste#*$'\t'}"
  if [ "$ajoutes" = "-" ] && [ "$retires" = "-" ]; then
    binaire=1
  else
    case "$ajoutes$retires" in ''|*[!0-9]*) illisible=1; break ;; esac
    [ "${#ajoutes}" -le 12 ] && [ "${#retires}" -le 12 ] || { illisible=1; break; }
    total=$((total + ajoutes + retires))
  fi
  if [ -z "$chemin" ]; then attente=2; else examiner "$chemin"; fi
done < <(git diff --numstat -z -M --no-ext-diff "$sha" HEAD -- 2>/dev/null || printf 'erreur\0')
[ "$illisible" -eq 0 ] && [ "$attente" -eq 0 ] || sortir "REVUE COMPLETE : plage illisible"

if [ -n "$sensible_cat" ]; then
  sortir "REVUE COMPLETE : fichier sensible ($sensible_cat) : $(neutraliser "$sensible_chemin")"
fi
if [ "$fichiers" -gt 0 ] && [ "$hors_doc_test" -eq 0 ]; then sortir "REVUE REDUITE : documentation et tests seulement"; fi
if [ "$binaire" -eq 1 ]; then sortir "REVUE COMPLETE : fichier binaire"; fi
if [ "$total" -ge 50 ]; then sortir "REVUE COMPLETE : $total lignes modifiées"; fi
sortir "REVUE REDUITE : $total lignes modifiées"
