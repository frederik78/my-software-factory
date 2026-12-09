#!/usr/bin/env bash
# Tests de factory/scripts/fusionner-issue.sh, partie préparation (un fichier de tests par script testé, PRD 022 ; PRD 021, issue 021-03).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "fusionner-issue.sh, préparation (préconditions, develop dans la branche, conflit, suite avant-fusion)" \
  factory/scripts/fusionner-issue.sh scripts/fusionner-issue.sh factory/scripts/lancer-suite.sh scripts/lancer-suite.sh factory/scripts/worktree-issue.sh scripts/worktree-issue.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-verdict.sh factory/scripts/verdict-revue.sh scripts/verdict-revue.sh factory/scripts/tests/fusionner-issue.sh \
  scripts/fin-issue.sh scripts/verify-clean.sh factory/scripts/tests/run.sh docs/issues/ docs/reviews docs/reviews/ docs/reviews/001-01.md docs/prd docs/prd/ docs/prd/p.md backlog.md docs/issues/001-01-x.md docs/issues/001-02-x.md; then
# fm_* : dépôts jetables en structure bare (dossier Git commun, dossier de develop, dossiers des issues 001-01 et 001-02 frères), sous le dossier temporaire de la suite seulement.
# Les suites sont factices et de durée bornée (scripts/fin-issue.sh et suite avec l'historique du projet jetable) : FAKE_MODE (ok, echec ; fin-issue.sh), FAKE_HIST (ok, echec) et FAKE_DUREE (secondes).
fm_suites() { # fm_suites : suites factices du projet courant (jamais la vraie suite)
  rm -f scripts/fin-issue.sh
  cat > scripts/fin-issue.sh <<'FAKE'
#!/usr/bin/env bash
echo "fin-issue factice $1"
sleep "${FAKE_DUREE:-0}"
case "${FAKE_MODE:-ok}" in
  ok) echo "FIN-ISSUE OK $1 abc1234 : factice"; exit 0 ;;
  *) echo "FIN-ISSUE ECHEC : factice"; exit 2 ;;
esac
FAKE
  cat > suite-historique.sh <<'FAKE'
#!/usr/bin/env bash
echo "suite historique factice"
sleep "${FAKE_DUREE:-0}"
[ "${FAKE_HIST:-ok}" = ok ] || { echo "TESTS EN ECHEC : 1 sur 1"; exit 1; }
echo "TESTS OK : 1 vérifications"
FAKE
  chmod +x scripts/fin-issue.sh suite-historique.sh
  printf 'bash suite-historique.sh\n' > .factory-verify
}
fm_base() { # fm_base : projet source (develop, .gitignore, suites factices, deux issues En cours) ; on s'y place
  garde_git fm_base || return $?
  st_depot
  gd_ config user.name t; gd_ config user.email t@t; gd_ config commit.gpgsign false
  printf '.factory/\n' > .gitignore
  fm_suites
  pr_besoin "En cours"
  mkdir -p docs/prd docs/reviews; printf '# PRD\n' > docs/prd/p.md
  pr_issue 001-01 "En cours" "" "[]" "" "" "feat/001-01-x"; pr_issue 001-02 "En cours" "" "[]" "" "" "feat/001-02-x"
  gd_ add -A; gd_ commit -q -m "fixtures"
  fm_c="$(mktemp -d "$racine_tmp/fm.XXXXXX")/cont"
  "$p/scripts/worktree-issue.sh" initialiser "$p" "$fm_c" >/dev/null 2>&1 || return 1
  git --git-dir="$fm_c/.git" remote remove origin
  git --git-dir="$fm_c/.git" config user.name t; git --git-dir="$fm_c/.git" config user.email t@t; git --git-dir="$fm_c/.git" config commit.gpgsign false
  git --git-dir="$fm_c/.git" worktree add -q "$fm_c/develop" develop
  git --git-dir="$fm_c/.git" worktree add -q -b feat/001-01-x "$fm_c/feat-001-01-x" develop
  git --git-dir="$fm_c/.git" worktree add -q -b feat/001-02-x "$fm_c/feat-001-02-x" develop
  fm_c="$(cd "$fm_c" && pwd -P)"
}
fm_revue() { # fm_revue <tête> <verdict de l'itération> <commit relu> [ligne du tableau] [corps du rapport] : docs/reviews/001-01.md, forme de consigner.sh
  garde_ecriture fm_revue || return $?
  mkdir -p docs/reviews
  {
    printf 'VERDICT: %s\n\n# Revue 001-01 : T001-01\n\n## Suivi des constats\n' "$1"
    if [ "${fm_colonnes:-5}" -eq 6 ]; then printf '| # | Gravité | Constat | Relecteurs | Statut | Itération |\n|---|---|---|---|---|---|\n' # mode parallele
    else printf '| # | Gravité | Constat | Statut | Itération |\n|---|---|---|---|---|\n'; fi
    [ -z "${4:-}" ] || printf '%s\n' "$4"
    printf "\n## Itération 1 (2026-12-08)\nVerdict de l'itération : %s\nCommit relu : %s\n" "$2" "$3"
    [ -z "${5:-}" ] || printf '\n%s\n' "$5"
  } > docs/reviews/001-01.md
}
fm_noms=() # noms de fichiers ajoutés au commit de code de fm_monde (pour les conflits avec develop)
fm_monde() { # fm_monde <tête> <verdict de l'itération> [ligne du tableau] [statut de l'issue] [corps du rapport] : l'issue 001-01 relue, un commit de revue ; on se place dans le dossier de develop
  garde_git fm_monde || return $?
  fm_base
  cd "$fm_c/feat-001-01-x" || return 1
  printf 'code\n' > code.txt; for fm_n in ${fm_noms[@]+"${fm_noms[@]}"}; do printf 'branche\n' > "$fm_n"; done
  gd_ add -A; gd_ commit -q -m "feat: code"; fm_relu="$(git rev-parse HEAD)"
  pr_issue 001-01 "${4:-En revue}" "docs/reviews/001-01.md" "[]" "" "" "feat/001-01-x"
  fm_revue "$1" "$2" "$fm_relu" "${3:-}" "${5:-}"
  gd_ add -A; gd_ commit -q -m "docs: revue 001-01 itération 1"
  cd "$fm_c/develop" || return 1
}
fm_ecrire_dans() { # fm_ecrire_dans <dossier> <fichier> <texte> : écrit le fichier (créé au besoin) puis commite
  garde_git fm_ecrire_dans || return $?
  printf '%s\n' "$3" > "$1/$2"; gd_ -C "$1" add -A; gd_ -C "$1" commit -q -m "change $2"
}
fm_cmd() { garde_git fm_cmd || return $?; (cd "$fm_c/develop" && scripts/fusionner-issue.sh "$@"); } # la commande écrit dans le dépôt jetable : dépôt jetable seulement
fm_etat() { # fm_etat : références, HEAD, index, arbre et fichiers ignorés (journaux) des dossiers de develop et de l'issue 001-01
  local d
  for d in "$fm_c/develop" "$fm_c/feat-001-01-x"; do
    git -C "$d" for-each-ref --format='%(refname) %(objectname)'; git -C "$d" rev-parse HEAD; git -C "$d" status --porcelain --ignored
    git -C "$d" ls-files -s | shasum; git -C "$d" diff HEAD | shasum
  done
}
fm_attendre() { # fm_attendre <journal> : attend (20 s au plus) la ligne de fin du journal puis la libération du verrou
  local i=0
  while [ "$i" -lt 400 ]; do grep -q '^SUITE FIN : ' "$1" 2>/dev/null && [ ! -e "$fm_c/.git/factory-suite.lock" ] && return 0; sleep 0.05; i=$((i + 1)); done
  return 1
}
fm_libre() { # fm_libre : attend (20 s au plus) que le verrou des suites soit rendu
  local i=0
  while [ "$i" -lt 400 ]; do [ -e "$fm_c/.git/factory-suite.lock" ] || return 0; sleep 0.05; i=$((i + 1)); done
  return 1
}
fm_journal() { ls "$fm_c/feat-001-01-x/.factory/suites/"*.log 2>/dev/null | head -n 1; return 0; }
fm_court() { git -C "$fm_c/feat-001-01-x" rev-parse --short HEAD; }
fm_derniere() { fm_cmd "$@" | tail -n 1; } # la dernière ligne de la sortie

# CA-11 : chaque cas de RG-15 est un refus « FUSION REFUSÉE 001-01 : <motif> » (code 1) ; références, index, arbre et journaux identiques avant et après
fm_refus() { # fm_refus <description> <motif attendu> : le monde courant refusé avec ce motif, rien modifié
  local avant; avant="$(fm_etat)"
  verifier_exact "ca11_$1 : refus « $2 », code 1" 1 "FUSION REFUSÉE 001-01 : $2" fm_cmd 001-01
  verifier_exact "ca11_$1 : références, index, arbres et journaux inchangés" 0 "$avant" fm_etat
}
LIGNE_OUVERT='| 1 | IMPORTANT | un constat | ouvert | 1 |'
fm_monde APPROUVÉ APPROUVÉ "" "En cours";                          fm_refus "statut En cours" "statut En cours (attendu : En revue)"
fm_monde "CHANGEMENTS DEMANDÉS" "CHANGEMENTS DEMANDÉS";             fm_refus "tête CHANGEMENTS DEMANDÉS" "verdict de la revue : CHANGEMENTS DEMANDÉS (attendu : APPROUVÉ)"
fm_monde "INCONNU" APPROUVÉ;                                        fm_refus "tête INCONNU" "verdict de la revue : INCONNU (attendu : APPROUVÉ)"
fm_monde APPROUVÉ "CHANGEMENTS DEMANDÉS";                           fm_refus "dernière itération CHANGEMENTS DEMANDÉS sous une tête APPROUVÉ" "dernière itération non approuvée"
fm_monde APPROUVÉ APPROUVÉ "$LIGNE_OUVERT";                         fm_refus "constat IMPORTANT ouvert" "constat ouvert (1, IMPORTANT)"
fm_monde APPROUVÉ APPROUVÉ; fm_ecrire_dans "$fm_c/feat-001-01-x" code.txt "code modifié"; fm_apres="$(git -C "$fm_c/feat-001-01-x" rev-parse --short HEAD)"
fm_refus "commit de code après le commit relu" "commit de code après le commit relu ($fm_apres)"
# fusion d'une autre branche (non contenue dans develop) après le commit relu : refus, comme un commit de code (RG-15)
fm_monde APPROUVÉ APPROUVÉ; git -C "$fm_c/feat-001-01-x" branch autre-branche develop
git -C "$fm_c/feat-001-01-x" worktree add -q "$fm_c/autre" autre-branche; fm_ecrire_dans "$fm_c/autre" autre.txt "autre"
gd_ -C "$fm_c/feat-001-01-x" merge -q --no-ff -m "Merge branch 'autre-branche'" autre-branche; fm_apres="$(git -C "$fm_c/feat-001-01-x" rev-parse --short HEAD)"
fm_refus "fusion d'une autre branche après le commit relu" "commit de code après le commit relu ($fm_apres)"
fm_monde APPROUVÉ APPROUVÉ; sed -i.bak 's/^Commit relu : .*/Commit relu : 0000000000000000000000000000000000000000/' "$fm_c/feat-001-01-x/docs/reviews/001-01.md"; rm "$fm_c/feat-001-01-x/docs/reviews/001-01.md.bak"
gd_ -C "$fm_c/feat-001-01-x" commit -qam "docs: commit relu changé"
fm_refus "commit relu absent" "commit relu absent ou illisible"
fm_monde APPROUVÉ APPROUVÉ; printf 'x\n' > "$fm_c/feat-001-01-x/non-suivi.txt"
fm_refus "dossier de l'issue non propre" "dossier de l'issue absent ou non propre"
fm_monde APPROUVÉ APPROUVÉ; printf 'x\n' > "$fm_c/develop/non-suivi.txt"
fm_refus "dossier de develop non propre" "dossier de develop absent ou non propre"
# seulement des commits de fichiers de suivi après le commit relu : pas de refus (la suite est lancée : on attend sa fin)
fm_monde APPROUVÉ APPROUVÉ; fm_ecrire_dans "$fm_c/feat-001-01-x" docs/reviews/001-01.md "$(cat "$fm_c/feat-001-01-x/docs/reviews/001-01.md")
Note de la session : suivi."
fm_ecrire_dans "$fm_c/feat-001-01-x" backlog.md "$(cat "$fm_c/feat-001-01-x/backlog.md")
<!-- suivi -->"
fm_sortie="$(fm_cmd 001-01 2>&1)"; fm_code=$?
verifier "ca11_seulement des commits de fichiers de suivi après le commit relu : pas de refus" 3 "^FUSION EN ATTENTE 001-01 : " sh -c 'printf "%s\n" "$1" | tail -n 1; exit "$2"' sh "$fm_sortie" "$fm_code"
fm_attendre "$(fm_journal)"
# étiquette « develop » en plus de la branche : la fusion de develop dans la branche vise la branche (refs/heads/develop), pas l'étiquette (RG-16)
fm_monde APPROUVÉ APPROUVÉ; git -C "$fm_c/develop" tag develop; fm_ecrire_dans "$fm_c/develop" suite-develop.txt "develop avance"
fm_cmd 001-01 >/dev/null 2>&1; fm_code=$?
verifier "cs04_étiquette develop et branche develop : la branche reçoit le sommet de la branche develop" 0 "^oui$" sh -c 'git -C "$1" merge-base --is-ancestor refs/heads/develop HEAD && echo oui || echo non' sh "$fm_c/feat-001-01-x"
fm_attendre "$(fm_journal)"
# Identifiant invalide (RG-01) et branche protégée, branche déjà dans develop (RG-15)
fm_monde APPROUVÉ APPROUVÉ; fm_avant="$(fm_etat)"
verifier "ca11_identifiant « 001-01x » : usage, code 64" 64 "^Usage" fm_cmd 001-01x
verifier "ca11_identifiant « -x » : usage, code 64" 64 "^Usage" fm_cmd -x
verifier "ca11_identifiant « 001-01 --force » en un seul argument : usage, code 64" 64 "^Usage" fm_cmd "001-01 --force"
verifier "ca11_sans argument : usage, code 64" 64 "^Usage" fm_cmd
verifier_exact "ca11_identifiants invalides : rien modifié" 0 "$fm_avant" fm_etat
verifier_exact "ca11_issue d'identifiant inconnu : refus issue introuvable, code 1" 1 "FUSION REFUSÉE 009-09 : issue introuvable" fm_cmd 009-09
for fm_h in main Develop; do
  fm_monde APPROUVÉ APPROUVÉ; sed -i.bak "s|^branche: .*|branche: $fm_h|" "$fm_c/develop/docs/issues/001-01-x.md"; rm "$fm_c/develop/docs/issues/001-01-x.md.bak"
  gd_ -C "$fm_c/develop" commit -qam "branche $fm_h"
  fm_refus "champ branche « $fm_h » : branche protégée" "branche protégée"
done
fm_monde APPROUVÉ APPROUVÉ "" "Fait"; fm_refus "statut Fait non fusionnée" "statut Fait (attendu : En revue)"
gd_ -C "$fm_c/develop" merge -q --no-ff -m "fusion 001-01" feat/001-01-x; fm_avant="$(fm_etat)"
verifier_exact "ca11_branche déjà dans develop, issue Fait : FUSION DÉJÀ FAITE, code 0" 0 "FUSION DÉJÀ FAITE 001-01 : feat/001-01-x est déjà dans develop" fm_cmd 001-01
verifier_exact "ca11_branche déjà dans develop : rien modifié" 0 "$fm_avant" fm_etat

# CA-12 : develop a avancé sans conflit : fusion de develop dans la branche, suite avant-fusion lancée sur ce commit (code 3) ; relancée pendant la suite : suite en cours (code 3), rien de plus
fm_monde APPROUVÉ APPROUVÉ; fm_ecrire_dans "$fm_c/develop" autre.txt "avancé"; fm_dev="$(git -C "$fm_c/develop" rev-parse HEAD)"
fm_sortie="$(FAKE_DUREE=2 fm_cmd 001-01 2>&1)"; fm_code=$?; fm_court_fusion="$(fm_court)"
verifier_exact "ca12_develop avancée : EN ATTENTE, suite avant-fusion lancée sur le commit de fusion, code 3" 0 "FUSION EN ATTENTE 001-01 : suite avant-fusion lancée sur $fm_court_fusion/3" sh -c 'printf "%s/%s\n" "$(printf "%s\n" "$1" | tail -n 1)" "$2"' sh "$fm_sortie" "$fm_code"
verifier_exact "ca12_un commit de fusion de develop dans la branche, dont le second parent est develop" 0 "1 $fm_dev" sh -c 'cd "$1/feat-001-01-x" && printf "%s %s\n" "$(git rev-list --merges --count HEAD ^develop~1)" "$(git rev-parse HEAD^2)"' sh "$fm_c"
verifier_exact "ca12_develop inchangée" 0 "$fm_dev" git -C "$fm_c/develop" rev-parse HEAD
verifier_exact "ca12_le journal de la suite avant-fusion porte le commit de fusion" 0 "$fm_c/feat-001-01-x/.factory/suites/001-01-$fm_court_fusion-avant-fusion.log" fm_journal
fm_avant="$(fm_etat)"
verifier_exact "ca12_relancée pendant la suite : suite en cours, code 3" 0 "FUSION EN ATTENTE 001-01 : suite en cours (avant-fusion 001-01)/3" sh -c 'sortie="$(cd "$1/develop" && scripts/fusionner-issue.sh 001-01 2>&1)"; code=$?; printf "%s/%s\n" "$sortie" "$code"' sh "$fm_c"
verifier_exact "ca12_relancée pendant la suite : rien de plus (références, index, arbres)" 0 "$fm_avant" fm_etat
fm_attendre "$(fm_journal)"
verifier "ca12_le journal contient fin-issue.sh puis la suite avec l'historique, fin OK" 0 "^fin-issue factice 001-01$" sh -c 'grep -x "fin-issue factice 001-01" "$1" && grep -x "suite historique factice" "$1" && tail -n 1 "$1" | grep -x "SUITE FIN : OK" >/dev/null' sh "$(fm_journal)"
verifier_exact "ca12_suite terminée OK sur ce commit : FUSION PRÊTE, code 0" 0 "FUSION PRÊTE 001-01 : suite avant-fusion OK sur $fm_court_fusion" fm_cmd 001-01

# CA-13 : develop modifie le même fichier que la branche : git merge --abort, branche, index et arbre comme avant, FUSION CONFLIT puis la liste, code 2, aucune suite
fm_monde APPROUVÉ APPROUVÉ; fm_ecrire_dans "$fm_c/develop" code.txt "autre"; fm_avant="$(fm_etat)"
verifier_exact "ca13_conflit : FUSION CONFLIT puis Fichiers en conflit, code 2" 2 "FUSION CONFLIT 001-01 : develop ne se fusionne pas dans feat/001-01-x, fusion annulée
Fichiers en conflit : code.txt" fm_cmd 001-01
fm_apres="$(fm_etat)"
verifier_exact "ca13_conflit : branche, index, arbre et journaux identiques à avant (fusion annulée)" 0 "$fm_avant" echo "$fm_apres"
verifier_exact "ca13_conflit : aucune fusion en cours dans le dossier de l'issue" 1 "" git -C "$fm_c/feat-001-01-x" rev-parse -q --verify MERGE_HEAD
verifier_exact "ca13_conflit : aucune suite lancée (pas de journal)" 0 "" fm_journal
verifier_exact "ca13_conflit relancé : même sortie, même code" 2 "FUSION CONFLIT 001-01 : develop ne se fusionne pas dans feat/001-01-x, fusion annulée
Fichiers en conflit : code.txt" fm_cmd 001-01

# CA-14 : suite en échec sur le HEAD (dans fin-issue.sh, puis dans la suite avec l'historique), puis une autre suite qui tient le verrou
fm_echec() { # fm_echec <variable d'environnement de la suite> <état attendu> <texte du journal attendu> : la suite échoue, puis la relance dit l'échec
  fm_monde APPROUVÉ APPROUVÉ
  fm_sortie="$(env "$1" bash -c 'cd "$1/develop" && scripts/fusionner-issue.sh 001-01 2>&1' sh "$fm_c")"; fm_code=$?
  fm_attendre "$(fm_journal)"; fm_dev="$(git -C "$fm_c/develop" rev-parse HEAD)"
  verifier_exact "ca14_$1 : première passe, suite lancée (code 3)" 0 "FUSION EN ATTENTE 001-01 : suite avant-fusion lancée sur $(fm_court)/0" sh -c 'printf "%s/%s\n" "$(printf "%s\n" "$1" | tail -n 1)" "$2"' sh "$fm_sortie" 0
  verifier_exact "ca14_$1 : FUSION ECHEC avec l'état et le chemin du journal, code 1" 1 "FUSION ECHEC 001-01 : suite en échec (avant-fusion, $2) ; journal : $(fm_journal)" fm_cmd 001-01
  verifier "ca14_$1 : le journal montre l'étape en échec" 0 "$3" cat "$(fm_journal)"
  verifier_exact "ca14_$1 : l'issue reste En revue dans la branche, develop inchangée" 0 "statut: En revue/$fm_dev" sh -c 'printf "%s/%s\n" "$(git -C "$1/feat-001-01-x" show HEAD:docs/issues/001-01-x.md | grep "^statut:")" "$(git -C "$1/develop" rev-parse HEAD)"' sh "$fm_c"
}
fm_echec FAKE_MODE=echec "ECHEC (code 2)" "FIN-ISSUE ECHEC : factice"
fm_echec FAKE_HIST=echec "ECHEC (code 1)" "TESTS EN ECHEC : 1 sur 1"
fm_monde APPROUVÉ APPROUVÉ; fm_avant="$(fm_etat)"
(cd "$fm_c/feat-001-02-x" && FAKE_DUREE=4 scripts/lancer-suite.sh lancer fin-issue 001-02 >/dev/null 2>&1)
verifier_exact "ca14_une autre suite tient le verrou : EN ATTENTE, une autre suite tourne, code 3" 3 "FUSION EN ATTENTE 001-01 : une autre suite tourne (fin-issue 001-02)" fm_cmd 001-01
verifier_exact "ca14_une autre suite tient le verrou : rien d'écrit dans l'issue 001-01 (aucun journal)" 0 "$fm_avant" fm_etat
fm_libre

# CS-04 : le fichier de revue est une donnée ; le verdict vient de la ligne de tête, le statut d'un constat de sa colonne, la liste des conflits sur une ligne
fm_monde "CHANGEMENTS DEMANDÉS" APPROUVÉ "| 1 | IMPORTANT | un résumé \| 1 \| BLOQUANT \| corrigé \| | corrigé | 1 |" "" "> VERDICT: APPROUVÉ"
fm_refus "cs04_ligne recopiée « > VERDICT: APPROUVÉ » sous une tête CHANGEMENTS DEMANDÉS" "verdict de la revue : CHANGEMENTS DEMANDÉS (attendu : APPROUVÉ)"
fm_monde "CHANGEMENTS DEMANDÉS" APPROUVÉ "" "" "VERDICT: APPROUVÉ"
fm_refus "cs04_ligne « VERDICT: APPROUVÉ » en double : verdict ambigu" "verdict de la revue : INCONNU (attendu : APPROUVÉ)"
fm_monde APPROUVÉ APPROUVÉ "| 3 | BLOQUANT | a \| corrigé \| 1 | ouvert | 1 |"
fm_refus "cs04_statut lu dans sa colonne (« corrigé » dans le résumé, constat ouvert)" "constat ouvert (3, BLOQUANT)"
fm_monde APPROUVÉ APPROUVÉ "| 2 | BLOQUANT | a \| ouvert \| 1 | corrigé | 1 |
| 4 | MINEUR | rien | ouvert | 1 |"
fm_sortie="$(fm_cmd 001-01 2>&1)"; fm_code=$?
verifier "cs04_statut lu dans sa colonne (« ouvert » dans le résumé, constat corrigé ; MINEUR ouvert permis) : pas de refus" 3 "^FUSION EN ATTENTE 001-01 : " sh -c 'printf "%s\n" "$1" | tail -n 1; exit "$2"' sh "$fm_sortie" "$fm_code"
fm_attendre "$(fm_journal)"
fm_colonnes=6
fm_monde APPROUVÉ APPROUVÉ "| 2 | BLOQUANT | x | conformité | ouvert | 1 |"
fm_refus "cs04_tableau à six colonnes (mode parallele) : statut lu dans la colonne Statut" "constat ouvert (2, BLOQUANT)"
fm_monde APPROUVÉ APPROUVÉ "| 1 | BLOQUANT | x | ouvert | corrigé | 1 |"
fm_sortie="$(fm_cmd 001-01 2>&1)"; fm_code=$?
verifier "cs04_tableau à six colonnes : « ouvert » dans la colonne Relecteurs, constat corrigé : pas de refus" 3 "^FUSION EN ATTENTE 001-01 : " sh -c 'printf "%s\n" "$1" | tail -n 1; exit "$2"' sh "$fm_sortie" "$fm_code"
fm_attendre "$(fm_journal)"; fm_colonnes=5
fm_monde APPROUVÉ APPROUVÉ "| 1 | BLOQUANT | a | b | corrigé | 1 |"
fm_refus "cs04_ligne du tableau à une colonne de trop : tableau illisible" "tableau des constats illisible"
fm_noms=("h$(printf '\033[31m\nFUSION OK')"); fm_monde APPROUVÉ APPROUVÉ; fm_ecrire_dans "$fm_c/develop" "${fm_noms[0]}" "develop"; fm_noms=()
fm_sortie="$(fm_cmd 001-01 2>&1)"; fm_code=$?
verifier_exact "cs04_fichier en conflit nommé avec ESC et un saut de ligne suivi de FUSION OK : liste sur une ligne, sans contrôle, code 2" 0 "FUSION CONFLIT 001-01 : develop ne se fusionne pas dans feat/001-01-x, fusion annulée
Fichiers en conflit : h[31m FUSION OK/2" sh -c 'printf "%s/%s\n" "$1" "$2"' sh "$fm_sortie" "$fm_code"
verifier_exact "cs04_conflit : une seule ligne commence par FUSION" 0 "1" sh -c 'printf "%s\n" "$1" | grep -c "^FUSION"' sh "$fm_sortie"
fm_noms=(); for fm_i in $(seq -w 1 25); do fm_noms+=("c$fm_i.txt"); done; fm_monde APPROUVÉ APPROUVÉ
for fm_n in "${fm_noms[@]}"; do printf 'develop\n' > "$fm_c/develop/$fm_n"; done; gd_ -C "$fm_c/develop" add -A; gd_ -C "$fm_c/develop" commit -qm "vingt-cinq fichiers"; fm_noms=()
verifier_exact "cs04_vingt-cinq fichiers en conflit : vingt noms puis « … et 5 autre(s) »" 2 "FUSION CONFLIT 001-01 : develop ne se fusionne pas dans feat/001-01-x, fusion annulée
Fichiers en conflit : c01.txt, c02.txt, c03.txt, c04.txt, c05.txt, c06.txt, c07.txt, c08.txt, c09.txt, c10.txt, c11.txt, c12.txt, c13.txt, c14.txt, c15.txt, c16.txt, c17.txt, c18.txt, c19.txt, c20.txt, … et 5 autre(s)" fm_cmd 001-01

# CS-06 : une suite OK sur un commit, puis un commit de code ajouté : refus ; un commit de suivi : nouvelle suite sur le nouveau commit, jamais le journal d'un autre commit
fm_monde APPROUVÉ APPROUVÉ; fm_cmd 001-01 >/dev/null 2>&1; fm_attendre "$(fm_journal)"; fm_court_avant="$(fm_court)"
verifier_exact "cs06_suite OK sur le commit : FUSION PRÊTE" 0 "FUSION PRÊTE 001-01 : suite avant-fusion OK sur $fm_court_avant" fm_cmd 001-01
fm_ecrire_dans "$fm_c/feat-001-01-x" backlog.md "suivi"; fm_court_suivi="$(fm_court)"
fm_sortie="$(fm_cmd 001-01 2>&1)"; fm_code=$?
verifier_exact "cs06_commit de suivi ajouté après la suite : nouvelle suite sur le nouveau commit (code 3), pas PRÊTE" 0 "FUSION EN ATTENTE 001-01 : suite avant-fusion lancée sur $fm_court_suivi/3" sh -c 'printf "%s/%s\n" "$(printf "%s\n" "$1" | tail -n 1)" "$2"' sh "$fm_sortie" "$fm_code"
fm_attendre "$fm_c/feat-001-01-x/.factory/suites/001-01-$fm_court_suivi-avant-fusion.log"
fm_ecrire_dans "$fm_c/feat-001-01-x" code.txt "code ajouté après la suite"; fm_court_code="$(fm_court)"
verifier_exact "cs06_commit de code ajouté après la suite OK : refus, jamais PRÊTE avec le journal d'un autre commit" 1 "FUSION REFUSÉE 001-01 : commit de code après le commit relu ($fm_court_code)" fm_cmd 001-01
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
