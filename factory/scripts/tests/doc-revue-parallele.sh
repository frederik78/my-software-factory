#!/usr/bin/env bash
# Tests de documentation, de version et de non-régression : revue parallèle (PRD 006, issue 006-07, CA-25 à CA-33 et CA-50). Sections qui ne testent aucun script (PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "revue parallèle : documentation, version et non-régression (PRD 006, issue 006-07)" \
  'factory/*' AGENTS.md .factory.conf docs/reviews/README.md docs/prd/006-revue-parallele.md 'docs/reviews/*' docs/reviews backlog.md docs/issues/006- scripts/statuts.sh scripts/verdict-revue.sh scripts/config-factory.sh scripts/etat-issues.sh scripts/fin-issue.sh scripts/dashboard.sh; then
rp7_trois="code-reviewer-conformite code-reviewer-qualite code-reviewer-securite"
rp7_cles="AGENT_MODEL_COMPLIANCE AGENT_EFFORT_COMPLIANCE AGENT_MODEL_QUALITY AGENT_EFFORT_QUALITY AGENT_MODEL_SECURITY AGENT_EFFORT_SECURITY"
rp7_cles_readme="AGENT_MODELE_CONFORMITE AGENT_EFFORT_CONFORMITE AGENT_MODELE_QUALITE AGENT_EFFORT_QUALITE AGENT_MODELE_SECURITE AGENT_EFFORT_SECURITE" # noms encore cités par factory/README.md jusqu'à l'issue 020-04
rp7_base=079bc8cbfb741b8892216969cab46267a8015440 # parent du premier commit de F-02 (issue 006-01 en cours)
rp7_ligne() { lire_depot "$depot" "$1" | awk -v s="$2" 'index($0, s) == 1 { print; exit }'; } # première ligne du fichier qui commence par le texte (fixe)
rp7_cite() { # rp7_cite <chemin> <début de ligne> <texte fixe>... : la ligne cite chaque texte
  local c="$1" d="$2" l t; shift 2; l="$(rp7_ligne "$c" "$d")"; [ -n "$l" ] || { echo "ligne « $d » absente de $c"; return 1; }
  for t in "$@"; do grep -qF -e "$t" <<<"$l" || { echo "« $t » absent de la ligne « $d »"; return 1; }; done
}
rp7_ne_cite_pas() { # rp7_ne_cite_pas <chemin> <début de ligne> <texte fixe>... : la ligne n'en cite aucun, et fait 900 caractères au plus
  local c="$1" d="$2" l t; shift 2; l="$(rp7_ligne "$c" "$d")"; [ -n "$l" ] || { echo "ligne « $d » absente de $c"; return 1; }
  [ "${#l}" -le 900 ] || { echo "ligne « $d » de ${#l} caractères"; return 1; }
  for t in "$@"; do ! grep -qF -e "$t" <<<"$l" || { echo "« $t » recopié dans la ligne « $d »"; return 1; }; done
}
rp7_dans() { # rp7_dans <chemin> <ERE de début> <ERE de fin> <texte fixe>... : la zone (de la ligne de début à la précédente de fin) contient chaque texte
  local c="$1" a="$2" b="$3" z t; shift 3
  z="$(lire_depot "$depot" "$c" | awk -v a="$a" -v b="$b" '$0 ~ a && !d { d = 1 } d && $0 ~ b && $0 !~ a { exit } d')"
  [ -n "$z" ] || { echo "zone « $a » absente de $c"; return 1; }
  for t in "$@"; do grep -qF -e "$t" <<<"$z" || { echo "« $t » absent de la zone « $a » de $c"; return 1; }; done
}
rp7_ligne_de() { lire_depot "$depot" "$1" | grep -F -e "$2" | head -1; } # rp7_ligne_de <chemin> <texte fixe> : première ligne qui contient le texte
rp7_ligne_cite() { # rp7_ligne_cite <chemin> <texte fixe qui choisit la ligne> <texte fixe>... : cette ligne cite chaque texte
  local c="$1" s="$2" l t; shift 2; l="$(rp7_ligne_de "$c" "$s")"; [ -n "$l" ] || { echo "aucune ligne « $s » dans $c"; return 1; }
  for t in "$@"; do grep -qF -e "$t" <<<"$l" || { echo "« $t » absent de la ligne « $s » de $c"; return 1; }; done
}

# CA-25 : AGENTS.md et son modèle renvoient à factory/README.md, sans recopier la procédure.
for rp7_f in AGENTS.md factory/templates/AGENTS.md; do
  rp7_n="$(printf '%s' "$rp7_f" | tr -c 'A-Za-z0-9\n' '_')"
  verifier "ca25_${rp7_n}_ligne_des_roles_cite_les_trois_relecteurs_mode_revue_et_factory_readme" 0 "" rp7_cite "$rp7_f" "Rôles :" code-reviewer-conformite code-reviewer-qualite code-reviewer-securite MODE_REVUE factory/README.md
  verifier "ca25_${rp7_n}_ligne_de_configuration_cite_les_trois_relecteurs_mode_revue_et_factory_readme" 0 "" rp7_cite "$rp7_f" '- `scripts/config-factory.sh' code-reviewer-conformite code-reviewer-qualite code-reviewer-securite MODE_REVUE --mode-revue factory/README.md
  verifier "ca25_${rp7_n}_etape_5_cite_les_trois_relecteurs_mode_revue_et_factory_readme" 0 "" rp7_cite "$rp7_f" "5. **Revue indépendante**" code-reviewer-conformite code-reviewer-qualite code-reviewer-securite MODE_REVUE factory/README.md
  verifier "ca25_${rp7_n}_la_ligne_des_roles_ne_recopie_pas_la_procedure_de_revue" 0 "" rp7_ne_cite_pas "$rp7_f" "Rôles :" "verdict-revue.sh" "Note de la session" "Verdict du relecteur" "### Relecteur" "docs/reviews/branche-"
  verifier "ca25_${rp7_n}_la_ligne_de_configuration_ne_recopie_pas_la_procedure_de_revue" 0 "" rp7_ne_cite_pas "$rp7_f" '- `scripts/config-factory.sh' "verdict-revue.sh" "Note de la session" "Verdict du relecteur" "### Relecteur" "docs/reviews/branche-"
  verifier "ca25_${rp7_n}_l_etape_5_ne_recopie_pas_la_procedure_de_revue" 0 "" rp7_ne_cite_pas "$rp7_f" "5. **Revue indépendante**" "verdict-revue.sh" "Note de la session" "Verdict du relecteur" "### Relecteur" "docs/reviews/branche-"
done

# CA-26 : factory/README.md.
rp7_r=factory/README.md
verifier "ca26_readme_section_roles_liste_les_trois_relecteurs" 0 "" rp7_dans $rp7_r '^## 1\. ' '^## 2\. ' code-reviewer-conformite code-reviewer-qualite code-reviewer-securite
verifier "ca26_readme_tableau_mode_revue_defaut_valeurs_et_code_64" 0 "" rp7_ligne_cite $rp7_r '| `MODE_REVUE`' '`parallele`' '`unique`' 64
for rp7_k in $rp7_cles_readme; do
  verifier "ca26_readme_tableau_${rp7_k}_defaut_vide_et_code_64" 0 "" rp7_ligne_cite $rp7_r "| \`$rp7_k\`" "vide" 64 "${rp7_k%_*}"
done
verifier "ca26_readme_exception_de_precedence_la_cle_du_role_l_emporte_sur_roles_conf" 0 "" rp7_dans $rp7_r '^### Configuration du projet' '^## 7\. ' "la clé du rôle l'emporte sur l'entrée du rôle dans \`factory/claude/roles.conf\`"
verifier "ca26_readme_section_prompts_cite_les_nouveaux_fichiers" 0 "" rp7_ligne_cite $rp7_r '| `prompts/`' code-reviewer-conformite.md code-reviewer-qualite.md code-reviewer-securite.md briefs/relecteurs.md
verifier "ca26_readme_formats_de_reference_sections_par_relecteur_note_de_session_et_fichier_de_branche" 0 "" rp7_dans $rp7_r '^## 14\. ' '^## 15\. ' "### Relecteur : conformité et tests" "### Relecteur : qualité" "### Relecteur : sécurité" "Verdict du relecteur" "Note de la session" 'docs/reviews/branche-<branche>.md'
verifier "ca26_readme_section_dossier_claude_cite_roles_conf" 0 "" rp7_ligne_cite $rp7_r '| `claude/`' roles.conf

# CA-27 : .factory.conf de ce dépôt et son modèle.
rp7_bloc() { # rp7_bloc <chemin> <clé> : les lignes de commentaire (#) qui précèdent immédiatement la ligne « <clé>= »
  lire_depot "$depot" "$1" | awk -v k="$2" 'index($0, k "=") == 1 { printf "%s", b; exit } /^#/ { b = b $0 "\n"; next } { b = "" }'
}
rp7_bloc_cite() { local b t c="$1" k="$2"; shift 2; b="$(rp7_bloc "$c" "$k")"; [ -n "$b" ] || { echo "aucun commentaire au-dessus de $k dans $c"; return 1; }
  for t in "$@"; do grep -qF -e "$t" <<<"$b" || { echo "« $t » absent du commentaire de $k dans $c"; return 1; }; done; }
rp7_cles_connues() { local k t; t="$(lire_depot "$depot" factory/scripts/lib-config.sh)"; for k in REVIEW_MODE $rp7_cles; do grep -Eq -e "(^| )$k( |\$)" <<<"$t" || { echo "$k inconnue de lib-config.sh"; return 1; }; done; }
rp7_valeur() { lire_depot "$depot" "$1" | grep -x -e "$2"; }
for rp7_f in .factory.conf factory/templates/.factory.conf; do
  rp7_n="$(printf '%s' "$rp7_f" | tr -c 'A-Za-z0-9\n' '_')"
  verifier "ca27_${rp7_n}_mode_revue_parallele_present" 0 "" rp7_valeur "$rp7_f" "REVIEW_MODE=parallel"
  verifier "ca27_${rp7_n}_commentaire_de_mode_revue_dit_les_deux_valeurs_et_le_retour_a_l_ancien_comportement" 0 "" rp7_bloc_cite "$rp7_f" REVIEW_MODE "single" "parallel" "REVIEW_MODE=single" "ancien"
  for rp7_k in $rp7_cles; do
    verifier "ca27_${rp7_n}_${rp7_k}_documentee_a_valeur_vide" 0 "" rp7_valeur "$rp7_f" "$rp7_k="
  done
  verifier "ca27_${rp7_n}_commentaire_des_six_cles_dit_la_precedence_et_roles_conf" 0 "" rp7_bloc_cite "$rp7_f" AGENT_MODEL_COMPLIANCE "factory/claude/roles.conf" "AGENT_MODEL" "l'emporte" "vide" "./factory/sync.sh"
  verifier "ca27_${rp7_n}_ne_dit_plus_que_l_en_tete_d_un_prompt_l_emporte" 1 "" grep -qF "L'en-tête d'un prompt" <(lire_depot "$depot" "$rp7_f")
  verifier "ca27_${rp7_n}_les_six_cles_sont_des_cles_connues_de_lib_config" 0 "" rp7_cles_connues
done

# CA-28 : docs/reviews/README.md et son modèle.
verifier "ca28_les_deux_readme_de_revues_sont_identiques" 0 "" test "$(lire_depot "$depot" docs/reviews/README.md | shasum -a 256)" = "$(lire_depot "$depot" factory/templates/docs/reviews/README.md | shasum -a 256)"
for rp7_f in docs/reviews/README.md factory/templates/docs/reviews/README.md; do
  rp7_n="$(printf '%s' "$rp7_f" | tr -c 'A-Za-z0-9\n' '_')"
  verifier "ca28_${rp7_n}_sections_par_relecteur" 0 "" rp7_dans "$rp7_f" '^## ' '^zzz' "### Relecteur : conformité et tests" "### Relecteur : qualité" "### Relecteur : sécurité" "Verdict du relecteur"
  verifier "ca28_${rp7_n}_note_de_la_session" 0 "" rp7_dans "$rp7_f" '^## ' '^zzz' "Note de la session"
  verifier "ca28_${rp7_n}_fichier_de_revue_de_branche_nom_assainissement_et_ecriture_par_la_session" 0 "" rp7_dans "$rp7_f" '^## .*branche' '^## (Suivi|Lire)' 'branche-<branche>.md' '[A-Za-z0-9._-]' "la session" "mode \`parallele\`"
done

# CA-29 : version, CHANGELOG, UPGRADE, README.
rp7_v=1.36.0 # version qui a livré le PRD 006 : ses sections restent lues, la version courante pouvant être plus récente (PRD 008, issue 008-03)
rp7_courante="$(lire_depot "$depot" factory/VERSION | tr -d ' \n')"
rp7_sec() { lire_depot "$depot" "$1" | awk -v h="$2" 'index($0, h) == 1 && !d { d = 1; next } d && /^## / { exit } d'; } # contenu de la section dont le titre commence par h
rp7_semver_sup() { awk -v a="$1" -v b="$2" 'BEGIN { na = split(a, x, "."); split(b, y, "."); for (i = 1; i <= 3; i++) { if (x[i] + 0 > y[i] + 0) exit 0; if (x[i] + 0 < y[i] + 0) exit 1 } exit 1 }'; } # vrai si a > b
rp7_versions_plus_haute() { lire_depot "$depot" factory/CHANGELOG.md | awk -v v="## $rp7_v" '$0 == "## 1.35.0" { exit !a } $0 == v { a = 1 } END { exit !a }'; } # l'entrée de la version précède celle de 1.35.0
verifier "ca29_version_est_un_numero_x_y_z_superieur_a_1_35_0" 0 "" eval 'printf "%s" "$rp7_courante" | grep -qE "^[0-9]+\.[0-9]+\.[0-9]+$" && { [ "$rp7_courante" = "$rp7_v" ] || rp7_semver_sup "$rp7_courante" "$rp7_v"; } && rp7_semver_sup "$rp7_v" 1.35.0'
verifier "ca29_changelog_commence_par_la_version" 0 "" test "$(lire_depot "$depot" factory/CHANGELOG.md | grep -m1 '^## ')" = "## $rp7_courante"
verifier "ca29_version_unique_et_superieure_a_toute_autre_du_changelog" 0 "" eval 'test "$(lire_depot "$depot" factory/CHANGELOG.md | grep -cx "## $rp7_v")" = 1 && rp7_versions_plus_haute'
verifier "ca29_upgrade_a_une_section_de_la_version_avant_celle_de_1_35_0" 0 "" eval 'test "$(lire_depot "$depot" factory/UPGRADE.md | grep -E "^## .*\($rp7_v\)$" | wc -l | tr -d " ")" = 1 && lire_depot "$depot" factory/UPGRADE.md | awk -v v="($rp7_v)" "/^## /{ n++ } index(\$0, v) && /^## / { a = n } index(\$0, \"(1.35.0)\") && /^## / { exit !(a && a < n) }"'
verifier "ca29_readme_mentionne_la_nouveaute_avec_la_version" 0 "" eval 'lire_depot "$depot" factory/README.md | grep -F "($rp7_v)" | grep -qiE "revue parallèle|relecteurs"'
rp7_points=("MODE_REVUE=unique" "changement de comportement" "parallele" "AGENT_MODELE_CONFORMITE" "AGENT_EFFORT_SECURITE" "l'emporte sur l'entrée du rôle" "abaiss" "BLOQUANT" "IMPORTANT" "/code-review" 'docs/reviews/branche-<branche>.md' "### Relecteur" "./factory/sync.sh" "nouvelles enveloppes")
rp7_upgrade() { lire_depot "$depot" factory/UPGRADE.md | awk -v v="($rp7_v)" 'index($0, v) && /^## / { d = 1; next } d && /^## / { exit } d'; }
rp7_changelog() { rp7_sec factory/CHANGELOG.md "## $rp7_v"; }
rp7_tous() { # rp7_tous <fonction de texte> <texte fixe>... : le texte contient chaque élément (casse indifférente)
  local f="$1" z t; shift; z="$($f)"; [ -n "$z" ] || { echo "texte vide ($f)"; return 1; }
  for t in "$@"; do grep -qiF -e "$t" <<<"$z" || { echo "« $t » absent ($f)"; return 1; }; done
}
for rp7_t in $rp7_trois; do
  verifier "ca29_changelog_cite_${rp7_t}" 0 "" rp7_tous rp7_changelog "$rp7_t"
  verifier "ca29_upgrade_cite_${rp7_t}" 0 "" rp7_tous rp7_upgrade "$rp7_t"
done
verifier "ca29_changelog_decrit_les_points_de_rg_23" 0 "" rp7_tous rp7_changelog "${rp7_points[@]}"
verifier "ca29_upgrade_decrit_les_points_de_rg_23" 0 "" rp7_tous rp7_upgrade "${rp7_points[@]}"
verifier "ca29_upgrade_note_de_migration_de_d60" 0 "" rp7_tous rp7_upgrade "name" "description" "skills" "factory/claude/roles.conf" "tools" "model" "effort" "erreur" "remplacé à chaque mise à jour" "AGENT_MODELE" "ligne de commentaire" "inchangées"

# CA-30 : la suite regroupe les cas de CA-01 à CA-51 et CS-01 à CS-13.
rp7_suite="$(lire_suite_depot "$depot")"
rp7_manquants() { local n i; for n in $(seq -w 1 51); do grep -qE "^[[:space:]]*(verifier|verifier_exact|verdict_cas)[a-z_]* \"ca${n}_" <<<"$rp7_suite" || echo "ca$n"; done
  for i in $(seq -w 1 13); do grep -qE "^[[:space:]]*(verifier|verifier_exact|verdict_cas)[a-z_]* \"cs${i}_" <<<"$rp7_suite" || echo "cs$i"; done; }
rp7_aucun() { local m; m="$("$@")"; [ -z "$m" ] || { echo "à signaler : $(printf '%s' "$m" | tr '\n' ' ')"; return 1; }; } # rp7_aucun <fonction> : la fonction n'écrit rien
verifier "ca30_la_suite_declare_un_cas_pour_chaque_ca_01_a_51_et_cs_01_a_13" 0 "" rp7_aucun rp7_manquants
rp7_manquants_prd() { lire_depot "$depot" docs/prd/006-revue-parallele.md | grep -oE '^- \*\*(CA|CS)-[0-9]+\*\*' | tr -d '*- ' | tr 'A-Z' 'a-z' | tr -d '-' | while read -r i; do grep -qE "^[[:space:]]*(verifier|verifier_exact|verdict_cas)[a-z_]* \"${i}_" <<<"$rp7_suite" || echo "$i"; done; }
verifier "ca30_chaque_critere_du_prd_est_dans_la_plage_des_cas_declares" 0 "" rp7_aucun rp7_manquants_prd
verifier "ca30_le_fichier_de_tests_de_006_07_est_dans_la_liste_de_chargement_de_run_sh" 0 "" eval 'lire_depot "$depot" factory/scripts/tests/run.sh | grep -qx "doc-revue-parallele.sh"'
rp7_bash32() { local t="$racine_tmp/rp7-b32.sh"; lire_depot "$depot" factory/scripts/tests/doc-revue-parallele.sh > "$t"; /bin/bash -n "$t" || return 1
  ! grep -nE 'declare +-A|mapfile|readarray|\$\{[A-Za-z_]+(,,|\^\^)|&>>|\|&|coproc' <(grep -v '^rp7_bash32\|grep -nE' "$t") || { echo "construction de bash 4"; return 1; }; }
verifier "ca30_fichier_de_tests_compatible_bash_3_2_syntaxe_et_sans_construction_de_bash_4" 0 "" rp7_bash32

# CA-31 à CA-33 : non-régression, lue dans l'historique (les commits du besoin sont ceux des fusions des branches 006-0x et de la branche 006-07 en cours).
rp7_historique() { depot_git "$depot" && git -C "$depot" rev-parse -q --verify "$rp7_base^{commit}" >/dev/null; }
rp7_plages() { # plages de commits du besoin, une par ligne : celle de chaque branche 006-0x fusionnée, puis celle de la branche 006-07 en cours
  local m b mb
  git -C "$depot" log --merges --format=%H --grep="^Merge branch '[a-z]*/006-0" | while read -r m; do echo "$m^1..$m^2"; done
  b="$(git -C "$depot" rev-parse --abbrev-ref HEAD)"
  case "$b" in */006-07-*) mb="$(git -C "$depot" merge-base develop HEAD)" && echo "$mb..HEAD" ;; esac
}
rp7_fichiers_besoin() { local r; for r in $(rp7_plages); do git -C "$depot" log --no-merges --format= --name-only "$r"; done | grep -v '^$' | LC_ALL=C sort -u; } # fichiers modifiés par les commits du besoin
rp7_si_historique() { rp7_historique || return 0; "$@"; } # sans historique (copie de verify-clean.sh), la vérification est sans objet ; la suite avec historique la fait (D-86)
rp7_revues_existantes() { git -C "$depot" ls-tree --name-only "$rp7_base" docs/reviews/ | grep -v 'README.md$'; }
rp7_non_touches() { # rp7_non_touches <chemin>... : aucun commit du besoin ne les modifie
  local f t; t="$(rp7_fichiers_besoin)"; for f in "$@"; do ! grep -qxF -e "$f" <<<"$t" || { echo "$f modifié par un commit du besoin"; return 1; }; done; }
rp7_ca31() { local f l v c; for f in $(rp7_revues_existantes); do [ -f "$depot/$f" ] || continue
    l="$(head -1 "$depot/$f")"; v="$(cd "$depot" && bash factory/scripts/verdict-revue.sh "$f" 2>/dev/null)"; c=$?
    case "$l" in "VERDICT: APPROUVÉ") [ "$v" = "APPROUVÉ" ] && [ "$c" -eq 0 ] || { echo "$f : $v ($c)"; return 1; } ;;
      "VERDICT: CHANGEMENTS DEMANDÉS") [ "$v" = "CHANGEMENTS DEMANDÉS" ] && [ "$c" -eq 0 ] || { echo "$f : $v ($c)"; return 1; } ;;
      *) [ "$v" = "INCONNU" ] && [ "$c" -eq 1 ] || { echo "$f (sans ligne de verdict) : $v ($c)"; return 1; } ;; esac; done; }
rp7_ca31_statuts() { local s; s="$(cd "$depot" && bash factory/scripts/statuts.sh 2>&1)"; ! grep -qE 'A16|E0[0-9]|E1[0-9]' <<<"$(grep -E 'docs/reviews' <<<"$s")" || { echo "statuts.sh signale un fichier de revue : $(grep -E 'docs/reviews' <<<"$s" | head -2)"; return 1; }; }
verifier "ca31_fichiers_de_revue_existants_non_modifies_par_les_commits_du_besoin" 0 "" rp7_si_historique rp7_non_touches $(rp7_historique && rp7_revues_existantes)
verifier "ca31_verdict_revue_sh_lit_les_fichiers_existants_comme_avant_avec_et_sans_ligne_de_tete" 0 "" rp7_si_historique rp7_ca31
verifier "ca31_statuts_sh_ne_signale_aucun_fichier_de_revue_existant" 0 "" rp7_ca31_statuts
verifier "ca32_scripts_et_tests_proteges_non_modifies_par_les_commits_du_besoin" 0 "" rp7_si_historique rp7_non_touches factory/scripts/verdict-revue.sh factory/scripts/statuts.sh factory/scripts/fin-issue.sh factory/scripts/etat-issues.sh factory/scripts/dashboard.sh factory/scripts/tests/verdict-revue.sh factory/scripts/tests/statuts.sh factory/scripts/tests/fin-issue.sh factory/scripts/tests/etat-issues.sh scripts/verdict-revue.sh scripts/statuts.sh scripts/fin-issue.sh scripts/etat-issues.sh scripts/dashboard.sh
rp7_ca32_dashboard() { # tests de dashboard.sh : les seules lignes retirées par le besoin sont deux lignes de lecture de texte du cas ca09 de 017-01 (version courante devenue version livrée), à lister dans l'issue
  local r l; l="$(for r in $(rp7_plages); do git -C "$depot" log -p --no-merges --format= "$r" -- factory/scripts/tests/dashboard.sh; done | grep '^-[^-]' | grep -v -F -e '-kn_cl_v="$(printf' -e '-kn_up_v="$(printf')"
  [ -z "$l" ] || { echo "lignes retirées : $l"; return 1; }; }
verifier "ca32_tests_de_dashboard_sh_seules_lignes_de_lecture_de_texte_declarees_retirees" 0 "" rp7_si_historique rp7_ca32_dashboard
rp7_ca32_cr() { # code-reviewer.md : les seules lignes retirées depuis l'avant-besoin sont la ligne tools: (D-60) et l'ancienne conclusion remplacée par la consigne de RG-38 (D-76)
  local r; r="$(git -C "$depot" diff "$rp7_base" HEAD -- factory/prompts/code-reviewer.md | grep '^-[^-]' | grep -vxF -e '-tools: Read, Glob, Grep, Bash' -e '-précédente, dis si elle est corrigée, avec la preuve. Conclus par la ligne `VERDICT:` et la section `## Verdict`, de même valeur.')"
  [ -z "$r" ] || { echo "lignes retirées : $r"; return 1; }; }
verifier "ca32_code_reviewer_md_seules_les_lignes_declarees_sont_retirees" 0 "" rp7_si_historique rp7_ca32_cr
verifier "ca32_brief_reviewer_md_non_modifie_par_les_commits_du_besoin" 0 "" rp7_si_historique rp7_non_touches factory/prompts/briefs/reviewer.md
rp7_permis=(AGENTS.md factory/templates/AGENTS.md factory/claude/roles.conf factory/scripts/config-factory.sh factory/scripts/lib-config.sh factory/sync-claude.sh .factory.conf factory/templates/.factory.conf docs/reviews/README.md factory/templates/docs/reviews/README.md factory/README.md factory/VERSION factory/CHANGELOG.md factory/UPGRADE.md)
rp7_permis_motifs=('factory/prompts/*' 'factory/skills/deliver/*' 'factory/skills/code-review/*' 'factory/scripts/tests/*' backlog.md 'docs/issues/006-*' 'docs/reviews/006-*' docs/prd/006-revue-parallele.md) # RG-22, puis ce qui l'accompagne : les tests (cas du besoin), le suivi (backlog, issues, revues, PRD)
rp7_hors_liste() { local f p ok; while read -r f; do ok=0; for p in "${rp7_permis[@]}"; do [ "$f" = "$p" ] && ok=1; done
    for p in "${rp7_permis_motifs[@]}"; do case "$f" in $p) ok=1 ;; esac; done; [ "$ok" -eq 1 ] || echo "$f"; done < <(rp7_fichiers_besoin); }
verifier "ca33_tout_fichier_modifie_par_les_commits_du_besoin_figure_dans_rg_22" 0 "" rp7_si_historique rp7_aucun rp7_hors_liste

# CA-50 : factory/prompts/README.md et factory/README.md ne disent plus que les outils, le modèle ou l'effort d'un rôle sont dans l'en-tête de son prompt.
rp7_p=factory/prompts/README.md
rp7_entete() { lire_depot "$depot" $rp7_p | awk '/^## En-tête/ { s = 1; next } s && /^```/ { n++; next } s && n == 1 { print } n == 2 { exit }'; }
verifier "ca50_prompts_readme_en_tete_type_ne_montre_que_name_description_et_skills" 0 "" test "$(rp7_entete | grep -oE '^[a-z]+:' | tr '\n' ' ')" = "name: description: skills: "
verifier "ca50_prompts_readme_outils_modele_effort_propres_a_claude_code_dans_roles_conf" 0 "" rp7_ligne_cite $rp7_p "propres à Claude Code" outils modèle effort "factory/claude/roles.conf"
verifier "ca50_prompts_readme_forme_d_une_entree_de_role" 0 "" rp7_ligne_cite $rp7_p "<rôle> | <outils> | <modèle> | <effort>" "<rôle>"
verifier "ca50_prompts_readme_modele_et_effort_vides_heritent_de_agent_modele_et_agent_effort" 0 "" rp7_ligne_cite $rp7_p "héritage" "AGENT_MODELE" "AGENT_EFFORT" vides
verifier "ca50_prompts_readme_relecture_par_un_autre_modele_renvoie_a_l_entree_de_role_ou_aux_six_cles" 0 "" rp7_ligne_cite $rp7_p "**Relecture par un autre modèle**" "factory/claude/roles.conf" "six clés"
verifier "ca50_readme_ligne_agent_modele_dit_que_l_entree_du_role_l_emporte" 0 "" rp7_ligne_cite factory/README.md '| `AGENT_MODELE` |' "l'entrée du rôle dans \`factory/claude/roles.conf\` l'emporte"
verifier "ca50_readme_ajouter_un_role_demande_un_prompt_et_une_entree_de_role" 0 "" rp7_ligne_cite factory/README.md '- **Ajouter un rôle**' "prompt" "entrée" "factory/claude/roles.conf"
verifier "ca50_readme_dossier_prompts_en_tete_limite_a_name_description_skills" 0 "" rp7_ligne_cite factory/README.md '| `prompts/`' '`name`, `description`, `skills`'
verifier "ca50_readme_generation_des_agents_lit_roles_conf" 0 "" rp7_ligne_cite factory/README.md '| `factory/sync-claude.sh` |' "factory/claude/roles.conf"
for rp7_f in factory/prompts/README.md factory/README.md; do
  rp7_n="$(printf '%s' "$rp7_f" | tr -c 'A-Za-z0-9\n' '_')"
  verifier "ca50_${rp7_n}_aucun_champ_tools_model_ou_effort_d_en_tete" 1 "" grep -nE '(^|[^A-Za-z_-])(tools|model|effort):' <(lire_depot "$depot" "$rp7_f")
  verifier "ca50_${rp7_n}_ne_dit_plus_que_l_en_tete_d_un_prompt_l_emporte" 1 "" grep -niE "en-tête d'un prompt l'emporte" <(lire_depot "$depot" "$rp7_f")
  verifier "ca50_${rp7_n}_ne_met_pas_outils_modele_ou_effort_dans_l_en_tete" 1 "" grep -nE "(outils|modèle|effort|tools|model)[^.|]*(dans|de) l.en-tête" <(lire_depot "$depot" "$rp7_f" | grep -v 'pas dans l.en-tête')
done
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
