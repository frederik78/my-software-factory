#!/usr/bin/env bash
# Expose la factory aux outils d'agents, de façon neutre vis-à-vis du fournisseur de LLM.
#  - skills : lien symbolique .agents/skills -> ../factory/skills (Codex et autres outils lisant .agents/).
#  - Claude Code : si le projet lui est destiné (présence de CLAUDE.md), appelle factory/sync-claude.sh
#    (lien .claude/skills, enveloppes d'agents, suivi de progression), qui est propre à Claude Code et utilisable seul.
#    Le seul dossier .claude/ ne suffit pas : init-projet.sh le crée (settings.json) et d'autres outils peuvent en avoir un.
#  - hooks Git (PRD 018, F-38) : pre-merge-commit et pre-commit lancent le contrôle de fusion dans develop (scripts/controle-fusion.sh, version de develop avant
#    la fusion, D-134 ; develop sans ce script : fusion refusée, D-148). Ils sont posés dans le dossier de hooks du dépôt Git commun (un seul jeu pour tous les worktrees), quel que soit le mode. Jamais écrasé ni
#    suivi : un hook qui n'est pas celui de la factory (reconnu par sa ligne marqueur) ou un lien symbolique est conservé et signalé ; le hook de la factory est
#    laissé tel quel s'il est identique, remplacé sinon ; core.hooksPath réglé ou hors dépôt Git : rien n'est installé, la situation est signalée. Code 0 dans tous les cas : si l'écriture d'un hook est impossible, le message « Hook <h> non installé : écriture impossible (<chemin>) » va sur stderr, aucun fichier candidat n'est laissé et le hook suivant est tenté.
# Options : --sans-claude (n'appelle jamais sync-claude.sh) ; --claude (l'appelle même sans CLAUDE.md).
set -euo pipefail
cd "$(dirname "$0")/.."

usage() { echo "Usage : factory/sync.sh [--claude | --sans-claude]" >&2; exit 64; }
mode=auto
for arg in "$@"; do
  case "$arg" in
    --claude)      [ "$mode" != sans ] || usage; mode=claude ;;
    --sans-claude) [ "$mode" != claude ] || usage; mode=sans ;;
    *) usage ;;
  esac
done

mkdir -p .agents
ln -sfn ../factory/skills .agents/skills
echo "Alias créés : .agents/skills"

if [ "$mode" = auto ] && [ -f CLAUDE.md ]; then mode=claude; fi
if [ "$mode" = claude ]; then
  ./factory/sync-claude.sh
fi

# Hooks Git de contrôle de fusion (PRD 018, RG-14 à RG-17).
MARQUEUR='# factory-hook : controle-fusion (PRD 018) ; installé par factory/sync.sh, ne pas modifier'
hook_texte() { # le texte du hook (le même pour les deux), ligne marqueur en deuxième ligne
  printf '#!/bin/sh\n%s\n' "$MARQUEUR"
  cat <<'HOOK'
# Lance le contrôle de fusion de la factory sur develop (scripts/controle-fusion.sh), dans la version de develop AVANT la fusion : le contrôle et sa
# bibliothèque sont lus dans HEAD, jamais dans la branche fusionnée (D-134). Hors branche develop : rien, code 0 ; si HEAD n'a pas ce script : refus d'une ligne, code 1 (D-148).
[ "$(git symbolic-ref -q HEAD)" = refs/heads/develop ] || exit 0
git cat-file -e HEAD:factory/scripts/controle-fusion.sh 2>/dev/null \
  || { printf '%s\n' "STATUTS FUSION REFUSÉE : contrôle absent de develop (factory/scripts/controle-fusion.sh), la fusion n'est pas contrôlée" >&2; exit 1; }
refuser() {
  printf 'STATUTS FUSION REFUSÉE : contrôle impossible (%s)\n' "$1" >&2
  printf '%s\n' 'La fusion est en suspens : corrigez puis concluez par git commit, ou annulez par git merge --abort.' \
    "Passer outre (décision de l'utilisateur seulement) : git commit --no-verify, ou git merge --abort puis la même fusion avec --no-verify." >&2
  exit 1
}
tmp="$(mktemp -d "${TMPDIR:-/tmp}/hook-fusion.XXXXXX")" || refuser 'état avant ou après illisible'
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
git show HEAD:factory/scripts/controle-fusion.sh > "$tmp/controle-fusion.sh" 2>/dev/null || refuser 'état avant ou après illisible'
git show HEAD:factory/scripts/lib-constats.sh > "$tmp/lib-constats.sh" 2>/dev/null || rm -f "$tmp/lib-constats.sh" # absente : le contrôle refuse avec son motif
bash "$tmp/controle-fusion.sh"
HOOK
}

installer_hooks() {
  local hook dossier chemin commun hooks_path
  candidat=""; trap '[ -z "$candidat" ] || rm -f -- "$candidat"' EXIT # le fichier candidat ne survit pas à un échec d'écriture ou de chmod
  if commun="$(git rev-parse --git-common-dir 2>/dev/null)" && [ -n "$commun" ]; then
    hooks_path="$(git config --get core.hooksPath 2>/dev/null || true)"
    dossier="$(cd "$commun" && pwd)/hooks"
  else
    for hook in pre-merge-commit pre-commit; do echo "Pas de dépôt Git : hook $hook non installé"; done
    return 0
  fi
  for hook in pre-merge-commit pre-commit; do
    chemin="$dossier/$hook"
    if [ -n "$hooks_path" ]; then
      echo "core.hooksPath réglé ($hooks_path) : hook $hook non installé ; pour l'activer, appelez scripts/controle-fusion.sh depuis le hook $hook de ce dossier"
    elif [ -L "$chemin" ] || { [ -e "$chemin" ] && ! { [ -f "$chemin" ] && grep -qxF -- "$MARQUEUR" "$chemin"; }; }; then
      echo "Hook $hook existant conservé, contrôle de fusion non installé : $chemin ; pour l'activer, ajoutez-y l'appel de scripts/controle-fusion.sh"
    else
      candidat=""
      if mkdir -p "$dossier" 2>/dev/null && candidat="$(mktemp "$dossier/.hook-installation.XXXXXX" 2>/dev/null)" && hook_texte > "$candidat" 2>/dev/null; then
        if [ -x "$chemin" ] && cmp -s "$candidat" "$chemin"; then
          rm -f "$candidat"; echo "Hook à jour : $hook"
        elif chmod 755 "$candidat" && mv -f "$candidat" "$chemin"; then echo "Hook installé : $hook ($chemin)"
        else rm -f -- "$candidat"; echo "Hook $hook non installé : écriture impossible ($chemin)" >&2; fi
      else
        [ -z "$candidat" ] || rm -f -- "$candidat"; candidat=""
        echo "Hook $hook non installé : écriture impossible ($chemin)" >&2
      fi
    fi
  done
}
installer_hooks
