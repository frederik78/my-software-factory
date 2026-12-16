#!/usr/bin/env bash
# Tests de factory/scripts/config-factory.sh, clés de .factory.conf (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "config-factory.sh (configuration du projet : .factory.conf, .factory.local.conf, variables FACTORY_*)" \
  factory/scripts/config-factory.sh factory/scripts/lib-config.sh scripts/config-factory.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
invalide="MAX_REVIEW_ITERATIONS invalide : entier >= 1 attendu (voir .factory.conf, .factory.local.conf, FACTORY_MAX_REVIEW_ITERATIONS)."
verifier_exact "sans aucune configuration : 3 itérations par défaut" 0 "3" scripts/config-factory.sh --max-iterations
printf '# Commentaire\n\n  # commentaire indenté\nMAX_REVIEW_ITERATIONS=7\nNOTIFICATION_COMMAND=\n' > .factory.conf
verifier_exact ".factory.conf lu (commentaires et lignes vides ignorés)" 0 "7" scripts/config-factory.sh --max-iterations
printf 'MAX_REVIEW_ITERATIONS=2\n' > .factory.local.conf
verifier_exact ".factory.local.conf l'emporte sur .factory.conf" 0 "2" scripts/config-factory.sh --max-iterations
verifier_exact "FACTORY_MAX_REVIEW_ITERATIONS l'emporte sur les deux fichiers" 0 "9" env FACTORY_MAX_REVIEW_ITERATIONS=9 scripts/config-factory.sh --max-iterations
verifier_exact "borne : 1 accepté" 0 "1" env FACTORY_MAX_REVIEW_ITERATIONS=1 scripts/config-factory.sh --max-iterations
verifier_exact "borne : 0 refusé (code 64, message exact, sans recopier la valeur)" 64 "$invalide" env FACTORY_MAX_REVIEW_ITERATIONS=0 scripts/config-factory.sh --max-iterations
verifier_exact "valeur non numérique (abc) refusée (64)" 64 "$invalide" env FACTORY_MAX_REVIEW_ITERATIONS=abc scripts/config-factory.sh --max-iterations
printf 'MAX_REVIEW_ITERATIONS=-3\n' > .factory.local.conf
verifier_exact "valeur négative dans un fichier refusée (64)" 64 "$invalide" scripts/config-factory.sh --max-iterations
printf 'MAX_REVIEW_ITERATIONS=4\r\n' > .factory.local.conf
verifier_exact "fin de ligne CRLF tolérée" 0 "4" scripts/config-factory.sh --max-iterations
printf '  MAX_REVIEW_ITERATIONS = 2  \n' > .factory.local.conf
verifier_exact "ligne indentée, espaces autour de « = » et en fin de valeur acceptés" 0 "2" scripts/config-factory.sh --max-iterations
printf 'MAX_ITERATIONS_REVUEX=3\nMAX_REVIEW_ITERATIONS_BIS=3\n' > .factory.local.conf
verifier_exact "clé seulement préfixe d'une autre (MAX_ITERATIONS_REVUEX) : non reconnue" 0 "7" scripts/config-factory.sh --max-iterations
printf 'MAX_REVIEW_ITERATIONS = 3; touch pwned5\n' > .factory.local.conf
verifier_exact "cs_config avec espaces autour de « = » : toujours jamais sourcé, valeur refusée" 64 "$invalide" scripts/config-factory.sh --max-iterations
[ ! -e pwned5 ] && ok "cs_config « CLÉ = valeur; commande » n'exécute rien" || ko "cs_config commande exécutée (espaces autour de =)"
printf 'MAX_REVIEW_ITERATIONS=5; touch pwned1\n' > .factory.local.conf
verifier_exact "cs_config fichier jamais sourcé : « 5; touch pwned1 » refusée comme invalide" 64 "$invalide" scripts/config-factory.sh --max-iterations
printf 'MAX_REVIEW_ITERATIONS=$(touch pwned2)\n' > .factory.local.conf
verifier_exact "cs_config fichier jamais sourcé : « \$(touch pwned2) » refusée comme invalide" 64 "$invalide" scripts/config-factory.sh --max-iterations
printf 'touch pwned3\nMAX_REVIEW_ITERATIONS=`touch pwned4`\nSECRET_INCONNU=abc\n' > .factory.local.conf
scripts/config-factory.sh >/dev/null 2>&1; scripts/config-factory.sh --max-iterations >/dev/null 2>&1
[ ! -e pwned1 ] && [ ! -e pwned2 ] && [ ! -e pwned3 ] && [ ! -e pwned4 ] && ok "cs_config aucune commande des fichiers de configuration n'est exécutée" || ko "cs_config commande exécutée depuis la configuration" "$(ls pwned* 2>&1 | tr '\n' ' ')"
printf 'MAX_REVIEW_ITERATIONS=6\nNOTIFICATION_RECIPIENT=moi@example.com\nSECRET_INCONNU=abc\n' > .factory.local.conf
verifier_exact "sans option : configuration effective, clés connues seulement (dans l'ordre)" 0 "AGENT_MODEL=sonnet
AGENT_EFFORT=medium
AGENT_MODEL_COMPLIANCE=
AGENT_EFFORT_COMPLIANCE=
AGENT_MODEL_QUALITY=
AGENT_EFFORT_QUALITY=
AGENT_MODEL_SECURITY=
AGENT_EFFORT_SECURITY=
REVIEW_MODE=parallel
MAX_REVIEW_ITERATIONS=6
MAX_CRITERIA_PER_ISSUE=10
CLEANUP_AFTER_MERGE=no
AUTO_CLOSE_NEED=no
AUTO_START=no
NOTIFICATION_COMMAND=
NOTIFICATION_RECIPIENT=moi@example.com
NOTIFICATION_SENDER=
END_ISSUE_BUILD_ARGUMENTS=
END_ISSUE_ALLOWED_SKIPPED_TESTS=
AGENTS_SILENCE_MINUTES=5
AGENTS_REMOVAL_MINUTES=60
DASHBOARD_THEME=light
WIP_LIMIT_ISSUES_IN_PROGRESS=3
WIP_LIMIT_ISSUES_IN_REVIEW=3
WIP_LIMIT_NEEDS_IN_PROGRESS=3
MAX_AGE_ISSUES_IN_PROGRESS=2
MAX_AGE_ISSUES_IN_REVIEW=1
MAX_AGE_NEEDS_SPECIFIED=14
HISTORY_DAYS=90
HISTORY_COMMITS=1000
BASH_TEST_FUNCTIONS=verifier verdict_cas
TESTS_DIR=
REUSE_SUITE_RESULT=yes
VERSION_FILE=
CONTAINER_SUITE=no
CONTAINER_SUITE_CPUS=4
CONTAINER_SUITE_MEMORY=3g
CONTAINER_SUITE_TIMEOUT=60
CONTAINER_SUITE_ENGINE=auto
CONTAINER_SUITE_MAX=2
CONTAINER_SUITE_SPLIT=no
CONTAINER_SUITE_PARTS=2" scripts/config-factory.sh
verifier "option inconnue = 64 et usage" 64 "^Usage" scripts/config-factory.sh --bidon
printf 'NOTIFICATION_RECIPIENT=commun@example.com\nNOTIFICATION_COMMAND=sendmail -oi\n' >> .factory.conf; printf 'NOTIFICATION_RECIPIENT=\n' > .factory.local.conf
out="$(scripts/config-factory.sh)"; printf '%s\n' "$out" | grep_entier -x 'NOTIFICATION_RECIPIENT=' && ok "valeur vide dans .factory.local.conf : efface la valeur de .factory.conf (désactivation locale)" || ko "valeur vide locale prioritaire" "$(scripts/config-factory.sh | tr '\n' '|')"
out="$(env FACTORY_NOTIFICATION_COMMAND= scripts/config-factory.sh)"; printf '%s\n' "$out" | grep_entier -x 'NOTIFICATION_COMMAND=' && ok "variable FACTORY_* définie mais vide : efface la valeur des fichiers" || ko "variable vide prioritaire" "$(env FACTORY_NOTIFICATION_COMMAND= scripts/config-factory.sh | tr '\n' '|')"
fi

if section "PRD 006 / issue 006-01 : MODE_REVUE, clés de modèle et d'effort des relecteurs, enveloppes (CA-01 à CA-04, CS-01, CS-02)" \
  factory/claude/roles.conf factory/prompts/code-reviewer- factory/scripts/config-factory.sh factory/scripts/lib-config.sh scripts/config-factory.sh; then
# mr_* : cas de config-factory.sh --mode-revue ; la configuration vient des fichiers du dépôt courant ou, pour mr_env_*, de FACTORY_REVIEW_MODE.
mr_lancer() { scripts/config-factory.sh --mode-revue > "$p/mr-out" 2> "$p/mr-err"; mr_code=$?; }
mr_accepte() { # mr_accepte <valeur attendue> : code 0, valeur seule sur la sortie standard, rien sur la sortie d'erreur
  mr_lancer; [ "$mr_code" -eq 0 ] && [ "$(cat "$p/mr-out")" = "$1" ] && [ ! -s "$p/mr-err" ]
}
mr_refuse() { # mr_refuse <valeur> : code 64, rien sur la sortie standard, message sans la valeur (vide : pas de contrôle), aucun fichier « marque »
  mr_lancer
  [ "$mr_code" -eq 64 ] && [ ! -s "$p/mr-out" ] && [ ! -e marque ] && head -n 1 "$p/mr-err" | grep_entier '^REVIEW_MODE invalide : ' || return 1
  case "$(cat "$p/mr-err")" in *"$1"*) [ -z "$1" ] ;; *) return 0 ;; esac
}
mr_env_accepte() { FACTORY_REVIEW_MODE="$1" mr_accepte "$1"; }
mr_env_refuse() { FACTORY_REVIEW_MODE="$1" mr_refuse "$1"; }
mr_fichier() { printf 'REVIEW_MODE=%s\n' "$1" > "${2:-.factory.conf}"; }
p="$(nouveau_projet)"; cd "$p" || exit 1
verifier "ca01_sans REVIEW_MODE : parallel, code 0" 0 "" mr_accepte parallel
mr_fichier single
verifier "ca01_REVIEW_MODE=single dans .factory.conf : single" 0 "" mr_accepte single
mr_fichier parallel .factory.local.conf
verifier "ca01_.factory.local.conf l'emporte sur .factory.conf" 0 "" mr_accepte parallel
verifier "ca01_FACTORY_REVIEW_MODE l'emporte sur les deux fichiers" 0 "" mr_env_accepte single
rm -f .factory.local.conf; mr_fichier ''
verifier "ca01_REVIEW_MODE vide dans .factory.conf : refusé (64)" 0 "" mr_refuse ''
verifier "ca01_FACTORY_REVIEW_MODE vide (variable définie) : refusé (64)" 0 "" mr_env_refuse ''
for v in autre Parallel SINGLE; do
  mr_fichier "$v"; verifier "ca01_REVIEW_MODE=$v dans .factory.conf : refusé (64), message sans la valeur" 0 "" mr_refuse "$v"
  rm -f .factory.conf; mr_fichier "$v" .factory.local.conf
  verifier "ca01_REVIEW_MODE=$v dans .factory.local.conf : refusé (64)" 0 "" mr_refuse "$v"
  rm -f .factory.local.conf
  verifier "ca01_FACTORY_REVIEW_MODE=$v : refusé (64)" 0 "" mr_env_refuse "$v"
done

# CA-02
rm -f .factory.local.conf; mr_fichier single; printf 'AGENT_MODEL_SECURITY=opus\nAGENT_EFFORT_SECURITY=high\nAGENT_MODEL_QUALITY=haiku\n' >> .factory.conf
ca02_liste() { scripts/config-factory.sh | grep -x -e 'REVIEW_MODE=single' -e 'AGENT_MODEL_COMPLIANCE=' -e 'AGENT_EFFORT_COMPLIANCE=' -e 'AGENT_MODEL_QUALITY=haiku' -e 'AGENT_EFFORT_QUALITY=' -e 'AGENT_MODEL_SECURITY=opus' -e 'AGENT_EFFORT_SECURITY=high' | wc -l | tr -d ' '; }
verifier "ca02_sans argument : REVIEW_MODE=single et les six clés avec leurs valeurs effectives (7 lignes)" 0 "^7$" ca02_liste
verifier "ca02_--mode-revue avec un argument de plus : usage (64)" 64 "^Usage" scripts/config-factory.sh --mode-revue x
verifier "ca02_--max-iterations suivi de --mode-revue : usage (64)" 64 "^Usage" scripts/config-factory.sh --max-iterations --mode-revue
verifier "ca02_--max-iterations inchangé (3 par défaut)" 0 "^3$" scripts/config-factory.sh --max-iterations
verifier "ca02_--max-criteres inchangé (10 par défaut)" 0 "^10$" scripts/config-factory.sh --max-criteres

# CS-01
rm -f .factory.conf
long="$(awk 'BEGIN { for (i = 0; i < 10000; i++) printf "a" }')"
for v in 'parallel; touch marque' '$(touch marque)' '`touch marque`' 'single parallel' '../x' "$long" PARALLEL; do
  mr_fichier "$v"; verifier "cs01_.factory.conf « ${v:0:24} » : 64, rien exécuté, valeur absente du message" 0 "" mr_refuse "$v"
  rm -f .factory.conf; mr_fichier "$v" .factory.local.conf
  verifier "cs01_.factory.local.conf « ${v:0:24} » : 64, rien exécuté, valeur absente du message" 0 "" mr_refuse "$v"
  rm -f .factory.local.conf
  verifier "cs01_FACTORY_REVIEW_MODE « ${v:0:24} » : 64, rien exécuté, valeur absente du message" 0 "" mr_env_refuse "$v"
done
verifier "cs01_FACTORY_REVIEW_MODE « single, saut de ligne, AGENT_MODEL=x » : 64, rien sur la sortie standard" 0 "" mr_env_refuse $'single\nAGENT_MODEL=x'
verifier "cs01_FACTORY_REVIEW_MODE « single » suivi d'un saut de ligne final : 64" 0 "" mr_env_refuse $'single\n'
verifier "cs01_FACTORY_REVIEW_MODE « Single » avec espace final : 64" 0 "" mr_env_refuse 'Single '
printf '  REVIEW_MODE = single  \n' > .factory.conf
verifier "cs01_valeur valide avec espaces de bord dans .factory.conf : règle existante du lecteur (single)" 0 "" mr_accepte single
rm -f .factory.conf

# CA-03, CA-04, CS-02 : enveloppes des trois relecteurs (prompts et entrées de factory/claude/roles.conf jetables : les vrais sont ceux des issues 006-02 et 006-08)
prompt_relecteur() { # prompt_relecteur <suffixe> <modèle> <effort> [outils] : écrit factory/prompts/code-reviewer-<suffixe>.md et son entrée de rôle
  printf -- '---\nname: code-reviewer-%s\ndescription: Relecteur %s (prompt jetable de test).\nskills: owasp-check\n---\n# Rôle : relecteur %s\n' "$1" "$1" "$1" > "factory/prompts/code-reviewer-$1.md"
  { grep -v "^code-reviewer-$1[ |]" factory/claude/roles.conf; printf 'code-reviewer-%s | %s | %s | %s\n' "$1" "${4:-Read, Glob, Grep, Bash}" "$2" "$3"; } > "$p/roles.tmp" && cp "$p/roles.tmp" factory/claude/roles.conf
}
trois_relecteurs() { prompt_relecteur conformite sonnet medium; prompt_relecteur qualite haiku low; prompt_relecteur securite opus high; }
champ_agent() { sed -n '/^---$/,/^---$/p' ".claude/agents/$1.md" | grep_entier -x -e "$2"; }
d="$(depot_sync s-relecteurs-base)"; cd "$d" || exit 1
./factory/sync-claude.sh >/dev/null 2>&1; cp .claude/agents/code-reviewer.md "$p/code-reviewer-avant.md"
d="$(depot_sync s-relecteurs-livres)"; cd "$d" || exit 1
printf 'AGENT_MODEL=sonnet\nAGENT_EFFORT=medium\n' > .factory.conf
ca03_livres() { ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-conformite 'model: sonnet' && champ_agent code-reviewer-conformite 'effort: medium' && champ_agent code-reviewer-qualite 'model: sonnet' && champ_agent code-reviewer-qualite 'effort: medium' && champ_agent code-reviewer-securite 'model: opus' && champ_agent code-reviewer-securite 'effort: high' && { [ -z "${1:-}" ] || cmp -s .claude/agents/code-reviewer.md "$p/code-reviewer-avant.md"; }; }
verifier "ca03_prompts_et_roles_conf_livres_agent_modele_sonnet_agent_effort_medium_securite_opus_high_conformite_et_qualite_sonnet_medium_code_reviewer_inchange" 0 "" ca03_livres inchange
printf 'AGENT_MODEL=haiku\nAGENT_EFFORT=low\n' > .factory.conf
verifier "ca03_roles_conf_livre_l_emporte_sur_agent_modele_haiku_et_agent_effort_low_pour_les_relecteurs" 0 "" ca03_livres
rm -f .factory.conf
d="$(depot_sync s-relecteurs)"; cd "$d" || exit 1; trois_relecteurs
printf 'AGENT_MODEL=sonnet\nAGENT_EFFORT=medium\n' > .factory.conf
ca03_entetes() { ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-conformite 'model: sonnet' && champ_agent code-reviewer-conformite 'effort: medium' && champ_agent code-reviewer-qualite 'model: haiku' && champ_agent code-reviewer-qualite 'effort: low' && champ_agent code-reviewer-securite 'model: opus' && champ_agent code-reviewer-securite 'effort: high'; }
verifier "ca03_trois enveloppes avec le modèle et l'effort de l'entrée de rôle de chacun dans roles.conf (AGENT_MODEL=sonnet, AGENT_EFFORT=medium)" 0 "" ca03_entetes
verifier "ca03_l'enveloppe du code-reviewer est inchangée" 0 "" cmp .claude/agents/code-reviewer.md "$p/code-reviewer-avant.md"
printf 'AGENT_MODEL=sonnet\nAGENT_EFFORT=medium\nAGENT_MODEL_SECURITY=claude-opus-9\nAGENT_EFFORT_SECURITY=max\n' > .factory.conf
ca03_surcharge() { ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-securite 'model: claude-opus-9' && champ_agent code-reviewer-securite 'effort: max' && champ_agent code-reviewer-qualite 'model: haiku' && champ_agent code-reviewer-qualite 'effort: low' && champ_agent code-reviewer-conformite 'model: sonnet' && champ_agent developer 'model: sonnet' && cmp -s .claude/agents/code-reviewer.md "$p/code-reviewer-avant.md"; }
verifier "ca03_AGENT_MODEL_SECURITY et AGENT_EFFORT_SECURITY l'emportent sur l'entrée de rôle, les autres rôles gardent les leurs" 0 "" ca03_surcharge
printf 'AGENT_MODEL=sonnet\nAGENT_EFFORT=medium\nAGENT_MODEL_SECURITY=\nAGENT_EFFORT_SECURITY=\n' > .factory.conf
verifier "ca03_clés de surcharge vides : l'entrée de rôle s'applique" 0 "" ca03_entetes
printf 'AGENT_MODEL_QUALITY=a\n' > .factory.conf; printf 'AGENT_MODEL_QUALITY=b\n' > .factory.local.conf
ca03_niveaux() { FACTORY_AGENT_MODEL_QUALITY=c ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-qualite 'model: c' && ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-qualite 'model: b'; }
verifier "ca03_les trois niveaux habituels pour une clé de rôle (FACTORY_ > .factory.local.conf > .factory.conf)" 0 "" ca03_niveaux
rm -f .factory.local.conf; printf 'AGENT_MODEL=opus\nAGENT_EFFORT=max\n' > .factory.conf
ca03_generiques() { ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-qualite 'model: haiku' && champ_agent code-reviewer-qualite 'effort: low' && champ_agent code-reviewer-securite 'model: opus' && champ_agent code-reviewer-conformite 'model: sonnet' && champ_agent developer 'model: opus' && champ_agent developer 'effort: max'; }
verifier "ca03_AGENT_MODEL et AGENT_EFFORT seuls : l'entrée de rôle l'emporte toujours" 0 "" ca03_generiques
prompt_relecteur securite '' ''; printf 'AGENT_MODEL=claude-x\nAGENT_EFFORT=xhigh\n' > .factory.conf
ca03_entree_vide() { ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-securite 'model: claude-x' && champ_agent code-reviewer-securite 'effort: xhigh' && champ_agent code-reviewer-qualite 'model: haiku'; }
verifier "ca03_entree de relecteur à modèle et effort vides, sans clé de surcharge : AGENT_MODEL et AGENT_EFFORT s'appliquent" 0 "" ca03_entree_vide
prompt_relecteur securite opus high

rm -f .factory.conf
ca04_sans_ecriture() { # trois enveloppes, aucune avec Write ni Edit, même si un prompt les déclare
  prompt_relecteur conformite sonnet medium 'Read, Write, Glob, Grep, Bash'; prompt_relecteur qualite haiku low 'Edit, Read, Glob, Grep'; prompt_relecteur securite opus high 'Read, Glob, Grep, Write, Edit, Bash'
  rm -rf .claude/agents; ./factory/sync-claude.sh >/dev/null 2>&1 || return 1
  champ_agent code-reviewer-conformite 'tools: Read, Glob, Grep, Bash' && champ_agent code-reviewer-qualite 'tools: Read, Glob, Grep' && champ_agent code-reviewer-securite 'tools: Read, Glob, Grep, Bash'
}
printf 'REVIEW_MODE=single\n' > .factory.conf
verifier "ca04_REVIEW_MODE=single : les trois enveloppes sont générées, aucune avec Write ni Edit" 0 "" ca04_sans_ecriture
printf 'REVIEW_MODE=parallel\n' > .factory.conf
verifier "ca04_REVIEW_MODE=parallel : les trois enveloppes sont générées, aucune avec Write ni Edit" 0 "" ca04_sans_ecriture
ca04_outil_refuse() { # ca04_outil_refuse <outil> : un relecteur qui déclare cet outil (casse comprise) ne l'a pas dans son enveloppe ; les autres outils restent
  prompt_relecteur securite opus high "Read, $1, mcp__savvy-progress__step, Grep"
  rm -rf .claude/agents; ./factory/sync-claude.sh >/dev/null 2>&1 || return 1
  champ_agent code-reviewer-securite 'tools: Read, mcp__savvy-progress__step, Grep'
}
for outil in Write Edit MultiEdit NotebookEdit write EDIT multiedit notebookedit; do
  verifier "ca04_outil d'écriture « $outil » retiré de l'enveloppe d'un relecteur, les autres outils conservés" 0 "" ca04_outil_refuse "$outil"
done
rm -f .factory.conf

# CS-02
trois_relecteurs
cs02_refus() { # cs02_refus <clé> <valeur> [fichier] : 64, aucune valeur brute dans le message, aucune enveloppe de relecteur, aucun champ injecté, aucun fichier marque
  local cle="$1" v="$2" code
  rm -rf .claude/agents marque .factory.conf
  if [ -n "${3:-}" ]; then printf '%s=%s\n' "$cle" "$v" > .factory.conf; ./factory/sync-claude.sh > "$p/cs02-out" 2> "$p/cs02-err"; code=$?
  else env "FACTORY_$cle=$v" ./factory/sync-claude.sh > "$p/cs02-out" 2> "$p/cs02-err"; code=$?; fi
  rm -f .factory.conf
  [ "$code" -eq 64 ] && [ -s "$p/cs02-err" ] && [ ! -e marque ] && ! ls .claude/agents/code-reviewer-*.md >/dev/null 2>&1 && ! grep -rq 'tools: Write' .claude/agents 2>/dev/null || return 1
  case "$(cat "$p/cs02-err" "$p/cs02-out")" in *"$v"*) return 1 ;; esac
}
for cle in AGENT_MODEL_SECURITY AGENT_EFFORT_SECURITY; do
  for v in $'opus\ntools: Write' 'opus; x' OPUS '../opus' ultra "$long" '$(touch marque)'; do
    [ "$cle $v" != "AGENT_MODEL_SECURITY ultra" ] || continue # « ultra » est un nom de modèle valide ; hostile seulement pour l'effort
    verifier "cs02_$cle hostile « $(printf '%s' "${v:0:20}" | tr '\n' '|') » (environnement) : 64, aucune enveloppe, aucun champ injecté" 0 "" cs02_refus "$cle" "$v"
  done
  for v in 'opus; x' OPUS '../opus' ultra "$long" '$(touch marque)'; do
    [ "$cle $v" != "AGENT_MODEL_SECURITY ultra" ] || continue
    verifier "cs02_$cle hostile « ${v:0:20} » (.factory.conf) : 64, aucune enveloppe" 0 "" cs02_refus "$cle" "$v" fichier
  done
done
verifier "cs02_AGENT_MODEL_QUALITY hostile : 64 aussi (les six clés sont validées)" 0 "" cs02_refus AGENT_MODEL_QUALITY 'opus; x'
verifier "cs02_AGENT_EFFORT_COMPLIANCE hostile : 64 aussi (les six clés sont validées)" 0 "" cs02_refus AGENT_EFFORT_COMPLIANCE ultra
fi


if section "PRD 009 / issue 009-01 : NETTOYAGE_APRES_FUSION, BESOIN_FAIT_AUTO, DEMARRAGE_AUTO (CA-01 à CA-03, CS-01)" \
  factory/scripts/config-factory.sh factory/scripts/lib-config.sh scripts/config-factory.sh; then
# oo_* : cas de config-factory.sh --nettoyage-apres-fusion, --besoin-fait-auto, --demarrage-auto ; la configuration vient des fichiers du dépôt courant ou de FACTORY_<CLÉ>.
oo_message() { # message exact attendu pour une valeur invalide (littéraux, sans la valeur)
  case "$1" in
    CLEANUP_AFTER_MERGE) echo "CLEANUP_AFTER_MERGE invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_CLEANUP_AFTER_MERGE)." ;;
    AUTO_CLOSE_NEED) echo "AUTO_CLOSE_NEED invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_AUTO_CLOSE_NEED)." ;;
    AUTO_START) echo "AUTO_START invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_AUTO_START)." ;;
  esac
}
oo_refuse() { # oo_refuse <clé> [VARIABLE=valeur...] : code 64, rien sur la sortie standard, message exact (donc sans la valeur), aucun fichier « marque »
  local cle="$1"; shift
  oo_lancer "$cle" ${1+"$@"}
  [ "$oo_code" -eq 64 ] && [ ! -s "$p/oo-out" ] && [ ! -e marque ] && [ "$(cat "$p/oo-err")" = "$(oo_message "$cle")" ]
}
oo_cas() { # oo_cas <clé> <env|conf|local> <valeur> <refus|valeur attendue> : la clé reçoit la valeur ; les deux autres clés et les anciennes options ne bougent pas
  local cle="$1" mode="$2" v="$3" attendu="$4" autre args=()
  rm -f .factory.conf .factory.local.conf marque
  case "$mode" in
    env) args=("FACTORY_$cle=$v") ;;
    conf) printf 'MAX_CRITERIA_PER_ISSUE=4\n%s=%s\nAGENT_MODEL=haiku\n' "$cle" "$v" > .factory.conf ;;
    local) printf 'AGENT_EFFORT=low\n%s=%s\n' "$cle" "$v" > .factory.local.conf ;;
  esac
  if [ "$attendu" = refus ]; then oo_refuse "$cle" ${args[@]+"${args[@]}"} || return 1; else oo_accepte "$cle" "$attendu" ${args[@]+"${args[@]}"} || return 1; fi
  for autre in $oo_cles; do
    [ "$autre" = "$cle" ] || oo_accepte "$autre" no ${args[@]+"${args[@]}"} || return 1
  done
  env ${args[@]+"${args[@]}"} scripts/config-factory.sh --max-iterations 2>&1 | grep_entier -x 3 || return 1
  [ ! -e marque ]
}
p="$(nouveau_projet)"; cd "$p" || exit 1

# CA-01 : défaut no, trois niveaux, indépendance.
for cle in $oo_cles; do
  verifier "ca01_$cle : sans aucune configuration, no (code 0, sortie seule)" 0 "" oo_accepte "$cle" no
done
printf 'MAX_REVIEW_ITERATIONS=7\nNOTIFICATION_RECIPIENT=moi@example.com\n' > .factory.conf
for cle in $oo_cles; do
  verifier "ca01_$cle : .factory.conf sans les trois clés, no" 0 "" oo_accepte "$cle" no
done
for cle in $oo_cles; do
  verifier "ca01_$cle=yes dans .factory.conf : yes, les deux autres restent à no" 0 "" oo_cas "$cle" conf yes yes
  verifier "ca01_$cle=no dans .factory.conf : no" 0 "" oo_cas "$cle" conf no no
  verifier "ca01_$cle=yes dans .factory.local.conf : yes, les deux autres restent à no" 0 "" oo_cas "$cle" local yes yes
  verifier "ca01_FACTORY_$cle=yes : yes, les deux autres restent à no" 0 "" oo_cas "$cle" env yes yes
done
for cle in $oo_cles; do
  printf 'AUTO_START=no\n%s=yes\nAUTO_CLOSE_NEED=no\nCLEANUP_AFTER_MERGE=no\n' "$cle" > .factory.conf; printf '%s=no\n' "$cle" > .factory.local.conf
  verifier "ca01_$cle : .factory.local.conf (no) l'emporte sur .factory.conf (yes)" 0 "" oo_accepte "$cle" no
  verifier "ca01_$cle : FACTORY_$cle (yes) l'emporte sur les deux fichiers (no)" 0 "" oo_accepte "$cle" yes "FACTORY_$cle=yes"
  printf '%s=yes\n' "$cle" > .factory.local.conf; printf '%s=no\n' "$cle" > .factory.conf
  verifier "ca01_$cle : .factory.local.conf (yes) l'emporte sur .factory.conf (no)" 0 "" oo_accepte "$cle" yes
  verifier "ca01_$cle : FACTORY_$cle (no) l'emporte sur les deux fichiers (yes)" 0 "" oo_accepte "$cle" no "FACTORY_$cle=no"
  verifier "ca01_FACTORY_$cle vide (définie) l'emporte sur les fichiers et est refusée" 0 "" oo_refuse "$cle" "FACTORY_$cle="
done
rm -f .factory.conf .factory.local.conf

# CA-02 : valeurs invalides refusées (environnement, fichiers), valeur valide rognée dans un fichier.
for cle in $oo_cles; do
  for v in Yes YES NO No true 1 vrai 'yes no' 'yes ' ' no' ''; do
    verifier "ca02_FACTORY_$cle « $v » : 64, message sans la valeur, rien sur la sortie standard" 0 "" oo_cas "$cle" env "$v" refus
  done
  for v in Yes YES NO true 1 vrai 'yes no' ''; do
    verifier "ca02_$cle « $v » dans .factory.conf : 64, message sans la valeur" 0 "" oo_cas "$cle" conf "$v" refus
    verifier "ca02_$cle « $v » dans .factory.local.conf : 64, message sans la valeur" 0 "" oo_cas "$cle" local "$v" refus
  done
  rm -f .factory.local.conf; printf '  %s = yes  \n' "$cle" > .factory.conf
  verifier "ca02_$cle valide avec espaces de bord dans .factory.conf : rognée, yes" 0 "" oo_accepte "$cle" yes
  printf '\t%s=no \r\n' "$cle" > .factory.conf
  verifier "ca02_$cle valide avec tabulation, espace final et CRLF dans .factory.conf : rognée, no" 0 "" oo_accepte "$cle" no
done
rm -f .factory.conf

rm -f .factory.local.conf
# CA-03 : liste sans option, usage, anciennes options.
ancienne_liste="AGENT_MODEL=sonnet
AGENT_EFFORT=medium
AGENT_MODEL_COMPLIANCE=
AGENT_EFFORT_COMPLIANCE=
AGENT_MODEL_QUALITY=
AGENT_EFFORT_QUALITY=
AGENT_MODEL_SECURITY=
AGENT_EFFORT_SECURITY=
REVIEW_MODE=parallel
MAX_REVIEW_ITERATIONS=3
MAX_CRITERIA_PER_ISSUE=10
NOTIFICATION_COMMAND=
NOTIFICATION_RECIPIENT=
NOTIFICATION_SENDER=
END_ISSUE_BUILD_ARGUMENTS=
END_ISSUE_ALLOWED_SKIPPED_TESTS=
AGENTS_SILENCE_MINUTES=5
AGENTS_REMOVAL_MINUTES=60
DASHBOARD_THEME=light
WIP_LIMIT_ISSUES_IN_PROGRESS=3
WIP_LIMIT_ISSUES_IN_REVIEW=3
WIP_LIMIT_NEEDS_IN_PROGRESS=3
MAX_AGE_ISSUES_IN_PROGRESS=2
MAX_AGE_ISSUES_IN_REVIEW=1
MAX_AGE_NEEDS_SPECIFIED=14
HISTORY_DAYS=90
HISTORY_COMMITS=1000
BASH_TEST_FUNCTIONS=verifier verdict_cas
TESTS_DIR=
REUSE_SUITE_RESULT=yes
VERSION_FILE=
CONTAINER_SUITE=no
CONTAINER_SUITE_CPUS=4
CONTAINER_SUITE_MEMORY=3g
CONTAINER_SUITE_TIMEOUT=60
CONTAINER_SUITE_ENGINE=auto
CONTAINER_SUITE_MAX=2
CONTAINER_SUITE_SPLIT=no
CONTAINER_SUITE_PARTS=2" # REUSE_SUITE_RESULT : clé ajoutée par le PRD 013 (013-02), dernière de la liste
liste_sans_nouvelles() { scripts/config-factory.sh | grep -v -x -e 'CLEANUP_AFTER_MERGE=.*' -e 'AUTO_CLOSE_NEED=.*' -e 'AUTO_START=.*'; }
verifier_exact "ca03_sans option, sans clé : les autres lignes sont celles d'avant, dans le même ordre" 0 "$ancienne_liste" liste_sans_nouvelles
verifier_exact "ca03_sans option, sans clé : CLEANUP_AFTER_MERGE=no, AUTO_CLOSE_NEED=no, AUTO_START=no" 0 "AUTO_CLOSE_NEED=no
AUTO_START=no
CLEANUP_AFTER_MERGE=no" nouvelles_lignes
printf 'AUTO_START=yes\nMAX_REVIEW_ITERATIONS=6\nAUTO_CLOSE_NEED = no\n' > .factory.conf; printf 'CLEANUP_AFTER_MERGE=yes\n' > .factory.local.conf
verifier_exact "ca03_sans option, trois niveaux : chaque clé a sa valeur effective" 0 "AUTO_CLOSE_NEED=no
AUTO_START=no
CLEANUP_AFTER_MERGE=yes" env FACTORY_AUTO_START=no sh -c 'scripts/config-factory.sh | grep -x -e "CLEANUP_AFTER_MERGE=.*" -e "AUTO_CLOSE_NEED=.*" -e "AUTO_START=.*" | sort'
verifier_exact "ca03_sans option, valeur invalide : donnée telle que lue (comme les autres clés), code 0" 0 "AUTO_CLOSE_NEED=Yes" env FACTORY_AUTO_CLOSE_NEED=Yes sh -c 'scripts/config-factory.sh | grep -x "AUTO_CLOSE_NEED=.*"'
rm -f .factory.conf .factory.local.conf
for cle in $oo_cles; do
  verifier "ca03_$(oo_option "$cle") avec un argument de plus : usage (64)" 64 "^Usage" scripts/config-factory.sh "$(oo_option "$cle")" x
  verifier "ca03_$(oo_option "$cle") avec un argument vide de plus : usage (64)" 64 "^Usage" scripts/config-factory.sh "$(oo_option "$cle")" ""
  verifier "ca03_$(oo_option "$cle") suivie de --mode-revue : usage (64)" 64 "^Usage" scripts/config-factory.sh "$(oo_option "$cle")" --mode-revue
  verifier "ca03_--mode-revue suivie de $(oo_option "$cle") : usage (64)" 64 "^Usage" scripts/config-factory.sh --mode-revue "$(oo_option "$cle")"
  verifier "ca03_$(oo_option "$cle") suivie de --max-iterations : usage (64)" 64 "^Usage" scripts/config-factory.sh "$(oo_option "$cle")" --max-iterations
  verifier "ca03_--max-iterations suivie de $(oo_option "$cle") : usage (64)" 64 "^Usage" scripts/config-factory.sh --max-iterations "$(oo_option "$cle")"
  for autre in $oo_cles; do
    [ "$autre" = "$cle" ] || verifier "ca03_$(oo_option "$cle") et $(oo_option "$autre") ensemble : usage (64), rien sur la sortie standard" 64 "^Usage" sh -c 'scripts/config-factory.sh "$1" "$2" 2>&1 >/dev/null' x "$(oo_option "$cle")" "$(oo_option "$autre")"
  done
done
verifier "ca03_--max-iterations inchangé (3 par défaut)" 0 "^3$" scripts/config-factory.sh --max-iterations
verifier "ca03_--max-criteres inchangé (10 par défaut)" 0 "^10$" scripts/config-factory.sh --max-criteres
verifier "ca03_--mode-revue inchangé (parallel par défaut)" 0 "^parallel$" scripts/config-factory.sh --mode-revue
verifier "ca03_l'usage cite les trois nouvelles options" 64 "nettoyage-apres-fusion.*besoin-fait-auto.*demarrage-auto" scripts/config-factory.sh --bidon

# CS-01 : valeurs hostiles, jamais évaluées ni recopiées, sans effet sur les autres clés.
long="$(awk 'BEGIN { for (i = 0; i < 10000; i++) printf "a" }')"
for cle in $oo_cles; do
  for v in 'yes; touch marque' '$(touch marque)' '`touch marque`' '../x' 'yes yes' 'YES' 'No ' "$long"; do
    for mode in conf local env; do
      verifier "cs01_$cle « ${v:0:22} » ($mode) : 64, aucun fichier marque, valeur absente du message, rien sur la sortie standard" 0 "" oo_cas "$cle" "$mode" "$v" refus
    done
  done
  for v in $'no\nMAX_REVIEW_ITERATIONS=9' $'no\n' $'yes\n' $'yes\r'; do
    verifier "cs01_FACTORY_$cle avec saut de ligne ou retour chariot (« $(printf '%s' "${v:0:12}" | tr '\n\r' '||') ») : 64, MAX_REVIEW_ITERATIONS inchangée" 0 "" oo_cas "$cle" env "$v" refus
  done
done
printf 'CLEANUP_AFTER_MERGE=$(touch marque)\nAUTO_CLOSE_NEED=yes; touch marque\nAUTO_START=`touch marque`\n' > .factory.conf
verifier "cs01_sans option, trois valeurs hostiles : liste affichée telle que lue (code 0), rien exécuté" 0 "" sh -c 'scripts/config-factory.sh >/dev/null 2>&1; [ ! -e marque ]'
rm -f .factory.conf marque
fi

# CA-04, CS-03 : valeurs et commentaires livrés (lus dans HEAD : le .factory.conf de ce dépôt et le modèle copié dans les projets).
if section "PRD 009 / issue 009-01 : .factory.conf, modèle et défauts (CA-04, CS-03)" \
  .factory.conf docs/ factory/scripts/config-factory.sh factory/scripts/etat-issues.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh \
  factory/scripts/statuts.table factory/scripts/worktree-issue.sh factory/templates/.factory.conf scripts/config-factory.sh scripts/etat-issues.sh \
  scripts/worktree-issue.sh; then
# Le .factory.conf de ce dépôt et le modèle portent les nouveaux noms et les nouvelles valeurs (PRD 020, issue 020-02) : aucun avertissement.
oo_cles_depot="CLEANUP_AFTER_MERGE AUTO_CLOSE_NEED AUTO_START"
oo_nouveau() { echo "$1"; }
oo_accepte_modele() { # oo_accepte_modele <clé> <valeur attendue> : comme oo_accepte, sortie d'erreur vide
  oo_lancer "$(oo_nouveau "$1")"; [ "$oo_code" -eq 0 ] && [ "$(cat "$p/oo-out")" = "$2" ] && [ ! -s "$p/oo-err" ]
}
nouvelles_lignes_sans_avertissement() { nouvelles_lignes 2>/dev/null; }
oo_bloc() { # oo_bloc <chemin> <clé> : les lignes de commentaire contiguës juste au-dessus de la ligne « clé= » (rien si la clé est absente)
  lire_depot "$depot" "$1" | awk -v k="$2" '/^#/ { b = b $0 "\n"; next } index($0, k "=") == 1 { printf "%s", b; exit } { b = "" }'
}
oo_lignes_cle() { lire_depot "$depot" "$1" | grep -c "^$2[[:space:]]*="; } # nombre de lignes qui affectent la clé
oo_regle() { # phrase propre à chaque clé : la règle qu'elle active et ce que la session fait à yes
  case "$1" in
    CLEANUP_AFTER_MERGE) echo "Règle 4 (nettoyage après fusion) : CLEANUP_AFTER_MERGE=yes autorise la session à supprimer, sans demande, le worktree et la branche d'une issue fusionnée, après une fusion (que vous avez demandée ou que la session a faite sous D-86) et vérifiée (scripts/worktree-issue.sh nettoyer)." ;;
    AUTO_CLOSE_NEED) echo "Règle 3 (besoin clos) : AUTO_CLOSE_NEED=yes autorise la session à clore, sans demande, un besoin dont toutes les issues sont terminées et fusionnées (sur une branche docs/…, que la session fusionne dès sa relecture, D-86)." ;;
    AUTO_START) echo "Règle 5 (démarrage) : AUTO_START=yes autorise la session à démarrer, sans demande, les issues démarrables (scripts/etat-issues.sh --prochaine), 2 ou 3 à la fois au plus." ;;
  esac
}
oo_commentaire_dit() { # oo_commentaire_dit <chemin> <clé> <phrase exacte> : le commentaire de la clé contient la phrase (texte fixe)
  oo_bloc "$1" "$2" | grep_entier -F -- "$3"
}
for f in .factory.conf factory/templates/.factory.conf; do
  for cle in $oo_cles_depot; do
    verifier "ca04_$f : $cle a un commentaire juste au-dessus" 0 "" test -n "$(oo_bloc $f $cle)"
    verifier "ca04_$f : $cle est affectée une seule fois" 0 "" test "$(oo_lignes_cle $f $cle)" = 1
    verifier "ca04_$f : le commentaire de $cle dit la règle activée et ce que la session fait à yes" 0 "" oo_commentaire_dit $f $cle "$(oo_regle $cle)"
    verifier "ca04_$f : le commentaire de $cle dit que no est le défaut" 0 "" oo_commentaire_dit $f $cle "Défaut : no (la session propose l'action à l'utilisateur)."
    verifier "ca04_$f : le commentaire de $cle dit que la clé ne donne le droit ni de pousser ni de fusionner" 0 "" oo_commentaire_dit $f $cle "Cette clé ne donne le droit ni de pousser ni de fusionner : l'utilisateur pousse et fusionne dans main ; la session ne fusionne dans develop que sous D-86."
  done
done
for cle in $oo_cles_depot; do
  verifier "ca04_.factory.conf de ce dépôt : $cle=yes" 0 "" test "$(lire_depot "$depot" .factory.conf | grep -c "^$cle=yes\$")" = 1
  verifier "ca04_modèle de .factory.conf : $cle=no" 0 "" test "$(lire_depot "$depot" factory/templates/.factory.conf | grep -c "^$cle=no\$")" = 1
done
p="$(nouveau_projet)"; cd "$p" || exit 1
lire_depot "$depot" factory/templates/.factory.conf > .factory.conf
verifier "ca04_copie du modèle non modifiée : le fichier copié n'est pas vide" 0 "" test -s .factory.conf
for cle in $oo_cles_depot; do
  verifier "ca04_copie du modèle : valeur effective de $cle = no" 0 "" oo_accepte_modele "$cle" no
done
verifier_exact "ca04_copie du modèle : la liste donne trois no" 0 "AUTO_CLOSE_NEED=no
AUTO_START=no
CLEANUP_AFTER_MERGE=no" nouvelles_lignes_sans_avertissement
verifier "ca04_copie du modèle : la liste complète est acceptée sans erreur (code 0)" 0 "" sh -c 'scripts/config-factory.sh >/dev/null 2>&1'
for cle in $oo_cles_depot; do
  nouveau="$(oo_nouveau "$cle")"
  verifier "cs03_$cle : défaut no dans factory/scripts/lib-config.sh (clé $nouveau)" 0 "" test "$(lire_depot "$depot" factory/scripts/lib-config.sh | grep -Ec "^${nouveau}_DEFAUT=no( |\$)")" = 1
  verifier "cs03_$cle : scripts/config-factory.sh lit ce défaut (clé $nouveau)" 0 "" test "$(lire_depot "$depot" factory/scripts/config-factory.sh | grep -cF "$nouveau) echo \"\$${nouveau}_DEFAUT\" ;;")" = 1
  verifier "cs03_$cle : aucun défaut à yes dans les deux scripts" 0 "" test "$(for f in factory/scripts/lib-config.sh factory/scripts/config-factory.sh; do lire_depot "$depot" $f; done | grep -Ec "($cle|$nouveau)(_DEFAUT)?[[:space:]]*=[[:space:]]*yes")" = 0
  verifier "cs03_$cle : yes n'est pas écrit dans le modèle (aucune affectation)" 0 "" test "$(lire_depot "$depot" factory/templates/.factory.conf | grep -v "^[[:space:]]*#" | grep -Ec "$cle[[:space:]]*=[[:space:]]*yes")" = 0
  verifier "cs03_$cle : yes est écrit dans le .factory.conf de ce dépôt" 0 "" test "$(lire_depot "$depot" .factory.conf | grep -Ec "^$cle=yes\$")" = 1
done
fi
if section "PRD 016 / issue 016-01 : clés de limites, de seuils et d'historique (CA-01)" \
  factory/scripts/config-factory.sh factory/scripts/lib-config.sh factory/templates/.factory.conf scripts/config-factory.sh; then
# Les huit clés de RG-01 et leur défaut, écrits ici d'après le PRD (source indépendante du code)
k16_defauts="WIP_LIMIT_ISSUES_IN_PROGRESS=3
WIP_LIMIT_ISSUES_IN_REVIEW=3
WIP_LIMIT_NEEDS_IN_PROGRESS=3
MAX_AGE_ISSUES_IN_PROGRESS=2
MAX_AGE_ISSUES_IN_REVIEW=1
MAX_AGE_NEEDS_SPECIFIED=14
HISTORY_DAYS=90
HISTORY_COMMITS=1000"
k16_cles="WIP_LIMIT_ISSUES_IN_PROGRESS WIP_LIMIT_ISSUES_IN_REVIEW WIP_LIMIT_NEEDS_IN_PROGRESS MAX_AGE_ISSUES_IN_PROGRESS MAX_AGE_ISSUES_IN_REVIEW MAX_AGE_NEEDS_SPECIFIED HISTORY_DAYS HISTORY_COMMITS"
k16_huit() { scripts/config-factory.sh | grep -x -e 'WIP_LIMIT_[A-Z_]*=.*' -e 'MAX_AGE_[A-Z_]*=.*' -e 'HISTORY_[A-Z]*=.*'; }
p="$(nouveau_projet)"; cd "$p" || exit 1
verifier_exact "ca01_sans .factory.conf : config-factory.sh liste les huit clés CLÉ=valeur à leur défaut (3, 3, 3, 2, 1, 14, 90, 1000)" 0 "$k16_defauts" k16_huit
printf '# aucune des huit clés\nMAX_REVIEW_ITERATIONS=4\n' > .factory.conf
verifier_exact "ca01_un .factory.conf sans les huit clés : mêmes valeurs effectives" 0 "$k16_defauts" k16_huit
for cle in $k16_cles; do
  printf '%s=11\n' "$cle" > .factory.conf; rm -f .factory.local.conf
  verifier_exact "ca01_${cle}_dans_.factory.conf : 11" 0 "$cle=11" sh -c 'scripts/config-factory.sh | grep -x "$1=.*"' x "$cle"
  printf '%s=12\n' "$cle" > .factory.local.conf
  verifier_exact "ca01_${cle}_.factory.local.conf l'emporte sur .factory.conf : 12" 0 "$cle=12" sh -c 'scripts/config-factory.sh | grep -x "$1=.*"' x "$cle"
  verifier_exact "ca01_${cle}_FACTORY_${cle} l'emporte sur les deux fichiers : 13" 0 "$cle=13" env "FACTORY_$cle=13" sh -c 'scripts/config-factory.sh | grep -x "$1=.*"' x "$cle"
done
rm -f .factory.conf .factory.local.conf
k16_modele() { # k16_modele <clé> : le modèle contient la clé à son défaut (une ligne d'affectation) précédée d'un commentaire
  local cle="$1" defaut; defaut="$(printf '%s\n' "$k16_defauts" | grep "^$cle=" | cut -d= -f2)"
  [ "$(grep -c "^$cle=$defaut\$" "$factory/templates/.factory.conf")" = 1 ] && [ "$(grep -B1 "^$cle=" "$factory/templates/.factory.conf" | head -1 | cut -c1)" = "#" ]
}
for cle in $k16_cles; do
  verifier "ca01_modèle .factory.conf : $cle à son défaut, précédée d'un commentaire" 0 "" k16_modele "$cle"
done
fi
if section "PRD 020 / issue 020-01 : noms anglais des clés, lecture des anciens noms, avertissements (CA-01, CA-02, CA-03, CA-06, CA-07, CA-09, CS-01, CS-02, CS-04)" \
  docs/prd docs/prd/001-m.md factory/scripts/config-factory.sh factory/scripts/couverture-prd.sh factory/scripts/criteres-sans-test.sh factory/scripts/lib-config.sh factory/scripts/notifier.sh \
  scripts/config-factory.sh scripts/couverture-prd.sh scripts/criteres-sans-test.sh scripts/migrer-config.sh scripts/notifier.sh; then
# t20_* : cas de la table de correspondance (PRD 020, RG-01). La table ci-dessous est recopiée du PRD : source indépendante du code.
t20_table="AGENT_MODELE AGENT_MODEL
AGENT_EFFORT AGENT_EFFORT
AGENT_MODELE_CONFORMITE AGENT_MODEL_COMPLIANCE
AGENT_EFFORT_CONFORMITE AGENT_EFFORT_COMPLIANCE
AGENT_MODELE_QUALITE AGENT_MODEL_QUALITY
AGENT_EFFORT_QUALITE AGENT_EFFORT_QUALITY
AGENT_MODELE_SECURITE AGENT_MODEL_SECURITY
AGENT_EFFORT_SECURITE AGENT_EFFORT_SECURITY
MODE_REVUE REVIEW_MODE
MAX_ITERATIONS_REVUE MAX_REVIEW_ITERATIONS
MAX_CRITERES_ISSUE MAX_CRITERIA_PER_ISSUE
NETTOYAGE_APRES_FUSION CLEANUP_AFTER_MERGE
BESOIN_FAIT_AUTO AUTO_CLOSE_NEED
DEMARRAGE_AUTO AUTO_START
NOTIFICATION_COMMANDE NOTIFICATION_COMMAND
NOTIFICATION_DESTINATAIRE NOTIFICATION_RECIPIENT
NOTIFICATION_EXPEDITEUR NOTIFICATION_SENDER
FIN_ISSUE_ARGUMENTS END_ISSUE_BUILD_ARGUMENTS
FIN_ISSUE_IGNORES_AUTORISES END_ISSUE_ALLOWED_SKIPPED_TESTS
AGENTS_SILENCE_MINUTES AGENTS_SILENCE_MINUTES
AGENTS_RETRAIT_MINUTES AGENTS_REMOVAL_MINUTES
DASHBOARD_THEME DASHBOARD_THEME
TESTS_BASH_FONCTIONS BASH_TEST_FUNCTIONS
DOSSIER_TESTS TESTS_DIR"
t20_valeur() { # t20_valeur <nouveau nom> : une valeur valide, différente du défaut (PRD 020, CA-02)
  case "$1" in
    AGENT_MODEL) echo opus ;; AGENT_EFFORT) echo high ;; AGENT_MODEL_COMPLIANCE) echo haiku ;; AGENT_EFFORT_COMPLIANCE) echo low ;;
    AGENT_MODEL_QUALITY) echo opus ;; AGENT_EFFORT_QUALITY) echo max ;; AGENT_MODEL_SECURITY) echo haiku ;; AGENT_EFFORT_SECURITY) echo xhigh ;;
    REVIEW_MODE) echo single ;; MAX_REVIEW_ITERATIONS) echo 7 ;; MAX_CRITERIA_PER_ISSUE) echo 4 ;; CLEANUP_AFTER_MERGE|AUTO_CLOSE_NEED|AUTO_START) echo yes ;;
    NOTIFICATION_COMMAND) echo envoi-x ;; NOTIFICATION_RECIPIENT) echo a@example.com ;; NOTIFICATION_SENDER) echo 'Factory <f@example.com>' ;;
    END_ISSUE_BUILD_ARGUMENTS) echo -Dx=1 ;; END_ISSUE_ALLOWED_SKIPPED_TESTS) echo 2 ;; AGENTS_SILENCE_MINUTES) echo 8 ;; AGENTS_REMOVAL_MINUTES) echo 90 ;;
    DASHBOARD_THEME) echo auto ;; BASH_TEST_FUNCTIONS) echo verifier ;; TESTS_DIR) echo tests-x ;;
  esac
}
t20_renommees() { printf '%s\n' "$t20_table" | awk '$1 != $2'; }
t20_lancer() { # t20_lancer <commande...> : sortie standard dans t20-out, sortie d'erreur dans t20-err, code dans t20_code
  garde_ecriture t20_lancer || return $?
  "$@" > "$p/t20-out" 2> "$p/t20-err"; t20_code=$?
}
t20_regler() { # t20_regler <conf|local|env|variable> <nom> <valeur> : pose le réglage ; t20_env reçoit le préfixe de commande à utiliser pour l'environnement
  garde_ecriture t20_regler || return $?
  rm -f .factory.conf .factory.local.conf; t20_env=(env)
  case "$1" in
    conf) printf '%s=%s\n' "$2" "$3" > .factory.conf ;;
    local) printf '%s=%s\n' "$2" "$3" > .factory.local.conf ;;
    env) t20_env=(env "FACTORY_$2=$3") ;;
    variable) t20_env=(env "$2=$3") ;;
  esac
}
p="$(nouveau_projet)"; cd "$p" || exit 1

# CA-01
verifier_exact "ca01_--correspondance : les 21 lignes « ANCIEN NOUVEAU » des clés renommées, dans l'ordre de la table, code 0" 0 "$(t20_renommees)" scripts/config-factory.sh --correspondance
verifier_exact "ca01_--correspondance : exactement 21 lignes" 0 "21" sh -c 'scripts/config-factory.sh --correspondance | wc -l | tr -d " "'
verifier "ca01_--correspondance suivie d'un argument : usage (64)" 64 "^Usage" scripts/config-factory.sh --correspondance x

# CA-02
t20_conf_nouveaux() { garde_ecriture t20_conf_nouveaux || return $?; local nouveau; : > .factory.conf; for nouveau in $(printf '%s\n' "$t20_table" | awk '{print $2}'); do printf '%s=%s\n' "$nouveau" "$(t20_valeur "$nouveau")" >> .factory.conf; done; }
t20_ca02() {
  local attendu nouveau noms anciens
  rm -f .factory.local.conf; t20_conf_nouveaux
  attendu="$(for nouveau in $(printf '%s\n' "$t20_table" | awk '{print $2}'); do printf '%s=%s\n' "$nouveau" "$(t20_valeur "$nouveau")"; done)"
  noms="$(printf '%s\n' "$t20_table" | awk '{print $2}' | tr '\n' ' ')"; anciens="$(t20_renommees | awk '{print $1}' | tr '\n' '|')"
  t20_lancer scripts/config-factory.sh || return 1
  [ "$t20_code" -eq 0 ] && [ ! -s "$p/t20-err" ] || return 1
  [ "$(awk -v t="$noms" 'BEGIN { n = split(t, a, " "); for (i = 1; i <= n; i++) k[a[i]] = 1 } { split($0, f, "="); if (f[1] in k) print }' "$p/t20-out")" = "$attendu" ] || return 1
  ! grep -qE "^(${anciens%|})=" "$p/t20-out"
}
verifier "ca02_un .factory.conf aux 24 nouveaux noms : chaque ligne NOUVEAU=valeur dans l'ordre de la table, aucun ancien nom, sortie d'erreur vide" 0 "" t20_ca02

# CA-03
mkdir -p docs/prd
printf '# PRD\n- **CA-01** a\n- **CA-02** b\n- **CA-03** c\n- **CA-04** d\n- **CA-05** e\n' > docs/prd/001-m.md
issue_id "$p" 001-01 "À faire" docs/prd/001-m.md "[CA-01, CA-02, CA-03, CA-04, CA-05]" "[]"
for spec in "MAX_REVIEW_ITERATIONS --max-iterations 7" "MAX_CRITERIA_PER_ISSUE --max-criteres 4" "REVIEW_MODE --mode-revue single" "CLEANUP_AFTER_MERGE --nettoyage-apres-fusion yes" "AUTO_CLOSE_NEED --besoin-fait-auto yes" "AUTO_START --demarrage-auto yes"; do
  read -r t20_cle t20_option t20_attendu <<< "$spec"; t20_regler conf "$t20_cle" "$t20_attendu"
  verifier_exact "ca03_$t20_cle=$t20_attendu dans .factory.conf : $t20_option rend $t20_attendu (sortie d'erreur vide)" 0 "$t20_attendu" scripts/config-factory.sh "$t20_option"
done
t20_regler conf MAX_CRITERIA_PER_ISSUE 4
verifier_exact "ca03_MAX_CRITERIA_PER_ISSUE=4 : couverture-prd.sh avertit pour une issue de 5 critères" 0 "ATTENTION  001-01 : 5 critères, limite 4 (découper, ou justifier par criteres_justification: dans l'en-tête)
OK  docs/prd/001-m.md : 5 critère(s), chacun couvert par une seule issue" scripts/couverture-prd.sh docs/prd/001-m.md
t20_regler conf MAX_CRITERIA_PER_ISSUE 5
verifier_exact "ca03_MAX_CRITERIA_PER_ISSUE=5 : 5 critères ne dépassent pas la limite, aucun avertissement" 0 "OK  docs/prd/001-m.md : 5 critère(s), chacun couvert par une seule issue" scripts/couverture-prd.sh docs/prd/001-m.md

# CA-06 : chaque clé renommée sous son seul ancien nom, dans chaque source, donne la même sortie standard et le même code que sous le nouveau nom, et une ligne d'avertissement
t20_ca06() { # t20_ca06 <ancien> <nouveau> <conf|local|env|variable> : comparaison de la liste, sortie d'erreur exacte
  local ancien="$1" nouveau="$2" source="$3" valeur etiquette code_ref
  valeur="$(t20_valeur "$nouveau")"
  case "$source" in
    conf) etiquette=".factory.conf" ;; local) etiquette=".factory.local.conf" ;; env) etiquette="variable FACTORY_$ancien" ;;
    variable) etiquette="variable DOSSIER_TESTS" ;;
  esac
  t20_regler "$source" "$nouveau" "$valeur"; t20_lancer "${t20_env[@]}" scripts/config-factory.sh; code_ref="$t20_code"; cp "$p/t20-out" "$p/t20-ref"
  t20_regler "$source" "$ancien" "$valeur"; t20_lancer "${t20_env[@]}" scripts/config-factory.sh
  [ "$t20_code" -eq "$code_ref" ] && cmp -s "$p/t20-out" "$p/t20-ref" || return 1
  [ "$(cat "$p/t20-err")" = "AVERTISSEMENT : clé $ancien obsolète ($etiquette) : renommez-la $nouveau (scripts/migrer-config.sh)" ]
}
t20_paires="$(t20_renommees)"
while read -r ancien nouveau; do
  for source in conf local env; do
    verifier "ca06_$ancien seul sous l'ancien nom ($source) : même liste que $nouveau, un avertissement avec la bonne source" 0 "" t20_ca06 "$ancien" "$nouveau" "$source"
  done
done <<< "$t20_paires"
verifier "ca06_DOSSIER_TESTS en variable sans préfixe : même liste que TESTS_DIR, avertissement « variable DOSSIER_TESTS »" 0 "" t20_ca06 DOSSIER_TESTS TESTS_DIR variable
rm -f .factory.conf .factory.local.conf

# CA-07
t20_max() { # t20_max : --max-iterations avec la configuration posée ; sortie standard puis sortie d'erreur dans t20_resultat
  t20_lancer "${t20_env[@]}" scripts/config-factory.sh --max-iterations || return 1
  t20_resultat="$(cat "$p/t20-out")|$(cat "$p/t20-err")"
}
t20_env=(env); rm -f .factory.conf .factory.local.conf
printf 'MAX_REVIEW_ITERATIONS=3\n' > .factory.conf; printf 'MAX_ITERATIONS_REVUE=7\n' > .factory.local.conf; t20_max
verifier_exact "ca07_nouveau nom dans .factory.conf, ancien dans .factory.local.conf : le niveau le plus prioritaire l'emporte (7) avec un avertissement" 0 "7|AVERTISSEMENT : clé MAX_ITERATIONS_REVUE obsolète (.factory.local.conf) : renommez-la MAX_REVIEW_ITERATIONS (scripts/migrer-config.sh)" printf '%s' "$t20_resultat"
rm -f .factory.local.conf; printf 'MAX_REVIEW_ITERATIONS=3\n' > .factory.conf; t20_env=(env FACTORY_MAX_ITERATIONS_REVUE=9); t20_max
verifier_exact "ca07_FACTORY_MAX_ITERATIONS_REVUE (ancien nom, FACTORY_MAX_REVIEW_ITERATIONS absente) l'emporte sur .factory.conf (9)" 0 "9|AVERTISSEMENT : clé MAX_ITERATIONS_REVUE obsolète (variable FACTORY_MAX_ITERATIONS_REVUE) : renommez-la MAX_REVIEW_ITERATIONS (scripts/migrer-config.sh)" printf '%s' "$t20_resultat"
t20_env=(env); printf 'MAX_ITERATIONS_REVUE=7\nMAX_REVIEW_ITERATIONS=5\n' > .factory.conf; t20_max
verifier_exact "ca07_les deux noms dans le même fichier : le nouveau est pris (5), ligne « ignorée »" 0 "5|AVERTISSEMENT : clé MAX_ITERATIONS_REVUE ignorée (.factory.conf) : MAX_REVIEW_ITERATIONS y est aussi définie, supprimez MAX_ITERATIONS_REVUE" printf '%s' "$t20_resultat"
printf 'MAX_ITERATIONS_REVUE=7\n' > .factory.conf; printf 'MAX_REVIEW_ITERATIONS=5\n' > .factory.local.conf; t20_max
verifier_exact "ca07_nouveau nom dans .factory.local.conf, ancien dans .factory.conf : 5 sans aucun avertissement" 0 "5|" printf '%s' "$t20_resultat"
rm -f .factory.local.conf; t20_env=(env FACTORY_MAX_REVIEW_ITERATIONS=6 FACTORY_MAX_ITERATIONS_REVUE=9); t20_max
verifier_exact "ca07_les deux variables FACTORY_* : le nouveau nom est pris (6), ligne « ignorée »" 0 "6|AVERTISSEMENT : clé MAX_ITERATIONS_REVUE ignorée (variable FACTORY_MAX_ITERATIONS_REVUE) : MAX_REVIEW_ITERATIONS y est aussi définie, supprimez MAX_ITERATIONS_REVUE" printf '%s' "$t20_resultat"
rm -f .factory.conf

# CA-09 : refus sous l'ancien nom, au nouveau nom, sans recopier la valeur
t20_refus() { # t20_refus <ancien> <valeur> <option> <message attendu> : 64, rien sur la sortie standard, la dernière ligne d'erreur est exactement le message (donc sans la valeur)
  garde_ecriture t20_refus || return $?
  printf '%s=%s\n' "$1" "$2" > .factory.conf; t20_lancer scripts/config-factory.sh "$3" || return 1
  [ "$t20_code" -eq 64 ] && [ ! -s "$p/t20-out" ] && [ "$(tail -n 1 "$p/t20-err")" = "$4" ]
}
verifier "ca09_MAX_ITERATIONS_REVUE=0 (ancien nom) : 64, message au nouveau nom et FACTORY_MAX_REVIEW_ITERATIONS" 0 "" t20_refus MAX_ITERATIONS_REVUE 0 --max-iterations "MAX_REVIEW_ITERATIONS invalide : entier >= 1 attendu (voir .factory.conf, .factory.local.conf, FACTORY_MAX_REVIEW_ITERATIONS)."
verifier "ca09_MODE_REVUE=Unique (ancien nom) : 64, message au nouveau nom, valeur non recopiée" 0 "" t20_refus MODE_REVUE Unique --mode-revue "REVIEW_MODE invalide : single ou parallel attendu (voir .factory.conf, .factory.local.conf, FACTORY_REVIEW_MODE)."
verifier "ca09_DEMARRAGE_AUTO=peut-être (ancien nom) : 64, message au nouveau nom, valeur non recopiée" 0 "" t20_refus DEMARRAGE_AUTO "peut-être" --demarrage-auto "AUTO_START invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_AUTO_START)."
rm -f .factory.conf

# CS-01 : valeurs hostiles sous l'ancien et le nouveau nom, en fichier et en variable : jamais exécutées, refus des valeurs numériques et de fonctions, affichage tel quel
t20_hostile() { # t20_hostile <conf|env> <ancien|nouveau> : rien exécuté, refus (64), affichage de la liste
  garde_ecriture t20_hostile || return $?
  local source="$1" noms="$2" k_iter k_cmd k_fn
  if [ "$noms" = ancien ]; then k_iter=MAX_ITERATIONS_REVUE; k_cmd=NOTIFICATION_COMMANDE; k_fn=TESTS_BASH_FONCTIONS; else k_iter=MAX_REVIEW_ITERATIONS; k_cmd=NOTIFICATION_COMMAND; k_fn=BASH_TEST_FUNCTIONS; fi
  rm -f .factory.conf .factory.local.conf pwned pwned2 pwned3; t20_env=(env)
  if [ "$source" = conf ]; then
    printf '%s=$(touch pwned)\n%s=sh -c '"'"'touch pwned2'"'"'\n%s=a;touch pwned3\n' "$k_iter" "$k_cmd" "$k_fn" > .factory.conf
  else
    t20_env=(env "FACTORY_$k_iter"='$(touch pwned)' "FACTORY_$k_cmd=sh -c 'touch pwned2'" "FACTORY_$k_fn=a;touch pwned3")
  fi
  t20_lancer "${t20_env[@]}" scripts/config-factory.sh || return 1
  [ "$t20_code" -eq 0 ] && grep -qxF "NOTIFICATION_COMMAND=sh -c 'touch pwned2'" "$p/t20-out" && grep -qxF 'BASH_TEST_FUNCTIONS=a;touch pwned3' "$p/t20-out" || return 1
  t20_lancer "${t20_env[@]}" scripts/config-factory.sh --max-iterations || return 1
  [ "$t20_code" -eq 64 ] && [ ! -s "$p/t20-out" ] || return 1
  t20_lancer "${t20_env[@]}" scripts/criteres-sans-test.sh 001-01 || return 1
  [ "$t20_code" -eq 64 ] && grep -qxF 'BASH_TEST_FUNCTIONS invalide : 1 à 20 noms séparés par des espaces, chacun de 64 caractères au plus parmi A-Z a-z 0-9 _ et ne commençant pas par un chiffre (voir .factory.conf, .factory.local.conf, FACTORY_BASH_TEST_FUNCTIONS).' "$p/t20-err" || return 1
  [ ! -e pwned ] && [ ! -e pwned2 ] && [ ! -e pwned3 ]
}
for source in conf env; do for noms in ancien nouveau; do
  verifier "cs01_valeurs hostiles ($source, $noms nom) : rien exécuté, valeurs numériques et de fonctions refusées, liste affichée telle quelle" 0 "" t20_hostile "$source" "$noms"
done; done
rm -f .factory.conf

# CS-02 : aucune valeur de notification ni de mode de revue sur la sortie d'erreur (la partie migration de CS-02 est vérifiée avec migrer-config.sh, issue 020-03)
mkdir -p "$p/bin-double"; printf '#!/bin/sh\ncat >/dev/null\n' > "$p/bin-double/envoi-factice-456"; chmod +x "$p/bin-double/envoi-factice-456"
t20_cs02() { # t20_cs02 : les trois valeurs factices sous les anciens noms n'apparaissent jamais sur la sortie d'erreur
  garde_ecriture t20_cs02 || return $?
  local v
  printf 'NOTIFICATION_DESTINATAIRE=jeton-factice-123@example.com\nNOTIFICATION_COMMANDE=envoi-factice-456\nMODE_REVUE=valeur-factice-789\n' > .factory.conf
  t20_lancer scripts/config-factory.sh --mode-revue || return 1
  [ "$t20_code" -eq 64 ] && [ -s "$p/t20-err" ] || return 1
  for v in jeton-factice-123 envoi-factice-456 valeur-factice-789; do ! grep -q "$v" "$p/t20-err" || return 1; done
  t20_lancer env "PATH=$p/bin-double:$PATH" scripts/notifier.sh --test || return 1
  [ "$t20_code" -eq 0 ] && [ -s "$p/t20-err" ] || return 1
  for v in jeton-factice-123 envoi-factice-456 valeur-factice-789; do ! grep -q "$v" "$p/t20-err" || return 1; done
  t20_lancer scripts/config-factory.sh || return 1
  for v in jeton-factice-123 envoi-factice-456 valeur-factice-789; do ! grep -q "$v" "$p/t20-err" || return 1; done
}
verifier "cs02_valeurs de notification et de mode de revue sous les anciens noms : absentes de la sortie d'erreur (config-factory.sh, notifier.sh)" 0 "" t20_cs02
rm -f .factory.conf

# CS-04 : reconnaissance exacte des noms
printf 'XMAX_ITERATIONS_REVUE=9\nMAX_ITERATIONS_REVUE_X=9\nmax_iterations_revue=9\nMAX_REVIEW_ITERATIONSX=9\nmax_review_iterations=9\n' > .factory.conf
verifier_exact "cs04_noms voisins (préfixe, suffixe, minuscules) dans .factory.conf : défaut 3, sans avertissement" 0 "3" scripts/config-factory.sh --max-iterations
printf 'XMAX_ITERATIONS_REVUE=9\nMAX_REVIEW_ITERATIONSX=9\n' > .factory.local.conf
verifier_exact "cs04_noms voisins dans .factory.local.conf : défaut 3, sans avertissement" 0 "3" scripts/config-factory.sh --max-iterations
verifier_exact "cs04_FACTORY_MAX_ITERATIONS_REVUEX et FACTORY_MAX_REVIEW_ITERATIONSX : défaut 3, sans avertissement" 0 "3" env FACTORY_MAX_ITERATIONS_REVUEX=9 FACTORY_MAX_REVIEW_ITERATIONSX=9 scripts/config-factory.sh --max-iterations
rm -f .factory.conf .factory.local.conf
fi

if section "PRD 020 / issue 020-02 : valeurs anglaises et leur transition, configuration du dépôt (CA-10, CS-05, CA-15)" \
  factory/scripts/config-factory.sh factory/scripts/lib-config.sh factory/scripts/tests scripts/config-factory.sh .factory.conf factory/templates/.factory.conf; then
p="$(nouveau_projet)"; cd "$p" || exit 1
# CA-10 : valeurs anglaises sans avertissement, anciennes valeurs traduites avec l'avertissement de RG-09, toute autre valeur refusée (64, jamais yes ni parallel par accident)
v20_message() { # v20_message <clé> <attendu : « yes ou no », « single ou parallel »...>
  printf '%s invalide : %s attendu (voir .factory.conf, .factory.local.conf, FACTORY_%s).' "$1" "$2" "$1"
}
v20_avert() { printf 'AVERTISSEMENT : valeur %s obsolète pour %s : écrivez %s' "$1" "$2" "$3"; }
for spec in CLEANUP_AFTER_MERGE:--nettoyage-apres-fusion AUTO_CLOSE_NEED:--besoin-fait-auto AUTO_START:--demarrage-auto; do
  cle="${spec%%:*}"; option="${spec#*:}"; rm -f .factory.conf .factory.local.conf
  verifier_exact "ca10_$cle sans réglage : no" 0 "no" scripts/config-factory.sh "$option"
  verifier_exact "ca10_$cle=yes : accepté, sans avertissement" 0 "yes" env "FACTORY_$cle=yes" scripts/config-factory.sh "$option"
  verifier_exact "ca10_$cle=no : accepté, sans avertissement" 0 "no" env "FACTORY_$cle=no" scripts/config-factory.sh "$option"
  verifier_exact "ca10_$cle=oui (ancienne valeur) : yes, avec l'avertissement de RG-09" 0 "$(v20_avert oui "$cle" yes)
yes" env "FACTORY_$cle=oui" scripts/config-factory.sh "$option"
  verifier_exact "ca10_$cle=non (ancienne valeur) : no, avec l'avertissement de RG-09" 0 "$(v20_avert non "$cle" no)
no" env "FACTORY_$cle=non" scripts/config-factory.sh "$option"
  printf '%s=oui\n' "$cle" > .factory.conf
  verifier_exact "ca10_$cle=oui dans .factory.conf : yes, un seul avertissement" 0 "$(v20_avert oui "$cle" yes)
yes" scripts/config-factory.sh "$option"
  rm -f .factory.conf
  for v in Yes YES No NO Oui 'oui ' 'yes ' ' no' $'yes\n' $'oui\n' 'yes no' '' true 1; do
    verifier_exact "ca10_$cle=« $(printf '%s' "$v" | tr '\n' '~') » : refusé (64), message au nouveau nom, jamais yes" 64 "$(v20_message "$cle" "yes ou no")" env "FACTORY_$cle=$v" scripts/config-factory.sh "$option"
  done
done
rm -f .factory.conf .factory.local.conf
verifier_exact "ca10_REVIEW_MODE sans réglage : parallel" 0 "parallel" scripts/config-factory.sh --mode-revue
verifier_exact "ca10_REVIEW_MODE=single : accepté, sans avertissement" 0 "single" env FACTORY_REVIEW_MODE=single scripts/config-factory.sh --mode-revue
verifier_exact "ca10_REVIEW_MODE=parallel : accepté, sans avertissement" 0 "parallel" env FACTORY_REVIEW_MODE=parallel scripts/config-factory.sh --mode-revue
verifier_exact "ca10_REVIEW_MODE=unique (ancienne valeur) : single, avec l'avertissement de RG-09" 0 "$(v20_avert unique REVIEW_MODE single)
single" env FACTORY_REVIEW_MODE=unique scripts/config-factory.sh --mode-revue
verifier_exact "ca10_REVIEW_MODE=parallele (ancienne valeur) : parallel, avec l'avertissement de RG-09" 0 "$(v20_avert parallele REVIEW_MODE parallel)
parallel" env FACTORY_REVIEW_MODE=parallele scripts/config-factory.sh --mode-revue
for v in Single PARALLEL Unique 'unique ' $'parallel\n' $'single\n' 'single parallel' '' auto; do
  verifier_exact "ca10_REVIEW_MODE=« $(printf '%s' "$v" | tr '\n' '~') » : refusé (64), message au nouveau nom" 64 "$(v20_message REVIEW_MODE "single ou parallel")" env "FACTORY_REVIEW_MODE=$v" scripts/config-factory.sh --mode-revue
done
verifier_exact "ca10_sans option : les valeurs par défaut sont no, no, no, parallel et light" 0 "REVIEW_MODE=parallel
CLEANUP_AFTER_MERGE=no
AUTO_CLOSE_NEED=no
AUTO_START=no
DASHBOARD_THEME=light" sh -c 'scripts/config-factory.sh | grep -E "^(REVIEW_MODE|CLEANUP_AFTER_MERGE|AUTO_CLOSE_NEED|AUTO_START|DASHBOARD_THEME)="'
printf 'REVIEW_MODE=unique\nCLEANUP_AFTER_MERGE=oui\n' > .factory.conf
verifier_exact "ca10_sans option : la liste affiche la valeur telle qu'elle est lue (RG-06), sans la valider ni avertir" 0 "REVIEW_MODE=unique
CLEANUP_AFTER_MERGE=oui" sh -c 'scripts/config-factory.sh | grep -E "^(REVIEW_MODE|CLEANUP_AFTER_MERGE)="'
rm -f .factory.conf

# CS-05 : au même niveau, le nouveau nom l'emporte ; une valeur vide plus prioritaire est refusée, jamais lue comme yes
printf 'BESOIN_FAIT_AUTO=oui\nAUTO_CLOSE_NEED=no\n' > .factory.conf
verifier_exact "cs05_BESOIN_FAIT_AUTO=oui et AUTO_CLOSE_NEED=no au même niveau : no, ligne « ignorée », jamais yes" 0 "AVERTISSEMENT : clé BESOIN_FAIT_AUTO ignorée (.factory.conf) : AUTO_CLOSE_NEED y est aussi définie, supprimez BESOIN_FAIT_AUTO
no" scripts/config-factory.sh --besoin-fait-auto
printf 'AUTO_CLOSE_NEED=\n' > .factory.local.conf; printf 'BESOIN_FAIT_AUTO=oui\n' > .factory.conf
verifier_exact "cs05_AUTO_CLOSE_NEED= (vide) dans .factory.local.conf, BESOIN_FAIT_AUTO=oui dans .factory.conf : 64, rien sur la sortie standard" 64 "$(v20_message AUTO_CLOSE_NEED "yes ou no")" scripts/config-factory.sh --besoin-fait-auto
rm -f .factory.conf .factory.local.conf

# CA-15 : .factory.conf de ce dépôt et son modèle n'emploient que les nouveaux noms et valeurs ; valeurs effectives = traductions de celles d'avant
v20_anciens="$(scripts/config-factory.sh --correspondance | awk '{print $1}' | tr '\n' ' ')"
v20_lignes_cle() { lire_depot "$depot" "$1" | grep -E '^[[:space:]]*[A-Z_]+[[:space:]]*='; } # v20_lignes_cle <fichier du dépôt> : les lignes de clé (hors commentaires et lignes vides)
v20_ancien_nom() { # v20_ancien_nom <fichier> : vrai si une ligne de clé porte un ancien nom
  local l k; while IFS= read -r l; do k="${l%%=*}"; k="${k//[[:space:]]/}"; case " $v20_anciens " in *" $k "*) return 0 ;; esac; done < <(v20_lignes_cle "$1"); return 1
}
v20_ancienne_valeur() { # v20_ancienne_valeur <fichier> : vrai si une clé à valeur fixe porte une ancienne valeur (oui, non, unique, parallele, clair, sombre, inconnu)
  v20_lignes_cle "$1" | grep -Eq '^[[:space:]]*(CLEANUP_AFTER_MERGE|AUTO_CLOSE_NEED|AUTO_START|REVIEW_MODE|DASHBOARD_THEME|END_ISSUE_ALLOWED_SKIPPED_TESTS)[[:space:]]*=[[:space:]]*(oui|non|unique|parallele|clair|sombre|inconnu)[[:space:]]*$'
}
for f in .factory.conf factory/templates/.factory.conf; do
  verifier "ca15_$f : aucune ligne de clé n'emploie un ancien nom" 1 "" v20_ancien_nom "$f"
  verifier "ca15_$f : aucune ligne de clé n'emploie une ancienne valeur" 1 "" v20_ancienne_valeur "$f"
done
v20_effectif() { # v20_effectif : config-factory.sh sur le .factory.conf du dépôt, sortie d'erreur vide
  garde_ecriture v20_effectif || return $?
  lire_depot "$depot" .factory.conf > .factory.conf
  scripts/config-factory.sh > "$p/v20-out" 2> "$p/v20-err" || return 1
  [ ! -s "$p/v20-err" ] && for l in MAX_REVIEW_ITERATIONS=3 CLEANUP_AFTER_MERGE=yes AUTO_CLOSE_NEED=yes AUTO_START=yes REVIEW_MODE=parallel TESTS_DIR=factory/scripts/tests AGENTS_SILENCE_MINUTES=5 AGENTS_REMOVAL_MINUTES=60 END_ISSUE_ALLOWED_SKIPPED_TESTS= NOTIFICATION_COMMAND= BASH_TEST_FUNCTIONS="verifier verdict_cas" MAX_CRITERIA_PER_ISSUE=10; do
    grep -qxF "$l" "$p/v20-out" || return 1
  done
}
verifier "ca15_.factory.conf de ce dépôt : valeurs effectives traduites (3, yes, parallel, factory/scripts/tests…), sortie d'erreur vide" 0 "" v20_effectif
rm -f .factory.conf
v20_modele() { # v20_modele : le modèle copié tel quel donne la configuration par défaut, sans avertissement
  garde_ecriture v20_modele || return $?
  lire_depot "$depot" factory/templates/.factory.conf > .factory.conf
  scripts/config-factory.sh > "$p/v20-out" 2> "$p/v20-err" || return 1
  [ ! -s "$p/v20-err" ] && grep -qxF REVIEW_MODE=parallel "$p/v20-out" && grep -qxF CLEANUP_AFTER_MERGE=no "$p/v20-out" && grep -qxF AUTO_START=no "$p/v20-out" && grep -qxF DASHBOARD_THEME=light "$p/v20-out"
}
verifier "ca15_modèle de .factory.conf copié : valeurs par défaut en anglais, sortie d'erreur vide" 0 "" v20_modele
rm -f .factory.conf
fi

if section "PRD 035 / issue 035-03 : CONTAINER_SUITE, réglages du conteneur et choix du moteur (CA-09 à CA-12, CA-32, CS-03)" \
  .factory.conf factory/templates/.factory.conf factory/scripts/config-factory.sh factory/scripts/lib-config.sh scripts/config-factory.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1

# CA-09
verifier_exact "ca09_sans la clé : --suite-conteneur affiche no, rien d'autre" 0 "no" scripts/config-factory.sh --suite-conteneur
printf 'CONTAINER_SUITE=yes\n' > .factory.conf
verifier_exact "ca09_CONTAINER_SUITE=yes dans .factory.conf : yes" 0 "yes" scripts/config-factory.sh --suite-conteneur
printf 'CONTAINER_SUITE=no\n' > .factory.conf
verifier_exact "ca09_CONTAINER_SUITE=no dans .factory.conf : no" 0 "no" scripts/config-factory.sh --suite-conteneur
rm -f .factory.conf
verifier_exact "ca09_le .factory.conf de ce dépôt contient CONTAINER_SUITE=yes, une seule affectation" 0 "CONTAINER_SUITE=yes" sh -c 'printf "%s\n" "$1" | grep -E "^[[:space:]]*CONTAINER_SUITE[[:space:]]*="' sh "$(lire_depot "$depot" .factory.conf)"
verifier_exact "ca09_le modèle factory/templates/.factory.conf contient CONTAINER_SUITE=no, une seule affectation" 0 "CONTAINER_SUITE=no" sh -c 'printf "%s\n" "$1" | grep -E "^[[:space:]]*CONTAINER_SUITE[[:space:]]*="' sh "$(lire_depot "$depot" factory/templates/.factory.conf)"
sc_commentaire() { # sc_commentaire : les lignes de commentaire contiguës juste au-dessus de CONTAINER_SUITE= dans le modèle
  lire_depot "$depot" factory/templates/.factory.conf | awk '/^#/ { b = b $0 "\n"; next } index($0, "CONTAINER_SUITE=") == 1 { printf "%s", b; exit } { b = "" }'
}
verifier "ca09_le commentaire du modèle dit ce que fait CONTAINER_SUITE, ses valeurs et son défaut" 0 "" grep_entier -xF "# Suite de tests dans un conteneur jetable (Docker ou Podman) : CONTAINER_SUITE=yes la demande, no la fait tourner sur la machine. Exactement yes ou no (minuscules), défaut no ; autre valeur, vide comprise : refus (code 64)." <<< "$(sc_commentaire)"

# CA-10 : priorité des sources, variable présente et vide, dernière ligne d'un fichier
sc_invalide="CONTAINER_SUITE invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE)."
sc_option() { # sc_option <option> <code attendu> <sortie standard attendue> <sortie d'erreur attendue> [VARIABLE=valeur...] : les deux sorties à l'égalité exacte
  local option="$1" code="$2" out="$3" err="$4" obtenu; shift 4
  env ${1+"$@"} scripts/config-factory.sh "$option" > "$p/sc-out" 2> "$p/sc-err"; obtenu=$?
  [ "$obtenu" -eq "$code" ] && [ "$(cat "$p/sc-out")" = "$out" ] && [ "$(cat "$p/sc-err")" = "$err" ] && return 0
  echo "code $obtenu ; sortie : $(head -c 200 "$p/sc-out") ; erreur : $(head -c 300 "$p/sc-err")"; return 1
}
printf 'CONTAINER_SUITE=yes\n' > .factory.conf; printf 'CONTAINER_SUITE=no\n' > .factory.local.conf
verifier "ca10_.factory.local.conf (no) l'emporte sur .factory.conf (yes)" 0 "" sc_option --suite-conteneur 0 no ""
verifier "ca10_FACTORY_CONTAINER_SUITE=yes l'emporte sur les deux fichiers" 0 "" sc_option --suite-conteneur 0 yes "" FACTORY_CONTAINER_SUITE=yes
verifier "ca10_FACTORY_CONTAINER_SUITE présente et vide l'emporte et donne le code 64" 0 "" sc_option --suite-conteneur 64 "" "$sc_invalide" FACTORY_CONTAINER_SUITE=
rm -f .factory.local.conf; printf 'CONTAINER_SUITE=no\nCONTAINER_SUITE=yes\n' > .factory.conf
verifier "ca10_deux lignes de la clé : la dernière l'emporte (no puis yes)" 0 "" sc_option --suite-conteneur 0 yes ""
printf 'CONTAINER_SUITE=yes\nCONTAINER_SUITE=no\n' > .factory.local.conf
verifier "ca10_deux lignes de la clé : la dernière l'emporte (yes puis no, .factory.local.conf)" 0 "" sc_option --suite-conteneur 0 no ""
rm -f .factory.conf .factory.local.conf
for v in YES Yes oui non 1 true 'yes ' ' yes' 'yes no' $'yes\n'; do
  verifier "ca10_FACTORY_CONTAINER_SUITE=« $(printf '%s' "$v" | tr '\n' '~') » : 64, message sans la valeur, jamais lue comme yes ni no" 0 "" sc_option --suite-conteneur 64 "" "$sc_invalide" "FACTORY_CONTAINER_SUITE=$v"
done

# CA-11 : la liste sans option, et les deux options suivies d'un argument
sc_liste() { scripts/config-factory.sh | grep '^CONTAINER_SUITE'; }
verifier_exact "ca11_liste sans option, sans clé : les huit clés à leurs défauts (no, 4, 3g, 60, auto, 2, no, 2)" 0 "CONTAINER_SUITE=no
CONTAINER_SUITE_CPUS=4
CONTAINER_SUITE_MEMORY=3g
CONTAINER_SUITE_TIMEOUT=60
CONTAINER_SUITE_ENGINE=auto
CONTAINER_SUITE_MAX=2
CONTAINER_SUITE_SPLIT=no
CONTAINER_SUITE_PARTS=2" sc_liste
printf 'CONTAINER_SUITE=yes\nCONTAINER_SUITE_CPUS=2\nCONTAINER_SUITE_MEMORY=1g\n' > .factory.conf; printf 'CONTAINER_SUITE_TIMEOUT=30\n' > .factory.local.conf
verifier_exact "ca11_liste sans option : les cinq clés avec leurs valeurs lues (fichiers et variable)" 0 "CONTAINER_SUITE=yes
CONTAINER_SUITE_CPUS=2
CONTAINER_SUITE_MEMORY=1g
CONTAINER_SUITE_TIMEOUT=30
CONTAINER_SUITE_ENGINE=podman
CONTAINER_SUITE_MAX=2
CONTAINER_SUITE_SPLIT=no
CONTAINER_SUITE_PARTS=2" env FACTORY_CONTAINER_SUITE_ENGINE=podman sh -c 'scripts/config-factory.sh | grep "^CONTAINER_SUITE"'
rm -f .factory.conf .factory.local.conf
for option in --suite-conteneur --moteur-conteneur; do
  verifier "ca11_$option suivie d'un argument : usage, code 64" 64 "^Usage : .*--suite-conteneur" scripts/config-factory.sh "$option" x
  verifier "ca11_$option suivie d'un argument vide : usage, code 64" 64 "^Usage : .*--suite-conteneur" scripts/config-factory.sh "$option" ""
done

# CA-12 : bornes des quatre réglages (valeurs du PRD) ; refus à l'égalité exacte du message, donc sans la valeur
sc_message() { # sc_message <clé> : le message de refus attendu, recopié ici (source indépendante du code)
  local attendu
  case "$1" in
    CONTAINER_SUITE) attendu="yes ou no" ;;
    CONTAINER_SUITE_CPUS) attendu="entier entre 1 et 64" ;;
    CONTAINER_SUITE_MEMORY) attendu="1 à 4 chiffres sans zéro initial suivis de m ou g, de 512m à 256g," ;;
    CONTAINER_SUITE_TIMEOUT) attendu="entier entre 1 et 720" ;;
    CONTAINER_SUITE_ENGINE) attendu="auto, docker ou podman" ;;
  esac
  printf '%s invalide : %s attendu (voir .factory.conf, .factory.local.conf, FACTORY_%s).' "$1" "$attendu" "$1"
}
sc_cas() { # sc_cas <clé> <valeur> <accepte|refus> : la valeur vient de FACTORY_<clé>, lue par --suite-conteneur
  if [ "$3" = accepte ]; then sc_option --suite-conteneur 0 no "" "FACTORY_$1=$2"; else sc_option --suite-conteneur 64 "" "$(sc_message "$1")" "FACTORY_$1=$2"; fi
}
sc_serie() { # sc_serie <clé> <accepte|refus> <valeur...>
  local cle="$1" attendu="$2" v; shift 2
  for v in "$@"; do verifier "ca12_$cle=« $v » : $attendu" 0 "" sc_cas "$cle" "$v" "$attendu"; done
}
sc_serie CONTAINER_SUITE_CPUS accepte 1 4 64
sc_serie CONTAINER_SUITE_CPUS refus 0 65 04 4.5 -1 '4 ' ''
sc_serie CONTAINER_SUITE_MEMORY accepte 512m 3g 256g 1g 9999m
sc_serie CONTAINER_SUITE_MEMORY refus 511m 257g 0g 3G 3 03g '3 g' '' 10000m g 3k -3g 3gg
sc_serie CONTAINER_SUITE_TIMEOUT accepte 1 60 720
sc_serie CONTAINER_SUITE_TIMEOUT refus 0 721 1h ''
sc_serie CONTAINER_SUITE_ENGINE accepte auto docker podman
sc_serie CONTAINER_SUITE_ENGINE refus Docker rkt ''
printf 'CONTAINER_SUITE_MEMORY=511m\n' > .factory.conf
verifier "ca12_valeur refusée venue de .factory.conf : 64, même message" 0 "" sc_option --suite-conteneur 64 "" "$(sc_message CONTAINER_SUITE_MEMORY)"
printf 'CONTAINER_SUITE_MEMORY=3g\n' > .factory.local.conf
verifier "ca12_.factory.local.conf valide l'emporte sur la valeur refusée de .factory.conf" 0 "" sc_option --suite-conteneur 0 no ""
rm -f .factory.conf .factory.local.conf
verifier "ca12_clés absentes : les défauts sont acceptés (code 0)" 0 "" sc_option --suite-conteneur 0 no ""

# CA-32 : choix du moteur. PATH fermé : les seuls outils nécessaires (liens) et des faux moteurs, jamais un vrai docker ou podman de la machine.
sc_bin="$(mktemp -d "$racine_tmp/moteurs.XXXXXX")"; mkdir "$sc_bin/base" "$sc_bin/docker" "$sc_bin/podman" "$sc_bin/rkt"
for outil in bash dirname awk; do ln -s "$(command -v "$outil")" "$sc_bin/base/$outil"; done
for outil in docker podman rkt; do faux_moteur "$sc_bin/$outil/$outil"; done
export FAUX_JOURNAL="$sc_bin/appels"
sc_moteur() { # sc_moteur <attendu : docker|podman|aucun> <dossiers de faux moteurs, séparés par des espaces> [VARIABLE=valeur...] : sortie exacte, sortie d'erreur vide, code 0
  local attendu="$1" chemin="" d; for d in $2; do chemin="$chemin$sc_bin/$d:"; done; shift 2
  : > "$FAUX_JOURNAL"; sc_option --moteur-conteneur 0 "$attendu" "" "PATH=$chemin$sc_bin/base" ${1+"$@"}
}
sc_appels() { [ "$(tr '\n' '|' < "$FAUX_JOURNAL")" = "$1" ] || { echo "appels : $(tr '\n' '|' < "$FAUX_JOURNAL")"; return 1; }; } # sc_appels <appels attendus, « nom arguments| »>
verifier "ca32_seul un faux docker : docker" 0 "" sc_moteur docker docker
verifier "ca32_seul un faux podman : podman" 0 "" sc_moteur podman podman
verifier "ca32_les deux : docker" 0 "" sc_moteur docker "docker podman"
verifier "ca32_les deux, docker répond : seul « docker info » est appelé" 0 "" sc_appels "docker info|"
verifier "ca32_aucun moteur : aucun" 0 "" sc_moteur aucun ""
verifier "ca32_les deux, « docker info » échoue : podman" 0 "" sc_moteur podman "docker podman" FAUX_DOCKER_INFO=1
verifier "ca32_les deux, « docker info » échoue : docker puis podman essayés par « info »" 0 "" sc_appels "docker info|podman info|"
verifier "ca32_les deux en échec : aucun" 0 "" sc_moteur aucun "docker podman" FAUX_DOCKER_INFO=1 FAUX_PODMAN_INFO=1
verifier "ca32_CONTAINER_SUITE_ENGINE=auto explicite : comme absent" 0 "" sc_moteur docker "docker podman" FACTORY_CONTAINER_SUITE_ENGINE=auto
verifier "ca32_CONTAINER_SUITE_ENGINE=podman, les deux présents : podman" 0 "" sc_moteur podman "docker podman" FACTORY_CONTAINER_SUITE_ENGINE=podman
verifier "ca32_CONTAINER_SUITE_ENGINE=podman : docker n'est jamais appelé" 0 "" sc_appels "podman info|"
verifier "ca32_CONTAINER_SUITE_ENGINE=docker, seul podman présent : aucun" 0 "" sc_moteur aucun podman FACTORY_CONTAINER_SUITE_ENGINE=docker
verifier "ca32_CONTAINER_SUITE_ENGINE=docker, seul podman présent : podman n'est pas appelé" 0 "" sc_appels ""
printf 'CONTAINER_SUITE_ENGINE=podman\n' > .factory.conf
verifier "ca32_CONTAINER_SUITE_ENGINE=podman dans .factory.conf : podman" 0 "" sc_moteur podman "docker podman"
rm -f .factory.conf
verifier "ca32_une fonction shell exportée « docker » n'est pas un moteur du PATH : aucun" 0 "" sc_moteur aucun "" 'BASH_FUNC_docker%%=() { return 0; }'
chmod -x "$sc_bin/rkt/rkt"; cp "$sc_bin/rkt/rkt" "$sc_bin/rkt/docker"
verifier "ca32_un fichier « docker » non exécutable n'est pas un moteur : aucun" 0 "" sc_moteur aucun rkt
chmod +x "$sc_bin/rkt/rkt"; rm -f "$sc_bin/rkt/docker"
sc_hors_liste() { : > "$FAUX_JOURNAL"; sc_option --moteur-conteneur 64 "" "$(sc_message CONTAINER_SUITE_ENGINE)" "PATH=$sc_bin/rkt:$sc_bin/base" FACTORY_CONTAINER_SUITE_ENGINE=rkt && sc_appels ""; }
verifier "ca32_moteur hors liste blanche (rkt, pourtant sur le PATH) : 64, jamais appelé" 0 "" sc_hors_liste

# CS-03 : valeurs hostiles pour chacune des cinq clés, lues par les deux options ; fin-issue.sh et lancer-suite.sh : dans leurs fichiers de tests
sc_long="$(awk 'BEGIN { for (i = 0; i < 100000; i++) printf "a" }')"
sc_cs03() { # sc_cs03 <env|conf|local> <clé> <valeur> : 64 et le message exact par les deux options, rien sur la sortie standard, aucun appel au moteur, aucun fichier « marque »
  local option args=()
  rm -f .factory.conf .factory.local.conf marque; : > "$FAUX_JOURNAL"
  case "$1" in env) args=("FACTORY_$2=$3") ;; conf) printf '%s=%s\n' "$2" "$3" > .factory.conf ;; local) printf '%s=%s\n' "$2" "$3" > .factory.local.conf ;; esac
  for option in --suite-conteneur --moteur-conteneur; do
    sc_option "$option" 64 "" "$(sc_message "$2")" "PATH=$sc_bin/docker:$sc_bin/podman:$PATH" ${args[@]+"${args[@]}"} || return 1
  done
  [ ! -e marque ] && sc_appels ""
}
for cle in CONTAINER_SUITE CONTAINER_SUITE_CPUS CONTAINER_SUITE_MEMORY CONTAINER_SUITE_TIMEOUT CONTAINER_SUITE_ENGINE; do
  for v in 'yes;touch marque' '$(touch marque)' '`touch marque`' '*' '--help' 'YES' ' yes' $'yes\nno' '' "$sc_long"; do
    verifier "cs03_FACTORY_$cle=« $(printf '%s' "${v:0:20}" | tr '\n' '~') » : 64, message sans la valeur, rien exécuté, moteur non appelé" 0 "" sc_cs03 env "$cle" "$v"
  done
  # dans un fichier, une valeur tient sur une ligne et ses espaces de bord sont retirés par le lecteur (règle existante) : « deux lignes » et « espace initial » ne valent que pour la variable
  for v in 'yes;touch marque' '$(touch marque)' '`touch marque`' '*' '--help' 'YES' '' "$sc_long"; do
    for mode in conf local; do
      verifier "cs03_$cle=« ${v:0:20} » ($mode) : 64, message sans la valeur, rien exécuté, moteur non appelé" 0 "" sc_cs03 "$mode" "$cle" "$v"
    done
  done
done
printf 'CONTAINER_SUITE=$(touch marque)\nCONTAINER_SUITE_CPUS=`touch marque`\nCONTAINER_SUITE_ENGINE=yes;touch marque\n' > .factory.conf
verifier "cs03_liste sans option, valeurs hostiles : affichées telles que lues (code 0), rien exécuté" 0 "" sh -c 'scripts/config-factory.sh >/dev/null 2>&1 && [ ! -e marque ]'
rm -f .factory.conf marque

# Isolement de la suite : une variable FACTORY_CONTAINER_SUITE* du poste (par exemple « no » pour désactiver le conteneur) ne doit pas fausser les cas
sc_isolee() { # sc_isolee <clé> : les lignes « unset » de lib/entete.sh retirent FACTORY_<clé> de l'environnement
  env "FACTORY_$1=x" bash -c 'eval "$(grep "^unset FACTORY_" "$1")"; v="FACTORY_$2"; [ -z "${!v+x}" ]' sh "$ici/lib/entete.sh" "$1"
}
for cle in $(scripts/config-factory.sh | sed -n 's/^\(CONTAINER_SUITE[A-Z_]*\)=.*/\1/p'); do
  verifier "ca10_la suite retire FACTORY_$cle de l'environnement appelant" 0 "" sc_isolee "$cle"
done
fi

if section "PRD 041 / issue 041-01 : CONTAINER_SUITE_MAX, lecture, priorité et validation (CA-01 à CA-04, CS-01)" \
  factory/scripts/config-factory.sh factory/scripts/lib-config.sh scripts/config-factory.sh factory/scripts/tests/lib/entete.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
cm_bin="$(mktemp -d "$racine_tmp/moteurs.XXXXXX")"; faux_moteur "$cm_bin/docker"; faux_moteur "$cm_bin/podman"; export FAUX_JOURNAL="$cm_bin/appels"
cm_message="CONTAINER_SUITE_MAX invalide : entier de 1 à 3 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_MAX)."
cm_lire() { # cm_lire <option> [VARIABLE=valeur...] : code, sortie standard et sortie d'erreur dans cm-out et cm-err
  local option="$1"; shift
  env "PATH=$cm_bin:$PATH" ${1+"$@"} scripts/config-factory.sh ${option:+"$option"} > "$p/cm-out" 2> "$p/cm-err"; cm_code=$?
}
cm_valeur() { # cm_valeur <attendue> [VARIABLE=valeur...] : la ligne CONTAINER_SUITE_MAX de la liste
  local attendue="$1"; shift; cm_lire "" ${1+"$@"}
  [ "$cm_code" -eq 0 ] && [ "$(grep '^CONTAINER_SUITE_MAX=' "$p/cm-out")" = "CONTAINER_SUITE_MAX=$attendue" ] && return 0
  echo "code $cm_code ; $(grep '^CONTAINER_SUITE_MAX' "$p/cm-out") ; $(head -c 200 "$p/cm-err")"; return 1
}
cm_refus() { # cm_refus [VARIABLE=valeur...] : 64, message exact seul, rien sur la sortie standard, moteur non appelé, pas de « marque »
  local option
  for option in "" --suite-conteneur --moteur-conteneur; do
    : > "$FAUX_JOURNAL"; cm_lire "$option" ${1+"$@"}
    [ "$cm_code" -eq 64 ] && [ ! -s "$p/cm-out" ] && [ "$(cat "$p/cm-err")" = "$cm_message" ] && [ ! -s "$FAUX_JOURNAL" ] && [ ! -e marque ] && continue
    echo "option « $option » : code $cm_code ; $(head -c 200 "$p/cm-out") ; $(head -c 300 "$p/cm-err")"; return 1
  done
}
cm_long="$(awk 'BEGIN { for (i = 0; i < 100000; i++) printf "a" }')"

# CA-01
verifier "ca01_sans la clé : CONTAINER_SUITE_MAX=2
CONTAINER_SUITE_SPLIT=no
CONTAINER_SUITE_PARTS=2" 0 "" cm_valeur 2
for v in 1 2 3; do
  printf 'CONTAINER_SUITE_MAX=%s\n' "$v" > .factory.conf
  verifier "ca01_CONTAINER_SUITE_MAX=$v dans .factory.conf : $v" 0 "" cm_valeur "$v"
done
verifier_exact "ca01_les cinq autres clés CONTAINER_SUITE* s'affichent comme avant, la nouvelle en dernier" 0 "CONTAINER_SUITE=no
CONTAINER_SUITE_CPUS=4
CONTAINER_SUITE_MEMORY=3g
CONTAINER_SUITE_TIMEOUT=60
CONTAINER_SUITE_ENGINE=auto
CONTAINER_SUITE_MAX=3
CONTAINER_SUITE_SPLIT=no
CONTAINER_SUITE_PARTS=2" sh -c 'scripts/config-factory.sh | grep "^CONTAINER_SUITE"'
rm -f .factory.conf

# CA-02
printf 'CONTAINER_SUITE_MAX=3\n' > .factory.conf; printf 'CONTAINER_SUITE_MAX=1\n' > .factory.local.conf
verifier "ca02_.factory.local.conf (1) l'emporte sur .factory.conf (3)" 0 "" cm_valeur 1
verifier "ca02_FACTORY_CONTAINER_SUITE_MAX=2 l'emporte sur les deux fichiers" 0 "" cm_valeur 2 FACTORY_CONTAINER_SUITE_MAX=2
verifier "ca02_FACTORY_CONTAINER_SUITE_MAX présente et vide : 64, message sans valeur" 0 "" cm_refus FACTORY_CONTAINER_SUITE_MAX=
rm -f .factory.local.conf; printf 'CONTAINER_SUITE_MAX=1\nCONTAINER_SUITE_MAX=3\n' > .factory.conf
verifier "ca02_deux lignes de la clé : la dernière l'emporte (1 puis 3)" 0 "" cm_valeur 3
printf 'CONTAINER_SUITE_MAX=3\nCONTAINER_SUITE_MAX=1\n' > .factory.local.conf
verifier "ca02_deux lignes de la clé : la dernière l'emporte (3 puis 1, .factory.local.conf)" 0 "" cm_valeur 1
rm -f .factory.conf .factory.local.conf

# CA-03 et CS-01 : valeurs invalides et hostiles, par la variable, puis dans chaque fichier
for v in 0 4 02 2.5 -1 +2 '2 ' ' 2' deux '' $'2\n2' "$cm_long" '2;touch marque' '$(touch marque)' '`touch marque`' '*' --help '3 3'; do
  nom="$(printf '%s' "${v:0:20}" | tr '\n' '~')"
  verifier "ca03_cs01_FACTORY_CONTAINER_SUITE_MAX=« $nom » : 64, message sans la valeur, rien exécuté, moteur non appelé (les trois lectures)" 0 "" cm_refus "FACTORY_CONTAINER_SUITE_MAX=$v"
done
for v in 0 4 02 2.5 -1 +2 deux '' "$cm_long" '2;touch marque' '$(touch marque)' '`touch marque`' '*' --help '3 3'; do
  for mode in .factory.conf .factory.local.conf; do
    printf 'CONTAINER_SUITE_MAX=%s\n' "$v" > "$mode"
    verifier "ca03_cs01_« $(printf '%s' "${v:0:20}") » dans $mode : 64, message sans la valeur, moteur non appelé" 0 "" cm_refus
    rm -f "$mode"
  done
done
for v in 1 2 3; do verifier "ca03_FACTORY_CONTAINER_SUITE_MAX=$v : les trois lectures réussissent" 0 "" sh -c 'for o in "" --suite-conteneur --moteur-conteneur; do env FACTORY_CONTAINER_SUITE_MAX="$1" scripts/config-factory.sh $o >/dev/null || exit 1; done' sh "$v"; done

# Isolement de la suite : une variable FACTORY_CONTAINER_SUITE_MAX du poste ne doit pas fausser les cas
verifier "ca01_la suite retire FACTORY_CONTAINER_SUITE_MAX de l'environnement appelant" 0 "" env FACTORY_CONTAINER_SUITE_MAX=x bash -c 'eval "$(grep "^unset FACTORY_" "$1")"; [ -z "${FACTORY_CONTAINER_SUITE_MAX+x}" ]' sh "$ici/lib/entete.sh"
fi

if section "PRD 043 / issue 043-01 : CONTAINER_SUITE_SPLIT et CONTAINER_SUITE_PARTS, lecture, priorité et validation (CA-01, CA-02)" \
  factory/scripts/config-factory.sh factory/scripts/lib-config.sh scripts/config-factory.sh factory/scripts/tests/lib/entete.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
dp_bin="$(mktemp -d "$racine_tmp/moteurs.XXXXXX")"; faux_moteur "$dp_bin/docker"; faux_moteur "$dp_bin/podman"; export FAUX_JOURNAL="$dp_bin/appels"
dp_split="CONTAINER_SUITE_SPLIT invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_SPLIT)."
dp_parts="CONTAINER_SUITE_PARTS invalide : 2 ou 3 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_PARTS)."
dp_trop="CONTAINER_SUITE_PARTS invalide : au plus CONTAINER_SUITE_MAX (voir .factory.conf, .factory.local.conf)."
dp_lire() { # dp_lire <option> [VARIABLE=valeur...] : code, sortie standard et sortie d'erreur dans dp-out et dp-err
  local option="$1"; shift
  env "PATH=$dp_bin:$PATH" ${1+"$@"} scripts/config-factory.sh ${option:+"$option"} > "$p/dp-out" 2> "$p/dp-err"; dp_code=$?
}
dp_valeurs() { # dp_valeurs <activation attendue> <parties attendues> [VARIABLE=valeur...] : les deux lignes de la liste, rien sur la sortie d'erreur
  local split="$1" parts="$2"; shift 2; dp_lire "" ${1+"$@"}
  [ "$dp_code" -eq 0 ] && [ ! -s "$p/dp-err" ] && [ "$(grep -E '^CONTAINER_SUITE_(SPLIT|PARTS)=' "$p/dp-out")" = "CONTAINER_SUITE_SPLIT=$split
CONTAINER_SUITE_PARTS=$parts" ] && return 0
  echo "code $dp_code ; $(grep '^CONTAINER_SUITE' "$p/dp-out") ; $(head -c 300 "$p/dp-err")"; return 1
}
dp_refus() { # dp_refus <message attendu> [VARIABLE=valeur...] : par les trois lectures, 64, ce message seul, rien sur la sortie standard, moteur non appelé, pas de « marque »
  local message="$1" option; shift
  for option in "" --suite-conteneur --moteur-conteneur; do
    : > "$FAUX_JOURNAL"; dp_lire "$option" ${1+"$@"}
    [ "$dp_code" -eq 64 ] && [ ! -s "$p/dp-out" ] && [ "$(cat "$p/dp-err")" = "$message" ] && [ ! -s "$FAUX_JOURNAL" ] && [ ! -e marque ] && continue
    echo "option « $option » : code $dp_code ; $(head -c 200 "$p/dp-out") ; $(head -c 300 "$p/dp-err")"; return 1
  done
}
dp_accepte() { # dp_accepte [VARIABLE=valeur...] : les trois lectures réussissent
  local option
  for option in "" --suite-conteneur --moteur-conteneur; do
    dp_lire "$option" ${1+"$@"}
    [ "$dp_code" -eq 0 ] && [ ! -s "$p/dp-err" ] || { echo "option « $option » : code $dp_code ; $(head -c 300 "$p/dp-err")"; return 1; }
  done
}

# CA-01 : défauts, puis chaque source
verifier "ca01_043 les deux clés absentes : no et 2" 0 "" dp_valeurs no 2
printf 'CONTAINER_SUITE_SPLIT=yes\nCONTAINER_SUITE_PARTS=3\nCONTAINER_SUITE_MAX=3\n' > .factory.conf
verifier "ca01_043 .factory.conf : yes et 3" 0 "" dp_valeurs yes 3
printf 'CONTAINER_SUITE_SPLIT=no\nCONTAINER_SUITE_PARTS=2\n' > .factory.local.conf
verifier "ca01_043 .factory.local.conf l'emporte sur .factory.conf : no et 2" 0 "" dp_valeurs no 2
verifier "ca01_043 les variables FACTORY_ l'emportent sur les deux fichiers : yes et 3" 0 "" dp_valeurs yes 3 FACTORY_CONTAINER_SUITE_SPLIT=yes FACTORY_CONTAINER_SUITE_PARTS=3
verifier "ca01_043 FACTORY_CONTAINER_SUITE_SPLIT présente et vide : 64" 0 "" dp_refus "$dp_split" FACTORY_CONTAINER_SUITE_SPLIT=
verifier "ca01_043 FACTORY_CONTAINER_SUITE_PARTS présente et vide : 64" 0 "" dp_refus "$dp_parts" FACTORY_CONTAINER_SUITE_PARTS=
rm -f .factory.conf .factory.local.conf
printf 'CONTAINER_SUITE_SPLIT=yes\nCONTAINER_SUITE_SPLIT=no\nCONTAINER_SUITE_PARTS=3\nCONTAINER_SUITE_PARTS=2\n' > .factory.local.conf
verifier "ca01_043 deux lignes de chaque clé : la dernière l'emporte" 0 "" dp_valeurs no 2
rm -f .factory.local.conf
dp_isolee() { # dp_isolee <clé>
  env "FACTORY_$1=x" bash -c 'eval "$(grep "^unset FACTORY_" "$1")"; v="FACTORY_$2"; [ -z "${!v+x}" ]' sh "$ici/lib/entete.sh" "$1"
}
for cle in CONTAINER_SUITE_SPLIT CONTAINER_SUITE_PARTS; do
  verifier "ca01_043 la suite retire FACTORY_$cle de l'environnement appelant" 0 "" dp_isolee "$cle"
done

# CA-02, et la part « valeurs des deux clés » de CS-03 : valeurs invalides ou hostiles, par la variable puis dans chaque fichier, découpage coupé compris
dp_long="$(awk 'BEGIN { for (i = 0; i < 100000; i++) printf "a" }')"
dp_hostiles=('$(touch marque)' '`touch marque`' '*' ';touch marque' $'\033[31m' "$dp_long" --help)
for v in YES Yes oui non 1 '' 'yes ' ' yes' $'yes\n' $'yes\nno' "${dp_hostiles[@]}"; do
  nom="$(printf '%s' "${v:0:20}" | LC_ALL=C tr '\n\033' '~^')"
  verifier "ca02_cs03_FACTORY_CONTAINER_SUITE_SPLIT=« $nom » : 64, message exact, rien exécuté, moteur non appelé" 0 "" dp_refus "$dp_split" "FACTORY_CONTAINER_SUITE_SPLIT=$v"
done
for v in 0 1 4 02 2.5 -1 +2 '2 ' ' 2' 22 deux '' $'2\n' $'2\n3' "${dp_hostiles[@]}"; do
  nom="$(printf '%s' "${v:0:20}" | LC_ALL=C tr '\n\033' '~^')"
  verifier "ca02_cs03_FACTORY_CONTAINER_SUITE_PARTS=« $nom », découpage coupé : 64, message exact, rien exécuté, moteur non appelé" 0 "" dp_refus "$dp_parts" "FACTORY_CONTAINER_SUITE_PARTS=$v"
done
# dans un fichier, une valeur tient sur une ligne et ses espaces de bord sont retirés par le lecteur (règle existante)
for mode in .factory.conf .factory.local.conf; do
  for v in YES oui 1 '' "${dp_hostiles[@]}"; do
    printf 'CONTAINER_SUITE_SPLIT=%s\n' "$v" > "$mode"
    verifier "ca02_cs03_CONTAINER_SUITE_SPLIT=« $(printf '%s' "${v:0:20}" | LC_ALL=C tr '\033' '^') » dans $mode : 64, message exact" 0 "" dp_refus "$dp_split"
  done
  for v in 1 4 02 2.5 -1 '' "${dp_hostiles[@]}"; do
    printf 'CONTAINER_SUITE_PARTS=%s\n' "$v" > "$mode"
    verifier "ca02_cs03_CONTAINER_SUITE_PARTS=« $(printf '%s' "${v:0:20}" | LC_ALL=C tr '\033' '^') » dans $mode : 64, message exact" 0 "" dp_refus "$dp_parts"
  done
  rm -f "$mode"
done

# CA-02 (RG-11) : parties au plus égales au maximum, seulement quand le découpage est allumé
dp_reglage() { echo "FACTORY_CONTAINER_SUITE_SPLIT=$1 FACTORY_CONTAINER_SUITE_PARTS=$2 FACTORY_CONTAINER_SUITE_MAX=$3"; }
for cas in "yes 2 2" "yes 2 3" "yes 3 3" "no 3 2" "no 2 1" "no 3 1"; do
  set -- $cas
  verifier "ca02_découpage $1, $2 parties, maximum $3 : accepté" 0 "" dp_accepte $(dp_reglage "$1" "$2" "$3")
done
for cas in "2 1" "3 1" "3 2"; do
  set -- $cas
  verifier "ca02_découpage yes, $1 parties, maximum $2 : 64, message exact" 0 "" dp_refus "$dp_trop" $(dp_reglage yes "$1" "$2")
done
verifier "ca02_découpage yes, 3 parties, maximum absent (2 par défaut) : 64, message exact" 0 "" dp_refus "$dp_trop" FACTORY_CONTAINER_SUITE_SPLIT=yes FACTORY_CONTAINER_SUITE_PARTS=3
printf 'CONTAINER_SUITE_SPLIT=yes\nCONTAINER_SUITE_PARTS=3\nCONTAINER_SUITE_MAX=2\n' > .factory.conf
verifier "ca02_les trois clés dans .factory.conf (yes, 3, 2) : 64, message exact" 0 "" dp_refus "$dp_trop"
rm -f .factory.conf
fi

suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
