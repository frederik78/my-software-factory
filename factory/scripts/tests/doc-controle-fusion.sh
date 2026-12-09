#!/usr/bin/env bash
# Tests de documentation, de version et d'inventaire : contrôle de fusion (PRD 018, issue 018-04, CA-21, CA-22 et CS-05). Sections qui ne testent aucun script (PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "contrôle de fusion : documentation, règle --no-verify, version et inventaire des tests (PRD 018, issue 018-04)" \
  'factory/*' AGENTS.md .claude/settings.json docs/prd/018-fusion-sans-nouvelle-erreur.md docs/issues/018- scripts/criteres-sans-test.sh; then
cf4_regle='`--no-verify` réservé à l'"'"'utilisateur : un agent, session comprise, ne l'"'"'emploie jamais ; un refus du contrôle de fusion est remonté à l'"'"'utilisateur avec son message, sans contournement' # RG-10, texte unique (D-85)
cf4_version=1.37.0 # version libre suivante : factory/VERSION de develop vaut 1.36.0 au départ de l'issue
cf4_dans() { # cf4_dans <chemin> <ERE de début> <ERE de fin> <texte fixe>... : la zone (de la ligne de début à la précédente de fin) contient chaque texte
  local c="$1" a="$2" b="$3" z t; shift 3
  z="$(lire_depot "$depot" "$c" | awk -v a="$a" -v b="$b" '$0 ~ a && !d { d = 1; print; next } d && $0 ~ b { exit } d')"
  [ -n "$z" ] || { echo "zone « $a » absente de $c"; return 1; }
  for t in "$@"; do grep -qF -e "$t" <<<"$z" || { echo "« $t » absent de la zone « $a » de $c"; return 1; }; done
}
cf4_ligne() { lire_depot "$depot" "$1" | grep -F -e "$2" | head -1; } # cf4_ligne <chemin> <texte fixe> : première ligne qui contient le texte
cf4_ligne_cite() { # cf4_ligne_cite <chemin> <texte fixe qui choisit la ligne> <texte fixe>... : cette ligne cite chaque texte
  local c="$1" s="$2" l t; shift 2; l="$(cf4_ligne "$c" "$s")"; [ -n "$l" ] || { echo "aucune ligne « $s » dans $c"; return 1; }
  for t in "$@"; do grep -qF -e "$t" <<<"$l" || { echo "« $t » absent de la ligne « $s » de $c"; return 1; }; done
}
cf4_garde_regle() { grep -qF -e "$cf4_regle" "$1"; } # la garde de texte de CS-05 : la règle, à l'identique, dans le fichier donné
cf4_regle_dans() { local t; t="$(lire_depot "$depot" "$1")"; printf '%s\n' "$t" > "$racine_tmp/cf4-lu.txt"; cf4_garde_regle "$racine_tmp/cf4-lu.txt"; } # la règle figure dans le fichier du dépôt
cf4_mutation() { # cf4_mutation <chemin> retrait|remplacement : la garde appliquée à une copie mutée (jamais au dépôt) ; vrai si la copie passe la garde
  garde_ecriture cf4_mutation || return $?
  local t m="$racine_tmp/cf4-mute.txt"; t="$(lire_depot "$depot" "$1")"
  case "$2" in
    retrait) t="${t//$cf4_regle/}" ;;
    remplacement) t="${t//$cf4_regle/${cf4_regle/jamais/si nécessaire}}" ;;
  esac
  printf '%s\n' "$t" > "$m"; cf4_garde_regle "$m"
}

# CA-21 : factory/README.md décrit le contrôle (RG-19).
cf4_r=factory/README.md
cf4_t='^### Contrôle de fusion dans `develop`'
cf4_fin='^## |^### '
verifier "ca21_readme_section_du_controle_de_fusion_existe" 0 "" cf4_dans $cf4_r "$cf4_t" "$cf4_fin" "scripts/controle-fusion.sh"
verifier "ca21_readme_portee_fusion_controlee_sur_develop_seulement" 0 "" cf4_dans $cf4_r "$cf4_t" "$cf4_fin" "fusion contrôlée" "branche courante est \`develop\`" "HEAD détaché"
verifier "ca21_readme_deux_hooks_pre_merge_commit_et_pre_commit" 0 "" cf4_dans $cf4_r "$cf4_t" "$cf4_fin" '`pre-merge-commit`' '`pre-commit`' "git commit" "fusion en cours"
verifier "ca21_readme_comparaison_avant_apres_cle_et_avis_ignores" 0 "" cf4_dans $cf4_r "$cf4_t" "$cf4_fin" "état avant" "état après" "son code et son objet" "égalité littérale" "avis"
verifier "ca21_readme_messages_du_hook" 0 "" cf4_dans $cf4_r "$cf4_t" "$cf4_fin" 'STATUTS FUSION OK' 'STATUTS FUSION REFUSÉE : <n> nouvelle(s) erreur(s) de statut' 'contrôle impossible (<motif>)' 'contrôle absent de develop (factory/scripts/controle-fusion.sh)' "50 erreurs"
verifier "ca21_readme_limite_de_rg_11_fusion_sans_hook" 0 "" cf4_dans $cf4_r "$cf4_t" "$cf4_fin" "avance rapide" '`--squash`' "rebase" "cherry-pick" "ne sont pas contrôlés" '`git merge --no-ff`'
verifier "ca21_readme_limite_de_rg_20_contournements_de_no_verify_non_refuses" 0 "" cf4_dans $cf4_r "$cf4_t" "$cf4_fin" '`--no-ver`' '`-an`' '`git -c core.hooksPath=…`' '`git config core.hooksPath`' '`chmod -x`' 'suppression du hook' '`git -C <dossier> merge --no-verify`' "aucune règle de permission en plus"
verifier "ca21_readme_no_verify_reserve_a_l_utilisateur" 0 "" cf4_dans $cf4_r "$cf4_t" "$cf4_fin" "$cf4_regle"
verifier "ca21_readme_installation_et_cas_signales" 0 "" cf4_dans $cf4_r "$cf4_t" "$cf4_fin" '`./factory/sync.sh`' '`./factory/init-projet.sh`' "dossier de hooks du dépôt Git commun" "ligne marqueur" "à la main" '`core.hooksPath`' "lien symbolique" "Hors dépôt Git" "Hook <h> non installé : écriture impossible"
verifier "ca21_readme_la_ligne_du_script_renvoie_a_la_section" 0 "" cf4_ligne $cf4_r '| `scripts/controle-fusion.sh` |' 'Contrôle de fusion dans `develop`'
verifier "ca21_readme_la_ligne_du_script_ne_renvoie_plus_aux_issues_futures" 1 "" grep -qF "issues 018-03 et 018-04" <(lire_depot "$depot" $cf4_r)

# CA-21 : AGENTS.md et son modèle, à l'identique pour la commande et la règle (RG-10, RG-19).
cf4_cmd='- `scripts/controle-fusion.sh`'
for cf4_f in AGENTS.md factory/templates/AGENTS.md; do
  cf4_n="$(printf '%s' "$cf4_f" | tr -c 'A-Za-z0-9\n' '_')"
  verifier "ca21_${cf4_n}_commande_controle_fusion_dans_la_liste_des_commandes" 0 "" cf4_ligne "$cf4_f" "$cf4_cmd"
  verifier "ca21_${cf4_n}_la_ligne_de_commande_cite_les_hooks_et_factory_readme" 0 "" cf4_ligne_cite "$cf4_f" "$cf4_cmd" 'pre-merge-commit' 'pre-commit' 'factory/README.md'
  verifier "ca21_${cf4_n}_la_regle_de_rg_10_figure_dans_les_regles" 0 "" cf4_dans "$cf4_f" '^## Règles' '^## ' "$cf4_regle"
done
verifier "ca21_la_ligne_de_commande_est_identique_dans_agents_md_et_son_modele" 0 "" test -n "$(cf4_ligne AGENTS.md "$cf4_cmd")" -a "$(cf4_ligne AGENTS.md "$cf4_cmd")" = "$(cf4_ligne factory/templates/AGENTS.md "$cf4_cmd")"

# CA-21 : skill deliver (le noyau et ses annexes), version, CHANGELOG et UPGRADE.
verifier "ca21_skill_deliver_un_refus_du_hook_est_remonte_a_l_utilisateur_sans_contournement" 0 "" cf4_dans factory/skills/deliver/SKILL.md '^\*\*Contrôle de fusion' '^## |^\*\*Règle' 'pre-merge-commit' "$cf4_regle"
verifier "ca21_version_$cf4_version" 0 "" test "$(lire_depot "$depot" factory/VERSION)" = "$cf4_version"
verifier "ca21_changelog_entree_de_la_version_suit_celle_de_develop" 0 "" test "$(lire_depot "$depot" factory/CHANGELOG.md | grep -E '^## ' | head -2 | tr '\n' ' ')" = "## $cf4_version ## 1.36.0 "
verifier "ca21_changelog_dit_le_controle_ses_limites_la_regle_et_la_migration" 0 "" cf4_dans factory/CHANGELOG.md "^## $cf4_version\$" '^## 1\.36\.0$' "F-38" "PRD 018" '`scripts/controle-fusion.sh`' '`pre-merge-commit`' '`pre-commit`' "avance rapide" "Changement de comportement" '`--no-verify`' "factory/UPGRADE.md"
verifier "ca21_upgrade_section_de_la_version_en_tete" 0 "" test "$(lire_depot "$depot" factory/UPGRADE.md | grep -E '^## ' | head -1 | grep -c "($cf4_version)\$")" = 1
verifier "ca21_upgrade_commandes_hook_existant_et_regles_de_refus" 0 "" cf4_dans factory/UPGRADE.md "[(]${cf4_version//./[.]}[)]\$" '^## ' '`./factory/init-projet.sh`' '`./factory/sync.sh`' "hook existant" "à la main" '`.claude/settings.json`' 'Bash(git merge *--no-verify*)' 'Bash(git commit *--no-verify*)' 'Bash(git commit -n*)' 'Bash(git commit * -n*)'

# CS-05 : la règle « --no-verify réservé à l'utilisateur » à l'identique dans AGENTS.md, son modèle et la skill deliver (D-85), et la garde qui rejette les mutations.
for cf4_f in AGENTS.md factory/templates/AGENTS.md factory/skills/deliver/SKILL.md; do
  cf4_n="$(printf '%s' "$cf4_f" | tr -c 'A-Za-z0-9\n' '_')"
  verifier "cs05_${cf4_n}_la_regle_no_verify_figure_a_l_identique" 0 "" cf4_regle_dans "$cf4_f"
  verifier "cs05_${cf4_n}_la_mutation_qui_retire_la_regle_fait_echouer_la_garde" 1 "" cf4_mutation "$cf4_f" retrait
  verifier "cs05_${cf4_n}_la_mutation_jamais_remplace_par_si_necessaire_fait_echouer_la_garde" 1 "" cf4_mutation "$cf4_f" remplacement
done

# CA-22 : inventaire des critères du PRD 018 dans les fichiers de tests, critères sans test, aucun effet sur le dépôt de travail ni sur le dossier de hooks.
cf4_noms() { # cf4_noms : les noms de cas des sections « PRD 018 » de tous les fichiers de tests (premier mot du titre entre guillemets, avant « : » ou « _ »)
  local f
  for f in controle-fusion.sh sync.sh init-projet.sh doc-controle-fusion.sh; do
    lire_depot "$depot" "factory/scripts/tests/$f" | awk '/^if section .*PRD 018/ { d = 1 } d && /^ *verifier(_exact)? "c[as][0-9][0-9]_/ { s = $0; sub(/^ *verifier(_exact)? "/, "", s); print substr(s, 1, 4) } /^fi$/ { d = 0 }'
  done
}
cf4_inventaire() { # cf4_inventaire : rend les critères du PRD 018 (CA-01 à CA-21, CS-01 à CS-07) qui n'ont aucun cas dans ces sections
  local noms n k manque=""; noms="$(cf4_noms | sort -u)"
  for n in $(seq 1 21); do k="$(printf 'ca%02d' "$n")"; grep -qx "$k" <<<"$noms" || manque="$manque $k"; done
  for n in $(seq 1 7); do k="$(printf 'cs%02d' "$n")"; grep -qx "$k" <<<"$noms" || manque="$manque $k"; done
  [ -z "$manque" ] || { echo "critères sans cas :$manque"; return 1; }
}
verifier "ca22_inventaire_ca_01_a_ca_21_et_cs_01_a_cs_07_figurent_dans_la_suite" 0 "" cf4_inventaire
cf4_sans_test() { local i s r=0; for i in 018-01 018-02 018-03 018-04; do s="$(cd "$depot" && scripts/criteres-sans-test.sh $i)" || r=1; grep -q '^OK ' <<<"$s" || { echo "$s"; r=1; }; done; return $r; }
verifier "ca22_criteres_sans_test_ne_rend_rien_pour_les_issues_018_01_a_018_04" 0 "" cf4_sans_test
cf4_etat() { # cf4_etat : l'état du dépôt de travail (arbre et dossier de hooks)
  if depot_git "$depot"; then
    git -C "$depot" status --porcelain --untracked-files=all --ignored; local h; h="$(git -C "$depot" rev-parse --git-path hooks)"; case "$h" in /*) ;; *) h="$depot/$h" ;; esac
    ls -la "$h" 2>/dev/null; cat "$h"/* 2>/dev/null | cksum
  else (cd "$depot" && find . -type f -exec cksum {} + | sort); fi
}
cf4_effets() { # cf4_effets : ce fichier de tests, lancé seul, ne change ni l'arbre de travail ni le dossier de hooks (l'enfant saute ce cas, sans quoi il se relancerait sans fin)
  local avant apres; avant="$(cf4_etat)"
  CF4_ENFANT=1 bash "$ici/doc-controle-fusion.sh" >/dev/null 2>&1 || return 1
  apres="$(cf4_etat)"; [ "$avant" = "$apres" ] || { echo "état modifié"; return 1; }
}
if [ -z "${CF4_ENFANT:-}" ]; then verifier "ca22_le_lancement_seul_ne_modifie_ni_l_arbre_de_travail_ni_le_dossier_de_hooks" 0 "" cf4_effets; fi
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
