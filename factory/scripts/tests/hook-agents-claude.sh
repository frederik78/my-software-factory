#!/usr/bin/env bash
# Tests de factory/hook-agents-claude.sh, journal des agents propre à Claude Code (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh


if section "hook-agents-claude.sh (journal des agents, propre à Claude Code)" \
  factory/hook-agents-claude.sh; then
h="$(mktemp -d "$racine_tmp/h.XXXXXX")" || { ko "mktemp du dépôt du hook"; h=/inexistant; }
mkdir -p "$h/depot/factory" "$h/sessions/s1/subagents" && cp "$factory/hook-agents-claude.sh" "$h/depot/factory/" && git -C "$h/depot" init -q .
hook="$h/depot/factory/hook-agents-claude.sh"; journal_h="$h/depot/.git/factory-agents.log"; trans="$h/sessions/s1.jsonl"; sous="$h/sessions/s1/subagents"
json_debut() { # json_debut <agent_id (JSON brut)> <type (JSON brut)> [transcript] : entrée de SubagentStart
  printf '{"session_id":"s1","transcript_path":"%s","cwd":"/x","agent_id":"%s","agent_type":"%s","hook_event_name":"SubagentStart"}' "${3:-$trans}" "$1" "$2"
}
hook_muet() { # hook_muet <description> <entrée> <arguments...> : code 0 et aucune sortie
  local desc="$1" entree="$2" sortie code; shift 2
  sortie="$(printf '%s' "$entree" | "$@" 2>&1)"; code=$?
  [ "$code" -eq 0 ] && [ -z "$sortie" ] && ok "$desc" || ko "$desc" "code $code ; sortie : $sortie"
}
lignes_h() { [ -f "$journal_h" ] && wc -l < "$journal_h" | tr -d ' ' || echo 0; }
avant=$(date +%s)
hook_muet "hook debut : code 0, aucune sortie" "$(json_debut a1 developer)" "$hook" debut
apres=$(date +%s)
derniere="$(tail -n 1 "$journal_h" 2>/dev/null)"
printf '%s\n' "$derniere" | awk -F'\t' -v a="$avant" -v t="$apres" -v c="$sous/agent-a1.jsonl" 'NF == 5 && $1 == "debut" && $2 ~ /^[0-9]+$/ && $2 >= a && $2 <= t && $3 == "a1" && $4 == "developer" && $5 == c { ok = 1 } END { exit !ok }' && ok "hook debut : « debut, epoch, agent_id, rôle, journal de l'agent » séparés par des tabulations" || ko "format debut" "$derniere"
hook_muet "hook fin : code 0, aucune sortie" '{"session_id":"s1","agent_id":"a1","agent_type":"developer","last_assistant_message":"faux \"agent_id\":\"zz\"","agent_transcript_path":"/x"}' "$hook" fin
derniere="$(tail -n 1 "$journal_h" 2>/dev/null)"
printf '%s\n' "$derniere" | awk -F'\t' 'NF == 3 && $1 == "fin" && $2 ~ /^[0-9]+$/ && $3 == "a1" { ok = 1 } END { exit !ok }' && ok "hook fin : « fin, epoch, agent_id » ; un agent_id cité dans un message n'est pas pris" || ko "format fin" "$derniere"
n=$(lignes_h)
hook_muet "hook : JSON invalide, code 0 et muet" 'pas du json' "$hook" debut
hook_muet "hook : argument inconnu, code 0 et muet" "$(json_debut a9 developer)" "$hook" autre
hook_muet "hook : sans argument, code 0 et muet" "$(json_debut a9 developer)" "$hook"
hook_muet "cs_hook : agent_id avec tabulation, code 0 et muet" "$(json_debut 'a\tb' developer)" "$hook" debut
hook_muet "cs_hook : agent_id hors [A-Za-z0-9_-], code 0 et muet" "$(json_debut '../x$(touch pwn)' developer)" "$hook" debut
[ "$(lignes_h)" = "$n" ] && [ ! -e "$h/depot/pwn" ] && ok "cs_hook : entrée invalide ou agent_id hostile : rien n'est écrit" || ko "entrée invalide écrite" "$(tail -n 3 "$journal_h")"
hook_muet "cs_hook : rôle avec tabulation et retour à la ligne" "$(json_debut a7 'dev\teloper\nx')" "$hook" debut
tail -n 1 "$journal_h" | awk -F'\t' 'NF == 5 && $3 == "a7" && $4 == "dev eloper x" { ok = 1 } END { exit !ok }' && ok "cs_hook : tabulation et retour à la ligne du rôle remplacés par une espace" || ko "rôle assaini" "$(tail -n 1 "$journal_h")"
# Hors dépôt git, et journal non inscriptible : toujours muet, code 0.
mkdir -p "$h/hors/factory" && cp "$factory/hook-agents-claude.sh" "$h/hors/factory/"
GIT_CEILING_DIRECTORIES="$h" hook_muet "hook hors dépôt git : code 0 et muet" "$(json_debut a1 developer)" "$h/hors/factory/hook-agents-claude.sh" debut
if [ "$(id -u)" -eq 0 ]; then ok "journal non inscriptible : sauté sous root (les droits ne s'appliquent pas)"; else
  mkdir -p "$h/ro/factory" && cp "$factory/hook-agents-claude.sh" "$h/ro/factory/" && git -C "$h/ro" init -q . && chmod a-w "$h/ro/.git"
  hook_muet "hook : journal non inscriptible, code 0 et muet" "$(json_debut a1 developer)" "$h/ro/factory/hook-agents-claude.sh" debut
  chmod u+w "$h/ro/.git"
fi
# Description : meta.json apparaît APRÈS SubagentStart ; le hook l'attend en arrière-plan, détaché (PRD 040, CA-07 : on juge l'ordre des événements, aucune durée).
# Double du « sleep 1 » de ce sous-processus : il note son numéro (h_d/attentes), puis le tient jusqu'au feu vert du test (h_d/feu). Sans feu vert à la limite de sécurité
# (H_SECURITE sondages, 120 s au moins), il laisse la trace d'abandon h_d/abandon et ne retient plus personne.
h_d="$h/double"; h_dormir="$(command -v sleep)"; mkdir -p "$h_d/bin"
cat > "$h_d/bin/sleep" <<XEOF
#!/bin/sh
[ "\$1" = 1 ] || exec '$h_dormir' "\$@"
echo "\$PPID" >> '$h_d/attentes'
i=0
while [ ! -e '$h_d/feu' ] && [ ! -e '$h_d/abandon' ]; do
  [ "\$i" -lt "\${H_SECURITE:-2400}" ] || { : > '$h_d/abandon'; exit 0; }
  '$h_dormir' 0.05; i=\$((i + 1))
done
XEOF
chmod +x "$h_d/bin/sleep"
h_armer() { rm -f "$h_d/feu" "$h_d/abandon"; : > "$h_d/attentes"; }
h_liberer() { : > "$h_d/feu"; }
h_attentes() { sort -u "$h_d/attentes"; } # numéros des sous-processus qui ont attendu
h_en_attente() { [ "$(h_attentes | wc -l)" -ge "$1" ]; } # h_en_attente <n>
h_finis() { local q; for q in $(h_attentes); do processus_fini "$q" || return 1; done; }
h_sans_abandon() { [ ! -e "$h_d/abandon" ] || { echo "le hook a attendu la description au premier plan, ou le feu vert n'est jamais venu : le double a abandonné à la limite de sécurité"; return 1; }; }
h_appels() { # h_appels <hook> <agent...> : un appel « debut » par agent ; ils rendent la main sans rien écrire, avant tout feu vert, et chaque sous-processus attend
  local hk="$1" a sortie; shift
  h_armer
  sortie="$(for a in "$@"; do printf '%s' "$(json_debut "$a" developer)" | PATH="$h_d/bin:$PATH" "$hk" debut; done 2>&1)"
  h_sans_abandon || return 1
  [ -z "$sortie" ] || { h_liberer; echo "sortie des appels : $sortie"; return 1; }
  attendre_securite "préparation : $# sous-processus en attente de meta.json" h_en_attente $# || { h_liberer; return 1; }
}
h_rendre() { # h_rendre : feu vert, puis fin de tous les sous-processus (leurs lignes sont alors écrites)
  h_liberer
  attendre_securite "la fin des sous-processus du hook" h_finis && h_sans_abandon
}
h_description() { awk -F'\t' -v a="$1" '$1 == "description" && $3 == a { print $4 }' "$journal_h"; } # h_description <agent>
verifier "ca07_hook debut : quatre appels rendent la main sans rien écrire, avant que meta.json existe ; chacun l'attend en arrière-plan" 0 "" h_appels "$hook" a2 a3 a4 a5
printf '{"agentType":"developer","description":"Essai A \\"guillemets\\" \\\\ et\\ttab\\nligne"}' > "$sous/agent-a2.meta.json"
e_long="$(printf 'é%.0s' $(seq 1 130))"
printf '{"agentType":"developer","description":"a%s"}' "$e_long" > "$sous/agent-a3.meta.json"
printf '{"agentType":"developer","autre":"rien"}' > "$sous/agent-a5.meta.json"
verifier "ca07_hook : meta.json écrit après le retour des quatre appels, les sous-processus finissent sans abandon" 0 "" h_rendre
attendu_a2='Essai A "guillemets" \ et tab ligne'
h_a2() { D="$attendu_a2" awk -F'\t' '$1 == "description" && $3 == "a2" && NF == 4 && $2 ~ /^[0-9]+$/ && $4 == ENVIRON["D"] { t = 1 } END { exit !t }' "$journal_h" || { grep a2 "$journal_h"; return 1; }; }
verifier "ca07_hook : description de meta.json inscrite (guillemets et barre oblique décodés, sans tabulation ni retour à la ligne)" 0 "" h_a2
attendu_a3="a$(printf 'é%.0s' $(seq 1 119))"
verifier_exact "ca07_hook : description tronquée à 120 caractères, sans couper un caractère multioctet" 0 "$attendu_a3" h_description a3
h_sans_description() { ! grep -q "^description	[0-9]*	a4	" "$journal_h" && ! grep -q "^description	[0-9]*	a5	" "$journal_h" || { grep -E 'a4|a5' "$journal_h"; return 1; }; }
verifier "ca07_hook : sans meta.json, ou sans description, aucune ligne description" 0 "" h_sans_description
# CS-02 : un hook qui attend au premier plan (défaut posé dans une copie jetable) bloque jusqu'à la limite de sécurité, abrégée ici : le cas échoue, aucun processus ne reste.
sed 's|^) </dev/null >/dev/null 2>&1 &$|) </dev/null >/dev/null 2>\&1|' "$hook" > "$h/depot/factory/hook-bloquant.sh"; chmod +x "$h/depot/factory/hook-bloquant.sh"
h_bloque() {
  cmp -s "$hook" "$h/depot/factory/hook-bloquant.sh" && { echo "préparation : le défaut n'a pas été posé"; return 1; }
  local sortie; sortie="$(H_SECURITE=20 h_appels "$h/depot/factory/hook-bloquant.sh" b2 2>&1)" && { echo "le cas réussit malgré le hook bloquant"; return 1; }
  grep -q 'a abandonné à la limite de sécurité' <<<"$sortie" || { echo "message : $sortie"; return 1; }
  h_en_attente 1 && h_finis || { echo "processus restant, ou aucun attendu : $(h_attentes)"; return 1; }
}
verifier "cs02_hook bloquant au premier plan : le cas échoue à la limite de sécurité, avec son message, sans laisser de processus" 0 "" h_bloque
rm -f "$h/depot/factory/hook-bloquant.sh"
# Entrée volumineuse : un gros champ AVANT agent_id ne fait pas perdre l'écriture (borne de lecture : 1 Mio).
gros="$(head -c 70000 /dev/zero | tr '\0' 'x')"
printf '{"session_id":"s1","last_assistant_message":"%s","agent_id":"big1","agent_type":"developer","transcript_path":"%s"}' "$gros" "$trans" | "$hook" debut
grep -q "^debut	[0-9]*	big1	developer	" "$journal_h" && ok "hook : entrée de 70 Kio, gros champ avant agent_id : début inscrit" || ko "entrée volumineuse" "$(tail -n 2 "$journal_h" | cut -c1-80)"
# Clé répétée : la première occurrence gagne (pas celle d'un objet imbriqué plus loin).
h_cle_repetee() {
  h_appels "$hook" a6 || return 1
  printf '{"description":"vraie","tools":[{"description":"outil"}]}' > "$sous/agent-a6.meta.json"
  h_rendre && h_description a6
}
verifier_exact "hook : clé répétée dans meta.json, la première occurrence est prise" 0 "vraie" h_cle_repetee
# Rotation : au-delà de 2000 lignes, seules les 1000 dernières restent.
awk 'BEGIN { for (i = 1; i <= 2000; i++) print "fin\t1\tr" i }' > "$journal_h"
printf '%s' "$(json_debut a8 developer)" | "$hook" debut
[ "$(lignes_h)" = 2001 ] && ok "rotation : 2000 lignes, rien n'est retiré" || ko "rotation à 2000" "$(lignes_h)"
printf '%s' "$(json_debut a9 developer)" | "$hook" debut
[ "$(lignes_h)" = 1001 ] && [ "$(head -n 1 "$journal_h" | cut -f3)" = r1002 ] && [ "$(tail -n 1 "$journal_h" | cut -f3)" = a9 ] && [ -z "$(ls "$h/depot/.git" | grep 'factory-agents.log.')" ] && ok "rotation : au-delà de 2000 lignes, les 1000 dernières puis la nouvelle, sans temporaire" || ko "rotation" "$(lignes_h) lignes ; $(head -n 1 "$journal_h")"
# Journal commun à tous les worktrees, clone bare compris.
git -C "$h/depot" add -A && git -C "$h/depot" -c user.name=t -c user.email=t@t commit -qm hook
git -C "$h/depot" worktree add -q "$h/wt2" -b b2 >/dev/null 2>&1
printf '%s' "$(json_debut w2 developer)" | "$h/wt2/factory/hook-agents-claude.sh" debut
[ "$(tail -n 1 "$journal_h" | cut -f3)" = w2 ] && [ ! -e "$h/wt2/.git/factory-agents.log" ] && ok "worktree secondaire : même journal que le dépôt principal" || ko "journal du worktree secondaire" "$(tail -n 1 "$journal_h")"
git clone -q --bare "$h/depot" "$h/nu.git" && git -C "$h/nu.git" worktree add -q "$h/wt-nu" "$(git -C "$h/depot" symbolic-ref --short HEAD)" >/dev/null 2>&1
printf '%s' "$(json_debut b1 developer)" | "$h/wt-nu/factory/hook-agents-claude.sh" debut
[ "$(cut -f3 "$h/nu.git/factory-agents.log" 2>/dev/null)" = b1 ] && ok "clone bare : journal dans le dépôt bare commun" || ko "journal du clone bare" "$(ls "$h/nu.git")"
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
