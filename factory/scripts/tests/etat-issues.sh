#!/usr/bin/env bash
# Tests de factory/scripts/etat-issues.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "etat-issues.sh" \
  docs/prd/001-m.md factory/scripts/etat-issues.sh factory/scripts/lib-issues.sh factory/scripts/statuts.table scripts/etat-issues.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
issue_id "$p" 001-01 "Fait" docs/prd/001-m.md "[CA-01]" "[]"
issue_id "$p" 001-02 "À faire" docs/prd/001-m.md "[CA-02]" "[001-01]"
issue_id "$p" 001-03 "À faire" docs/prd/001-m.md "[CA-03]" "
  - 001-02"
verifier "tableau Markdown" 0 "\| 001-02 \| T001-02 \| À faire \| 001-01 \|" scripts/etat-issues.sh
verifier "filtre par statut" 0 "001-01" scripts/etat-issues.sh --statut Fait
verifier "prochaine issue prête = 001-02" 0 "^001-02$" scripts/etat-issues.sh --prochaine
issue_id "$p" 001-02 "Fait" docs/prd/001-m.md "[CA-02]" "[001-01]"
verifier "puis 001-03 (dépendance en liste multi-lignes)" 0 "^001-03$" scripts/etat-issues.sh --prochaine
issue_id "$p" 001-03 "Fait" docs/prd/001-m.md "[CA-03]" "[001-02]"
verifier "plus aucune issue prête = code 1" 1 "" scripts/etat-issues.sh --prochaine
fi
if section "etat-issues.sh : pas de démarrage à la limite de travail en cours (PRD 016, issue 016-03)" \
  docs/issues/016-001-x.md docs/issues/016-002-x.md docs/issues/absent.md docs/issues/x.md factory/scripts/etat-issues.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh factory/scripts/statuts.table scripts/etat-issues.sh; then
pl_refus="limite de travail en cours atteinte : %s issues En cours pour une limite de %s"
pl_projet() { # pl_projet <issues En cours locales> [issues Fait de remplissage] [branche déclarée des En cours locales] : dépôt git jetable ; 016-001 prête (À faire), 016-002 À faire sur sa seule branche (En cours sur feat/b), puis les En cours locales
  local k n="${2:-0}"
  garde_git pl_projet || return $?
  rat_depot
  issue_b 016-001 "À faire" ""; issue_b 016-002 "À faire" feat/b
  k=0; while [ "$k" -lt "$1" ]; do k=$((k + 1)); issue_b "$(printf '016-1%02d' "$k")" "En cours" "${3:-}"; done
  k=0; while [ "$k" -lt "$n" ]; do k=$((k + 1)); issue_b "$(printf '016-9%02d' "$k")" "Fait" ""; done
  gd_ add -A; gd_ commit -qm issues; sur_branche feat/b 016-002 "En cours" feat/b
}
pl_lancer() { # pl_lancer <limite> : etat-issues.sh --prochaine ; pl_code, pl.out, pl.err
  FACTORY_WIP_LIMIT_ISSUES_IN_PROGRESS="$1" scripts/etat-issues.sh --prochaine > "$racine_tmp/pl.out" 2> "$racine_tmp/pl.err"; pl_code=$?
}
pl_attendu() { # pl_attendu <code> <sortie standard> <sortie d'erreur> : le résultat de pl_lancer, exactement
  [ "$pl_code" -eq "$1" ] && [ "$(cat "$racine_tmp/pl.out")" = "$2" ] && [ "$(cat "$racine_tmp/pl.err")" = "$3" ] || { echo "code $pl_code ; sortie : $(cat "$racine_tmp/pl.out") ; erreur : $(cat "$racine_tmp/pl.err")"; return 1; }
}
pl_cas() { # pl_cas <issues En cours locales> <limite> <code> <sortie standard> <sortie d'erreur>
  pl_projet "$1" || return 1; pl_lancer "$2"; pl_attendu "$3" "$4" "$5"
}
verifier "ca11_sous_la_limite : limite 2, une issue En cours sur sa seule branche : l'identifiant, rien sur la sortie d'erreur, code 0" 0 "" pl_cas 0 2 0 016-001 ""
verifier "ca11_a_la_limite : limite 2, une issue En cours locale et une sur sa seule branche : rien sur la sortie standard, la ligne exacte sur la sortie d'erreur, code 1" 0 "" pl_cas 1 2 1 "" "$(printf "$pl_refus" 2 2)"
verifier "ca11_au_dela_de_la_limite : limite 2, trois issues En cours : le compte réel dans la ligne, code 1" 0 "" pl_cas 2 2 1 "" "$(printf "$pl_refus" 3 2)"
verifier "ca11_limite_0 : limite 0 et dix issues En cours : sortie et code d'avant ce besoin" 0 "" pl_cas 9 0 0 016-001 ""
verifier "ca11_limite_999 : limite 999 non atteinte : sortie d'avant ce besoin" 0 "" pl_cas 3 999 0 016-001 ""

# ca14 : au plus un appel Git de plus qu'avant ce besoin, le même pour 3, 12 et 50 issues ; aucun de plus avec la limite 0
pl_appels() { # pl_appels <issues En cours locales à branche déclarée> <limite> : nombre d'appels Git de --prochaine (le compte réel est <issues> + 1 : l'issue 016-002 est En cours sur sa branche)
  garde_git pl_appels || return $?
  pl_projet "$1" 0 feat/b; pr_shim_git
  PATH="$racine_tmp/shim:$PATH" FACTORY_WIP_LIMIT_ISSUES_IN_PROGRESS="$2" scripts/etat-issues.sh --prochaine > /dev/null 2>&1
  wc -l < "$racine_tmp/git.args" | tr -d ' '
}
# Les nombres attendus sont ceux de --prochaine avant ce besoin (1.27.0), relevés avec le même git de comptage sur ces mêmes dépôts : 1 (la lecture des branches) ; avec la limite, un seul appel de plus.
pl_n="$(for t in 1 10 48; do printf '%s %s %s | ' "$(pl_appels "$t" 0)" "$(pl_appels "$t" $((t + 1)))" "$(pl_appels "$t" $((t + 2)))"; done)"
verifier "ca14_cout : 3, 12 et 50 issues, limite 0, atteinte, non atteinte : appels Git ($pl_n), un de plus au plus avec une limite, le même pour toutes les tailles, aucun de plus avec la limite 0" 0 "" test "$pl_n" = "1 2 2 | 1 2 2 | 1 2 2 | "
# issue_statuts_sur_branches (lecture groupée des statuts sur les branches) et repli issue par issue pour un nom de branche refusé (fusion_nom_sur)
pl_branche() { # pl_branche <branche> <fichier d'issue> <contenu printf> : crée la branche avec ce fichier (contenu exact), sans changer le dossier courant
  garde_git pl_branche || return $?
  git branch "$1" >/dev/null || return 1
  git worktree add -q "$racine_tmp/wt-br" "$1" >/dev/null 2>&1 || return 1
  printf -- "$3" > "$racine_tmp/wt-br/$2"
  gd_ -C "$racine_tmp/wt-br" add -A; gd_ -C "$racine_tmp/wt-br" commit -qm "br"
  git worktree remove --force "$racine_tmp/wt-br"
}
pl_fonction() { # pl_fonction <paires refs/heads/<nom> <fichier>...> : issue_statuts_sur_branches dans le dépôt courant (flux sur la sortie standard)
  garde_git pl_fonction || return $?
  ( . factory/scripts/lib-issues.sh; issue_statuts_sur_branches "$@" )
}
pl_lecture() { # dépôt jetable à cinq branches (saine, sans en-tête, trop gros, autre fichier) puis lecture groupée : une ligne par paire, dans l'ordre
  local f=docs/issues/016-002-x.md
  garde_git pl_lecture || return $?
  rat_depot; issue_b 016-002 "À faire" ""; gd_ add -A; gd_ commit -qm i
  pl_branche feat/ok "$f" '---\nid: 016-002\nstatut: "En cours"\n---\n' || return 1
  pl_branche feat/sans "$f" 'rien\nstatut: En cours\n' || return 1
  pl_branche feat/gros "$f" "---\nstatut: En cours\n---\n$(head -c 70000 /dev/zero | tr '\0' x)\n" || return 1
  pl_fonction refs/heads/feat/ok "$f" refs/heads/feat/absente "$f" refs/heads/feat/ok docs/issues/absent.md refs/heads/feat/gros "$f" refs/heads/feat/sans "$f" refs/heads/feat/ok "$f"
}
verifier_exact "ca14_lecture_groupée : statut lu (guillemets retirés), branche absente, fichier absent, fichier trop gros et sans en-tête = ligne vide, l'ordre est gardé" 0 "$(printf 'En cours\n\n\n\n\nEn cours')" pl_lecture
pl_flux_coupe() { # un git dont « cat-file --batch » coupe le flux au milieu d'un objet : aucune ligne pour la paire, aucun blocage
  local reel; reel="$(command -v git)"
  garde_git pl_flux_coupe || return $?
  rat_depot; mkdir -p "$racine_tmp/coupe"
  printf '#!/bin/bash\nif [ "$1 $2" = "cat-file --batch" ]; then cat > /dev/null; printf "abc123 blob 100\\n---\\nstatut: En cours\\n"; exit 0; fi\nexec "%s" "$@"\n' "$reel" > "$racine_tmp/coupe/git"; chmod +x "$racine_tmp/coupe/git"
  PATH="$racine_tmp/coupe:$PATH" pl_fonction refs/heads/feat/ok docs/issues/x.md
}
verifier_exact "ca14_flux_coupé : le flux coupé en cours d'objet ne donne aucune ligne (échec sûr)" 0 "" pl_flux_coupe
pl_nom_refuse() { # pl_nom_refuse <nom de branche déclaré> : 016-002 À faire déclare ce nom ; feat/b (En cours) existe ; limite 1, aucune autre En cours : l'issue n'est pas En cours, 016-001 est désignée, rien créé
  garde_git pl_nom_refuse || return $?
  rat_depot; issue_b 016-001 "À faire" ""; issue_b 016-002 "À faire" "$1"; gd_ add -A; gd_ commit -qm i
  pl_branche feat/b docs/issues/016-002-x.md '---\nid: 016-002\nstatut: En cours\n---\n' || return 1
  pl_lancer 1; pl_attendu 0 016-001 "" || return 1
  [ -z "$(find "$p" -name marque 2>/dev/null)" ] || { echo "fichier marque créé"; return 1; }
}
for pl_h in '-x' '$(touch marque)' "$(printf 'feat/b\rx')" "$(head -c 5000 /dev/zero | tr '\0' a)" 'a:b' 'feat/b~0' 'feat/b^0' 'feat/b@{0}' 'feat/b:docs'; do
  verifier "ca14_nom_hostile « $(printf '%.30s' "$pl_h" | tr '\r' '?') » : refusé, lu une à une, l'issue reste À faire, aucun fichier marque" 0 "" pl_nom_refuse "$pl_h"
done
pl_repli() { # pl_repli <limite> : 016-002 déclare feat/é (nom refusé par fusion_nom_sur, branche valide En cours) : le repli la compte
  garde_git pl_repli || return $?
  rat_depot; issue_b 016-001 "À faire" ""; issue_b 016-002 "À faire" "feat/é"; gd_ add -A; gd_ commit -qm i
  pl_branche "feat/é" docs/issues/016-002-x.md '---\nid: 016-002\nstatut: En cours\n---\n' || return 1
  pl_lancer "$1"
}
pl_repli_cas() { pl_repli 1 && pl_attendu 1 "" "$(printf "$pl_refus" 1 1)"; }
verifier "ca14_repli : un nom refusé mais valide pour Git (feat/é, En cours sur sa branche) est compté par la lecture une à une : limite 1 atteinte, code 1" 0 "" pl_repli_cas
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
