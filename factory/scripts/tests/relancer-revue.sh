#!/usr/bin/env bash
# Tests de factory/scripts/relancer-revue.sh (un fichier de tests par script testé, PRD 022 ; PRD 021, issue 021-07).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "relancer-revue.sh (tour de revue, plage et relecteurs : CA-29 à CA-33, CS-11)" \
  factory/scripts/relancer-revue.sh scripts/relancer-revue.sh factory/scripts/taille-revue.sh scripts/taille-revue.sh factory/scripts/config-factory.sh scripts/config-factory.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-issues.sh docs/issues/ docs/issues/001-01-x.md docs/prd/001-m.md docs/reviews docs/reviews/001-01.md backlog.md docs/constats-recurrents.md; then
# rr_* : dépôts jetables (develop de deux commits, branche feat/001-01-x avec le fichier de l'issue puis des commits de travail) et fichiers de revue fabriqués, commités (le script lit HEAD).
rr_depot() { # rr_depot <complet|reduit> : $rr_d0 (premier commit de develop), $rr_base (pointe de develop), $rr_c1 et $rr_c2 (commits de travail) ; la revue sera REVUE COMPLETE (pom.xml) ou REVUE REDUITE (documentation)
  garde_git rr_depot || return $?
  p="$(nouveau_projet)"; cd "$p" || exit 1
  git init -q -b develop .
  gd_ add -A; gd_ commit -q -m d0; rr_d0="$(git rev-parse HEAD)"
  printf 'x\n' > README.md; gd_ add -A; gd_ commit -q -m d1; rr_base="$(git rev-parse HEAD)"
  gd_ checkout -q -b feat/001-01-x
  issue_id "$p" 001-01 "En cours" docs/prd/001-m.md "[CA-10]" "[]"; mkdir -p docs/reviews; gd_ add -A; gd_ commit -q -m issue
  rr_genre="$1"; rr_code 1; rr_c1="$(git rev-parse HEAD)"; rr_code 2; rr_c2="$(git rev-parse HEAD)"
}
rr_code() { # rr_code <n> : un commit de travail (hors fichiers de suivi)
  garde_git rr_code || return $?
  if [ "$rr_genre" = complet ]; then if [ "$1" -eq 1 ]; then printf '<project/>\n' > pom.xml; else mkdir -p src/main; printf 'class C%s {}\n' "$1" > "src/main/C$1.java"; fi
  else mkdir -p docs; printf 'guide %s\n' "$1" > "docs/g$1.md"; fi
  gd_ add -A; gd_ commit -q -m "travail $1"
}
rr_revue() { # rr_revue : l'entrée standard devient docs/reviews/001-01.md, commité (un commit de suivi)
  garde_ecriture rr_revue docs/reviews || return $?
  mkdir -p docs/reviews; cat > docs/reviews/001-01.md; gd_ add -A; gd_ commit -q -m revue
}
rr_tete() { printf 'VERDICT: %s\n\n# Revue 001-01\n\n## Suivi des constats\n| # | Gravité | Constat | Relecteurs | Statut | Itération |\n|---|---|---|---|---|---|\n' "$1"; } # rr_tete <verdict> (le tableau suit par rr_ligne)
rr_ligne() { printf '| %s | MINEUR | constat \\| avec barre | sécurité | %s | 1 |\n' "$1" "$2"; } # rr_ligne <n> <ouvert|corrigé>
rr_verdict() { case "$1" in AP) printf 'APPROUVÉ' ;; *) printf 'CHANGEMENTS DEMANDÉS' ;; esac; } # rr_verdict <AP|CD>
rr_iter() { printf '\n## Itération %s (2026-12-08)\nVerdict de l'"'"'itération : %s\nCommit relu : %s\n' "$1" "$(rr_verdict "$2")" "$3"; } # rr_iter <n> <AP|CD> <commit relu>
rr_rel() { # rr_rel <conformité et tests|qualité|sécurité> <AP|CD> [abaisse] : section d'un relecteur
  printf '\n### Relecteur : %s\nVerdict du relecteur : %s\n' "$1" "$(rr_verdict "$2")"
  [ "${3:-}" != abaisse ] || printf 'Note de la session : verdict APPROUVÉ du script abaissé en CHANGEMENTS DEMANDÉS (constat BLOQUANT ou IMPORTANT ouvert).\n'
  printf 'Rapport du relecteur recopié.\n'
}
rr_unique() { env FACTORY_REVIEW_MODE=single scripts/relancer-revue.sh "$@"; }
rr_para() { env FACTORY_REVIEW_MODE=parallel scripts/relancer-revue.sh "$@"; }
rr_etat() { git status --porcelain; git for-each-ref --format='%(refname) %(objectname)'; git rev-parse HEAD; find docs -type f | LC_ALL=C sort | while IFS= read -r f; do printf '%s %s\n' "$f" "$(cksum < "$f")"; done; } # état du dépôt avant / après
rr_etat_sans_marque() { test ! -e marque && test ! -e ../marque && rr_etat; } # l'état, et aucune commande lue dans un fichier de revue ou un argument n'a été exécutée
rr_s() { git rev-parse --short "$1"; } # sha court
rr_trois="code-reviewer-conformite, code-reviewer-qualite, code-reviewer-securite"
rr_plage() { printf '%s..%s' "$(rr_s "$1")" "$(rr_s HEAD)"; } # rr_plage <début> : « <court>..<court de HEAD> »
rr_attendu() { # rr_attendu <tour> <nature> <mode> <début> <qualification> <relecteurs> <constats> : les six lignes de sortie
  printf 'Tour : %s (%s)\nMode : %s\nPlage : %s (%s)\nRelecteurs : %s\nConstats ouverts : %s\nRELANCE 001-01 tour %s : %s sur %s' "$1" "$2" "$3" "$(rr_plage "$4")" "$5" "$6" "$7" "$1" "$6" "$(rr_plage "$4")"
}

# CA-29 : aucune revue : première itération, trois façons de choisir les relecteurs ; rien n'est écrit
rr_depot complet; rr_avant="$(rr_etat)"
verifier_exact "ca29_sans fichier de revue, mode unique : tour 1, toute la branche, code-reviewer" 0 "$(rr_attendu 1 première unique "$rr_base" "toute la branche" code-reviewer aucun)" rr_unique 001-01
verifier_exact "ca29_sans fichier de revue, mode parallele en revue complète : les trois relecteurs dans l'ordre" 0 "$(rr_attendu 1 première parallele "$rr_base" "toute la branche" "$rr_trois" aucun)" rr_para 001-01
verifier_exact "ca29_aucun fichier, aucune référence, aucun commit : l'état est identique après les lancements" 0 "$rr_avant" rr_etat
rr_depot reduit; rr_avant="$(rr_etat)"
verifier_exact "ca29_sans fichier de revue, mode parallele en revue réduite : code-reviewer" 0 "$(rr_attendu 1 première "parallele, revue réduite" "$rr_base" "toute la branche" code-reviewer aucun)" rr_para 001-01
verifier_exact "ca29_revue réduite : l'état est identique après le lancement" 0 "$rr_avant" rr_etat

# CA-30 : tour intermédiaire, relecteurs au verdict retenu CHANGEMENTS DEMANDÉS (abaissés compris), constats ouverts du tableau, plage depuis le commit relu
rr_depot complet; rr_code 3
{ rr_tete "CHANGEMENTS DEMANDÉS"; rr_ligne 3 ouvert; rr_ligne 4 corrigé; rr_ligne 5 ouvert
  rr_iter 1 CD "$rr_c1"; rr_rel "conformité et tests" CD; rr_rel qualité CD; rr_rel sécurité CD
  rr_iter 2 CD "$rr_c2"; rr_rel "conformité et tests" CD; rr_rel qualité AP; rr_rel sécurité AP abaisse; } | rr_revue
verifier_exact "ca30_itération 2 à CHANGEMENTS DEMANDÉS (conformité CD, qualité AP, sécurité AP abaissée) : conformité et sécurité, deux constats ouverts" 0 "$(rr_attendu 3 intermédiaire parallele "$rr_c2" "corrections depuis le commit relu" "code-reviewer-conformite, code-reviewer-securite" "3, 5")" rr_para 001-01
verifier_exact "ca30_mode unique : code-reviewer, même plage" 0 "$(rr_attendu 3 intermédiaire unique "$rr_c2" "corrections depuis le commit relu" code-reviewer "3, 5")" rr_unique 001-01
verifier_exact "ca30_ancienne valeur « unique » du mode : traduite par config-factory.sh, libellé « unique » inchangé" 0 "$(rr_attendu 3 intermédiaire unique "$rr_c2" "corrections depuis le commit relu" code-reviewer "3, 5")" env FACTORY_REVIEW_MODE=unique scripts/relancer-revue.sh 001-01 2>/dev/null
{ rr_tete "CHANGEMENTS DEMANDÉS"; rr_ligne 3 ouvert
  rr_iter 1 CD "$rr_c1"; rr_rel "conformité et tests" CD; rr_rel qualité CD; rr_rel sécurité AP
  rr_iter 2 CD "$rr_c2"; rr_rel "conformité et tests" CD; rr_rel sécurité AP abaisse; } | rr_revue
verifier_exact "ca30_qualité non relancée à l'itération 2, verdict retenu de l'itération 1 (CD) : elle repasse" 0 "$(rr_attendu 3 intermédiaire parallele "$rr_c2" "corrections depuis le commit relu" "$rr_trois" "3")" rr_para 001-01
{ rr_tete "CHANGEMENTS DEMANDÉS"; rr_ligne 3 ouvert
  rr_iter 1 CD "$rr_c1"; rr_rel "conformité et tests" CD; rr_rel qualité AP; rr_rel sécurité CD
  rr_iter 2 CD "$rr_c2"; rr_rel "conformité et tests" CD; rr_rel sécurité CD; } | rr_revue
verifier_exact "ca30_qualité non relancée dont le verdict retenu est APPROUVÉ : elle ne repasse pas" 0 "$(rr_attendu 3 intermédiaire parallele "$rr_c2" "corrections depuis le commit relu" "code-reviewer-conformite, code-reviewer-securite" "3")" rr_para 001-01

# CA-31 : commit relu non ancêtre de HEAD, absent, non descendant de la base : repli sur toute la branche, relecteurs inchangés ; --base pour une branche empilée
rr_depot complet
rr_orphelin="$(gd_ commit-tree 'HEAD^{tree}' -m orphelin)"
for rr_cas in "$rr_orphelin|commit relu non ancêtre de HEAD" "0123456789abcdef0123456789abcdef01234567|commit relu absent" "$rr_d0|commit relu non descendant de la base"; do
  rr_relu="${rr_cas%%|*}"; rr_raison="${rr_cas#*|}"
  { rr_tete "CHANGEMENTS DEMANDÉS"; rr_ligne 3 ouvert
    rr_iter 1 CD "$rr_c1"; rr_rel "conformité et tests" CD; rr_rel qualité AP; rr_rel sécurité CD
    rr_iter 2 CD "$rr_relu"; rr_rel "conformité et tests" CD; rr_rel sécurité CD; } | rr_revue
  verifier_exact "ca31_$rr_raison : repli sur toute la branche, mêmes relecteurs" 0 "$(rr_attendu 3 intermédiaire parallele "$rr_base" "toute la branche, repli : $rr_raison" "code-reviewer-conformite, code-reviewer-securite" "3")" rr_para 001-01
done
# A03 : un commit relu illisible reste « illisible » même si un fichier d'un seul caractère existe à la racine (la valeur « ? » n'est jamais développée en motif de fichier)
{ rr_tete "CHANGEMENTS DEMANDÉS"; rr_ligne 3 ouvert; rr_iter 1 CD "zzzzzzzz"; rr_rel "conformité et tests" CD; rr_rel qualité AP; rr_rel sécurité CD; } | rr_revue
printf 'x\n' > x
verifier_exact "ca31_un fichier « x » à la racine ne change pas le repli « commit relu illisible »" 0 "$(rr_attendu 2 intermédiaire parallele "$rr_base" "toute la branche, repli : commit relu illisible" "code-reviewer-conformite, code-reviewer-securite" "3")" rr_para 001-01
rm -f x
rm -f docs/reviews/001-01.md; gd_ add -A; gd_ commit -q -m "sans revue"
verifier_exact "ca31_--base <commit> : la plage part de ce commit (branche empilée)" 0 "$(rr_attendu 1 première unique "$rr_c1" "toute la branche" code-reviewer aucun)" rr_unique 001-01 --base "$rr_c1"

# CA-32 : tour final après une itération intermédiaire approuvée, même à la limite (D-55) ; revue terminée ; un commit de code rouvre un tour final
rr_depot complet; rr_code 3; rr_c3="$(git rev-parse HEAD)"
{ rr_tete "APPROUVÉ"; rr_iter 1 CD "$rr_c1"; rr_iter 2 CD "$rr_c2"; rr_iter 3 AP "$rr_c3"; } | rr_revue
verifier_exact "ca32_itération 3 intermédiaire approuvée, limite 3 : tour 4 finale, toute la branche, trois relecteurs" 0 "$(rr_attendu 4 finale parallele "$rr_base" "toute la branche" "$rr_trois" aucun)" rr_para 001-01
verifier_exact "ca32_tour final en mode unique : code-reviewer" 0 "$(rr_attendu 4 finale unique "$rr_base" "toute la branche" code-reviewer aucun)" rr_unique 001-01
rr_code 4; rr_c4="$(git rev-parse HEAD)"
{ rr_tete "APPROUVÉ"; rr_iter 1 CD "$rr_c1"; rr_iter 2 CD "$rr_c2"; rr_iter 3 AP "$rr_c3"; rr_iter 4 AP "$rr_c4"; } | rr_revue
rr_avant="$(rr_etat)"
verifier_exact "ca32_itération 4 approuvée (tour final), seulement des fichiers de suivi depuis : RELANCE AUCUNE, code 4" 4 "RELANCE AUCUNE 001-01 : revue terminée (APPROUVÉ sur $(rr_s "$rr_c4"))" rr_para 001-01
verifier_exact "ca32_RELANCE AUCUNE : l'état du dépôt est identique" 0 "$rr_avant" rr_etat
printf 'x\n' >> docs/issues/001-01-x.md; printf 'x\n' > backlog.md; printf 'x\n' > docs/constats-recurrents.md; gd_ add -A; gd_ commit -q -m "suivi"
verifier "ca32_fichiers de suivi commités depuis (issue, backlog.md, constats récurrents) : toujours RELANCE AUCUNE" 4 "^RELANCE AUCUNE 001-01 :" rr_para 001-01
rr_code 5
verifier_exact "ca32_un commit de code après l'itération 4 approuvée : un tour final de plus (tour 5)" 0 "$(rr_attendu 5 finale parallele "$rr_base" "toute la branche" "$rr_trois" aucun)" rr_para 001-01
rr_depot complet
{ rr_tete "APPROUVÉ"; rr_iter 1 AP "$rr_c2"; } | rr_revue
verifier "ca32_itération 1 seule approuvée, seulement des fichiers de suivi depuis : RELANCE AUCUNE, code 4" 4 "^RELANCE AUCUNE 001-01 : revue terminée \(APPROUVÉ sur $(rr_s "$rr_c2")\)$" rr_para 001-01
rr_code 3
verifier_exact "ca32_itération 1 approuvée puis un commit de code : tour final 2" 0 "$(rr_attendu 2 finale parallele "$rr_base" "toute la branche" "$rr_trois" aucun)" rr_para 001-01
rr_depot complet; rr_orphelin="$(gd_ commit-tree 'HEAD^{tree}' -m orphelin)"
{ rr_tete "APPROUVÉ"; rr_iter 1 CD "$rr_orphelin"; rr_iter 2 AP "$rr_c2"; } | rr_revue # le commit relu de l'itération 1 n'est plus dans la branche : l'itération 2 a relu toute la branche (repli)
verifier "ca32_itération 2 approuvée qui était un repli : RELANCE AUCUNE, code 4" 4 "^RELANCE AUCUNE 001-01 : revue terminée \(APPROUVÉ sur $(rr_s "$rr_c2")\)$" rr_para 001-01
rr_depot complet; rr_code 3; rr_c3="$(git rev-parse HEAD)"
{ rr_tete "APPROUVÉ"; rr_iter 1 CD "$rr_c1"; rr_iter 2 AP "$rr_c3"; } | rr_revue # itération 2 intermédiaire (descend de l'itération 1) : elle n'a relu que les corrections
verifier_exact "ca32_itération 2 intermédiaire approuvée : tour final 3 sur toute la branche" 0 "$(rr_attendu 3 finale parallele "$rr_base" "toute la branche" "$rr_trois" aucun)" rr_para 001-01
rr_depot reduit
{ rr_tete "CHANGEMENTS DEMANDÉS"; rr_iter 1 CD "$rr_c1"; rr_iter 2 CD "$rr_c2"; rr_iter 3 AP "$rr_c2"; } | rr_revue
verifier_exact "ca32_revue réduite sans section de relecteur : le tour final se fait avec code-reviewer" 0 "$(rr_attendu 4 finale "parallele, revue réduite" "$rr_base" "toute la branche" code-reviewer aucun)" rr_para 001-01

# CA-33 : refus (limite, mode invalide, issue absente, fichier illisible), code 1 ; le fichier lu est celui du commit HEAD
rr_depot complet
{ rr_tete "CHANGEMENTS DEMANDÉS"; rr_iter 1 CD "$rr_c1"; rr_iter 2 CD "$rr_c2"; rr_iter 3 CD "$rr_c2"; } | rr_revue
verifier_exact "ca33_itération 3 à CHANGEMENTS DEMANDÉS, limite 3 : refus limite atteinte, code 1" 1 "RELANCE REFUSÉE 001-01 : limite atteinte (3 itérations sur 3)" rr_para 001-01
verifier_exact "ca33_limite réglée à 5 : le tour 4 est permis" 0 "$(rr_attendu 4 intermédiaire parallele "$rr_c2" "corrections depuis le commit relu" "$rr_trois" aucun)" env FACTORY_MAX_REVIEW_ITERATIONS=5 FACTORY_REVIEW_MODE=parallel scripts/relancer-revue.sh 001-01
verifier_exact "ca33_mode de revue invalide : refus sans recopier la valeur, code 1" 1 "RELANCE REFUSÉE 001-01 : mode de revue invalide" env FACTORY_REVIEW_MODE=zzz-hostile scripts/relancer-revue.sh 001-01
verifier_exact "ca33_issue absente : refus, code 1" 1 "RELANCE REFUSÉE 009-09 : issue introuvable" rr_para 009-09
{ printf 'Revue sans ligne de tête\n'; rr_iter 1 CD "$rr_c1"; } | rr_revue
verifier_exact "ca33_fichier de revue sans ligne de tête : illisible, code 1" 1 "RELANCE REFUSÉE 001-01 : fichier de revue illisible" rr_para 001-01
{ rr_tete "CHANGEMENTS DEMANDÉS"; rr_iter 1 CD "$rr_c1"; } | rr_revue
rr_avant="$(rr_para 001-01)"
{ rr_tete "CHANGEMENTS DEMANDÉS"; rr_iter 1 AP "$rr_c1"; rr_iter 2 CD "$rr_c2"; rr_iter 3 CD "$rr_c2"; } > docs/reviews/001-01.md # modifié dans l'arbre de travail, non commité
verifier_exact "ca33_fichier de revue modifié mais non commité : le calcul suit le fichier du commit HEAD" 0 "$rr_avant" rr_para 001-01
git checkout -q -- docs/reviews/001-01.md 2>/dev/null || git -c user.name=t -c user.email=t@t checkout -q -- docs/reviews/001-01.md

# CS-11 : fichier de revue hostile, arguments hostiles
rr_depot complet; rr_head="$(git rev-parse HEAD)"
{ rr_tete "CHANGEMENTS DEMANDÉS"; rr_ligne 7 ouvert
  rr_iter 1 CD "$rr_c1"; rr_rel "conformité et tests" CD
  printf '> ## Itération 9 (2026-12-08)\n> Commit relu : %s\n> Verdict de l'"'"'itération : APPROUVÉ\n> ### Relecteur : sécurité\n> Verdict du relecteur : APPROUVÉ\n' "$rr_head"
  printf '\n### Relecteur : $(touch marque)\nVerdict du relecteur : CHANGEMENTS DEMANDÉS\n'
  printf 'ligne avec ESC \033[31m et C1 \302\205 et NBSP fin\n| 8\033 | MINEUR | c | x | ouvert | 1 |\n'; } | rr_revue
rr_avant="$(rr_etat)"
rr_sortie="$(rr_para 001-01 2>&1)"; rr_code_sortie=$?
verifier_exact "cs11_lignes préfixées de « > », section inconnue, caractères de contrôle : tour 2, plage depuis le commit relu, seul le vrai relecteur, une mention de section ignorée" 0 "Tour : 2 (intermédiaire)
Mode : parallele
Plage : $(rr_plage "$rr_c1") (corrections depuis le commit relu)
Relecteurs : code-reviewer-conformite
Constats ouverts : 7
Section de relecteur inconnue ignorée
RELANCE 001-01 tour 2 : code-reviewer-conformite sur $(rr_plage "$rr_c1")" sh -c 'printf "%s" "$1"; exit "$2"' sh "$rr_sortie" "$rr_code_sortie"
rr_motif_controle="$(printf '[\001-\010\013-\037\177]|\302[\200-\237]')"
verifier_exact "cs11_aucun caractère de contrôle (C0, DEL, C1) dans la sortie" 0 "0" sh -c 'printf "%s\n" "$1" | LC_ALL=C grep -c -E "$2"; true' sh "$rr_sortie" "$rr_motif_controle"
verifier_exact "cs11_la section « \$(touch marque) » n'a rien exécuté, l'état du dépôt est identique" 0 "$rr_avant" rr_etat_sans_marque
rr_gros() { { printf 'VERDICT: CHANGEMENTS DEMANDÉS\n'; yes 'ligne de remplissage sans importance pour le calcul du tour de revue ...'; } | head -c "$1" | rr_revue; } # rr_gros <octets> : fichier de revue de cette taille exacte
rr_gros 1048576
verifier_exact "cs11_fichier de 1 Mio exactement : accepté (aucune itération : tour 1)" 0 "Tour : 1 (première)" sh -c 'scripts/relancer-revue.sh 001-01 | head -n 1'
rr_gros 1048577
verifier_exact "cs11_fichier de 1 Mio + 1 octet : illisible, code 1" 1 "RELANCE REFUSÉE 001-01 : fichier de revue illisible" rr_para 001-01
{ printf 'VERDICT: CHANGEMENTS DEMANDÉS\n'; printf 'a\000b\n'; } | rr_revue
verifier_exact "cs11_fichier de revue avec un octet NUL : illisible, code 1" 1 "RELANCE REFUSÉE 001-01 : fichier de revue illisible" rr_para 001-01
verifier_exact "cs11_fichier de revue sans lecture hors du commit : un lien symbolique est illisible" 1 "RELANCE REFUSÉE 001-01 : fichier de revue illisible" sh -c 'rm -f docs/reviews/001-01.md && ln -s ../../README.md docs/reviews/001-01.md && git add -A && git -c user.name=t -c user.email=t@t commit -q -m lien && scripts/relancer-revue.sh 001-01'
rr_depot complet; rr_orphelin="$(gd_ commit-tree 'HEAD^{tree}' -m orphelin)"; rr_voisin="$(gd_ commit-tree "$rr_base^{tree}" -p "$rr_base" -m voisin)"; rr_avant="$(rr_etat)"
for rr_args in "../x" "-x" "001-01 --base" "001-01 --base --output=x" "001-01 --base zzz-inexistant" "001-01 --base $rr_orphelin" "001-01 --base $rr_voisin" "001-01 extra" "0001-01" ""; do
  # shellcheck disable=SC2086
  verifier "cs11_arguments invalides « $rr_args » : usage, code 64" 64 "^Usage" scripts/relancer-revue.sh $rr_args
done
verifier_exact "cs11_arguments invalides : aucun fichier marque, état du dépôt identique" 0 "$rr_avant" rr_etat_sans_marque
fi
if section "relancer-revue.sh : documentation et lien (CA-34, README et en-têtes)" \
  factory/README.md factory/scripts/fin-issue.sh factory/scripts/relancer-revue.sh scripts/relancer-revue.sh factory/skills/deliver/SKILL.md factory/skills/deliver/reprise-tours.md AGENTS.md factory/templates/AGENTS.md; then
# CA-34 (part livrée avec cette issue) : README, en-têtes des deux scripts, lien ; la ligne de la skill et la ligne de commande des documents d'agents (modèle compris) sont livrées avec 021-06 et 018-04 (zones partagées).
rr_readme="$(lire_depot "$depot" factory/README.md)"
rr_ligne_readme="$(printf '%s\n' "$rr_readme" | grep -F '| `scripts/relancer-revue.sh <issue> [--base <commit>]` |')"
verifier "ca34_README : une ligne décrit relancer-revue.sh" 0 "" test -n "$rr_ligne_readme"
verifier "ca34_README : relancer-revue.sh est en lecture seule et ne lance aucun agent" 0 "" contient "$rr_ligne_readme" "Lecture seule, ne lance aucun agent"
verifier "ca34_README : relancer-revue.sh donne le tour, la plage et les relecteurs" 0 "" contient_motif "$rr_ligne_readme" "tour de revue vient, sur quelle plage, avec quels relecteurs"
verifier "ca34_README : le contrôle du bit exécutable de fin-issue.sh" 0 "" contient "$rr_readme" "un fichier suivi qui a perdu ou gagné le bit"
verifier "ca34_README : la ligne « Mode autorisé » des Notes" 0 "" contient "$rr_readme" '`- Mode autorisé : <chemin> <ancien> => <nouveau>`'
rr_entete_fin="$(lire_depot "$depot" factory/scripts/fin-issue.sh | sed -n '1,45p')"
verifier "ca34_en-tête de fin-issue.sh : le contrôle du bit exécutable" 0 "" contient_motif "$rr_entete_fin" '^# Bit exécutable \(PRD 021, RG-33, RG-34\)'
verifier "ca34_en-tête de fin-issue.sh : la ligne Mode autorisé des Notes" 0 "" contient "$rr_entete_fin" '`- Mode autorisé : <chemin> <ancien> => <nouveau>`'
verifier "ca34_en-tête de relancer-revue.sh : usage" 0 "" contient "$(lire_depot "$depot" factory/scripts/relancer-revue.sh | sed -n '1,12p')" 'Usage : scripts/relancer-revue.sh <issue> [--base <commit>]'
verifier_exact "ca34_scripts/relancer-revue.sh est un lien vers factory/scripts/relancer-revue.sh" 0 "../factory/scripts/relancer-revue.sh" readlink "$depot/scripts/relancer-revue.sh" # sur le disque : la copie propre de fin-issue.sh n'a pas de .git
rr_ligne_cmd='- `scripts/relancer-revue.sh <issue> [--base <commit>]` : '
rr_agents="$(lire_depot "$depot" AGENTS.md)"; rr_modele="$(lire_depot "$depot" factory/templates/AGENTS.md)"
rr_la="$(printf '%s\n' "$rr_agents" | grep -F -e "$rr_ligne_cmd")"; rr_lm="$(printf '%s\n' "$rr_modele" | grep -F -e "$rr_ligne_cmd")"
verifier "ca34_AGENTS.md : une ligne de commande décrit relancer-revue.sh (tour, plage, relecteurs ; lecture seule)" 0 "" contient_motif "$rr_la" 'tour.*plage.*relecteurs.*lecture seule'
verifier "ca34_factory/templates/AGENTS.md : la même ligne de commande que AGENTS.md" 0 "" test -n "$rr_la" -a "$rr_la" = "$rr_lm"
rr_modele_sans="$(printf '%s\n' "$rr_modele" | grep -v -F -e "$rr_ligne_cmd")"
verifier "ca34_mutation : ligne retirée du modèle, rejetée (le modèle diffère d'AGENTS.md)" 1 "" test -n "$rr_la" -a "$rr_la" = "$(printf '%s\n' "$rr_modele_sans" | grep -F -e "$rr_ligne_cmd")"
# CA-34 : la ligne de RG-39, à l'identique et une seule fois, dans le noyau de la skill (D-85) ; deux mutations la font échouer.
rr_ligne_skill='- Relancer un tour de revue : scripts/relancer-revue.sh <issue> [--base <commit>] donne le tour, la plage et les relecteurs (règles RG-32 et RG-33 du PRD 013) ; tu lances exactement ceux-là sur cette plage.'
rr_noyau="$(lire_fichier_depot "$depot" factory/skills/deliver/SKILL.md)"
rr_compte_skill() { printf '%s\n' "$1" | grep -cFx -e "$rr_ligne_skill" || :; }
verifier_exact "ca34_noyau de la skill : la ligne de relancer-revue.sh figure à l'identique, une fois" 0 "1" rr_compte_skill "$rr_noyau"
verifier_exact "ca34_mutation : « tu lances exactement ceux-là sur cette plage » retiré, la garde échoue" 0 "0" rr_compte_skill "${rr_noyau//tu lances exactement ceux-là sur cette plage/}"
verifier_exact "ca34_mutation : ligne retirée du noyau, la garde échoue" 0 "0" rr_compte_skill "$(printf '%s\n' "$rr_noyau" | grep -vFx -e "$rr_ligne_skill")"
# Les deux rappels déplacés dans l'annexe reprise-tours.md (plafond du noyau) : chacun une fois dans l'annexe, et leur nom dans la ligne d'annexe du noyau (aucune étape ne renvoie à une annexe : CA-17).
rr_annexe="$(lire_fichier_depot "$depot" factory/skills/deliver/reprise-tours.md)"
rr_compte_debut() { printf '%s\n' "$1" | grep -c -F -e "$2" || :; }
rr_renvoi='- Reprise du developer, ordre des commits, plages des tours, règles « Risque de sécurité reporté » et « Revue de branche finale » : `factory/skills/deliver/reprise-tours.md`'
for rr_rappel in '**Risque de sécurité reporté** (ou dit « non exploitable aujourd'"'"'hui », « provisoire ») : décision de l'"'"'utilisateur' '**Revue de branche finale** (`/code-review`) : le brief ne contient pas la liste des mineurs connus'; do
  verifier_exact "ca34_reprise-tours.md : le rappel « ${rr_rappel:0:30}… » figure une fois" 0 "1" rr_compte_debut "$rr_annexe" "$rr_rappel"
  verifier_exact "ca34_mutation : rappel « ${rr_rappel:0:30}… » retiré de l'annexe, la garde échoue" 0 "0" rr_compte_debut "$(printf '%s\n' "$rr_annexe" | grep -vF -e "$rr_rappel")" "$rr_rappel"
done
verifier_exact "ca34_noyau de la skill : la ligne d'annexe de reprise-tours.md nomme ces deux règles, une fois" 0 "1" rr_compte_debut "$rr_noyau" "$rr_renvoi"
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
