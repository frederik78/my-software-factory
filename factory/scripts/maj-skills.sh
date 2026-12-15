#!/usr/bin/env bash
# Compare factory/skills/ à mattpocock/skills (lecture seule : rien n'est copié, voir factory/skills/SOURCES.md pour recopier).
# Usage : scripts/maj-skills.sh [--source <dossier>]   (sans --source : clone jetable de https://github.com/mattpocock/skills)
# Sortie : « ABSENT <skill> » (skill amont non copié), « ECART <skill> » (copie différente de l'amont) ; dernière ligne « SKILLS : <a> absent(s), <e> écart(s) ».
# Les skills propres à la factory et ceux retirés (SOURCES.md) ne sont pas listés comme absents. Code 0 ; 64 pour un mauvais usage ; 1 si le clone échoue.
set -uo pipefail
racine="$(cd "$(dirname "$0")/.." && pwd)"; skills="$racine/factory/skills"
source_dir=""
case "${1:-}" in
  "") ;;
  --source) [ -n "${2:-}" ] && [ -d "$2" ] || { echo "usage : $0 [--source <dossier>]" >&2; exit 64; }; source_dir="$2" ;;
  *) echo "usage : $0 [--source <dossier>]" >&2; exit 64 ;;
esac
if [ -z "$source_dir" ]; then
  source_dir="$(mktemp -d "${TMPDIR:-/tmp}/maj-skills.XXXXXX")" || exit 1
  trap 'rm -rf "$source_dir"' EXIT
  git clone -q --depth 1 https://github.com/mattpocock/skills "$source_dir" || { echo "clone impossible" >&2; exit 1; }
fi
retires="$(grep -E "ont été retirés|a été retiré" "$skills/SOURCES.md" 2>/dev/null | grep -oE '`[a-z0-9-]+`' | tr -d '`' | sort -u)"
absents=0; ecarts=0
while IFS= read -r f; do
  d="$(dirname "$f")"; nom="$(basename "$d")"
  case "$d" in */in-progress/*|*/misc/*) continue ;; esac
  if [ -d "$skills/$nom" ]; then
    diff -rq "$d" "$skills/$nom" >/dev/null || { echo "ECART $nom"; ecarts=$((ecarts + 1)); }
  else
    case $'\n'"$retires"$'\n' in
      *$'\n'"$nom"$'\n'*) ;;
      *) echo "ABSENT $nom"; absents=$((absents + 1)) ;;
    esac
  fi
done < <(find "$source_dir/skills" -name SKILL.md | sort)
echo "SKILLS : $absents absent(s), $ecarts écart(s)"
