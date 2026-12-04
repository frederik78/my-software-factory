#!/usr/bin/env bash
# Tests de l'outil factory/scripts/tests/reprise-branches.sh, inchangé et déclaré dans run.sh (PRD 007, 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

# PRD 007, issue 007-03 : reprise des issues existantes au champ branche vide (procédure factory/scripts/tests/reprise-branches.sh), documentation, version, tests réunis.
if section "reprise du champ branche des issues existantes, documentation et version (PRD 007, issue 007-03)" factory/scripts/config-factory.sh factory/scripts/lib-config.sh \
  AGENTS.md docs/issues docs/issues/ docs/issues/007-03-reprise-documentation-version.md docs/issues/007-79-x.md docs/issues/007-81-x.md \
  docs/issues/007-82-x.md docs/issues/007-83-x.md docs/issues/007-84-x.md docs/issues/007-85-x.md docs/issues/007-86-x.md docs/issues/007-87-x.md \
  docs/issues/007-88-x.md docs/issues/007-89-x.md docs/issues/007-90-x.md factory/ factory/CHANGELOG.md factory/README.md factory/UPGRADE.md \
  factory/VERSION factory/scripts/lib-besoins.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table \
  factory/scripts/tests/reprise-branches.sh factory/templates/AGENTS.md scripts/statuts.sh; then
rp_outil="$ici/reprise-branches.sh"
rp_fusion() { # rp_fusion <message> : un commit de fusion dans develop, avec ce message (la branche fusionnée est supprimée, comme après une PR)
  garde_ecriture rp_fusion || return $?
  gd_ checkout -q -b rp-tmp && gd_ commit -q --allow-empty -m x && gd_ checkout -q develop && gd_ merge -q --no-ff -m "$1" rp-tmp && git branch -q -D rp-tmp
}
rp_lancer() { "$rp_outil" "$@" > "$racine_tmp/rp.out" 2> "$racine_tmp/rp.err"; rp_code=$?; } # rp_lancer [--ecrire] : la procédure dans le dépôt courant
rp_lignes_changees() { diff "$racine_tmp/rp-avant/$1" "docs/issues/$1" | grep -c '^[<>]'; } # rp_lignes_changees <fichier> : lignes retirées et ajoutées par la reprise
# cs04 : noms de branche et messages de fusion hostiles : aucun n'est écrit, le fichier reste intact, l'issue est nommée « NON VERIFIE » (à reporter dans les Notes).
pr_depot
rp_fixture="$PWD"
a17_issue 007-71 "En cours" "branche:"; git branch 'feat/007-71-$(touch${IFS}marque)'
a17_issue 007-72 "Fait" "branche:"; rp_fusion "Merge branch 'feat/007-72-a;touch marque' into develop"
a17_issue 007-73 "Fait" "branche:"; rp_fusion "Merge branch 'feat/007-73-a..b' into develop"
a17_issue 007-74 "Fait" "branche:"; rp_fusion "Merge branch 'feat/007-74-$(printf 'a%.0s' $(seq 1 200))' into develop"
a17_issue 007-75 "Fait" "branche:"; rp_fusion "Merge branch '007-75-sans-type' into develop"
a17_issue 007-76 "Fait" "branche:"; rp_fusion "Merge branch 'feat/007-76-a b' into develop"
a17_issue 007-77 "En revue" "branche:"; git branch 'feat/007-77-a;touch${IFS}marque'
a17_issue 007-78 "Fait" "branche:"; rp_fusion "Merge branch 'feat/007-78-*' into develop"
a17_issue 007-79 "En cours" "branche:"; git branch feat/007-79-a; git branch feat/007-79-b
# Témoins : un nom vérifié de chaque source est écrit (fusion dans develop, branche locale existante, branche prévue d'une issue non démarrée).
a17_issue 007-81 "Fait" "branche:"; rp_fusion "Merge branch 'feat/007-81-ok' into develop"
a17_issue 007-82 "En cours" "branche:"; git branch feat/007-82-ok
a17_issue 007-83 "À faire" "branche:"
# Borne de 200 caractères (BRANCHE_LONGUEUR_MAX) : 12 caractères de « feat/007-8x- » plus la suite ; 200 exactement est retenu, 201 est refusé.
rp_nom200="feat/007-84-$(printf 'b%.0s' $(seq 1 188))"; rp_nom201="feat/007-85-$(printf 'a%.0s' $(seq 1 189))"
a17_issue 007-84 "Fait" "branche:"; rp_fusion "Merge branch '$rp_nom200' into develop"
a17_issue 007-85 "Fait" "branche:"; rp_fusion "Merge branch '$rp_nom201' into develop"
# Écriture limitée à l'en-tête : une ligne « branche: » des Notes reste telle quelle.
a17_issue 007-86 "Fait" "branche:" "branche: feat/007-86-notes"; rp_fusion "Merge branch 'feat/007-86-ok' into develop"
# Fin de ligne CRLF sur la ligne branche : seule cette ligne change, et garde son CR. Un fichier entièrement en CRLF a un en-tête non fermé pour
# lib-issues.sh (« --- » exact) : il n'est pas écrit. Une ligne « ---\r » au milieu de l'en-tête ne le ferme pas (même lecture que lib-issues.sh).
a17_issue 007-87 "Fait" $'branche:\r'; rp_fusion "Merge branch 'feat/007-87-ok' into develop"
a17_issue 007-89 "Fait" "branche:"; awk '{ printf "%s\r\n", $0 }' docs/issues/007-89-x.md > rp.tmp && mv rp.tmp docs/issues/007-89-x.md; rp_fusion "Merge branch 'feat/007-89-ok' into develop"
a17_issue 007-90 "Fait" $'---\r\nbranche:'; rp_fusion "Merge branch 'feat/007-90-ok' into develop"
# Champ absent de l'en-tête : rien n'est ajouté, même avec une fusion qui le désigne.
a17_issue 007-88 "Fait" ""; rp_fusion "Merge branch 'feat/007-88-ok' into develop"
rm -rf "$racine_tmp/rp-avant"; cp -R docs/issues "$racine_tmp/rp-avant"
rp_lancer --ecrire
verifier "cs04_reprise : code 0, rien sur la sortie d'erreur, le fichier « marque » n'existe pas" 0 "" test "$rp_code|$(wc -c < "$racine_tmp/rp.err" | tr -d ' ')|$([ -e marque ] && echo existe)" = "0|0|"
verifier "cs04_reprise : aucun nom hostile écrit (\$(…), ;, espace, .., plus de 200 caractères, 201 caractères, sans préfixe <type>/, *, deux candidats, champ absent, fichier en CRLF) : les 12 fichiers sont intacts" 0 "" test "$(for rp_i in 71 72 73 74 75 76 77 78 79 85 88 89; do cmp -s "$racine_tmp/rp-avant/007-$rp_i-x.md" "docs/issues/007-$rp_i-x.md" && printf o; done)" = "oooooooooooo"
rp_non_verifies_attendus() { # les lignes « NON VERIFIE » attendues, raison comprise, dans l'ordre des fichiers
  local rp_i; for rp_i in 71 72 73 74 75 76 77 78; do echo "NON VERIFIE docs/issues/007-$rp_i-x.md : nom non vérifié"; done
  echo "NON VERIFIE docs/issues/007-79-x.md : plusieurs candidats"
  echo "NON VERIFIE docs/issues/007-85-x.md : nom non vérifié"
  echo "NON VERIFIE docs/issues/007-88-x.md : champ absent de l'en-tête"
  echo "NON VERIFIE docs/issues/007-89-x.md : en-tête non fermé"
}
verifier "cs04_reprise : chaque issue non retenue est nommée sur une ligne « NON VERIFIE <fichier> : <raison> », raison exacte (nom non vérifié, plusieurs candidats, champ absent de l'en-tête, en-tête non fermé), aucune autre" 0 "" diff <(rp_non_verifies_attendus) <(grep -a '^NON VERIFIE ' "$racine_tmp/rp.out")
verifier "cs04_reprise : aucun nom hostile n'est recopié dans la sortie" 0 "" test "$(grep -a -c -e touch -e '\.\.' -e sans-type -e aaaaaaaaaa -e '-a b' -e '\*' "$racine_tmp/rp.out")" = 0
verifier "cs04_reprise : témoins écrits, une seule ligne changée chacun (fusion dans develop, branche locale, branche prévue d'une issue À faire) ; récapitulatif" 0 "" test "$(grep -c -x 'branche: feat/007-81-ok' docs/issues/007-81-x.md)$(grep -c -x 'branche: feat/007-82-ok' docs/issues/007-82-x.md)$(grep -c -x 'branche: feat/007-83-x' docs/issues/007-83-x.md)|$(rp_lignes_changees 007-81-x.md)$(rp_lignes_changees 007-82-x.md)$(rp_lignes_changees 007-83-x.md)|$(tail -1 "$racine_tmp/rp.out")" = "111|222|REPRISE : 7 retenu(s), 12 non vérifié(s)"
verifier "cs04_reprise : borne de 200 caractères : le nom de ${#rp_nom200} caractères est retenu et écrit, celui de ${#rp_nom201} n'est pas écrit" 0 "" test "${#rp_nom200}|${#rp_nom201}|$(grep -c -x -F "branche: $rp_nom200" docs/issues/007-84-x.md)|$(rp_lignes_changees 007-84-x.md)|$(cmp -s "$racine_tmp/rp-avant/007-85-x.md" docs/issues/007-85-x.md && echo intact)" = "200|201|1|2|intact"
verifier "cs04_reprise : écriture limitée à l'en-tête : la ligne « branche: » des Notes reste intacte, seule celle de l'en-tête est écrite" 0 "" test "$(grep -c -x 'branche: feat/007-86-ok' docs/issues/007-86-x.md)|$(grep -c -x 'branche: feat/007-86-notes' docs/issues/007-86-x.md)|$(rp_lignes_changees 007-86-x.md)" = "1|1|2"
verifier "cs04_reprise : ligne « --- » suivie d'un CR au milieu de l'en-tête : le champ qui la suit est écrit (RETENU), comme lib-issues.sh le lit" 0 "" test "$(grep -c -x 'branche: feat/007-90-ok' docs/issues/007-90-x.md)|$(rp_lignes_changees 007-90-x.md)|$(grep -a -c -x -F 'RETENU docs/issues/007-90-x.md feat/007-90-ok : fusion dans develop '"$(git log -1 --format=%h --grep="feat/007-90-ok" develop)" "$racine_tmp/rp.out")" = "1|2|1"
verifier "cs04_reprise : fin de ligne CRLF conservée : la ligne écrite garde son CR, aucune autre ligne ne change" 0 "" test "$(grep -c -x -F "branche: feat/007-87-ok"$'\r' docs/issues/007-87-x.md)|$(rp_lignes_changees 007-87-x.md)|$(tr -cd '\r' < docs/issues/007-87-x.md | wc -c | tr -d ' ')" = "1|2|$(tr -cd '\r' < "$racine_tmp/rp-avant/007-87-x.md" | wc -c | tr -d ' ')"

# ca15 : après la reprise, aucun champ branche vide dans les en-têtes de docs/issues/ (hors modèle et README), sauf les issues nommées « NON VERIFIE » dans les Notes de 007-03 ;
# statuts.sh n'émet aucun A17 sur ce dépôt.
rp_issues_depot() { # rp_issues_depot : chemins des fichiers d'issue du dépôt (HEAD, ou fichiers hors dépôt git)
  if depot_git "$depot"; then git -C "$depot" ls-tree --name-only HEAD docs/issues/; else ( cd "$depot" && ls docs/issues/ | sed 's|^|docs/issues/|' ); fi | grep -E '^docs/issues/[0-9][^/]*\.md$'
}
rp_notes_0703() { lire_depot "$depot" docs/issues/007-03-reprise-documentation-version.md | awk '/^## Notes/ { p = 1 } p'; }
# rp_champ_vide < fichier : vrai si le champ branche de l'en-tête est absent ou vide (espaces, tabulation, CR, guillemets de bord retirés).
# Normalisation refaite ici à dessein, sans lib-issues.sh : c'est l'oracle du test, écrit d'après la définition de « vide » du PRD 007 (absent, vide,
# espaces, guillemets vides) ; réutiliser la lecture de lib-issues.sh rendrait le contrôle aveugle à une erreur de cette lecture.
rp_champ_vide() {
  awk 'NR == 1 { if ($0 !~ /^---\r?$/) exit 2; next } /^---\r?$/ { exit } index($0, "branche:") == 1 { v = substr($0, 9); gsub(/^[ \t"'\'']+|[ \t\r"'\'']+$/, "", v); r = (v == "") ? 0 : 1; trouve = 1; exit }
       END { if (!trouve) exit 0; exit r }'
}
rp_vides() { # rp_vides : issues du dépôt au champ vide qui ne sont pas nommées « NON VERIFIE » dans les Notes de 007-03
  local f; for f in $(rp_issues_depot); do
    lire_depot "$depot" "$f" | rp_champ_vide && ! rp_notes_0703 | grep_entier -F "NON VERIFIE $f " && echo "$f"
  done; return 0
}
rp_vides_liste="$(rp_vides | paste -sd" " -)"
# Plancher de 30 issues : le dépôt en a bien plus (68 au 2026-11-28) ; une liste vide ou tronquée (chemin ou lecture de HEAD cassés) rendrait
# « aucun vide » vrai sans rien contrôler.
verifier "ca15_reprise : aucun champ branche vide dans les $(rp_issues_depot | wc -l | tr -d ' ') issues de docs/issues/ (hors issues nommées non vérifiées) ; vides :${rp_vides_liste:- aucun}" 0 "" test -z "$rp_vides_liste" -a "$(rp_issues_depot | wc -l | tr -d ' ')" -ge 30
"$depot/scripts/statuts.sh" > "$racine_tmp/rp-st.out" 2> /dev/null
verifier "ca15_reprise : scripts/statuts.sh du dépôt n'émet aucun A17 (récapitulatif présent)" 0 "" test "$(grep -a -c '^AVIS A17 ' "$racine_tmp/rp-st.out")|$(grep -a -c '^STATUTS : ' "$racine_tmp/rp-st.out")" = "0|1"
verifier "ca15_mutation : un champ vide (lu par rp_champ_vide) est bien détecté" 0 "" rp_champ_vide <<<$'---\nid: 001-01\nbranche: ""\r\n---'
verifier "ca15_mutation : un champ rempli n'est pas pris pour vide" 1 "" rp_champ_vide <<<$'---\nid: 001-01\nbranche: feat/001-01-x\n---'
# ca16 : le commit de reprise (sujet « docs: reprise du champ branche … (007-03) ») ne change que la ligne branche de chaque issue ; chaque valeur a la forme
# <type>/<id>-… en [A-Za-z0-9._/-] et figure dans les Notes de 007-03 avec sa preuve (fusion dans develop : le commit cité porte bien « Merge branch '<valeur>' »).
rp_commit() { git -C "$depot" log --format='%H %s' HEAD | awk '$2 == "docs:" && index($0, "reprise du champ branche") && index($0, "(007-03)") { print $1 }'; }
rp_reprise_ok() { # rp_reprise_ok : contrôle CA-16 du commit de reprise ; écrit la cause d'un échec
  local c f id val lignes n=0 h ligne_note
  c="$(rp_commit)"; [ "$(printf '%s' "$c" | grep -c .)" = 1 ] || { echo "commit de reprise : $(printf '%s' "$c" | grep -c .) trouvé(s)"; return 1; }
  for f in $(git -C "$depot" diff-tree --no-commit-id --name-only -r "$c"); do
    n=$((n + 1))
    case "$f" in docs/issues/[0-9]*.md) ;; *) echo "$f hors des issues"; return 1 ;; esac
    id="$(basename "$f" | grep -oE '^[0-9]{3}-[0-9]{2}')"
    lignes="$(git -C "$depot" show -U0 --format= "$c" -- "$f" | grep -E '^[-+]' | grep -vE '^(---|\+\+\+) ')"
    [ "$(printf '%s\n' "$lignes" | grep -c .)" = 2 ] && printf '%s\n' "$lignes" | head -1 | grep_entier -E '^-branche:[[:space:]]*$' || { echo "$f : autre ligne changée"; return 1; }
    val="$(printf '%s\n' "$lignes" | sed -n '2s/^+branche: //p')"
    printf '%s' "$val" | grep_entier -E "^(feat|fix|docs|refactor|test|build)/$id-[A-Za-z0-9._/-]+\$" && [ "${val#*..}" = "$val" ] || { echo "$f : valeur de forme invalide"; return 1; }
    ligne_note="$(rp_notes_0703 | grep -F "reprise : $id branche: $val ; preuve : fusion dans develop ")"
    h="$(printf '%s' "$ligne_note" | sed -n 's/.*preuve : fusion dans develop \([0-9a-f]\{7,40\}\) .*/\1/p')"
    [ -n "$h" ] && [ "$(git -C "$depot" log -1 --format=%s "$h" 2>/dev/null)" = "Merge branch '$val' into develop" ] || { echo "$f : preuve absente des Notes ou fausse"; return 1; }
  done
  [ "$n" -ge 1 ] || { echo "commit de reprise sans fichier"; return 1; }
}
if depot_git "$depot"; then verifier "ca16_reprise : seule la ligne branche change, valeur <type>/<id>-… vérifiée, consignée dans les Notes de 007-03 avec sa preuve (message de fusion dans develop)" 0 "" rp_reprise_ok
else ok "ca16_non vérifiable hors dépôt git (copie sans historique)"; fi

# ca17 : documentation de l'avis A17 (RG-13) : ligne du catalogue (texte exact de la section 2.2 du PRD), description de statuts.sh dans le README, en-tête du script, ligne d'AGENTS.md.
rp_readme="$(lire_depot "$depot" factory/README.md)"
rp_catalogue='| A17 | avis | `issue <id>` | `<statut> sans champ branche renseigné` |'
rp_ligne_statuts() { grep -F '| `scripts/statuts.sh [--table]` |' <<<"$rp_readme" | sed "${1:-}"; } # rp_ligne_statuts [sed] : la ligne de statuts.sh dans le tableau des commandes du README (mutée)
rp_desc_statuts='avis A17 pour une issue démarrée et non terminée (statut `En cours` ou `En revue`) dont le champ `branche:` est vide (1.29.0)'
rp_entete_statuts="$(lire_depot "$depot" factory/scripts/statuts.sh | sed -n '1,/^set -/p')"
verifier "ca17_factory/README.md : la ligne A17 du catalogue des messages porte le texte exact du PRD, une fois" 0 "" test "$(grep -c -x -F -- "$rp_catalogue" <<<"$rp_readme")" = 1
verifier "ca17_mutation : un texte d'A17 reformulé dans le catalogue est rejeté" 1 "" test "$(sed 's/sans champ branche renseigné/sans branche renseignée/' <<<"$rp_readme" | grep -c -x -F -- "$rp_catalogue")" = 1
verifier "ca17_factory/README.md : la description de scripts/statuts.sh cite l'avis A17 et sa condition" 0 "" contient "$(rp_ligne_statuts)" "$rp_desc_statuts"
verifier "ca17_mutation : une condition d'A17 inversée (issue terminée) dans la description est rejetée" 1 "" contient "$(rp_ligne_statuts 's/démarrée et non terminée/terminée/')" "$rp_desc_statuts"
verifier "ca17_en-tête de statuts.sh : codes « avis A01 à A19 »" 0 "" contient "$rp_entete_statuts" "avis A01 à A19"
verifier "ca17_en-tête de statuts.sh : A17 décrit (issue démarrée et non terminée au champ branche vide)" 0 "" contient "$rp_entete_statuts" "issue démarrée et non terminée au champ branche vide (A17)"
for rp_f in AGENTS.md factory/templates/AGENTS.md; do
  verifier "ca17_$rp_f : la ligne de scripts/statuts.sh énumère les avis A01 à A19" 0 "" contient "$(lire_depot "$depot" "$rp_f" | grep -F -e '- `scripts/statuts.sh')" "avis A01 à A19"
done

# ca18 : version suivante libre 1.29.0 (1.27.0 et 1.28.0 sont prises par d'autres besoins), entrée du CHANGELOG et section d'UPGRADE (consigne de remplissage, A17,
# migration « remplacer factory/ », aucune migration de données), nouveauté dans le README. Les tests de place comparent la version à ses voisines : une version
# publiée ensuite au-dessus (1.30.0) ne les rend pas faux.
rp_v="$(lire_depot "$depot" factory/VERSION | head -n1)"; rp_cl="$(lire_depot "$depot" factory/CHANGELOG.md)"; rp_upgrade="$(lire_depot "$depot" factory/UPGRADE.md)"
rp_entree="$(awk '/^## /{p = ($0 == "## 1.29.0")} p' <<<"$rp_cl")"
rp_up="$(awk -v v="(1.29.0)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p' <<<"$rp_upgrade")"
rp_version_ok() { plus_recente_ou_egale "$1" "1.29.0" && [ "$1" = "$(titres_de_version <<<"$rp_cl" | head -n1)" ]; } # au moins 1.29.0 et version de la première entrée du CHANGELOG
verifier "ca18_factory/VERSION ($rp_v) est au moins 1.29.0 et celle de la première entrée du CHANGELOG" 0 "" rp_version_ok "$rp_v"
verifier "ca18_mutation : une version 1.28.0 est rejetée" 1 "" rp_version_ok 1.28.0
verifier "ca18_le CHANGELOG a une entrée 1.29.0, une seule fois" 0 "" test "$(grep -c -x '## 1.29.0' <<<"$rp_cl")" = 1
verifier "ca18_l'entrée 1.29.0 du CHANGELOG n'est précédée que de versions plus récentes ni suivie que de plus anciennes" 0 "" version_a_sa_place 1.29.0 "$rp_cl"
verifier "ca18_robustesse : une entrée 1.30.0 en tête du CHANGELOG garde 1.29.0 à sa place" 0 "" version_a_sa_place 1.29.0 "$(printf '# Historique des versions\n\n## 1.30.0\n- suivante\n\n%s\n' "$(sed 1d <<<"$rp_cl")")"
verifier "ca18_mutation : une entrée plus ancienne (1.28.9) placée avant 1.29.0 est rejetée" 1 "" version_a_sa_place 1.29.0 "$(printf '## 1.28.9\n- x\n\n%s\n' "$rp_cl")"
for rp_m in '`branche: feat/<prd>-<nn>-<slug>`' 'à la création' '`<type>/<id>-<slug>`' 'avis A17' '`<statut> sans champ branche renseigné`' 'démarrée et non terminée' 'jamais une erreur' 'reprise' 'Migration : remplacer `factory/`' 'Aucune migration de données'; do
  verifier "ca18_entrée 1.29.0 du CHANGELOG : « $rp_m »" 0 "" contient "$rp_entree" "$rp_m"
done
verifier "ca18_entrée 1.29.0 du CHANGELOG : le catalogue des avis va de A01 à A18 (A18 publié en 1.27.0), aucune plage close à A17" 0 "" test "$(grep -c "A01 à A18" <<<"$rp_entree")|$(grep -c "A01 à A17" <<<"$rp_entree")" = "1|0"
verifier "ca18_factory/UPGRADE.md : une section 1.29.0, à sa place (précédée de versions plus récentes seulement)" 0 "" version_a_sa_place 1.29.0 "$rp_upgrade"
verifier "ca18_robustesse : une section 1.30.0 en tête d'UPGRADE garde 1.29.0 à sa place" 0 "" version_a_sa_place 1.29.0 "$(printf '## Suivante (1.30.0)\nx\n\n%s\n' "$rp_upgrade")"
for rp_m in 'Remplacez `factory/`' 'Aucune migration de données' 'A17' '`docs/issues/_template.md`' '`branche: feat/<prd>-<nn>-<slug>`'; do
  verifier "ca18_factory/UPGRADE.md, section 1.29.0 : « $rp_m »" 0 "" contient "$rp_up" "$rp_m"
done
verifier "ca18_factory/README.md mentionne la nouveauté (Champ branche rempli à la création, 1.29.0)" 0 "" test "$(grep -c -x -F '**Champ branche rempli à la création et avis A17 (1.29.0)**' <<<"$rp_readme")" = 1

# ca19 : les cas de CA-01 à CA-18 et CS-01 à CS-04 du PRD 007 figurent dans les sections du PRD 007 de cette suite (de la ligne « if section … (PRD 007, issue 007-0x) »
# jusqu'à la section d'un autre PRD), chacun nommé par son identifiant ; la suite isole Git (configuration globale et système, HOME) et travaille dans des dépôts jetables.
rp_criteres_manquants() { # rp_criteres_manquants <texte de run.sh> : identifiants du PRD 007 sans cas nommé dans ses sections
  local noms c
  noms="$(awk 'index($0, "if section \"") == 1 && index($0, "(PRD 007, issue 007-0") { p = 1 } /^# PRD / && !index($0, "PRD 007") { p = 0 } p' <<<"$1" \
    | grep -oE '(verifier|verdict_cas|st_cas|ok) "(ca|cs)[0-9]{2}_' | sed 's/.*"//' | sort -u)"
  for c in ca01 ca02 ca03 ca04 ca05 ca06 ca07 ca08 ca09 ca10 ca11 ca12 ca13 ca14 ca15 ca16 ca17 ca18 cs01 cs02 cs03 cs04; do
    grep -qx "${c}_" <<<"$noms" || printf '%s ' "$c"
  done
}
rp_suite="$(lire_suite_depot "$depot")"
rp_manquants="$(rp_criteres_manquants "$rp_suite")"
verifier "ca19_run.sh : un cas nommé pour chacun de CA-01 à CA-18 et CS-01 à CS-04 dans les sections du PRD 007 (manquants : ${rp_manquants:-aucun})" 0 "" test -z "$rp_manquants"
verifier "ca19_mutation : les cas ca11_ retirés des sections du PRD 007 sont signalés" 0 "" test "$(rp_criteres_manquants "$(grep -v '"ca11_' <<<"$rp_suite")")" = "ca11 "
verifier "ca19_run.sh : Git isolé (GIT_CONFIG_GLOBAL et GIT_CONFIG_SYSTEM à /dev/null, HOME sous le dossier temporaire de la suite)" 0 "" grep -qxF 'export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null HOME="$racine_tmp/home"; mkdir -p "$HOME"' <<<"$rp_suite"
verifier "ca19_procédure de reprise : éprouvée dans un dépôt jetable sous le dossier temporaire de la suite (pas le dépôt réel)" 0 "" test "$(cd "$rp_fixture/.." && pwd -P)" = "$(cd "$racine_tmp" && pwd -P)" -a ! -e "$rp_fixture/.factory-depot"
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
