#!/usr/bin/env bash
# Tests de factory/scripts/config-factory.sh, clés de .factory.conf (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "config-factory.sh (configuration du projet : .factory.conf, .factory.local.conf, variables FACTORY_*)" \
  factory/scripts/config-factory.sh factory/scripts/lib-config.sh scripts/config-factory.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
invalide="MAX_ITERATIONS_REVUE invalide : entier >= 1 attendu (voir .factory.conf, .factory.local.conf, FACTORY_MAX_ITERATIONS_REVUE)."
verifier_exact "sans aucune configuration : 3 itérations par défaut" 0 "3" scripts/config-factory.sh --max-iterations
printf '# Commentaire\n\n  # commentaire indenté\nMAX_ITERATIONS_REVUE=7\nNOTIFICATION_COMMANDE=\n' > .factory.conf
verifier_exact ".factory.conf lu (commentaires et lignes vides ignorés)" 0 "7" scripts/config-factory.sh --max-iterations
printf 'MAX_ITERATIONS_REVUE=2\n' > .factory.local.conf
verifier_exact ".factory.local.conf l'emporte sur .factory.conf" 0 "2" scripts/config-factory.sh --max-iterations
verifier_exact "FACTORY_MAX_ITERATIONS_REVUE l'emporte sur les deux fichiers" 0 "9" env FACTORY_MAX_ITERATIONS_REVUE=9 scripts/config-factory.sh --max-iterations
verifier_exact "borne : 1 accepté" 0 "1" env FACTORY_MAX_ITERATIONS_REVUE=1 scripts/config-factory.sh --max-iterations
verifier_exact "borne : 0 refusé (code 64, message exact, sans recopier la valeur)" 64 "$invalide" env FACTORY_MAX_ITERATIONS_REVUE=0 scripts/config-factory.sh --max-iterations
verifier_exact "valeur non numérique (abc) refusée (64)" 64 "$invalide" env FACTORY_MAX_ITERATIONS_REVUE=abc scripts/config-factory.sh --max-iterations
printf 'MAX_ITERATIONS_REVUE=-3\n' > .factory.local.conf
verifier_exact "valeur négative dans un fichier refusée (64)" 64 "$invalide" scripts/config-factory.sh --max-iterations
printf 'MAX_ITERATIONS_REVUE=4\r\n' > .factory.local.conf
verifier_exact "fin de ligne CRLF tolérée" 0 "4" scripts/config-factory.sh --max-iterations
printf '  MAX_ITERATIONS_REVUE = 2  \n' > .factory.local.conf
verifier_exact "ligne indentée, espaces autour de « = » et en fin de valeur acceptés" 0 "2" scripts/config-factory.sh --max-iterations
printf 'MAX_ITERATIONS_REVUEX=3\nMAX_ITERATIONS_REVUE_BIS=3\n' > .factory.local.conf
verifier_exact "clé seulement préfixe d'une autre (MAX_ITERATIONS_REVUEX) : non reconnue" 0 "7" scripts/config-factory.sh --max-iterations
printf 'MAX_ITERATIONS_REVUE = 3; touch pwned5\n' > .factory.local.conf
verifier_exact "cs_config avec espaces autour de « = » : toujours jamais sourcé, valeur refusée" 64 "$invalide" scripts/config-factory.sh --max-iterations
[ ! -e pwned5 ] && ok "cs_config « CLÉ = valeur; commande » n'exécute rien" || ko "cs_config commande exécutée (espaces autour de =)"
printf 'MAX_ITERATIONS_REVUE=5; touch pwned1\n' > .factory.local.conf
verifier_exact "cs_config fichier jamais sourcé : « 5; touch pwned1 » refusée comme invalide" 64 "$invalide" scripts/config-factory.sh --max-iterations
printf 'MAX_ITERATIONS_REVUE=$(touch pwned2)\n' > .factory.local.conf
verifier_exact "cs_config fichier jamais sourcé : « \$(touch pwned2) » refusée comme invalide" 64 "$invalide" scripts/config-factory.sh --max-iterations
printf 'touch pwned3\nMAX_ITERATIONS_REVUE=`touch pwned4`\nSECRET_INCONNU=abc\n' > .factory.local.conf
scripts/config-factory.sh >/dev/null 2>&1; scripts/config-factory.sh --max-iterations >/dev/null 2>&1
[ ! -e pwned1 ] && [ ! -e pwned2 ] && [ ! -e pwned3 ] && [ ! -e pwned4 ] && ok "cs_config aucune commande des fichiers de configuration n'est exécutée" || ko "cs_config commande exécutée depuis la configuration" "$(ls pwned* 2>&1 | tr '\n' ' ')"
printf 'MAX_ITERATIONS_REVUE=6\nNOTIFICATION_DESTINATAIRE=moi@example.com\nSECRET_INCONNU=abc\n' > .factory.local.conf
verifier_exact "sans option : configuration effective, clés connues seulement (dans l'ordre)" 0 "AGENT_MODELE=sonnet
AGENT_EFFORT=medium
AGENT_MODELE_CONFORMITE=
AGENT_EFFORT_CONFORMITE=
AGENT_MODELE_QUALITE=
AGENT_EFFORT_QUALITE=
AGENT_MODELE_SECURITE=
AGENT_EFFORT_SECURITE=
MODE_REVUE=parallele
MAX_ITERATIONS_REVUE=6
MAX_CRITERES_ISSUE=10
NETTOYAGE_APRES_FUSION=non
BESOIN_FAIT_AUTO=non
DEMARRAGE_AUTO=non
NOTIFICATION_COMMANDE=
NOTIFICATION_DESTINATAIRE=moi@example.com
NOTIFICATION_EXPEDITEUR=
FIN_ISSUE_ARGUMENTS=
FIN_ISSUE_IGNORES_AUTORISES=
AGENTS_SILENCE_MINUTES=5
AGENTS_RETRAIT_MINUTES=60
DASHBOARD_THEME=clair
WIP_LIMIT_ISSUES_IN_PROGRESS=3
WIP_LIMIT_ISSUES_IN_REVIEW=3
WIP_LIMIT_NEEDS_IN_PROGRESS=3
MAX_AGE_ISSUES_IN_PROGRESS=2
MAX_AGE_ISSUES_IN_REVIEW=1
MAX_AGE_NEEDS_SPECIFIED=14
HISTORY_DAYS=90
HISTORY_COMMITS=1000
TESTS_BASH_FONCTIONS=verifier verdict_cas
DOSSIER_TESTS=
REUSE_SUITE_RESULT=yes
VERSION_FILE=" scripts/config-factory.sh
verifier "option inconnue = 64 et usage" 64 "^Usage" scripts/config-factory.sh --bidon
printf 'NOTIFICATION_DESTINATAIRE=commun@example.com\nNOTIFICATION_COMMANDE=sendmail -oi\n' >> .factory.conf; printf 'NOTIFICATION_DESTINATAIRE=\n' > .factory.local.conf
out="$(scripts/config-factory.sh)"; printf '%s\n' "$out" | grep_entier -x 'NOTIFICATION_DESTINATAIRE=' && ok "valeur vide dans .factory.local.conf : efface la valeur de .factory.conf (désactivation locale)" || ko "valeur vide locale prioritaire" "$(scripts/config-factory.sh | tr '\n' '|')"
out="$(env FACTORY_NOTIFICATION_COMMANDE= scripts/config-factory.sh)"; printf '%s\n' "$out" | grep_entier -x 'NOTIFICATION_COMMANDE=' && ok "variable FACTORY_* définie mais vide : efface la valeur des fichiers" || ko "variable vide prioritaire" "$(env FACTORY_NOTIFICATION_COMMANDE= scripts/config-factory.sh | tr '\n' '|')"
fi

if section "PRD 006 / issue 006-01 : MODE_REVUE, clés de modèle et d'effort des relecteurs, enveloppes (CA-01 à CA-04, CS-01, CS-02)" \
  factory/claude/roles.conf factory/prompts/code-reviewer- factory/scripts/config-factory.sh factory/scripts/lib-config.sh scripts/config-factory.sh; then
# mr_* : cas de config-factory.sh --mode-revue ; la configuration vient des fichiers du dépôt courant ou, pour mr_env_*, de FACTORY_MODE_REVUE.
mr_lancer() { scripts/config-factory.sh --mode-revue > "$p/mr-out" 2> "$p/mr-err"; mr_code=$?; }
mr_accepte() { # mr_accepte <valeur attendue> : code 0, valeur seule sur la sortie standard, rien sur la sortie d'erreur
  mr_lancer; [ "$mr_code" -eq 0 ] && [ "$(cat "$p/mr-out")" = "$1" ] && [ ! -s "$p/mr-err" ]
}
mr_refuse() { # mr_refuse <valeur> : code 64, rien sur la sortie standard, message sans la valeur (vide : pas de contrôle), aucun fichier « marque »
  mr_lancer
  [ "$mr_code" -eq 64 ] && [ ! -s "$p/mr-out" ] && [ ! -e marque ] && head -n 1 "$p/mr-err" | grep_entier '^MODE_REVUE invalide : ' || return 1
  case "$(cat "$p/mr-err")" in *"$1"*) [ -z "$1" ] ;; *) return 0 ;; esac
}
mr_env_accepte() { FACTORY_MODE_REVUE="$1" mr_accepte "$1"; }
mr_env_refuse() { FACTORY_MODE_REVUE="$1" mr_refuse "$1"; }
mr_fichier() { printf 'MODE_REVUE=%s\n' "$1" > "${2:-.factory.conf}"; }
p="$(nouveau_projet)"; cd "$p" || exit 1
verifier "ca01_sans MODE_REVUE : parallele, code 0" 0 "" mr_accepte parallele
mr_fichier unique
verifier "ca01_MODE_REVUE=unique dans .factory.conf : unique" 0 "" mr_accepte unique
mr_fichier parallele .factory.local.conf
verifier "ca01_.factory.local.conf l'emporte sur .factory.conf" 0 "" mr_accepte parallele
verifier "ca01_FACTORY_MODE_REVUE l'emporte sur les deux fichiers" 0 "" mr_env_accepte unique
rm -f .factory.local.conf; mr_fichier ''
verifier "ca01_MODE_REVUE vide dans .factory.conf : refusé (64)" 0 "" mr_refuse ''
verifier "ca01_FACTORY_MODE_REVUE vide (variable définie) : refusé (64)" 0 "" mr_env_refuse ''
for v in autre Parallele UNIQUE; do
  mr_fichier "$v"; verifier "ca01_MODE_REVUE=$v dans .factory.conf : refusé (64), message sans la valeur" 0 "" mr_refuse "$v"
  rm -f .factory.conf; mr_fichier "$v" .factory.local.conf
  verifier "ca01_MODE_REVUE=$v dans .factory.local.conf : refusé (64)" 0 "" mr_refuse "$v"
  rm -f .factory.local.conf
  verifier "ca01_FACTORY_MODE_REVUE=$v : refusé (64)" 0 "" mr_env_refuse "$v"
done

# CA-02
rm -f .factory.local.conf; mr_fichier unique; printf 'AGENT_MODELE_SECURITE=opus\nAGENT_EFFORT_SECURITE=high\nAGENT_MODELE_QUALITE=haiku\n' >> .factory.conf
ca02_liste() { scripts/config-factory.sh | grep -x -e 'MODE_REVUE=unique' -e 'AGENT_MODELE_CONFORMITE=' -e 'AGENT_EFFORT_CONFORMITE=' -e 'AGENT_MODELE_QUALITE=haiku' -e 'AGENT_EFFORT_QUALITE=' -e 'AGENT_MODELE_SECURITE=opus' -e 'AGENT_EFFORT_SECURITE=high' | wc -l | tr -d ' '; }
verifier "ca02_sans argument : MODE_REVUE=unique et les six clés avec leurs valeurs effectives (7 lignes)" 0 "^7$" ca02_liste
verifier "ca02_--mode-revue avec un argument de plus : usage (64)" 64 "^Usage" scripts/config-factory.sh --mode-revue x
verifier "ca02_--max-iterations suivi de --mode-revue : usage (64)" 64 "^Usage" scripts/config-factory.sh --max-iterations --mode-revue
verifier "ca02_--max-iterations inchangé (3 par défaut)" 0 "^3$" scripts/config-factory.sh --max-iterations
verifier "ca02_--max-criteres inchangé (10 par défaut)" 0 "^10$" scripts/config-factory.sh --max-criteres

# CS-01
rm -f .factory.conf
long="$(awk 'BEGIN { for (i = 0; i < 10000; i++) printf "a" }')"
for v in 'parallele; touch marque' '$(touch marque)' '`touch marque`' 'unique parallele' '../x' "$long" PARALLELE; do
  mr_fichier "$v"; verifier "cs01_.factory.conf « ${v:0:24} » : 64, rien exécuté, valeur absente du message" 0 "" mr_refuse "$v"
  rm -f .factory.conf; mr_fichier "$v" .factory.local.conf
  verifier "cs01_.factory.local.conf « ${v:0:24} » : 64, rien exécuté, valeur absente du message" 0 "" mr_refuse "$v"
  rm -f .factory.local.conf
  verifier "cs01_FACTORY_MODE_REVUE « ${v:0:24} » : 64, rien exécuté, valeur absente du message" 0 "" mr_env_refuse "$v"
done
verifier "cs01_FACTORY_MODE_REVUE « unique, saut de ligne, AGENT_MODELE=x » : 64, rien sur la sortie standard" 0 "" mr_env_refuse $'unique\nAGENT_MODELE=x'
verifier "cs01_FACTORY_MODE_REVUE « unique » suivi d'un saut de ligne final : 64" 0 "" mr_env_refuse $'unique\n'
verifier "cs01_FACTORY_MODE_REVUE « Unique » avec espace final : 64" 0 "" mr_env_refuse 'Unique '
printf '  MODE_REVUE = unique  \n' > .factory.conf
verifier "cs01_valeur valide avec espaces de bord dans .factory.conf : règle existante du lecteur (unique)" 0 "" mr_accepte unique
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
printf 'AGENT_MODELE=sonnet\nAGENT_EFFORT=medium\n' > .factory.conf
ca03_livres() { ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-conformite 'model: sonnet' && champ_agent code-reviewer-conformite 'effort: medium' && champ_agent code-reviewer-qualite 'model: sonnet' && champ_agent code-reviewer-qualite 'effort: medium' && champ_agent code-reviewer-securite 'model: opus' && champ_agent code-reviewer-securite 'effort: high' && { [ -z "${1:-}" ] || cmp -s .claude/agents/code-reviewer.md "$p/code-reviewer-avant.md"; }; }
verifier "ca03_prompts_et_roles_conf_livres_agent_modele_sonnet_agent_effort_medium_securite_opus_high_conformite_et_qualite_sonnet_medium_code_reviewer_inchange" 0 "" ca03_livres inchange
printf 'AGENT_MODELE=haiku\nAGENT_EFFORT=low\n' > .factory.conf
verifier "ca03_roles_conf_livre_l_emporte_sur_agent_modele_haiku_et_agent_effort_low_pour_les_relecteurs" 0 "" ca03_livres
rm -f .factory.conf
d="$(depot_sync s-relecteurs)"; cd "$d" || exit 1; trois_relecteurs
printf 'AGENT_MODELE=sonnet\nAGENT_EFFORT=medium\n' > .factory.conf
ca03_entetes() { ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-conformite 'model: sonnet' && champ_agent code-reviewer-conformite 'effort: medium' && champ_agent code-reviewer-qualite 'model: haiku' && champ_agent code-reviewer-qualite 'effort: low' && champ_agent code-reviewer-securite 'model: opus' && champ_agent code-reviewer-securite 'effort: high'; }
verifier "ca03_trois enveloppes avec le modèle et l'effort de l'entrée de rôle de chacun dans roles.conf (AGENT_MODELE=sonnet, AGENT_EFFORT=medium)" 0 "" ca03_entetes
verifier "ca03_l'enveloppe du code-reviewer est inchangée" 0 "" cmp .claude/agents/code-reviewer.md "$p/code-reviewer-avant.md"
printf 'AGENT_MODELE=sonnet\nAGENT_EFFORT=medium\nAGENT_MODELE_SECURITE=claude-opus-9\nAGENT_EFFORT_SECURITE=max\n' > .factory.conf
ca03_surcharge() { ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-securite 'model: claude-opus-9' && champ_agent code-reviewer-securite 'effort: max' && champ_agent code-reviewer-qualite 'model: haiku' && champ_agent code-reviewer-qualite 'effort: low' && champ_agent code-reviewer-conformite 'model: sonnet' && champ_agent developer 'model: sonnet' && cmp -s .claude/agents/code-reviewer.md "$p/code-reviewer-avant.md"; }
verifier "ca03_AGENT_MODELE_SECURITE et AGENT_EFFORT_SECURITE l'emportent sur l'entrée de rôle, les autres rôles gardent les leurs" 0 "" ca03_surcharge
printf 'AGENT_MODELE=sonnet\nAGENT_EFFORT=medium\nAGENT_MODELE_SECURITE=\nAGENT_EFFORT_SECURITE=\n' > .factory.conf
verifier "ca03_clés de surcharge vides : l'entrée de rôle s'applique" 0 "" ca03_entetes
printf 'AGENT_MODELE_QUALITE=a\n' > .factory.conf; printf 'AGENT_MODELE_QUALITE=b\n' > .factory.local.conf
ca03_niveaux() { FACTORY_AGENT_MODELE_QUALITE=c ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-qualite 'model: c' && ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-qualite 'model: b'; }
verifier "ca03_les trois niveaux habituels pour une clé de rôle (FACTORY_ > .factory.local.conf > .factory.conf)" 0 "" ca03_niveaux
rm -f .factory.local.conf; printf 'AGENT_MODELE=opus\nAGENT_EFFORT=max\n' > .factory.conf
ca03_generiques() { ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-qualite 'model: haiku' && champ_agent code-reviewer-qualite 'effort: low' && champ_agent code-reviewer-securite 'model: opus' && champ_agent code-reviewer-conformite 'model: sonnet' && champ_agent developer 'model: opus' && champ_agent developer 'effort: max'; }
verifier "ca03_AGENT_MODELE et AGENT_EFFORT seuls : l'entrée de rôle l'emporte toujours" 0 "" ca03_generiques
prompt_relecteur securite '' ''; printf 'AGENT_MODELE=claude-x\nAGENT_EFFORT=xhigh\n' > .factory.conf
ca03_entree_vide() { ./factory/sync-claude.sh >/dev/null 2>&1 && champ_agent code-reviewer-securite 'model: claude-x' && champ_agent code-reviewer-securite 'effort: xhigh' && champ_agent code-reviewer-qualite 'model: haiku'; }
verifier "ca03_entree de relecteur à modèle et effort vides, sans clé de surcharge : AGENT_MODELE et AGENT_EFFORT s'appliquent" 0 "" ca03_entree_vide
prompt_relecteur securite opus high

rm -f .factory.conf
ca04_sans_ecriture() { # trois enveloppes, aucune avec Write ni Edit, même si un prompt les déclare
  prompt_relecteur conformite sonnet medium 'Read, Write, Glob, Grep, Bash'; prompt_relecteur qualite haiku low 'Edit, Read, Glob, Grep'; prompt_relecteur securite opus high 'Read, Glob, Grep, Write, Edit, Bash'
  rm -rf .claude/agents; ./factory/sync-claude.sh >/dev/null 2>&1 || return 1
  champ_agent code-reviewer-conformite 'tools: Read, Glob, Grep, Bash' && champ_agent code-reviewer-qualite 'tools: Read, Glob, Grep' && champ_agent code-reviewer-securite 'tools: Read, Glob, Grep, Bash'
}
printf 'MODE_REVUE=unique\n' > .factory.conf
verifier "ca04_MODE_REVUE=unique : les trois enveloppes sont générées, aucune avec Write ni Edit" 0 "" ca04_sans_ecriture
printf 'MODE_REVUE=parallele\n' > .factory.conf
verifier "ca04_MODE_REVUE=parallele : les trois enveloppes sont générées, aucune avec Write ni Edit" 0 "" ca04_sans_ecriture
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
for cle in AGENT_MODELE_SECURITE AGENT_EFFORT_SECURITE; do
  for v in $'opus\ntools: Write' 'opus; x' OPUS '../opus' ultra "$long" '$(touch marque)'; do
    [ "$cle $v" != "AGENT_MODELE_SECURITE ultra" ] || continue # « ultra » est un nom de modèle valide ; hostile seulement pour l'effort
    verifier "cs02_$cle hostile « $(printf '%s' "${v:0:20}" | tr '\n' '|') » (environnement) : 64, aucune enveloppe, aucun champ injecté" 0 "" cs02_refus "$cle" "$v"
  done
  for v in 'opus; x' OPUS '../opus' ultra "$long" '$(touch marque)'; do
    [ "$cle $v" != "AGENT_MODELE_SECURITE ultra" ] || continue
    verifier "cs02_$cle hostile « ${v:0:20} » (.factory.conf) : 64, aucune enveloppe" 0 "" cs02_refus "$cle" "$v" fichier
  done
done
verifier "cs02_AGENT_MODELE_QUALITE hostile : 64 aussi (les six clés sont validées)" 0 "" cs02_refus AGENT_MODELE_QUALITE 'opus; x'
verifier "cs02_AGENT_EFFORT_CONFORMITE hostile : 64 aussi (les six clés sont validées)" 0 "" cs02_refus AGENT_EFFORT_CONFORMITE ultra
fi


if section "PRD 009 / issue 009-01 : NETTOYAGE_APRES_FUSION, BESOIN_FAIT_AUTO, DEMARRAGE_AUTO (CA-01 à CA-03, CS-01)" \
  factory/scripts/config-factory.sh factory/scripts/lib-config.sh scripts/config-factory.sh; then
# oo_* : cas de config-factory.sh --nettoyage-apres-fusion, --besoin-fait-auto, --demarrage-auto ; la configuration vient des fichiers du dépôt courant ou de FACTORY_<CLÉ>.
oo_message() { # message exact attendu pour une valeur invalide (littéraux, sans la valeur)
  case "$1" in
    NETTOYAGE_APRES_FUSION) echo "NETTOYAGE_APRES_FUSION invalide : oui ou non attendu (voir .factory.conf, .factory.local.conf, FACTORY_NETTOYAGE_APRES_FUSION)." ;;
    BESOIN_FAIT_AUTO) echo "BESOIN_FAIT_AUTO invalide : oui ou non attendu (voir .factory.conf, .factory.local.conf, FACTORY_BESOIN_FAIT_AUTO)." ;;
    DEMARRAGE_AUTO) echo "DEMARRAGE_AUTO invalide : oui ou non attendu (voir .factory.conf, .factory.local.conf, FACTORY_DEMARRAGE_AUTO)." ;;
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
    conf) printf 'MAX_CRITERES_ISSUE=4\n%s=%s\nAGENT_MODELE=haiku\n' "$cle" "$v" > .factory.conf ;;
    local) printf 'AGENT_EFFORT=low\n%s=%s\n' "$cle" "$v" > .factory.local.conf ;;
  esac
  if [ "$attendu" = refus ]; then oo_refuse "$cle" ${args[@]+"${args[@]}"} || return 1; else oo_accepte "$cle" "$attendu" ${args[@]+"${args[@]}"} || return 1; fi
  for autre in $oo_cles; do
    [ "$autre" = "$cle" ] || oo_accepte "$autre" non ${args[@]+"${args[@]}"} || return 1
  done
  env ${args[@]+"${args[@]}"} scripts/config-factory.sh --max-iterations 2>&1 | grep_entier -x 3 || return 1
  [ ! -e marque ]
}
p="$(nouveau_projet)"; cd "$p" || exit 1

# CA-01 : défaut non, trois niveaux, indépendance.
for cle in $oo_cles; do
  verifier "ca01_$cle : sans aucune configuration, non (code 0, sortie seule)" 0 "" oo_accepte "$cle" non
done
printf 'MAX_ITERATIONS_REVUE=7\nNOTIFICATION_DESTINATAIRE=moi@example.com\n' > .factory.conf
for cle in $oo_cles; do
  verifier "ca01_$cle : .factory.conf sans les trois clés, non" 0 "" oo_accepte "$cle" non
done
for cle in $oo_cles; do
  verifier "ca01_$cle=oui dans .factory.conf : oui, les deux autres restent à non" 0 "" oo_cas "$cle" conf oui oui
  verifier "ca01_$cle=non dans .factory.conf : non" 0 "" oo_cas "$cle" conf non non
  verifier "ca01_$cle=oui dans .factory.local.conf : oui, les deux autres restent à non" 0 "" oo_cas "$cle" local oui oui
  verifier "ca01_FACTORY_$cle=oui : oui, les deux autres restent à non" 0 "" oo_cas "$cle" env oui oui
done
for cle in $oo_cles; do
  printf 'DEMARRAGE_AUTO=non\n%s=oui\nBESOIN_FAIT_AUTO=non\nNETTOYAGE_APRES_FUSION=non\n' "$cle" > .factory.conf; printf '%s=non\n' "$cle" > .factory.local.conf
  verifier "ca01_$cle : .factory.local.conf (non) l'emporte sur .factory.conf (oui)" 0 "" oo_accepte "$cle" non
  verifier "ca01_$cle : FACTORY_$cle (oui) l'emporte sur les deux fichiers (non)" 0 "" oo_accepte "$cle" oui "FACTORY_$cle=oui"
  printf '%s=oui\n' "$cle" > .factory.local.conf; printf '%s=non\n' "$cle" > .factory.conf
  verifier "ca01_$cle : .factory.local.conf (oui) l'emporte sur .factory.conf (non)" 0 "" oo_accepte "$cle" oui
  verifier "ca01_$cle : FACTORY_$cle (non) l'emporte sur les deux fichiers (oui)" 0 "" oo_accepte "$cle" non "FACTORY_$cle=non"
  verifier "ca01_FACTORY_$cle vide (définie) l'emporte sur les fichiers et est refusée" 0 "" oo_refuse "$cle" "FACTORY_$cle="
done
rm -f .factory.conf .factory.local.conf

# CA-02 : valeurs invalides refusées (environnement, fichiers), valeur valide rognée dans un fichier.
for cle in $oo_cles; do
  for v in Oui OUI NON Non true 1 vrai 'oui non' 'oui ' ' non' ''; do
    verifier "ca02_FACTORY_$cle « $v » : 64, message sans la valeur, rien sur la sortie standard" 0 "" oo_cas "$cle" env "$v" refus
  done
  for v in Oui OUI NON true 1 vrai 'oui non' ''; do
    verifier "ca02_$cle « $v » dans .factory.conf : 64, message sans la valeur" 0 "" oo_cas "$cle" conf "$v" refus
    verifier "ca02_$cle « $v » dans .factory.local.conf : 64, message sans la valeur" 0 "" oo_cas "$cle" local "$v" refus
  done
  rm -f .factory.local.conf; printf '  %s = oui  \n' "$cle" > .factory.conf
  verifier "ca02_$cle valide avec espaces de bord dans .factory.conf : rognée, oui" 0 "" oo_accepte "$cle" oui
  printf '\t%s=non \r\n' "$cle" > .factory.conf
  verifier "ca02_$cle valide avec tabulation, espace final et CRLF dans .factory.conf : rognée, non" 0 "" oo_accepte "$cle" non
done
rm -f .factory.conf

rm -f .factory.local.conf
# CA-03 : liste sans option, usage, anciennes options.
ancienne_liste="AGENT_MODELE=sonnet
AGENT_EFFORT=medium
AGENT_MODELE_CONFORMITE=
AGENT_EFFORT_CONFORMITE=
AGENT_MODELE_QUALITE=
AGENT_EFFORT_QUALITE=
AGENT_MODELE_SECURITE=
AGENT_EFFORT_SECURITE=
MODE_REVUE=parallele
MAX_ITERATIONS_REVUE=3
MAX_CRITERES_ISSUE=10
NOTIFICATION_COMMANDE=
NOTIFICATION_DESTINATAIRE=
NOTIFICATION_EXPEDITEUR=
FIN_ISSUE_ARGUMENTS=
FIN_ISSUE_IGNORES_AUTORISES=
AGENTS_SILENCE_MINUTES=5
AGENTS_RETRAIT_MINUTES=60
DASHBOARD_THEME=clair
WIP_LIMIT_ISSUES_IN_PROGRESS=3
WIP_LIMIT_ISSUES_IN_REVIEW=3
WIP_LIMIT_NEEDS_IN_PROGRESS=3
MAX_AGE_ISSUES_IN_PROGRESS=2
MAX_AGE_ISSUES_IN_REVIEW=1
MAX_AGE_NEEDS_SPECIFIED=14
HISTORY_DAYS=90
HISTORY_COMMITS=1000
TESTS_BASH_FONCTIONS=verifier verdict_cas
DOSSIER_TESTS=
REUSE_SUITE_RESULT=yes
VERSION_FILE=" # REUSE_SUITE_RESULT : clé ajoutée par le PRD 013 (013-02), dernière de la liste
liste_sans_nouvelles() { scripts/config-factory.sh | grep -v -x -e 'NETTOYAGE_APRES_FUSION=.*' -e 'BESOIN_FAIT_AUTO=.*' -e 'DEMARRAGE_AUTO=.*'; }
verifier_exact "ca03_sans option, sans clé : les autres lignes sont celles d'avant, dans le même ordre" 0 "$ancienne_liste" liste_sans_nouvelles
verifier_exact "ca03_sans option, sans clé : NETTOYAGE_APRES_FUSION=non, BESOIN_FAIT_AUTO=non, DEMARRAGE_AUTO=non" 0 "BESOIN_FAIT_AUTO=non
DEMARRAGE_AUTO=non
NETTOYAGE_APRES_FUSION=non" nouvelles_lignes
printf 'DEMARRAGE_AUTO=oui\nMAX_ITERATIONS_REVUE=6\nBESOIN_FAIT_AUTO = non\n' > .factory.conf; printf 'NETTOYAGE_APRES_FUSION=oui\n' > .factory.local.conf
verifier_exact "ca03_sans option, trois niveaux : chaque clé a sa valeur effective" 0 "BESOIN_FAIT_AUTO=non
DEMARRAGE_AUTO=non
NETTOYAGE_APRES_FUSION=oui" env FACTORY_DEMARRAGE_AUTO=non sh -c 'scripts/config-factory.sh | grep -x -e "NETTOYAGE_APRES_FUSION=.*" -e "BESOIN_FAIT_AUTO=.*" -e "DEMARRAGE_AUTO=.*" | sort'
verifier_exact "ca03_sans option, valeur invalide : donnée telle que lue (comme les autres clés), code 0" 0 "BESOIN_FAIT_AUTO=Oui" env FACTORY_BESOIN_FAIT_AUTO=Oui sh -c 'scripts/config-factory.sh | grep -x "BESOIN_FAIT_AUTO=.*"'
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
verifier "ca03_--mode-revue inchangé (parallele par défaut)" 0 "^parallele$" scripts/config-factory.sh --mode-revue
verifier "ca03_l'usage cite les trois nouvelles options" 64 "nettoyage-apres-fusion.*besoin-fait-auto.*demarrage-auto" scripts/config-factory.sh --bidon

# CS-01 : valeurs hostiles, jamais évaluées ni recopiées, sans effet sur les autres clés.
long="$(awk 'BEGIN { for (i = 0; i < 10000; i++) printf "a" }')"
for cle in $oo_cles; do
  for v in 'oui; touch marque' '$(touch marque)' '`touch marque`' '../x' 'oui oui' 'OUI' 'Non ' "$long"; do
    for mode in conf local env; do
      verifier "cs01_$cle « ${v:0:22} » ($mode) : 64, aucun fichier marque, valeur absente du message, rien sur la sortie standard" 0 "" oo_cas "$cle" "$mode" "$v" refus
    done
  done
  for v in $'non\nMAX_ITERATIONS_REVUE=9' $'non\n' $'oui\n' $'oui\r'; do
    verifier "cs01_FACTORY_$cle avec saut de ligne ou retour chariot (« $(printf '%s' "${v:0:12}" | tr '\n\r' '||') ») : 64, MAX_ITERATIONS_REVUE inchangée" 0 "" oo_cas "$cle" env "$v" refus
  done
done
printf 'NETTOYAGE_APRES_FUSION=$(touch marque)\nBESOIN_FAIT_AUTO=oui; touch marque\nDEMARRAGE_AUTO=`touch marque`\n' > .factory.conf
verifier "cs01_sans option, trois valeurs hostiles : liste affichée telle que lue (code 0), rien exécuté" 0 "" sh -c 'scripts/config-factory.sh >/dev/null 2>&1; [ ! -e marque ]'
rm -f .factory.conf marque
fi

# CA-04, CS-03 : valeurs et commentaires livrés (lus dans HEAD : le .factory.conf de ce dépôt et le modèle copié dans les projets).
if section "PRD 009 / issue 009-01 : .factory.conf, modèle et défauts (CA-04, CS-03)" \
  .factory.conf docs/ factory/scripts/config-factory.sh factory/scripts/etat-issues.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh \
  factory/scripts/statuts.table factory/scripts/worktree-issue.sh factory/templates/.factory.conf scripts/config-factory.sh scripts/etat-issues.sh \
  scripts/worktree-issue.sh; then
oo_bloc() { # oo_bloc <chemin> <clé> : les lignes de commentaire contiguës juste au-dessus de la ligne « clé= » (rien si la clé est absente)
  lire_depot "$depot" "$1" | awk -v k="$2" '/^#/ { b = b $0 "\n"; next } index($0, k "=") == 1 { printf "%s", b; exit } { b = "" }'
}
oo_lignes_cle() { lire_depot "$depot" "$1" | grep -c "^$2[[:space:]]*="; } # nombre de lignes qui affectent la clé
oo_regle() { # phrase propre à chaque clé : la règle qu'elle active et ce que la session fait à oui
  case "$1" in
    NETTOYAGE_APRES_FUSION) echo "Règle 4 (nettoyage après fusion) : NETTOYAGE_APRES_FUSION=oui autorise la session à supprimer, sans demande, le worktree et la branche d'une issue fusionnée, après une fusion que vous avez demandée et vérifiée (scripts/worktree-issue.sh nettoyer)." ;;
    BESOIN_FAIT_AUTO) echo "Règle 3 (besoin clos) : BESOIN_FAIT_AUTO=oui autorise la session à clore, sans demande, un besoin dont toutes les issues sont terminées et fusionnées (sur une branche docs/…, jamais fusionnée sans votre demande)." ;;
    DEMARRAGE_AUTO) echo "Règle 5 (démarrage) : DEMARRAGE_AUTO=oui autorise la session à démarrer, sans demande, les issues démarrables (scripts/etat-issues.sh --prochaine), 2 ou 3 à la fois au plus." ;;
  esac
}
oo_commentaire_dit() { # oo_commentaire_dit <chemin> <clé> <phrase exacte> : le commentaire de la clé contient la phrase (texte fixe)
  oo_bloc "$1" "$2" | grep_entier -F -- "$3"
}
for f in .factory.conf factory/templates/.factory.conf; do
  for cle in $oo_cles; do
    verifier "ca04_$f : $cle a un commentaire juste au-dessus" 0 "" test -n "$(oo_bloc $f $cle)"
    verifier "ca04_$f : $cle est affectée une seule fois" 0 "" test "$(oo_lignes_cle $f $cle)" = 1
    verifier "ca04_$f : le commentaire de $cle dit la règle activée et ce que la session fait à oui" 0 "" oo_commentaire_dit $f $cle "$(oo_regle $cle)"
    verifier "ca04_$f : le commentaire de $cle dit que non est le défaut" 0 "" oo_commentaire_dit $f $cle "Défaut : non (la session propose l'action à l'utilisateur)."
    verifier "ca04_$f : le commentaire de $cle dit que la clé ne donne le droit ni de pousser ni de fusionner" 0 "" oo_commentaire_dit $f $cle "Cette clé ne donne le droit ni de pousser ni de fusionner : seul l'utilisateur pousse et fusionne."
  done
done
for cle in $oo_cles; do
  verifier "ca04_.factory.conf de ce dépôt : $cle=oui" 0 "" test "$(lire_depot "$depot" .factory.conf | grep -c "^$cle=oui\$")" = 1
  verifier "ca04_modèle de .factory.conf : $cle=non" 0 "" test "$(lire_depot "$depot" factory/templates/.factory.conf | grep -c "^$cle=non\$")" = 1
done
p="$(nouveau_projet)"; cd "$p" || exit 1
lire_depot "$depot" factory/templates/.factory.conf > .factory.conf
verifier "ca04_copie du modèle non modifiée : le fichier copié n'est pas vide" 0 "" test -s .factory.conf
for cle in $oo_cles; do
  verifier "ca04_copie du modèle : valeur effective de $cle = non" 0 "" oo_accepte "$cle" non
done
verifier_exact "ca04_copie du modèle : la liste donne trois non" 0 "BESOIN_FAIT_AUTO=non
DEMARRAGE_AUTO=non
NETTOYAGE_APRES_FUSION=non" nouvelles_lignes
verifier "ca04_copie du modèle : la liste complète est acceptée sans erreur (code 0)" 0 "" sh -c 'scripts/config-factory.sh >/dev/null 2>&1'
for cle in $oo_cles; do
  verifier "cs03_$cle : défaut non dans factory/scripts/lib-config.sh" 0 "" test "$(lire_depot "$depot" factory/scripts/lib-config.sh | grep -Ec "^${cle}_DEFAUT=non( |\$)")" = 1
  verifier "cs03_$cle : scripts/config-factory.sh lit ce défaut" 0 "" test "$(lire_depot "$depot" factory/scripts/config-factory.sh | grep -cF "$cle) echo \"\$${cle}_DEFAUT\" ;;")" = 1
  verifier "cs03_$cle : aucun défaut à oui dans les deux scripts" 0 "" test "$(for f in factory/scripts/lib-config.sh factory/scripts/config-factory.sh; do lire_depot "$depot" $f; done | grep -Ec "$cle(_DEFAUT)?[[:space:]]*=[[:space:]]*oui")" = 0
  verifier "cs03_$cle : oui n'est pas écrit dans le modèle (aucune affectation)" 0 "" test "$(lire_depot "$depot" factory/templates/.factory.conf | grep -v "^[[:space:]]*#" | grep -Ec "$cle[[:space:]]*=[[:space:]]*oui")" = 0
  verifier "cs03_$cle : oui est écrit dans le .factory.conf de ce dépôt" 0 "" test "$(lire_depot "$depot" .factory.conf | grep -Ec "^$cle=oui\$")" = 1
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
printf '# aucune des huit clés\nMAX_ITERATIONS_REVUE=4\n' > .factory.conf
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
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
