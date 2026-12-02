#!/usr/bin/env bash
# Tests de factory/scripts/consigner.sh (un fichier de tests par script testé, PRD 022 ; PRD 013, issue 013-04).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "consigner.sh (consignation des étapes d'une issue : statut, fichier de revue, un commit par étape)" \
  factory/scripts/consigner.sh scripts/consigner.sh factory/scripts/statuts.sh scripts/statuts.sh factory/scripts/statuts.table factory/scripts/lib-issues.sh \
  factory/scripts/lib-constats.sh factory/scripts/lib-verdict.sh factory/scripts/lib-preuves.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/config-factory.sh scripts/config-factory.sh docs/issues/ docs/reviews/ docs/prd/ \
  docs/constats-recurrents.md backlog.md; then
# cn_* : dépôts jetables (branche develop, besoin F-01, issues 001-01 et 001-02) ; on s'y place, sur la branche feat/001-01-x de l'issue 001-01.
cn_depot() { # cn_depot [statut de 001-01] [revue] [notes] : projet de travail ; deuxième issue 001-02 pour que le besoin ne soit jamais « en retard »
  garde_git cn_depot || return $?
  st_depot
  gd_ config user.name t; gd_ config user.email t@t; gd_ config commit.gpgsign false
  pr_besoin "En cours"
  mkdir -p docs/prd docs/reviews; printf '# PRD\n' > docs/prd/p.md
  pr_issue 001-01 "${1:-À faire}" "${2:-}" "[]" "${3:-}"
  pr_issue 001-02 "À faire" "" "[]" ""
  gd_ add -A; gd_ commit -q -m "fixtures"; gd_ checkout -q -b feat/001-01-x
}
cn_cmd() { scripts/consigner.sh "$@"; }
cn_derniere() { cn_cmd "$@" | tail -n 1 | sed -E 's/\([0-9a-f]{7,}\)$/(SHA)/'; } # dernière ligne de sortie, sha court remplacé
cn_commits() { git rev-list --count develop..HEAD; }
cn_dernier() { git log -1 --name-only --format=%s; } # message puis fichiers du dernier commit
cn_etat() { { cat docs/issues/*.md; cat docs/reviews/*.md 2>/dev/null; git rev-list --count HEAD; git status --porcelain; } | cksum; } # octets des fichiers, nombre de commits, arbre
cn_erreurs_statuts() { scripts/statuts.sh | grep -c '^ERREUR' ; true; }

# CA-18 : demarrer puis en-revue, un commit chacun qui ne contient que le fichier d'issue
cn_depot
verifier_exact "ca18_demarrer : dernière ligne CONSIGNE avec le statut d'arrivée de la table" 0 "CONSIGNE 001-01 demarrer : En cours (SHA)" cn_derniere demarrer 001-01 feat/001-01-x
verifier_exact "ca18_demarrer : un seul commit, qui ne contient que le fichier d'issue" 0 "1
docs: issue 001-01 en cours

docs/issues/001-01-x.md" sh -c 'echo $(git rev-list --count develop..HEAD); git log -1 --name-only --format=%s'
verifier_exact "ca18_demarrer : seules les lignes statut et branche changent" 0 "-statut: À faire
-branche: 
+statut: En cours
+branche: feat/001-01-x" sh -c 'git diff -U0 HEAD~1 HEAD -- docs/issues/001-01-x.md | grep "^[-+][a-z]"'
verifier_exact "ca18_demarrer : arbre propre" 0 "" git status --porcelain
verifier_exact "ca18_en-revue : dernière ligne CONSIGNE" 0 "CONSIGNE 001-01 en-revue : En revue (SHA)" cn_derniere en-revue 001-01
verifier_exact "ca18_en-revue : deux commits sur la branche, le dernier ne contient que le fichier d'issue" 0 "2
docs: issue 001-01 en revue

docs/issues/001-01-x.md" sh -c 'echo $(git rev-list --count develop..HEAD); git log -1 --name-only --format=%s'
verifier_exact "ca18_statuts.sh ne signale aucune erreur après les deux étapes" 0 "0" cn_erreurs_statuts

# CA-25 : une erreur de statuts.sh visant le besoin de l'issue remet tout à l'identique (besoin Spécifié : démarrer le met en retard, E07)
cn_depot; pr_besoin "Spécifié"; gd_ commit -qam "besoin Spécifié"
cn_avant="$(cn_etat)"
verifier "ca25_demarrer : erreur de statuts.sh recopiée en dernière ligne, code 1" 1 "^CONSIGNATION ECHEC : ERREUR E07 besoin F-01 : statut Spécifié en retard" cn_cmd demarrer 001-01 feat/001-01-x
verifier_exact "ca25_demarrer refusé : fichiers, nombre de commits et arbre identiques octet pour octet" 0 "$cn_avant" cn_etat
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
