#!/usr/bin/env bash
# Tests de documentation : factory/claude/roles.conf, outils, modèle et effort des rôles (sections qui ne testent aucun script, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

# ---------------------------------------------------------------------------------------------------------------------
# PRD 006, issue 006-08 : outils, modèle et effort des rôles hors des prompts, dans factory/claude/roles.conf (D-60, RG-31 à RG-37).
# Chaque cas travaille dans une copie jetable de la factory (rc8_depot) ; les vérifications de texte lisent le dépôt (lire_depot).
# ---------------------------------------------------------------------------------------------------------------------
if section "roles.conf : outils, modèle et effort des rôles hors des prompts (PRD 006, issue 006-08)" \
  'factory/*' 'factory/scripts/tests/golden/*' 'scripts/*' CLAUDE.md docs/constats-recurrents.md; then
export HOME="$racine_tmp/rc8-home"; mkdir -p "$HOME" # aucun plugin de suivi hérité des sections précédentes
rc8_conf=factory/claude/roles.conf
rc8_roles_livres="code-reviewer code-reviewer-conformite code-reviewer-qualite code-reviewer-securite developer spec-writer"
rc8_depot() { # rc8_depot <nom> : copie jetable de la factory dans un dépôt git vide ; affiche son chemin
  garde_git rc8_depot || return $?
  local d="$racine_tmp/rc8-$1"; mkdir -p "$d" && cp -R "$factory" "$d/factory" && rm -rf "$d/factory/scripts/tests" && git -C "$d" init -q . && printf '%s' "$d"
}
rc8_normaliser() { # entrées de rôle de l'entrée standard, champs sans blancs de bord, joints par « | » (lignes vides et commentaires retirés)
  awk -F'|' '/^[ \t]*(#|$)/ { next } { l = ""; for (i = 1; i <= NF; i++) { c = $i; gsub(/^[ \t]+|[ \t]+$/, "", c); l = l (i > 1 ? "|" : "") c } print l }'
}
rc8_entree() { # rc8_entree <rôle> <ligne> : remplace l'entrée du rôle dans la copie courante (l'ajoute si absente) ; ligne vide = entrée retirée
  awk -v r="$1" -v l="$2" -F'|' '{ x = $1; gsub(/^[ \t]+|[ \t]+$/, "", x) } !/^[ \t]*#/ && x == r { if (!f && l != "") print l; f = 1; next } { print } END { if (!f && l != "") print l }' "$rc8_conf" > "$rc8_conf.tmp" && mv "$rc8_conf.tmp" "$rc8_conf"
}
rc8_agents() { # rc8_agents : instantané de .claude (liens, noms et contenus des enveloppes)
  find .claude -exec sh -c 'if [ -L "$1" ]; then echo "L $1 -> $(readlink "$1")"; elif [ -f "$1" ]; then echo "F $1"; cat "$1"; else echo "D $1"; fi' _ {} \; 2>/dev/null | cat
}
rc8_hors_claude() { find . -path ./.git -prune -o -path ./.claude -prune -o -print | sort; } # fichiers de la copie hors .git et .claude
rc8_outils() { sed -n '/^---$/,/^---$/p' ".claude/agents/$1.md" | grep '^tools: '; } # rc8_outils <rôle> : ligne tools: de l'enveloppe
rc8_champ() { sed -n '/^---$/,/^---$/p' ".claude/agents/$1.md" | grep_entier -x -e "$2"; }   # rc8_champ <rôle> <ligne exacte de l'en-tête>
rc8_sans_champ() { ! sed -n '/^---$/,/^---$/p' ".claude/agents/$1.md" | grep_entier -e "^$2:"; }
rc8_sync() { ./factory/sync-claude.sh > "$racine_tmp/rc8-out" 2> "$racine_tmp/rc8-err"; rc8_code=$?; }
# rc8_refus <code> <message exact sur la sortie d'erreur> : sync-claude.sh s'arrête avec ce code et ce message, .claude et le reste de la copie inchangés
rc8_refus() {
  local avant hors; avant="$(rc8_agents)"; hors="$(rc8_hors_claude)"
  rc8_sync
  [ "$rc8_code" -eq "$1" ] || { echo "code $rc8_code au lieu de $1 : $(head -3 "$racine_tmp/rc8-err")"; return 1; }
  [ "$(cat "$racine_tmp/rc8-err")" = "$2" ] || { echo "message : $(cat "$racine_tmp/rc8-err")"; return 1; }
  [ "$(rc8_agents)" = "$avant" ] || { echo ".claude modifié"; return 1; }
  [ "$(rc8_hors_claude)" = "$hors" ] || { echo "fichier écrit hors de .claude : $(diff <(printf '%s\n' "$hors") <(rc8_hors_claude) | head -3)"; return 1; }
}

# CA-43 : contenu livré de roles.conf, une entrée par prompt à name:, lignes vides, commentaires et blancs de bord sans effet.
rc8_noms_prompts() { # noms (name:) des prompts de factory/prompts/ du dépôt, triés
  local f
  if depot_git "$depot"; then git -C "$depot" ls-tree --name-only HEAD factory/prompts/ | grep '\.md$'; else (cd "$depot" && ls factory/prompts/*.md); fi | while IFS= read -r f; do
    lire_depot "$depot" "$f" | awk 'NR == 1 && $0 != "---" { exit } NR > 1 && $0 == "---" { exit } NR > 1 && /^name:/ { sub(/^name:[[:space:]]*/, ""); print; exit }'
  done | LC_ALL=C sort
}
rc8_attendu="$(printf '%s\n' 'code-reviewer|Read, Glob, Grep, Bash||' 'code-reviewer-conformite|Read, Glob, Grep, Bash|sonnet|medium' 'code-reviewer-qualite|Read, Glob, Grep, Bash|sonnet|medium' 'code-reviewer-securite|Read, Glob, Grep, Bash|opus|high' 'developer|Read, Write, Edit, Glob, Grep, Bash||' 'spec-writer|Read, Write, Glob, Grep||')"
verifier "ca43_roles_conf_livre_une_entree_par_role_avec_outils_modele_et_effort_d_avant_d60" 0 "" test "$(lire_depot "$depot" $rc8_conf | rc8_normaliser | LC_ALL=C sort)" = "$(printf '%s\n' "$rc8_attendu" | LC_ALL=C sort)"
verifier "ca43_roles_conf_livre_chaque_entree_a_exactement_quatre_champs" 0 "" test "$(lire_depot "$depot" $rc8_conf | grep -v '^[[:space:]]*\(#\|$\)' | awk -F'|' 'NF != 4' | wc -l | tr -d ' ')" = 0 -a -n "$(lire_depot "$depot" $rc8_conf)"
verifier "ca43_les_roles_de_roles_conf_sont_exactement_les_name_des_prompts" 0 "" test "$(rc8_noms_prompts | tr '\n' ' ')" = "$rc8_roles_livres "
d="$(rc8_depot ca43)"; cd "$d" || exit 1
./factory/sync-claude.sh >/dev/null 2>&1; rc8_livre="$(rc8_agents)"
{ printf '\n# commentaire\n   # commentaire indenté\n\t# commentaire après une tabulation\n\n'
  rc8_normaliser < "$rc8_conf" | awk -F'|' '{ printf " \t%s  |\t %s \t|  %s\t | %s  \n\n", $1, $2, $3, $4 }'; } > "$racine_tmp/rc8-blancs" && cp "$racine_tmp/rc8-blancs" "$rc8_conf"
rc8_ca43_blancs() { rm -rf .claude/agents; ./factory/sync-claude.sh >/dev/null 2>&1 && [ "$(rc8_agents)" = "$rc8_livre" ]; }
verifier "ca43_lignes_vides_commentaires_indentes_et_blancs_de_bord_enveloppes_identiques_au_fichier_livre" 0 "" rc8_ca43_blancs

# CA-44 : en-têtes réduits à name, description, skills ; corps inchangés ; un champ obsolète arrête sync-claude.sh avant toute écriture.
# Le corps du code-reviewer, complété par D-69 et corrigé par D-76, est contrôlé par CA-51 (issue 006-09) : son contrôle n'est plus une empreinte, mais
# la présence, dans l'ordre et à l'identique, de chaque ligne de sa version d'avant D-69 (golden/code-reviewer-avant-d69.md, elle-même figée par son
# empreinte), sauf la seule ligne de l'exception déclarée de RG-38 (D-76) : celle qui demandait une ligne `VERDICT:` en fin de rapport.
rc8_entete_cles() { lire_depot "$depot" "$1" | awk 'NR == 1 && $0 != "---" { exit } NR > 1 && $0 == "---" { exit } NR > 1 { sub(/:.*/, ""); print }' | tr '\n' ' '; }
rc8_corps() { lire_depot "$depot" "$1" | awk 'f >= 2 { print } /^---$/ { f++ }' | shasum -a 256 | cut -d' ' -f1; }
for rc8_r in spec-writer:6c61c28464717ddb3dfd908107fbd2d9cbdc3ff0292898af664a43dd80c8db78 developer:6dd845f2c05067f5bce546c57bf1a29e8ba594b342122901ae5e4eff6e551d89 code-reviewer-conformite:091eafc8599ac900a9da92110afdbad09f95bd0e3207cdc4a25b46c2792152f4 code-reviewer-qualite:f9c817e72546083e406f1e2813642f67bb33344a4b026cfa43aee3a1c92d53a6 code-reviewer-securite:82f011e8aec83b77aa058d26d5af458a730c77e0c21d7990ae962e9a8b31fc71; do
  verifier "ca44_${rc8_r%%:*}_en_tete_limite_a_name_description_skills" 0 "" test "$(rc8_entete_cles "factory/prompts/${rc8_r%%:*}.md")" = "name description skills "
  verifier "ca44_${rc8_r%%:*}_corps_du_prompt_inchange_depuis_avant_d60" 0 "" test "$(rc8_corps "factory/prompts/${rc8_r%%:*}.md")" = "${rc8_r#*:}"
done
verifier "ca44_code-reviewer_en_tete_limite_a_name_description_skills" 0 "" test "$(rc8_entete_cles factory/prompts/code-reviewer.md)" = "name description skills "
d="$(rc8_depot ca44)"; cd "$d" || exit 1
./factory/sync-claude.sh >/dev/null 2>&1; cp factory/prompts/developer.md "$racine_tmp/rc8-developer.md"
for rc8_c in 'tools: Read, Bash' 'model: haiku' 'effort: high'; do
  awk -v c="$rc8_c" 'NR == 2 { print; print c; next } { print }' "$racine_tmp/rc8-developer.md" > factory/prompts/developer.md
  verifier "ca44_en_tete_avec_${rc8_c%%:*}_code_1_message_nommant_le_prompt_et_roles_conf_rien_ecrit" 0 "" rc8_refus 1 "Erreur : en-tête de factory/prompts/developer.md : le champ ${rc8_c%%:*} n'a plus cours ; les outils, le modèle et l'effort d'un rôle se règlent dans factory/claude/roles.conf."
done
cp "$racine_tmp/rc8-developer.md" factory/prompts/developer.md

# CA-45 : les outils ne se règlent que dans roles.conf ; modèle et effort d'un rôle non relecteur : entrée, puis AGENT_MODELE / AGENT_EFFORT.
d="$(rc8_depot ca45)"; cd "$d" || exit 1
printf 'AGENT_TOOLS_SECURITE=Read, Write\nTOOLS=Write\n' > .factory.conf; printf 'AGENT_OUTILS_DEVELOPER=Bash\n' > .factory.local.conf
rc8_ca45_outils() { # rc8_ca45_outils <suffixe attendu> : chaque enveloppe porte les outils de son entrée
  rm -rf .claude/agents; env FACTORY_TOOLS=Write FACTORY_AGENT_TOOLS_SECURITE='Read, Write' ./factory/sync-claude.sh >/dev/null 2>&1 || return 1
  [ "$(rc8_outils spec-writer)" = "tools: Read, Write, Glob, Grep$1" ] && [ "$(rc8_outils developer)" = "tools: Read, Write, Edit, Glob, Grep, Bash$1" ] || { rc8_outils developer; return 1; }
  local r; for r in code-reviewer code-reviewer-conformite code-reviewer-qualite code-reviewer-securite; do [ "$(rc8_outils $r)" = "tools: Read, Glob, Grep, Bash$1" ] || { rc8_outils $r; return 1; }; done
}
verifier "ca45_cles_d_outils_en_configuration_sans_effet_suivi_absent" 0 "" rc8_ca45_outils ""
mkdir -p "$HOME/.claude/plugins"; echo '{"plugins":{"savvy-progress@x":[]}}' > "$HOME/.claude/plugins/installed_plugins.json"
verifier "ca45_cles_d_outils_en_configuration_sans_effet_suivi_present" 0 "" rc8_ca45_outils ", mcp__savvy-progress__step"
rm -f "$HOME/.claude/plugins/installed_plugins.json" .factory.local.conf
rc8_entree developer 'developer | Read, Write, Edit, Glob, Grep, Bash | x | high'; printf 'AGENT_MODELE=y\nAGENT_EFFORT=low\n' > .factory.conf
rc8_ca45() { ./factory/sync-claude.sh >/dev/null 2>&1 && "$@"; }
verifier "ca45_entree_developer_x_high_l_emporte_sur_agent_modele_y_et_agent_effort_low" 0 "" rc8_ca45 eval 'rc8_champ developer "model: x" && rc8_champ developer "effort: high"'
rc8_entree developer 'developer | Read, Write, Edit, Glob, Grep, Bash | | '
verifier "ca45_entree_developer_vide_agent_modele_y_et_agent_effort_low" 0 "" rc8_ca45 eval 'rc8_champ developer "model: y" && rc8_champ developer "effort: low"'
printf 'AGENT_MODELE=\nAGENT_EFFORT=\n' > .factory.conf
verifier "ca45_entree_vide_et_agent_modele_agent_effort_vides_ni_model_ni_effort" 0 "" rc8_ca45 eval 'rc8_sans_champ developer model && rc8_sans_champ developer effort'
rm -f .factory.conf

# CA-46 : cohérence entre roles.conf et les prompts, vérifiée avant toute écriture.
d="$(rc8_depot ca46)"; cd "$d" || exit 1
./factory/sync-claude.sh >/dev/null 2>&1; cp "$rc8_conf" "$racine_tmp/rc8-conf-livre"
printf 'role-orphelin | Read | | \n' >> "$rc8_conf"
verifier "ca46_a_entree_sans_prompt_code_1_message_nommant_le_role_rien_ecrit" 0 "" rc8_refus 1 "Erreur : factory/claude/roles.conf : le rôle role-orphelin n'est le name: d'aucun prompt de factory/prompts/."
cp "$racine_tmp/rc8-conf-livre" "$rc8_conf"; printf -- '---\nname: role-nouveau\ndescription: Rôle ajouté (test).\n---\n# Rôle\n' > factory/prompts/role-nouveau.md
verifier "ca46_b_prompt_sans_entree_code_1_message_nommant_le_prompt_rien_ecrit" 0 "" rc8_refus 1 "Erreur : factory/prompts/role-nouveau.md n'a pas d'entrée de rôle dans factory/claude/roles.conf."
rm factory/prompts/role-nouveau.md; printf 'developer | Bash | | \n' >> "$rc8_conf"
verifier "ca46_c_deux_entrees_developer_code_1_message_nommant_le_role_rien_ecrit" 0 "" rc8_refus 1 "Erreur : factory/claude/roles.conf : deux entrées pour le rôle developer."
rm "$rc8_conf"
verifier "ca46_d_roles_conf_absent_code_1_message_nommant_le_fichier_rien_ecrit" 0 "" rc8_refus 1 "Erreur : factory/claude/roles.conf introuvable : il décrit les outils, le modèle et l'effort de chaque rôle."
mkdir "$rc8_conf"
verifier "ca46_e_roles_conf_dossier_code_1_rien_ecrit" 0 "" rc8_refus 1 "Erreur : factory/claude/roles.conf n'est pas un fichier régulier (dossier ou lien symbolique refusé)."
rmdir "$rc8_conf"; ln -s "$racine_tmp/rc8-conf-livre" "$rc8_conf"
verifier "ca46_e_roles_conf_lien_symbolique_code_1_rien_ecrit" 0 "" rc8_refus 1 "Erreur : factory/claude/roles.conf n'est pas un fichier régulier (dossier ou lien symbolique refusé)."
rm "$rc8_conf"
rc8_taille() { # rc8_taille <octets> : roles.conf livré complété par une ligne de commentaire jusqu'à cette taille exacte
  local n=$(( $1 - $(wc -c < "$racine_tmp/rc8-conf-livre") - 2 ))
  { cat "$racine_tmp/rc8-conf-livre"; printf '#'; head -c "$n" /dev/zero | tr '\0' 'x'; printf '\n'; } > "$rc8_conf"
}
rc8_taille 65537
verifier "ca46_e_roles_conf_de_65537_octets_code_1_rien_ecrit" 0 "" rc8_refus 1 "Erreur : factory/claude/roles.conf dépasse 64 Kio."
rc8_taille 65536; rc8_borne() { rm -rf .claude/agents; ./factory/sync-claude.sh >/dev/null 2>&1 && [ -f .claude/agents/developer.md ] && [ "$(wc -c < "$rc8_conf" | tr -d ' ')" = 65536 ]; }
verifier "ca46_e_roles_conf_de_65536_octets_accepte" 0 "" rc8_borne
cp "$racine_tmp/rc8-conf-livre" "$rc8_conf"; printf -- '---\ndescription: Prompt sans name.\n---\n# Libre\n' > factory/prompts/libre.md
rc8_ca46_f() { rc8_sync; [ "$rc8_code" -eq 0 ] && [ ! -e .claude/agents/libre.md ] && [ -f .claude/agents/developer.md ]; }
verifier "ca46_f_prompt_sans_name_ni_entree_code_0_sans_enveloppe" 0 "" rc8_ca46_f
rm factory/prompts/libre.md

# CA-47 (amendé par D-70, issue 006-09) : un rôle de revue (les trois relecteurs et le code-reviewer) n'a jamais d'outil d'écriture de fichier ni de
# lancement d'agent (Write, Edit, MultiEdit, NotebookEdit, Agent, Task), quels que soient son entrée et MODE_REVUE ; les autres rôles gardent leur liste telle quelle.
d="$(rc8_depot ca47)"; cd "$d" || exit 1
rc8_revue="code-reviewer code-reviewer-conformite code-reviewer-qualite code-reviewer-securite"
rc8_ca47() { # rc8_ca47 <liste d'outils> <suffixe attendu> : les quatre rôles de revue déclarent la liste ; leurs enveloppes n'en gardent que Read, Glob, Grep, Bash
  local r; for r in $rc8_revue; do rc8_entree $r "$r | $1 | sonnet | medium"; done
  rm -rf .claude/agents; ./factory/sync-claude.sh >/dev/null 2>&1 || return 1
  for r in $rc8_revue; do [ "$(rc8_outils $r)" = "tools: Read, Glob, Grep, Bash$2" ] || { echo "$r : $(rc8_outils $r)"; return 1; }; done
}
rc8_ecriture='Read, Write, Glob, Edit, MultiEdit, NotebookEdit, Agent, Task, Grep, Bash'
rc8_casse="$(printf ' Read ,\twrite , Glob,  EDIT ,multiEdit\t, NOTEBOOKEDIT , agent ,\tTASK\t,Grep,Bash ')"
for rc8_mode in unique parallele; do
  printf 'MODE_REVUE=%s\n' "$rc8_mode" > .factory.conf
  verifier "ca47_mode_${rc8_mode}_quatre_roles_de_revue_declarant_les_six_outils_retires_enveloppes_read_glob_grep_bash" 0 "" rc8_ca47 "$rc8_ecriture" ""
  verifier "ca47_mode_${rc8_mode}_quatre_roles_de_revue_casse_melangee_et_blancs_enveloppes_read_glob_grep_bash" 0 "" rc8_ca47 "$rc8_casse" ""
done
rm -f .factory.conf
rc8_ca47_un() { # rc8_ca47_un <rôle> <outil> : l'outil, seul déclaré entre Read et Grep, est retiré ; Read et Grep restent dans l'ordre
  rc8_entree "$1" "$1 | Read, $2, Grep | | "; rm -rf .claude/agents; ./factory/sync-claude.sh >/dev/null 2>&1 || return 1
  [ "$(rc8_outils "$1")" = "tools: Read, Grep" ] || { rc8_outils "$1"; return 1; }
}
for rc8_r in code-reviewer code-reviewer-qualite; do
  for rc8_o in Write Edit MultiEdit NotebookEdit Agent Task agent tASK; do
    verifier "ca47_${rc8_r}_outil_${rc8_o}_retire_de_l_enveloppe" 0 "" rc8_ca47_un "$rc8_r" "$rc8_o"
  done
done
# Comparaison au nom entier : un outil dont le nom ne fait que contenir Agent ou Task n'est pas retiré.
rc8_entree code-reviewer 'code-reviewer | Read, TaskList, Agents, mcp__x__Task, Grep | | '
verifier "ca47_code_reviewer_garde_les_outils_dont_le_nom_contient_seulement_agent_ou_task" 0 "" rc8_ca45 eval '[ "$(rc8_outils code-reviewer)" = "tools: Read, TaskList, Agents, mcp__x__Task, Grep" ]'
cp "$factory/claude/roles.conf" "$rc8_conf"
mkdir -p "$HOME/.claude/plugins"; echo '{"plugins":{"savvy-progress@x":[]}}' > "$HOME/.claude/plugins/installed_plugins.json"
verifier "ca47_roles_de_revue_en_lecture_seule_suivis_de_l_outil_de_suivi_si_le_plugin_est_installe" 0 "" rc8_ca47 "$rc8_ecriture" ", mcp__savvy-progress__step"
rm -f "$HOME/.claude/plugins/installed_plugins.json"
cp "$factory/claude/roles.conf" "$rc8_conf"
rc8_entree developer "developer | $rc8_ecriture | | "
verifier "ca47_developer_garde_sa_liste_agent_et_task_compris_dans_le_meme_ordre_au_separateur_virgule_espace" 0 "" rc8_ca45 eval '[ "$(rc8_outils developer)" = "tools: $rc8_ecriture" ]'
# Rôle de revue dont l'entrée ne déclare que des outils retirés : 64, message exact (numéro de ligne seulement, jamais la valeur), .claude inchangé.
rc8_ca47_vide() { # rc8_ca47_vide <rôle> <outils> : l'entrée du rôle ne déclare que ces outils retirés
  cp "$factory/claude/roles.conf" "$rc8_conf"; rm -rf .claude/agents; ./factory/sync-claude.sh >/dev/null 2>&1 || return 1
  rc8_entree "$1" "$1 | $2 | | "
  rc8_refus 64 "Erreur : factory/claude/roles.conf, ligne $(grep -n "^$1 " "$rc8_conf" | cut -d: -f1) : outils invalides pour un rôle de revue (aucun outil hors Write, Edit, MultiEdit, NotebookEdit, Agent et Task)."
}
verifier "ca47_relecteur_ne_declarant_que_write_et_agent_64_message_au_numero_de_ligne_claude_agents_inchange" 0 "" rc8_ca47_vide code-reviewer-securite 'Write, Agent'
verifier "ca47_code_reviewer_ne_declarant_que_task_64_message_au_numero_de_ligne_claude_agents_inchange" 0 "" rc8_ca47_vide code-reviewer 'task'
cp "$factory/claude/roles.conf" "$rc8_conf"

# CA-48 : enveloppes identiques à celles d'avant D-60 (références figées, générées avec les prompts d'avant), hors la ligne de commentaire corrigée.
# ca48_sorties <dossier de travail> : depuis la racine d'une copie de la factory, enveloppes des huit configurations, concaténées (format de la référence).
ca48_sorties() {
  local cfg suivi f
  mkdir -p "$1/suivi-present/.claude/plugins" "$1/suivi-absent"
  echo '{"plugins":{"savvy-progress@x":[]}}' > "$1/suivi-present/.claude/plugins/installed_plugins.json"
  for cfg in vide haiku-low vides six-cles; do
    for suivi in absent present; do
      rm -rf .claude/agents; rm -f .factory.conf .factory.local.conf
      case "$cfg" in
        haiku-low) printf 'AGENT_MODELE=haiku\nAGENT_EFFORT=low\n' > .factory.conf ;;
        vides) printf 'AGENT_MODELE=\nAGENT_EFFORT=\n' > .factory.conf ;;
        six-cles) printf 'AGENT_MODELE_CONFORMITE=haiku\nAGENT_EFFORT_CONFORMITE=low\nAGENT_MODELE_QUALITE=claude-opus-9\nAGENT_EFFORT_QUALITE=max\nAGENT_MODELE_SECURITE=sonnet\nAGENT_EFFORT_SECURITE=xhigh\n' > .factory.conf ;;
      esac
      HOME="$1/suivi-$suivi" ./factory/sync-claude.sh >/dev/null 2>&1 || echo "ECHEC de sync-claude.sh : $cfg, suivi $suivi"
      for f in .claude/agents/*.md; do [ -f "$f" ] || continue; echo "=== $cfg suivi-$suivi $(basename "$f")"; cat "$f"; done
    done
  done
  rm -f .factory.conf
}
rc8_sans_commentaire() { grep -v '^<!-- Généré par factory/sync-claude\.sh\. .* -->$' "$1"; }
d="$(rc8_depot ca48)"; cd "$d" || exit 1
ca48_sorties "$racine_tmp/rc8-ca48-home" > "$racine_tmp/rc8-ca48.txt"
verifier "ca48_huit_configurations_memes_fichiers_et_contenus_que_les_references_d_avant_d60_hors_ligne_de_commentaire" 0 "" diff <(rc8_sans_commentaire "$ici/golden/ca48-enveloppes.txt") <(rc8_sans_commentaire "$racine_tmp/rc8-ca48.txt")
verifier "ca48_la_reference_porte_48_enveloppes_six_roles_huit_configurations" 0 "" test "$(grep -c '^=== ' "$ici/golden/ca48-enveloppes.txt")" = 48
rc8_ca48_commentaire() { # chaque enveloppe a exactement la ligne de commentaire corrigée, qui renvoie au prompt et à roles.conf
  local r; for r in $rc8_roles_livres; do
    [ "$(grep -c '^<!-- Généré par' ".claude/agents/$r.md")" = 1 ] && grep -qxF "<!-- Généré par factory/sync-claude.sh. Ne pas éditer : modifier le texte de factory/prompts/$r.md et l'entrée du rôle $r dans factory/claude/roles.conf -->" ".claude/agents/$r.md" || { grep '^<!--' ".claude/agents/$r.md"; return 1; }
  done
}
verifier "ca48_ligne_de_commentaire_cite_le_prompt_et_roles_conf_sans_l_en_tete" 0 "" rc8_ca48_commentaire
verifier "ca48_plus_aucune_enveloppe_ne_dit_de_modifier_l_en_tete" 1 "" grep -rq "l'en-tête" .claude/agents

# CA-49 : roles.conf propre à Claude Code : ni lu ni requis sans lui ; défauts du modèle et de l'effort inchangés.
d="$(rc8_depot ca49-sans)"; cd "$d" || exit 1; rm "$rc8_conf"; touch CLAUDE.md
rc8_ca49() { ./factory/sync.sh "$@" >/dev/null 2>&1 && [ ! -e .claude/agents ]; }
verifier "ca49_sync_sh_sans_claude_sans_roles_conf_code_0_sans_enveloppes" 0 "" rc8_ca49 --sans-claude
rm CLAUDE.md
verifier "ca49_sync_sh_sans_claude_md_sans_roles_conf_code_0_sans_enveloppes" 0 "" rc8_ca49
rc8_lecteurs() { chercher_depot "$depot" 'roles\.conf' 'factory/scripts/tests/*' | sed 's/^HEAD://' | grep -E '^[^:]+\.(sh|awk):' | cut -d: -f1 | sort -u | tr '\n' ' '; } # scripts qui nomment roles.conf (hors tests)
verifier "ca49_seul_sync_claude_sh_lit_roles_conf_parmi_les_scripts" 0 "" test "$(rc8_lecteurs)" = "factory/sync-claude.sh "
printf 'MODE_REVUE=parallele\n' > .factory.conf
verifier "ca49_config_factory_sans_agent_modele_ni_agent_effort_sonnet_et_medium" 0 "" test "$(bash factory/scripts/config-factory.sh | grep -E '^AGENT_(MODELE|EFFORT)=' | tr '\n' ' ')" = "AGENT_MODELE=sonnet AGENT_EFFORT=medium "

# CS-02 (D-60) : une valeur hostile de roles.conf est refusée (64) avant toute écriture, message sans la valeur, rien d'exécuté.
d="$(rc8_depot cs02)"; cd "$d" || exit 1
./factory/sync-claude.sh >/dev/null 2>&1; cp "$rc8_conf" "$racine_tmp/rc8-conf-livre"
rc8_numero_dev() { grep -n '^developer[ |]' "$racine_tmp/rc8-conf-livre" | cut -d: -f1; } # numéro de ligne de l'entrée developer dans le fichier livré
# rc8_hostile <ligne hostile> <valeur qui ne doit pas paraître> <objet> : l'entrée developer remplacée par la ligne ; 64, message exact, aucune marque
rc8_hostile() {
  local n; n="$(rc8_numero_dev)"
  awk -v n="$n" -v l="$1" 'NR == n { print l; next } { print }' "$racine_tmp/rc8-conf-livre" > "$rc8_conf"
  rm -f marque
  rc8_refus 64 "Erreur : factory/claude/roles.conf, ligne $n : $3" || return 1
  [ ! -e marque ] && [ -z "$(find "$racine_tmp" -name marque -print -quit)" ] || { echo "fichier marque créé"; return 1; }
  [ -z "$2" ] || case "$(cat "$racine_tmp/rc8-err" "$racine_tmp/rc8-out")" in *"$2"*) echo "valeur recopiée"; return 1 ;; esac
}
rc8_m_modele="modèle invalide (minuscules, chiffres, points et tirets, 64 caractères au plus, ou vide)."
rc8_m_effort="effort invalide (low, medium, high, xhigh, max ou vide)."
rc8_m_outils="outils invalides (liste non vide de noms séparés par des virgules ; un nom commence par une lettre, puis lettres, chiffres, _ ou -, 64 caractères au plus)."
rc8_m_role="rôle invalide (minuscules, chiffres et tirets, commence par une minuscule ou un chiffre, 64 caractères au plus)."
rc8_m_ligne="ligne invalide (1024 caractères au plus, aucun caractère de contrôle autre que la tabulation)."
rc8_m_champs="quatre champs séparés par | attendus (rôle | outils | modèle | effort)."
rc8_65="$(printf 'a%.0s' $(seq 1 65))"; rc8_64="${rc8_65:1}"
for v in 'opus; x' OPUS '../opus' '$(touch marque)' "$rc8_65"; do
  verifier "cs02_roles_conf_modele_hostile_« ${v:0:20} »_64_message_sans_la_valeur_rien_ecrit" 0 "" rc8_hostile "developer | Read | $v | " "$v" "$rc8_m_modele"
done
for v in ultra High; do
  verifier "cs02_roles_conf_effort_hostile_« $v »_64_message_sans_la_valeur_rien_ecrit" 0 "" rc8_hostile "developer | Read | | $v" "$v" "$rc8_m_effort"
done
for v in '' 'Read,,Grep' 'Read; touch marque' 'Read, $(touch marque)' 'Read, `touch marque`' 'Read model: opus' 'Read, ---' "R$rc8_64"; do
  verifier "cs02_roles_conf_outils_hostiles_« ${v:0:20} »_64_message_sans_la_valeur_rien_ecrit" 0 "" rc8_hostile "developer | $v | | " "${v:+$v}" "$rc8_m_outils"
done
for v in '../x' 'a/b' '-rf' '.hidden' 'Developer' "a$rc8_64"; do
  verifier "cs02_roles_conf_role_hostile_« ${v:0:20} »_64_message_sans_la_valeur_rien_ecrit" 0 "" rc8_hostile "$v | Read | | " "$v" "$rc8_m_role"
done
rc8_long="developer | Read, $(printf 'a%.0s' $(seq 1 10000)) | | "
verifier "cs02_roles_conf_ligne_de_10000_caracteres_64_rien_ecrit" 0 "" rc8_hostile "$rc8_long" "aaaaaaaaaaaaaaaaaaaa" "$rc8_m_ligne"
verifier "cs02_roles_conf_retour_chariot_en_fin_de_champ_64_rien_ecrit" 0 "" rc8_hostile "$(printf 'developer | Read, Bash\r | | ')" "" "$rc8_m_ligne"
verifier "cs02_roles_conf_sequence_esc_31m_64_rien_ecrit" 0 "" rc8_hostile "$(printf 'developer | Read | \033[31m | ')" "$(printf '\033[31m')" "$rc8_m_ligne"
verifier "cs02_roles_conf_ligne_de_trois_champs_64_rien_ecrit" 0 "" rc8_hostile "developer | Read | sonnet" "" "$rc8_m_champs"
verifier "cs02_roles_conf_ligne_de_cinq_champs_64_rien_ecrit" 0 "" rc8_hostile "developer | Read | sonnet | high | x" "" "$rc8_m_champs"
# Bornes : à la limite accepté, à la limite + 1 refusé (modèle, nom d'outil, ligne).
rc8_accepte() { # rc8_accepte <ligne> : l'entrée developer remplacée par la ligne est acceptée (code 0, enveloppe écrite)
  awk -v n="$(rc8_numero_dev)" -v l="$1" 'NR == n { print l; next } { print }' "$racine_tmp/rc8-conf-livre" > "$rc8_conf"
  rm -rf .claude/agents; ./factory/sync-claude.sh >/dev/null 2>&1 && [ -f .claude/agents/developer.md ]
}
verifier "cs02_roles_conf_modele_de_64_caracteres_accepte" 0 "" rc8_accepte "developer | Read | $rc8_64 | "
verifier "cs02_roles_conf_nom_d_outil_de_64_caracteres_accepte" 0 "" rc8_accepte "developer | R${rc8_64:1} | | "
rc8_l1024="developer | Read |$(printf ' %.0s' $(seq 1 1005))|"
verifier "cs02_roles_conf_ligne_de_1024_caracteres_acceptee" 0 "" eval '[ "${#rc8_l1024}" -eq 1024 ] && rc8_accepte "$rc8_l1024"'
verifier "cs02_roles_conf_ligne_de_1025_caracteres_refusee" 0 "" rc8_hostile "$rc8_l1024 " "" "$rc8_m_ligne"
# Un rôle de revue dont l'entrée ne déclare que des outils retirés n'aurait plus aucun outil : refusé (64), fixé par D-70 (RG-35).
rc8_relecteur_vide() { cp "$racine_tmp/rc8-conf-livre" "$rc8_conf"; rc8_entree code-reviewer-securite 'code-reviewer-securite | Write, Edit | opus | high'; rc8_refus 64 "Erreur : factory/claude/roles.conf, ligne $(grep -n '^code-reviewer-securite' "$rc8_conf" | cut -d: -f1) : outils invalides pour un rôle de revue (aucun outil hors Write, Edit, MultiEdit, NotebookEdit, Agent et Task)."; }
verifier "cs02_roles_conf_relecteur_sans_autre_outil_que_l_ecriture_64_rien_ecrit" 0 "" rc8_relecteur_vide
cp "$racine_tmp/rc8-conf-livre" "$rc8_conf"
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
