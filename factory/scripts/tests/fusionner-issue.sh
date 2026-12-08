#!/usr/bin/env bash
# Tests de factory/scripts/fusionner-issue.sh, partie préparation (un fichier de tests par script testé, PRD 022 ; PRD 021, issue 021-03).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "fusionner-issue.sh, préparation (préconditions, develop dans la branche, conflit, suite avant-fusion)" \
  factory/scripts/fusionner-issue.sh scripts/fusionner-issue.sh factory/scripts/lancer-suite.sh scripts/lancer-suite.sh factory/scripts/worktree-issue.sh scripts/worktree-issue.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-verdict.sh factory/scripts/verdict-revue.sh scripts/verdict-revue.sh factory/scripts/tests/fusionner-issue.sh \
  scripts/fin-issue.sh scripts/verify-clean.sh factory/scripts/tests/run.sh docs/issues/ docs/reviews/ docs/reviews/001-01.md docs/prd docs/prd/ docs/prd/p.md backlog.md docs/issues/001-01-x.md docs/issues/001-02-x.md; then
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
    printf 'VERDICT: %s\n\n# Revue 001-01 : T001-01\n\n## Suivi des constats\n| # | Gravité | Constat | Statut | Itération |\n|---|---|---|---|---|\n' "$1"
    [ -z "${4:-}" ] || printf '%s\n' "$4"
    printf "\n## Itération 1 (2026-12-08)\nVerdict de l'itération : %s\nCommit relu : %s\n" "$2" "$3"
    [ -z "${5:-}" ] || printf '\n%s\n' "$5"
  } > docs/reviews/001-01.md
}
fm_monde() { # fm_monde <tête> <verdict de l'itération> [ligne du tableau] [statut de l'issue] [corps du rapport] : l'issue 001-01 relue, un commit de revue ; on se place dans le dossier de develop
  garde_git fm_monde || return $?
  fm_base
  cd "$fm_c/feat-001-01-x" || return 1
  printf 'code\n' > code.txt; gd_ add code.txt; gd_ commit -q -m "feat: code"; fm_relu="$(git rev-parse HEAD)"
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
fm_journal() { ls "$fm_c/feat-001-01-x/.factory/suites/"*.log 2>/dev/null | head -n 1; }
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
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
