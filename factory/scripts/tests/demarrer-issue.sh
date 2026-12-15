#!/usr/bin/env bash
# Tests de factory/scripts/demarrer-issue.sh (un fichier de tests par script testé, PRD 022 ; PRD 021, issue 021-02).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "demarrer-issue.sh (démarrage d'une issue : dossier de travail, statuts, un commit, retour à l'état d'avant)" \
  factory/scripts/demarrer-issue.sh scripts/demarrer-issue.sh factory/scripts/worktree-issue.sh scripts/worktree-issue.sh factory/scripts/consigner.sh scripts/consigner.sh \
  factory/scripts/etat-issues.sh scripts/etat-issues.sh factory/scripts/statuts.sh scripts/statuts.sh factory/scripts/statuts.table factory/scripts/lib-issues.sh \
  factory/scripts/lib-constats.sh factory/scripts/lib-verdict.sh factory/scripts/lib-preuves.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/config-factory.sh scripts/config-factory.sh factory/scripts/verdict-revue.sh scripts/verdict-revue.sh \
  docs/issues/ docs/prd docs/prd/ docs/prd/p.md docs/reviews backlog.md docs/issues/001-01-x.md docs/issues/001-02-x.md docs/issues/001-03-x.md; then
# dm_* : dépôts jetables en structure bare (dossier Git commun, dossier de develop, dossiers d'issues frères), sous le dossier temporaire de la suite seulement.
dm_base() { # dm_base <statut du besoin F-01> : projet source (develop, backlog, PRD) ; les issues s'écrivent ensuite par pr_issue
  garde_git dm_base || return $?
  st_depot
  gd_ config user.name t; gd_ config user.email t@t; gd_ config commit.gpgsign false
  pr_besoin "$1"
  mkdir -p docs/prd docs/reviews; printf '# PRD\n' > docs/prd/p.md
}
dm_pret() { # dm_pret : commite le projet source, crée le conteneur bare (sans distant) et se place dans le dossier de develop
  garde_git dm_pret || return $?
  gd_ add -A; gd_ diff --cached --quiet || gd_ commit -q -m "fixtures"
  dm_c="$(mktemp -d "$racine_tmp/dm.XXXXXX")/cont"
  "$p/scripts/worktree-issue.sh" initialiser "$p" "$dm_c" >/dev/null 2>&1 || return 1
  git --git-dir="$dm_c/.git" remote remove origin
  git --git-dir="$dm_c/.git" config user.name t; git --git-dir="$dm_c/.git" config user.email t@t; git --git-dir="$dm_c/.git" config commit.gpgsign false
  git --git-dir="$dm_c/.git" worktree add -q "$dm_c/develop" develop
  dm_c="$(cd "$dm_c" && pwd -P)"
  cd "$dm_c/develop" || return 1
}
dm_etat() { # dm_etat : branches (avec leur commit), dossiers de travail, nombre de commits, arbre de develop (avant / après un refus)
  git for-each-ref --format='%(refname) %(objectname)' refs/heads; git worktree list --porcelain | grep -v '^HEAD '; git rev-list --all --count; git status --porcelain
}
dm_sans_marque() { dm_etat; test ! -e marque && test ! -e ../marque; } # l'état, et aucune commande du champ « branche » exécutée
dm_cmd() { garde_git dm_cmd || return $?; scripts/demarrer-issue.sh "$@"; } # la commande crée des dossiers et des commits : dépôt jetable seulement
dm_derniere() { dm_cmd "$@" | tail -n 1 | sed -E 's/\([0-9a-f]{7,}\)/(SHA)/'; }
dm_fichiers() { git show --name-only --format= "$1"; } # fichiers du commit <réf>

# CA-08 : deux issues sans dépendance, besoin Spécifié ; chaque démarrage = dossier, trois lignes, un seul commit, develop inchangée ; le besoin passe En cours avec la première seulement
dm_base "Spécifié"; pr_issue 001-01 "À faire" "" "[]" ""; pr_issue 001-02 "À faire" "" "[]" ""; dm_pret
dm_dev="$(git rev-parse develop)"; dm_court="$(git rev-parse --short develop)"
dm_sortie="$(dm_cmd 001-01 2>&1)"; dm_code=$?
verifier "ca08_première issue : code 0 et dernière ligne DEMARRAGE OK avec la fin de la ligne CONSIGNE" 0 "^DEMARRAGE OK 001-01 : En cours \([0-9a-f]{7,}\) ; besoin F-01 : En cours$" sh -c 'printf "%s\n" "$1" | tail -n 1; exit "$2"' sh "$dm_sortie" "$dm_code"
verifier_exact "ca08_première issue : lignes Dossier, Branche et Base dans l'ordre, avant la dernière" 0 "Dossier : $dm_c/feat-001-01-x
Branche : feat/001-01-x
Base : develop ($dm_court)" sh -c 'printf "%s\n" "$1" | head -n 3' sh "$dm_sortie"
verifier_exact "ca08_première issue : dossier de travail sur la branche de l'issue" 0 "feat/001-01-x" git -C "$dm_c/feat-001-01-x" symbolic-ref --short HEAD
verifier_exact "ca08_première issue : un seul commit sur la branche, avec le fichier d'issue et backlog.md" 0 "1
backlog.md
docs/issues/001-01-x.md" sh -c 'git rev-list --count develop..feat/001-01-x; git show --name-only --format= feat/001-01-x | sort'
verifier_exact "ca08_première issue : le besoin est En cours dans le commit" 0 "En cours" sh -c 'git show feat/001-01-x:backlog.md | grep "^| F-01 " | cut -d"|" -f5 | tr -d " " | sed "s/Encours/En cours/"'
verifier_exact "ca08_develop inchangée après le premier démarrage" 0 "$dm_dev" git rev-parse develop
gd_ merge -q --no-ff -m "fusion 001-01" feat/001-01-x # la session a fusionné la première issue : le besoin est En cours dans develop
dm_dev2="$(git rev-parse develop)"
dm_sortie2="$(dm_cmd 001-02 2>&1)"; dm_code2=$?
verifier "ca08_seconde issue : code 0, DEMARRAGE OK sans changement de besoin" 0 "^DEMARRAGE OK 001-02 : En cours \([0-9a-f]{7,}\)$" sh -c 'printf "%s\n" "$1" | tail -n 1; exit "$2"' sh "$dm_sortie2" "$dm_code2"
verifier_exact "ca08_seconde issue : un seul commit, qui ne contient que le fichier d'issue" 0 "1
docs/issues/001-02-x.md" sh -c 'git rev-list --count develop..feat/001-02-x; git show --name-only --format= feat/001-02-x'
verifier_exact "ca08_seconde issue : lignes Dossier et Branche" 0 "Dossier : $dm_c/feat-001-02-x
Branche : feat/001-02-x" sh -c 'printf "%s\n" "$1" | head -n 2' sh "$dm_sortie2"
verifier_exact "ca08_develop inchangée par le second démarrage (seule la fusion de la session l'a avancée)" 0 "$dm_dev2" git rev-parse develop
verifier_exact "ca08_aucune erreur de statuts.sh sur la branche de la seconde issue" 0 "0" sh -c 'cd "$1/feat-001-02-x" && scripts/statuts.sh | grep -c "^ERREUR"; true' sh "$dm_c"

# CA-09 : issue non démarrable (dépendance En revue, puis Fait sur sa branche mais non fusionnée), reprise, statut Fait ; rien créé à chaque refus
dm_base "En cours"
pr_issue 001-01 "En revue" "" "[]" ""; pr_issue 001-02 "À faire" "" "[]" "" "001-01"; pr_issue 001-03 "À faire" "" "[]" ""; pr_issue 001-04 "À faire" "" "[]" "" "001-05"; pr_issue 001-05 "Fait" "" "[]" ""
gd_ add -A; gd_ commit -q -m "base"
gd_ checkout -q -b feat/001-01-x; pr_issue 001-01 "Fait" "" "[]" ""; gd_ commit -qam "001-01 fait sur sa branche"; gd_ checkout -q develop
dm_pret; dm_avant="$(dm_etat)"
verifier_exact "ca09_précondition : la dépendance est Fait sur sa branche et En revue dans develop" 0 "Fait/En revue" sh -c 'printf "%s/%s\n" "$(git show feat/001-01-x:docs/issues/001-01-x.md | sed -n "s/^statut: //p")" "$(sed -n "s/^statut: //p" docs/issues/001-01-x.md)"'
verifier "ca09_dépendance En revue : refus issue non démarrable, code 1" 1 "^DEMARRAGE REFUSÉ 001-02 : issue non démarrable \(.*001-01.*En revue" dm_cmd 001-02
verifier_exact "ca09_dépendance En revue : rien créé (branches, dossiers, commits et arbre identiques)" 0 "$dm_avant" dm_etat
# la dépendance est Fait sur sa branche seulement : sur develop elle reste En revue (non fusionnée)
verifier "ca09_dépendance Fait mais non fusionnée dans develop : refus issue non démarrable, code 1" 1 "^DEMARRAGE REFUSÉ 001-02 : issue non démarrable \(.*001-01" dm_cmd 001-02
verifier_exact "ca09_dépendance Fait non fusionnée : rien créé" 0 "$dm_avant" dm_etat
verifier "ca09_issue d'identifiant inconnu : refus issue introuvable, code 1" 1 "^DEMARRAGE REFUSÉ 009-09 : issue introuvable$" dm_cmd 009-09
verifier "ca09_dépendance Fait et fusionnée dans develop : l'issue est démarrée, code 0" 0 "^DEMARRAGE OK 001-04 : En cours" dm_cmd 001-04
dm_cmd 001-03 >/dev/null 2>&1; gd_ merge -q --no-ff -m "fusion 001-03" feat/001-03-x # démarrée puis fusionnée : En cours dans develop, dossier présent
dm_apres_demarrage="$(dm_etat)"
verifier_exact "ca09_issue En cours dont le dossier existe : DEMARRAGE DÉJÀ FAIT, code 0" 0 "DEMARRAGE DÉJÀ FAIT 001-03 : $dm_c/feat-001-03-x" dm_cmd 001-03
verifier_exact "ca09_reprise : rien modifié" 0 "$dm_apres_demarrage" dm_etat
dm_base "En cours"; pr_issue 001-01 "Fait" "" "[]" ""; pr_issue 001-02 "En cours" "" "[]" ""; dm_pret; dm_avant="$(dm_etat)"
verifier "ca09_statut Fait : refus « statut Fait (attendu : À faire) », code 1" 1 "^DEMARRAGE REFUSÉ 001-01 : statut Fait \(attendu : À faire\)$" dm_cmd 001-01
verifier "ca09_statut En cours sans dossier : refus sur le statut, code 1" 1 "^DEMARRAGE REFUSÉ 001-02 : statut En cours \(attendu : À faire\)$" dm_cmd 001-02
verifier_exact "ca09_refus de statut : rien créé" 0 "$dm_avant" dm_etat

# CA-10 : refus de consigner.sh demarrer (besoin À faire : E07), puis refus de worktree-issue.sh creer (branche protégée) ; le dépôt est rendu à l'état d'avant
dm_base "À faire"; pr_issue 001-01 "À faire" "" "[]" ""; dm_pret; dm_avant="$(dm_etat)"
verifier "ca10_refus de consigner.sh : ligne recopiée (erreur de statuts.sh), code 1" 1 "^DEMARRAGE REFUSÉ 001-01 : CONSIGNATION ECHEC : ERREUR E07 besoin F-01" dm_cmd 001-01
verifier_exact "ca10_refus de consigner.sh : aucune branche ni dossier de l'issue, listes et commits identiques" 0 "$dm_avant" dm_etat
verifier_exact "ca10_refus de consigner.sh : le dossier de l'issue n'existe plus" 0 "absent" sh -c 'test -e "$1/feat-001-01-x" && echo present || echo absent' sh "$dm_c"
dm_base "En cours"; pr_issue 001-01 "À faire" "" "[]" "" "" "develop"; dm_pret; dm_avant="$(dm_etat)"
verifier "ca10_refus de worktree-issue.sh creer : ligne recopiée, code 1" 1 "^DEMARRAGE REFUSÉ 001-01 : Branche protégée" dm_cmd 001-01
verifier_exact "ca10_refus de worktree-issue.sh creer : listes et commits identiques" 0 "$dm_avant" dm_etat

# CS-03 : identifiants invalides (64), champs « branche » hostiles (refus recopié), rien créé, main et develop inchangées, aucune commande exécutée
dm_base "En cours"; pr_issue 001-01 "À faire" "" "[]" ""; dm_pret
git branch main develop; dm_avant="$(dm_etat)"; dm_main="$(git rev-parse main)"; dm_dev="$(git rev-parse develop)"
verifier "cs03_« ../x » : usage, code 64" 64 "^Usage" dm_cmd ../x
verifier "cs03_« -x » : usage, code 64, jamais lu comme une option" 64 "^Usage" dm_cmd -x
verifier "cs03_« 001-01 --base main » en deux arguments : usage, code 64" 64 "^Usage" dm_cmd 001-01 --base main
verifier "cs03_« 001-01 --base main » en un seul argument : usage, code 64" 64 "^Usage" dm_cmd "001-01 --base main"
verifier "cs03_forme à quatre chiffres : usage, code 64" 64 "^Usage" dm_cmd 0001-01
verifier "cs03_sans argument : usage, code 64" 64 "^Usage" dm_cmd
verifier_exact "cs03_formes invalides : rien créé" 0 "$dm_avant" dm_etat
for dm_h in main Develop 'feat/a;touch marque' '--upload-pack=x'; do
  dm_base "En cours"; pr_issue 001-01 "À faire" "" "[]" "" "" "$dm_h"; dm_pret; git branch main develop; dm_avant="$(dm_etat)"
  verifier "cs03_champ branche « $dm_h » : refus de worktree-issue.sh recopié, code 1" 1 "^DEMARRAGE REFUSÉ 001-01 : (Branche|Le dossier)" dm_cmd 001-01
  verifier_exact "cs03_champ branche « $dm_h » : rien créé, aucun fichier « marque »" 0 "$dm_avant" dm_sans_marque
done

# Régression SIGPIPE : le relevé des branches (~320 Ko) dépasse le tampon du tube et les branches cherchées sont en tête de liste : un `printf … | grep -q`
# sous pipefail prend alors des branches existantes pour des branches apparues, et le retour à l'état d'avant les supprime. Le fichier non suivi empêche le retrait du dossier de develop.
dm_base "En cours"; pr_issue 001-01 "À faire" "" "[]" "" "" "develop"; dm_pret
printf 'x\n' > non-suivi
dm_long="$(printf '%0240d' 0)"
{ printf 'create refs/heads/aaa-existante %s\n' "$(git rev-parse develop)"
  for n in $(seq 1000 1649); do printf 'create refs/heads/z/%s/%s/%s %s\n' "$dm_long" "$dm_long" "$n" "$(git rev-parse develop)"; done
} | { garde_git update-ref && git update-ref --stdin; }
garde_git pack-refs && git pack-refs --all
dm_avant="$(dm_etat | cksum)"
verifier_exact "SIGPIPE : précondition, relevé des branches de plus de 300 Ko" 0 "oui" sh -c 'test "$(git for-each-ref --format="%(refname)" refs/heads | wc -c)" -gt 300000 && echo oui'
verifier_exact "SIGPIPE : refus de creer avec un relevé plus grand que le tampon du tube, aucune ligne de retour incomplet" 1 "DEMARRAGE REFUSÉ 001-01 : Branche protégée dans l'en-tête de l'issue 001-01 (champ « branche ») : rien n'est créé ni déplacé." dm_cmd 001-01
verifier_exact "SIGPIPE : aucune branche existante supprimée par le retour à l'état d'avant" 0 "$dm_avant" sh -c '{ git for-each-ref --format="%(refname) %(objectname)" refs/heads; git worktree list --porcelain | grep -v "^HEAD "; git rev-list --all --count; git status --porcelain; } | cksum'

# retour_arriere, extraite du script et lancée par /bin/bash avec un git doublé (seule « feat/nouvelle » est apparue depuis le relevé), sans aucun temporaire inscriptible
# (ulimit -f 0) : une here-string n'y lance plus grep et les branches existantes étaient supprimées. La garde de texte tient aussi là où bash fait ses here-strings par un tube.
dm_retour() {
  /bin/bash -c 'eval "$(sed -n "/^retour_arriere()/,/^}/p" "$1")"
    dossier_de_branche() { :; }
    neutraliser() { cat; }
    git() { case "$1" in
      for-each-ref) printf "%s\n" refs/heads/feat/autre refs/heads/feat/nouvelle refs/heads/main ;;
      branch) echo "supprimée : $3" >&3 ;;
    esac; }
    branches_avant="refs/heads/feat/autre
refs/heads/main"
    ( trap "" XFSZ; ulimit -f 0; exec 3>&1; retour_arriere 2>/dev/null ) | cat' _ "$p/scripts/demarrer-issue.sh"
}
verifier_exact "retour_arriere sans temporaire inscriptible : seule la branche apparue est supprimée, main et feat/autre restent" 0 "supprimée : feat/nouvelle" dm_retour
verifier_exact "retour_arriere : ni here-string ni tube vers grep" 0 "0" awk '/^retour_arriere\(\)/ { f = 1 } f && (/<<</ || /\|.*grep/) { n++ } f && /^}/ { exit } END { print n + 0 }' "$p/scripts/demarrer-issue.sh"

# Contrôle des dépendances : le script entier, lancé par /bin/bash sans aucun temporaire inscriptible (ulimit -f 0), avec etat-issues.sh et worktree-issue.sh doublés
# (« creer appelé » = le contrôle a laissé passer). Une boucle lue par here-string n'y tourne pas et l'issue démarrait malgré une dépendance non Fait.
dm_dependances() { # dm_dependances <contenu de depend_de> : sortie et code de demarrer-issue.sh 001-09 ; 001-01 est Fait, 001-02 En revue
  garde_git dm_dependances || return $?
  local d; d="$(mktemp -d "$racine_tmp/dm.XXXXXX")" || return 1
  mkdir -p "$d/scripts" "$d/docs/issues"
  cp "$p"/scripts/demarrer-issue.sh "$p"/scripts/lib-*.sh "$d/scripts/"
  printf '#!/bin/sh\nprintf "%%s\\n" "| 001-01 | T | Fait | - | - |" "| 001-02 | T | En revue | - | - |"\n' > "$d/scripts/etat-issues.sh"
  printf '#!/bin/sh\necho "creer appelé"; exit 1\n' > "$d/scripts/worktree-issue.sh"
  chmod +x "$d"/scripts/*.sh
  printf -- '---\nid: 001-09\nstatut: À faire\ndepend_de: [%s]\n---\n' "$1" > "$d/docs/issues/001-09-x.md"
  ( cd "$d" && garde_git dm_dependances && git init -q . ) || return 1
  ( cd "$d" || exit 1
    ( trap '' XFSZ; ulimit -f 0; exec /bin/bash scripts/demarrer-issue.sh 001-09 2>/dev/null ) | cat; exit "${PIPESTATUS[0]}" )
}
verifier_exact "dépendances sans temporaire inscriptible : dépendance En revue, démarrage refusé" 1 "DEMARRAGE REFUSÉ 001-09 : issue non démarrable (dépendance 001-02 : statut En revue, attendu : Fait et fusionnée dans develop)" dm_dependances "001-02"
verifier_exact "dépendances sans temporaire inscriptible : seconde dépendance En revue, démarrage refusé" 1 "DEMARRAGE REFUSÉ 001-09 : issue non démarrable (dépendance 001-02 : statut En revue, attendu : Fait et fusionnée dans develop)" dm_dependances "001-01, 001-02"
verifier_exact "dépendances sans temporaire inscriptible : dépendance introuvable, démarrage refusé" 1 "DEMARRAGE REFUSÉ 001-09 : issue non démarrable (dépendance 001-07 introuvable)" dm_dependances "001-07"
verifier_exact "dépendances sans temporaire inscriptible : « * » lu tel quel, aucun nom de fichier développé" 1 "DEMARRAGE REFUSÉ 001-09 : issue non démarrable (dépendance * introuvable)" dm_dependances "*"
verifier_exact "dépendances sans temporaire inscriptible : dépendance Fait, le contrôle laisse passer jusqu'à creer" 1 "DEMARRAGE REFUSÉ 001-09 : creer appelé" dm_dependances "001-01"
verifier_exact "dépendances sans temporaire inscriptible : aucune dépendance, le contrôle laisse passer jusqu'à creer" 1 "DEMARRAGE REFUSÉ 001-09 : creer appelé" dm_dependances ""
verifier_exact "contrôle des dépendances : ni here-string ni here-doc" 0 "0" awk '/^dependances=/ { f = 1; next } f && /<</ { n++ } f && /^# Retour/ { exit } END { print n + 0 }' "$p/scripts/demarrer-issue.sh"
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
