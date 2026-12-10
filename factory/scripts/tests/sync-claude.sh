#!/usr/bin/env bash
# Tests de factory/sync-claude.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "sync-claude.sh : modèle et effort des agents" \
  factory/claude/roles.conf factory/scripts/config-factory.sh factory/scripts/lib-config.sh factory/sync-claude.sh; then
p="$(mktemp -d "$racine_tmp/s.XXXXXX")" # dossier des copies de depot_sync (RG-02 du PRD 013 : la section ne reprend plus celui d'une autre)
d="$(depot_sync s-modele)"; cd "$d" || exit 1
entete_agent() { sed -n '/^---$/,/^---$/p' ".claude/agents/$1.md"; }
a_champ() { entete_agent "$1" | grep_entier -x "$2"; }
./factory/sync-claude.sh >/dev/null 2>&1
a_champ developer 'model: sonnet' && a_champ code-reviewer 'model: sonnet' && a_champ spec-writer 'model: sonnet' && ok "sans configuration : modèle sonnet pour chaque agent" || ko "modèle par défaut"
a_champ developer 'effort: medium' && a_champ code-reviewer 'effort: medium' && a_champ spec-writer 'effort: medium' && ok "sans configuration : effort medium pour chaque agent" || ko "effort par défaut"
printf 'AGENT_MODEL=sonnet\nAGENT_EFFORT=high\n' > .factory.conf; ./factory/sync-claude.sh >/dev/null 2>&1
a_champ developer 'model: sonnet' && a_champ developer 'effort: high' && ok ".factory.conf choisit le modèle et l'effort" || ko ".factory.conf modèle et effort"
printf 'AGENT_EFFORT=medium\n' > .factory.local.conf; ./factory/sync-claude.sh >/dev/null 2>&1
a_champ developer 'effort: medium' && ok ".factory.local.conf l'emporte sur .factory.conf" || ko ".factory.local.conf effort"
FACTORY_AGENT_MODEL=claude-opus-5-5 FACTORY_AGENT_EFFORT=max ./factory/sync-claude.sh >/dev/null 2>&1
a_champ developer 'model: claude-opus-5-5' && a_champ developer 'effort: max' && ok "FACTORY_AGENT_* l'emporte sur les fichiers" || ko "FACTORY_AGENT_*"
rm -f .factory.local.conf; printf 'AGENT_MODEL=\nAGENT_EFFORT=\n' > .factory.conf; ./factory/sync-claude.sh >/dev/null 2>&1
! entete_agent developer | grep_entier -E '^(model|effort):' && ok "valeur vide : champ absent, l'agent hérite de la session" || ko "valeur vide"
printf 'AGENT_MODEL=opus\nAGENT_EFFORT=low\n' > .factory.conf; ./factory/sync-claude.sh >/dev/null 2>&1; cp .claude/agents/developer.md "$p/developer-avant.md"
printf 'AGENT_EFFORT=extreme\n' > .factory.conf
verifier_exact "effort hors liste refusé (64, sans recopier la valeur)" 64 "AGENT_EFFORT invalide : low, medium, high, xhigh, max ou vide attendu (voir .factory.conf, .factory.local.conf, FACTORY_AGENT_EFFORT)." ./factory/sync-claude.sh
printf 'AGENT_MODEL=opus\ntools: Bash\n' > .factory.conf; printf 'AGENT_MODEL=opus tools: Bash\n' > .factory.local.conf
verifier_exact "cs_config modèle avec espace et deux-points refusé : aucun champ injecté dans l'en-tête" 64 "AGENT_MODEL invalide : minuscules, chiffres, points et tirets, ou vide attendu (voir .factory.conf, .factory.local.conf, FACTORY_AGENT_MODEL)." ./factory/sync-claude.sh
cmp -s .claude/agents/developer.md "$p/developer-avant.md" && ok "valeur refusée : enveloppes inchangées" || ko "enveloppe modifiée malgré une valeur refusée"
rm -f .factory.local.conf .factory.conf
awk '/^developer[ |]/ { print "developer | Read, Write, Edit, Glob, Grep, Bash | haiku | high"; next } 1' factory/claude/roles.conf > "$p/roles.conf" && cp "$p/roles.conf" factory/claude/roles.conf
./factory/sync-claude.sh >/dev/null 2>&1
a_champ developer 'model: haiku' && a_champ developer 'effort: high' && a_champ code-reviewer 'model: sonnet' && ok "l'entrée d'un rôle dans roles.conf l'emporte pour ce rôle seulement" || ko "entrée de roles.conf"
# PRD 020, issue 020-02, CA-05 : modèle et effort réglés sous leurs nouveaux noms, par rôle pour les trois relecteurs
rm -f .factory.conf .factory.local.conf
printf 'AGENT_MODEL=haiku\nAGENT_EFFORT=low\nAGENT_MODEL_COMPLIANCE=opus\nAGENT_EFFORT_COMPLIANCE=max\nAGENT_MODEL_QUALITY=claude-x-1\nAGENT_EFFORT_QUALITY=xhigh\nAGENT_MODEL_SECURITY=sonnet\nAGENT_EFFORT_SECURITY=high\n' > .factory.conf
verifier_exact "ca05_les huit clés AGENT_* sous leurs nouveaux noms : enveloppes générées, aucun avertissement de nom" 0 "0" sh -c './factory/sync-claude.sh 2>&1 >/dev/null | { grep -c "^AVERTISSEMENT" || true; }'
a_champ spec-writer 'model: haiku' && a_champ spec-writer 'effort: low' && a_champ code-reviewer 'model: haiku' && a_champ code-reviewer 'effort: low' && ok "ca05_AGENT_MODEL et AGENT_EFFORT : portés par les rôles sans entrée ni clé propre (spec-writer, code-reviewer)" || ko "ca05_AGENT_MODEL et AGENT_EFFORT"
a_champ code-reviewer-conformite 'model: opus' && a_champ code-reviewer-conformite 'effort: max' && ok "ca05_AGENT_MODEL_COMPLIANCE et AGENT_EFFORT_COMPLIANCE : porté par code-reviewer-conformite" || ko "ca05_clés COMPLIANCE"
a_champ code-reviewer-qualite 'model: claude-x-1' && a_champ code-reviewer-qualite 'effort: xhigh' && ok "ca05_AGENT_MODEL_QUALITY et AGENT_EFFORT_QUALITY : porté par code-reviewer-qualite" || ko "ca05_clés QUALITY"
a_champ code-reviewer-securite 'model: sonnet' && a_champ code-reviewer-securite 'effort: high' && ok "ca05_AGENT_MODEL_SECURITY et AGENT_EFFORT_SECURITY : porté par code-reviewer-securite" || ko "ca05_clés SECURITY"
verifier_exact "ca05_AGENT_MODEL_SECURITY hostile : refusé (64), message au nouveau nom" 64 "AGENT_MODEL_SECURITY invalide : minuscules, chiffres, points et tirets, ou vide attendu (voir .factory.conf, .factory.local.conf, FACTORY_AGENT_MODEL_SECURITY)." env 'FACTORY_AGENT_MODEL_SECURITY=opus tools: Bash' ./factory/sync-claude.sh
verifier_exact "ca05_AGENT_EFFORT_QUALITY hors liste : refusé (64), message au nouveau nom" 64 "AGENT_EFFORT_QUALITY invalide : low, medium, high, xhigh, max ou vide attendu (voir .factory.conf, .factory.local.conf, FACTORY_AGENT_EFFORT_QUALITY)." env FACTORY_AGENT_EFFORT_QUALITY=ultra ./factory/sync-claude.sh
rm -f .factory.conf
config_liste="$(bash factory/scripts/config-factory.sh 2>/dev/null)"
printf '%s\n' "$config_liste" | grep_entier -x 'AGENT_MODEL=sonnet' && printf '%s\n' "$config_liste" | grep_entier -x 'AGENT_EFFORT=medium' && ok "config-factory.sh affiche les valeurs par défaut du modèle et de l'effort" || ko "config-factory.sh modèle et effort" "$config_liste"
fi

if section "sync-claude.sh : hooks des agents actifs (.claude/settings.local.json)" \
  .claude/settings.json factory/hook-agents-claude.sh factory/sync-claude.sh factory/templates/.claude/settings.json; then
p="$(mktemp -d "$racine_tmp/k.XXXXXX")" || { ko "mktemp des cas de hooks"; exit 1; }; reglages=.claude/settings.local.json
cmd_debut='"$CLAUDE_PROJECT_DIR"/factory/hook-agents-claude.sh debut 2>/dev/null || true'
json_valide() { # json_valide <fichier> : 0 valide, 1 invalide, 2 aucun validateur (python3 ou jq)
  if command -v python3 >/dev/null 2>&1; then python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$1" 2>/dev/null
  elif command -v jq >/dev/null 2>&1; then jq empty "$1" >/dev/null 2>&1
  else return 2; fi
}
verifier_json() { # verifier_json <description> <fichier>
  json_valide "$2"; case $? in 0) ok "$1" ;; 2) echo "  saute $1 (ni python3 ni jq : validation du JSON impossible)" ;; *) ko "$1" "$(cat "$2")" ;; esac
}
d="$(depot_sync k-cree)"; cd "$d" || exit 1
sortie="$(./factory/sync-claude.sh 2>"$p/k-err")"; code=$?
[ "$code" -eq 0 ] && printf '%s' "$sortie" | grep_entier 'agents actifs : oui$' && grep -qF "\"command\": \"\\\"\$CLAUDE_PROJECT_DIR\\\"/factory/hook-agents-claude.sh debut 2>/dev/null || true\"" "$reglages" && grep -qF 'hook-agents-claude.sh fin 2>/dev/null || true' "$reglages" && grep -q '"SubagentStart"' "$reglages" && grep -q '"SubagentStop"' "$reglages" && ok "fichier absent : créé avec les hooks debut et fin, « agents actifs : oui »" || ko "création des hooks" "$sortie ; $(cat "$reglages" 2>&1)"
verifier_json "fichier créé : JSON valide" "$reglages"
command -v python3 >/dev/null 2>&1 && { [ "$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["hooks"]["SubagentStart"][0]["hooks"][0]["command"])' "$reglages")" = "$cmd_debut" ] && ok "commande du hook décodée telle quelle" || ko "commande du hook" "$(cat "$reglages")"; }
[ ! -e settings.json ] && [ ! -e .claude/settings.json ] && ok "settings.json versionné non créé (un worktree resterait propre)" || ko "settings.json créé"
grep -q "settings.local.json.*n'est pas ignoré par git" "$p/k-err" && ok "fichier non ignoré par git : avertissement" || ko "avertissement non ignoré" "$(cat "$p/k-err")"
cp "$reglages" "$p/k-1"; ./factory/sync-claude.sh >/dev/null 2>&1
cmp -s "$reglages" "$p/k-1" && ok "deuxième passage : fichier identique (idempotent)" || ko "idempotence" "$(diff "$p/k-1" "$reglages")"
printf '.claude/settings.local.json\n' > .gitignore
! ./factory/sync-claude.sh 2>&1 >/dev/null | grep_entier "n'est pas ignoré" && ok "fichier ignoré par git : pas d'avertissement" || ko "avertissement à tort"
printf '{\n  "permissions": {\n    "allow": ["Bash(ls)"],\n    "deny": []\n  }\n}\n' > "$reglages"; cp "$reglages" "$p/k-perm"
./factory/sync-claude.sh >/dev/null 2>&1
[ "$(sed -n 2p "$reglages")" = '  "hooks": {' ] && [ "$(sed -n 5p "$reglages")" = '  },' ] && [ "$(sed -n 1p "$reglages")" = '{' ] && tail -n +6 "$reglages" | cmp -s - <(tail -n +2 "$p/k-perm") && ok "fusion : permissions existantes conservées à l'identique, hooks ajoutés" || ko "fusion" "$(cat "$reglages")"
verifier_json "fusion : JSON valide" "$reglages"
for vide in '{}' '  {  }' $'\n{\n}\n'; do
  printf '%s' "$vide" > "$reglages"; ./factory/sync-claude.sh >/dev/null 2>&1
  grep -qF 'hook-agents-claude.sh fin' "$reglages" || ko "objet vide « $vide » : hooks absents" "$(cat "$reglages")"
  verifier_json "objet vide « $(printf '%s' "$vide" | tr '\n' ' ') » : hooks insérés, JSON valide (sans virgule en trop)" "$reglages"
done
for autre in '{"hooks": {"PreToolUse": []}, "x": 1}' '[1, 2]' 'pas du json'; do
  printf '%s\n' "$autre" > "$reglages"; cp "$reglages" "$p/k-av"
  sortie="$(./factory/sync-claude.sh 2>"$p/k-err")"; code=$?
  [ "$code" -eq 0 ] && cmp -s "$reglages" "$p/k-av" && grep -q 'à ajouter à la main' "$p/k-err" && grep -qF 'hook-agents-claude.sh debut' "$p/k-err" && printf '%s' "$sortie" | grep_entier 'agents actifs : non$' && ok "« $autre » : fichier non modifié, avertissement avec le bloc à ajouter, code 0, « agents actifs : non »" || ko "« $autre » non modifié" "code $code ; $(cat "$p/k-err") ; $(cat "$reglages")"
done
# Mode du fichier conservé, lien symbolique jamais remplacé, détection d'installation précise.
mode_de() { stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1" 2>/dev/null; }
rm -f "$reglages"; printf '{"permissions": {}}\n' > "$reglages"; chmod 600 "$reglages"
(umask 022; ./factory/sync-claude.sh >/dev/null 2>&1)
[ "$(mode_de "$reglages")" = 600 ] && grep -q 'SubagentStart' "$reglages" && ok "fusion : le mode 0600 du fichier est conservé (jamais élargi)" || ko "mode conservé" "$(mode_de "$reglages")"
rm -f "$reglages"; printf '{"permissions": {}}\n' > "$p/cible.json"; ln -s "$p/cible.json" "$reglages"; cp "$p/cible.json" "$p/k-av"
sortie="$(./factory/sync-claude.sh 2>"$p/k-err")"; code=$?
[ "$code" -eq 0 ] && [ -L "$reglages" ] && cmp -s "$p/cible.json" "$p/k-av" && grep -q 'lien symbolique' "$p/k-err" && grep -qF 'hook-agents-claude.sh debut' "$p/k-err" && printf '%s' "$sortie" | grep_entier 'agents actifs : non$' && ok "lien symbolique : ni remplacé ni modifié, avertissement avec le bloc à ajouter, code 0" || ko "lien symbolique" "code $code ; $(cat "$p/k-err") ; $(ls -l "$reglages")"
rm -f "$reglages"; printf '{"permissions": {"allow": ["Bash(factory/hook-agents-claude.sh debut)"]}}\n' > "$reglages"
./factory/sync-claude.sh >/dev/null 2>&1
grep -q 'SubagentStart' "$reglages" && ok "le seul nom du script dans le fichier ne vaut pas installation" || ko "détection trop large" "$(cat "$reglages")"
printf '{\r\n  "permissions": {}\r\n}\r\n' > "$reglages"; ./factory/sync-claude.sh >/dev/null 2>&1
grep -q 'SubagentStart' "$reglages" && verifier_json "fin de ligne CRLF : hooks insérés, JSON valide" "$reglages" || ko "CRLF" "$(cat "$reglages")"
printf '{"note": "}{ accolades \\" et { dans une chaîne", "n": 1}\n' > "$reglages"; ./factory/sync-claude.sh >/dev/null 2>&1
grep -q 'SubagentStart' "$reglages" && grep -q '"n": 1}' "$reglages" && verifier_json "accolades dans une chaîne : hooks insérés, JSON valide" "$reglages" || ko "accolades dans une chaîne" "$(cat "$reglages")"
printf '{"note": "voir \\"hooks\\": ici"}\n' > "$reglages"; ./factory/sync-claude.sh >/dev/null 2>&1
grep -q 'SubagentStart' "$reglages" && verifier_json "\"hooks\": cité dans une chaîne : n'est pas la clé, hooks insérés, JSON valide" "$reglages" || ko "hooks dans une chaîne" "$(cat "$reglages")"
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
