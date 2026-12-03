#!/usr/bin/env bash
# Tests de factory/scripts/taille-revue.sh (un fichier de tests par script testé, PRD 022 ; PRD 013, issue 013-05) : classement de la plage <base>..HEAD
# en REVUE REDUITE ou REVUE COMPLETE, sûreté de <base> et des noms de fichiers, texte du skill deliver (annexe du mode parallèle).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "taille-revue.sh (classement de la revue : réduite ou complète, PRD 013, issue 013-05)" \
  factory/scripts/taille-revue.sh scripts/taille-revue.sh scripts/migrer-config.sh factory/scripts/lib-config.sh factory/scripts/criteres-sans-test.sh factory/skills/deliver/SKILL.md factory/skills/deliver/parallele.md 'docs/*' factory/scripts/tests/x.sh factory/scripts/lib-nouvelle.sh factory/claude/roles.conf 'factory/skills/owasp-check/*' 'factory/prompts/*' factory/skills/autre/SKILL.md scripts/criteres-sans-test.sh; then

# tv_* : dépôts jetables (branche develop, un commit de base), on s'y place ; tv_base = la base de la plage, qui avance avec tv_avance.
tv_depot() { # tv_depot : projet jetable avec un premier commit, tv_base = ce commit
  garde_git tv_depot || return $?
  p="$(nouveau_projet)"; cd "$p" || exit 1
  gd_ init -q -b develop .; rm -f docs/issues/[0-9]*.md
  tv_commit; tv_avance
}
tv_commit() { garde_git tv_commit || return $?; gd_ add -A; gd_ commit -q --allow-empty -m "c"; }
tv_avance() { tv_base="$(git rev-parse HEAD)"; } # la base devient le dernier commit
tv_lignes() { # tv_lignes <chemin> <n> : écrit n lignes dans le fichier (créé, ou remplacé)
  garde_ecriture tv_lignes || return $?
  tv_dossier "$1"; seq 1 "$2" | sed 's/^/ligne /' > "$1"
}
tv_ajoute() { garde_ecriture tv_ajoute || return $?; tv_dossier "$1"; printf 'ajout\n' >> "$1"; } # tv_ajoute <chemin> : une ligne de plus
tv_dossier() { case "$1" in */*) mkdir -p -- "${1%/*}" ;; esac; } # tv_dossier <chemin> : crée le dossier du fichier (le nom peut contenir un saut de ligne : pas de dirname, qui le perd)
tv_binaire() { garde_ecriture tv_binaire || return $?; tv_dossier "$1"; printf 'a\000b\n' > "$1"; } # tv_binaire <chemin> : un fichier binaire (octet nul)
tv_classe() { scripts/taille-revue.sh "$tv_base"; }
tv_stdout() { "$@" 2>/dev/null; } # tv_stdout <commande> : la seule sortie standard (l'avertissement de transition des anciens noms de clés est sur la sortie d'erreur)
tv_stderr() { "$@" 2>&1 >/dev/null; } # tv_stderr <commande> : la seule sortie d'erreur
reduite_dt="REVUE REDUITE : documentation et tests seulement"

# CA-26 : documentation et tests seulement (500 lignes) : réduite, quel que soit le nombre de lignes
tv_depot; tv_lignes docs/guide.md 300; tv_lignes src/test/CheckTest.sh 150; tv_lignes factory/scripts/tests/x.sh 50; tv_commit
verifier_exact "ca26_des .md et le dossier des tests (500 lignes) : documentation et tests seulement, code 0" 0 "$reduite_dt" tv_classe
tv_avance; tv_lignes README.md 20; tv_lignes src/test/sous/dossier/AutreTest.sh 480; tv_commit
verifier_exact "ca26_un .md racine et un test en sous-dossier (500 lignes) : réduite" 0 "$reduite_dt" tv_classe
tv_avance; tv_lignes docs/grand.md 500; tv_lignes factory/scripts/lib-nouvelle.sh 5; tv_commit
verifier_exact "ca26_500 lignes de documentation et 5 lignes de script : complète (le script n'est ni documentation ni test)" 0 "REVUE COMPLETE : 505 lignes modifiées" tv_classe
tv_avance; tv_lignes docs/note.txt 60; tv_commit
verifier_exact "ca26_un fichier texte hors .md n'est pas de la documentation : complète à 60 lignes" 0 "REVUE COMPLETE : 60 lignes modifiées" tv_classe
tv_avance; tv_lignes src/testament/a.sh 60; tv_commit
verifier_exact "ca26_src/testament n'est pas src/test (préfixe de dossier, pas de nom) : complète" 0 "REVUE COMPLETE : 60 lignes modifiées" tv_classe

# CA-27 : seuil de 50 lignes (ajoutées et retirées), pour toute branche, sans fichier binaire
tv_depot; gd_ checkout -q -b feat/013-99-essai
tv_lignes src/main/App.sh 49; tv_commit
verifier_exact "ca27_49 lignes de script sur une branche feat/ : réduite" 0 "REVUE REDUITE : 49 lignes modifiées" tv_classe
gd_ checkout -q develop; gd_ checkout -q -b fix/013-99-essai; tv_avance
verifier_exact "ca27_plage vide : réduite, 0 ligne" 0 "REVUE REDUITE : 0 lignes modifiées" tv_classe
tv_lignes src/main/App.sh 49; tv_commit
verifier_exact "ca27_49 lignes de script sur une branche fix/ : réduite" 0 "REVUE REDUITE : 49 lignes modifiées" tv_classe
tv_avance; tv_lignes src/main/Autre.sh 50; tv_commit
verifier_exact "ca27_50 lignes : complète" 0 "REVUE COMPLETE : 50 lignes modifiées" tv_classe
tv_avance; tv_lignes src/main/App.sh 24; tv_lignes src/main/Autre.sh 50; tv_commit # retire 25 lignes d'App.sh, 0 de plus
verifier_exact "ca27_les lignes retirées comptent (25 retirées de 49) : réduite à 25" 0 "REVUE REDUITE : 25 lignes modifiées" tv_classe
tv_avance; tv_lignes src/main/App.sh 25; tv_lignes src/main/B.sh 24; tv_lignes src/main/Autre.sh 1; tv_commit # +1 ligne, +24 lignes, -49 lignes
verifier_exact "ca27_lignes ajoutées et retirées additionnées (1 + 24 + 49 = 74) : complète" 0 "REVUE COMPLETE : 74 lignes modifiées" tv_classe
tv_avance; tv_lignes src/main/C.sh 3; tv_binaire src/main/Image.bin; tv_commit
verifier_exact "ca27_3 lignes et un fichier binaire : complète" 0 "REVUE COMPLETE : fichier binaire" tv_classe
tv_avance; tv_lignes docs/guide.md 3; tv_binaire docs/dessin.png; tv_commit
verifier_exact "ca27_un binaire hors documentation et tests (même sous 50 lignes) : complète" 0 "REVUE COMPLETE : fichier binaire" tv_classe

# CA-28 : fichier sensible : toujours complète, la raison nomme la catégorie et le chemin
tv_depot
tv_cas_sensible() { # tv_cas_sensible <chemin> <catégorie> : une ligne dans ce fichier (seul changement de la plage) ; la raison attendue est exacte
  local desc="ca28_$1 : $2"
  tv_ajoute "$1"; tv_commit
  verifier_exact "$desc" 0 "REVUE COMPLETE : fichier sensible ($2) : $1" tv_classe
  tv_avance
}
tv_cas_sensible .claude/settings.json "permissions des agents"
tv_cas_sensible .claude/agents/developer.md "permissions des agents"
tv_cas_sensible factory/claude/roles.conf "permissions des agents"
tv_cas_sensible .github/workflows/ci.yml "CI"
tv_cas_sensible .github/pull_request_template.md "CI"
for tv_m in pom.xml build.gradle build.gradle.kts settings.gradle package.json package-lock.json yarn.lock pnpm-lock.yaml requirements.txt requirements-dev.txt Pipfile Pipfile.lock poetry.lock pyproject.toml go.mod go.sum Cargo.toml Cargo.lock Gemfile Gemfile.lock composer.json composer.lock gradle/libs.versions.toml app/pom.xml; do
  tv_cas_sensible "$tv_m" "dépendances"
done
tv_cas_sensible .factory.conf "configuration de la factory"
tv_cas_sensible .factory-verify "configuration de la factory"
tv_cas_sensible factory/skills/owasp-check/SKILL.md "skill owasp-check"
tv_cas_sensible factory/skills/owasp-check/JAVA.md "skill owasp-check"
tv_cas_sensible factory/prompts/code-reviewer.md "prompt de relecteur"
tv_cas_sensible factory/prompts/code-reviewer-conformite.md "prompt de relecteur"
tv_cas_sensible factory/prompts/code-reviewer-qualite.md "prompt de relecteur"
tv_cas_sensible factory/prompts/code-reviewer-securite.md "prompt de relecteur"
tv_cas_sensible factory/prompts/briefs/relecteurs.md "prompt de relecteur"
tv_cas_sensible factory/prompts/briefs/reviewer.md "prompt de relecteur"
# un fichier voisin non sensible reste réduit, et un fichier sensible noyé parmi 500 lignes de documentation et de tests rend la revue complète
tv_lignes factory/prompts/developer.md 3; tv_lignes docs/pom.md 3; tv_lignes factory/skills/autre/SKILL.md 3; tv_commit
verifier_exact "ca28_prompt du developer, doc nommée pom, skill voisin : documentation et tests seulement" 0 "$reduite_dt" tv_classe
tv_avance; tv_lignes docs/guide.md 300; tv_lignes src/test/T.sh 200; tv_ajoute .github/dependabot.yml; tv_commit
verifier_exact "ca28_un fichier sensible parmi 500 lignes de documentation et de tests : complète" 0 "REVUE COMPLETE : fichier sensible (CI) : .github/dependabot.yml" tv_classe
tv_avance; tv_lignes src/main/Petit.sh 3; tv_ajoute .claude/settings.json; tv_commit
verifier_exact "ca28_un fichier sensible et 3 lignes de script (sous le seuil) : complète" 0 "REVUE COMPLETE : fichier sensible (permissions des agents) : .claude/settings.json" tv_classe

# CA-29 : DOSSIER_TESTS résolu comme criteres-sans-test.sh (variable, FACTORY_, .factory.local.conf, .factory.conf, détection)
tv_depot; rmdir src/test; mkdir qa other; printf 'DOSSIER_TESTS=qa\n' > .factory.conf; tv_commit; tv_avance
tv_lignes qa/check.sh 80; tv_commit
verifier_exact "ca29_DOSSIER_TESTS réglé dans .factory.conf : le dossier qa/ est le dossier des tests" 0 "$reduite_dt" tv_stdout tv_classe
verifier_exact "ca29_la variable DOSSIER_TESTS l'emporte sur .factory.conf (qa/ n'est plus un dossier de tests)" 0 "REVUE COMPLETE : 80 lignes modifiées" tv_stdout env DOSSIER_TESTS=other scripts/taille-revue.sh "$tv_base"
verifier_exact "ca29_FACTORY_DOSSIER_TESTS l'emporte sur .factory.conf" 0 "REVUE COMPLETE : 80 lignes modifiées" tv_stdout env FACTORY_DOSSIER_TESTS=other scripts/taille-revue.sh "$tv_base"
verifier_exact "ca29_la variable DOSSIER_TESTS vide est ignorée (comme criteres-sans-test.sh) : .factory.conf s'applique" 0 "$reduite_dt" tv_stdout env DOSSIER_TESTS= scripts/taille-revue.sh "$tv_base"
printf 'DOSSIER_TESTS=other\n' > .factory.local.conf
verifier_exact "ca29_.factory.local.conf l'emporte sur .factory.conf" 0 "REVUE COMPLETE : 80 lignes modifiées" tv_stdout tv_classe
rm -f .factory.local.conf
verifier_exact "ca29_la variable DOSSIER_TESTS=qa désigne le dossier même sans .factory.conf réglé sur lui" 0 "$reduite_dt" tv_stdout env DOSSIER_TESTS=qa scripts/taille-revue.sh "$tv_base"
verifier_exact "ca29_ancien nom DOSSIER_TESTS dans .factory.conf : avertissement de transition sur la sortie d'erreur (RG-05)" 0 "AVERTISSEMENT : clé DOSSIER_TESTS obsolète (.factory.conf) : renommez-la TESTS_DIR (scripts/migrer-config.sh)" tv_stderr tv_classe
tv_depot; rmdir src/test; mkdir qa other; printf 'TESTS_DIR=qa\n' > .factory.conf; tv_commit; tv_avance
tv_lignes qa/check.sh 80; tv_commit
verifier_exact "ca29_nouveau nom TESTS_DIR réglé dans .factory.conf : le dossier qa/ est le dossier des tests, sans avertissement" 0 "$reduite_dt" tv_classe
verifier_exact "ca29_TESTS_DIR dans .factory.conf : aucune sortie d'erreur" 0 "" tv_stderr tv_classe
verifier_exact "ca29_la variable TESTS_DIR l'emporte sur .factory.conf (qa/ n'est plus un dossier de tests)" 0 "REVUE COMPLETE : 80 lignes modifiées" env TESTS_DIR=other scripts/taille-revue.sh "$tv_base"
verifier_exact "ca29_la variable TESTS_DIR=qa désigne le dossier, sans avertissement" 0 "$reduite_dt" env TESTS_DIR=qa scripts/taille-revue.sh "$tv_base"
verifier "ca29_un dossier configuré absent : code 64, sans repli" 64 "" env DOSSIER_TESTS=absent scripts/taille-revue.sh "$tv_base"
verifier "ca29_un chemin absolu configuré : code 64" 64 "" env DOSSIER_TESTS=/tmp scripts/taille-revue.sh "$tv_base"
verifier "ca29_un chemin qui remonte configuré : code 64" 64 "" env DOSSIER_TESTS=../x scripts/taille-revue.sh "$tv_base"
tv_depot; rmdir src/test; mkdir tests; tv_lignes tests/UnTest.sh 90; tv_commit
verifier_exact "ca29_rien de configuré : détection du dossier tests/" 0 "$reduite_dt" tv_classe
tv_depot; tv_lignes src/test/T.sh 90; tv_commit
verifier_exact "ca29_rien de configuré : détection de src/test" 0 "$reduite_dt" tv_classe
verifier "ca29_taille-revue.sh lit DOSSIER_TESTS par config_dossier_tests, comme criteres-sans-test.sh (pas de second lecteur)" 0 "" sh -c 'grep -q "config_dossier_tests" scripts/taille-revue.sh && grep -q "config_dossier_tests" scripts/criteres-sans-test.sh && ! grep -qE "config_fichier_valeur|config_valeur" scripts/taille-revue.sh'

# CS-10 : sûreté de <base>, des noms de fichiers et de la raison
tv_depot; tv_lignes docs/a.md 3; tv_commit
for tv_h in '--output=x' '-x' '--' '-' ''; do
  verifier "cs10_base « $tv_h » : refusée, code 64, usage" 64 "Usage" scripts/taille-revue.sh "$tv_h"
done
verifier "cs10_aucun fichier x ni --output=x créé" 0 "" sh -c '[ ! -e x ] && [ ! -e ./--output=x ]'
verifier "cs10_SHA inexistant : code 64" 64 "Base" scripts/taille-revue.sh 0123456789abcdef0123456789abcdef01234567
verifier "cs10_nom de branche inexistant : code 64" 64 "Base" scripts/taille-revue.sh branche-inconnue
verifier "cs10_sans argument : code 64, usage" 64 "Usage" scripts/taille-revue.sh
verifier "cs10_deux arguments : code 64, usage" 64 "Usage" scripts/taille-revue.sh HEAD HEAD
verifier "cs10_un objet qui n'est pas un commit (un arbre) : code 64" 64 "Base" sh -c 'scripts/taille-revue.sh "$(git rev-parse HEAD^{tree})"'
verifier_exact "cs10_base valide HEAD (plage vide) : réduite, code 0" 0 "REVUE REDUITE : 0 lignes modifiées" scripts/taille-revue.sh HEAD
gd_ branch autre HEAD~1
verifier_exact "cs10_base donnée en nom de branche : acceptée" 0 "REVUE REDUITE : documentation et tests seulement" scripts/taille-revue.sh autre
# base non ancêtre : la branche « parallele » porte un commit absent de develop
tv_depot; gd_ checkout -q -b parallele; tv_lignes docs/p.md 3; tv_commit; tv_non_ancetre="$(git rev-parse HEAD)"; gd_ checkout -q develop; tv_lignes docs/d.md 3; tv_commit
verifier_exact "cs10_base non ancêtre de HEAD : complète" 0 "REVUE COMPLETE : base non ancêtre de HEAD" scripts/taille-revue.sh "$tv_non_ancetre"
# renommages : les deux chemins comptent
tv_depot; tv_lignes factory/claude/roles.conf 10; tv_lignes docs/y.md 11; tv_commit; tv_avance
gd_ mv factory/claude/roles.conf docs/x.md; tv_commit
verifier_exact "cs10_renommage de factory/claude/ vers docs/x.md : complète, l'ancien chemin est sensible" 0 "REVUE COMPLETE : fichier sensible (permissions des agents) : factory/claude/roles.conf" tv_classe
tv_avance; mkdir -p .github; gd_ mv docs/y.md .github/y.md; tv_commit
verifier_exact "cs10_renommage de docs/y.md vers .github/ : complète, le nouveau chemin est sensible" 0 "REVUE COMPLETE : fichier sensible (CI) : .github/y.md" tv_classe
tv_avance; gd_ mv docs/x.md docs/z.md; tv_commit
verifier_exact "cs10_renommage de documentation à documentation : réduite" 0 "$reduite_dt" tv_classe
tv_avance; tv_lignes src/main/Gros.sh 120; tv_commit; tv_avance; gd_ mv src/main/Gros.sh src/main/Renomme.sh; tv_commit
verifier_exact "ca27_renommage sans changement d'un script de 120 lignes : aucune ligne modifiée, réduite" 0 "REVUE REDUITE : 0 lignes modifiées" tv_classe
# noms de fichiers : saut de ligne, ESC, retour chariot, tabulation, DEL et C1 (UTF-8) lus sans interprétation, raison neutralisée sur une ligne
tv_depot; tv_nom=$'.github/a\nb\033c\rd\te\177f\302\233g'
tv_ajoute "$tv_nom"; tv_commit
verifier_exact "cs10_nom avec saut de ligne, ESC, CR, tabulation, DEL et C1 : une ligne, caractères remplacés par ?" 0 "REVUE COMPLETE : fichier sensible (CI) : .github/a?b?c?d?e?f??g" tv_classe
nb_lignes_sortie() { tv_classe | wc -l | tr -d ' '; }
verifier_exact "cs10_la sortie fait une seule ligne" 0 "1" nb_lignes_sortie
sans_controle() { tv_classe | LC_ALL=C grep -c '[^ -~]'; return 0; }
verifier_exact "cs10_aucun caractère de contrôle ni hors ASCII dans la sortie" 0 "0" sans_controle
tv_avance; tv_nom=$'docs/a\nb\033c.md'; tv_ajoute "$tv_nom"; tv_commit
verifier_exact "cs10_nom de documentation avec saut de ligne et ESC : réduite, lu comme un seul fichier .md" 0 "$reduite_dt" tv_classe
tv_avance; tv_nom=$'src/a.md\nb.sh'; tv_ajoute "$tv_nom"; tv_commit
verifier_exact "cs10_nom « a.md<saut de ligne>b.sh » : le .md de la première ligne ne le rend pas documentation (une ligne de code)" 0 "REVUE REDUITE : 1 lignes modifiées" tv_classe
tv_avance; tv_nom=$'.claude\n/x.md'; tv_ajoute "$tv_nom"; tv_commit
verifier_exact "cs10_nom « .claude<saut de ligne>/x.md » : pas un fichier de .claude/ (aucune interprétation du nom), un .md" 0 "$reduite_dt" tv_classe
tv_avance; tv_nom='src/$(touch pwned).sh'; tv_ajoute "$tv_nom"; tv_commit
verifier_exact "cs10_nom de fichier « \$(touch pwned) » : lu comme du texte, une ligne de script" 0 "REVUE REDUITE : 1 lignes modifiées" tv_classe
verifier "cs10_aucun fichier pwned créé" 0 "" test ! -e pwned
tv_etat() { git for-each-ref; git rev-parse HEAD; git status --porcelain; }
tv_lecture_seule() { local avant apres; avant="$(tv_etat)"; scripts/taille-revue.sh HEAD~2 >/dev/null; apres="$(tv_etat)"; [ "$avant" = "$apres" ] && echo identique; }
verifier_exact "cs10_lecture seule : références, HEAD et arbre inchangés" 0 "identique" tv_lecture_seule

# CA-30 : le skill deliver, annexe du mode parallèle (noyau : au plus une ligne de renvoi)
tv_par() { lire_fichier_depot "$depot" factory/skills/deliver/parallele.md; }
tv_noyau() { lire_fichier_depot "$depot" factory/skills/deliver/SKILL.md; }
tv_a() { tv_par | grep_entier -F -- "$1"; } # tv_a <texte littéral> : l'annexe contient ce texte
tv_etape() { tv_par | sed -n '/^## 3 quater\. /,$p'; } # l'étape 3 quater : classement et revue proportionnée
tv_e() { tv_etape | grep_entier -F -- "$1"; }
verifier "ca30_l_annexe_parallele_a_une_etape_3_quater_revue_proportionnee" 0 "" tv_a '## 3 quater. Revue proportionnée (`MODE_REVUE=parallele`, D-94)'
verifier "ca30_taille_revue_sh_a_chaque_tour_avant_de_lancer_les_relecteurs" 0 "" tv_e 'à chaque tour, avant de lancer les relecteurs, lance `scripts/taille-revue.sh <base>`'
verifier "ca30_la_session_lit_le_diff_pour_une_entree_externe" 0 "" tv_e 'Lis toi-même le diff (moins de 50 lignes)'
verifier "ca30_entree_externe_option_argument_cle_variable_lecture_appel_reseau_dans_le_doute_complete" 0 "" tv_e 'ajoute une option, un argument, une clé, une variable lue, une lecture de fichier ou un appel réseau, ou dans le doute, la revue reste complète'
verifier "ca30_le_rapport_du_developer_n_est_jamais_une_preuve_de_classement" 0 "" tv_e "Le rapport du developer n'est jamais une preuve de classement."
verifier "ca30_revue_reduite_le_seul_code_reviewer_a_la_place_des_trois_relecteurs" 0 "" tv_e '**`REVUE REDUITE`** : lance le seul `code-reviewer` (brief `factory/prompts/briefs/reviewer.md`) à la place des trois relecteurs'
verifier "ca30_revue_reduite_fichier_de_revue_au_format_du_mode_unique" 0 "" tv_e 'fichier de revue au format du mode `unique`'
verifier "ca30_le_classement_ne_redescend_pas" 0 "" tv_e "Le classement ne redescend pas : une issue passée en \`REVUE COMPLETE\` le reste jusqu'à la fin de sa livraison."
verifier "ca30_mode_unique_inchange" 0 "" tv_e 'Mode `unique` : rien de ce qui suit ne s'"'"'applique ; le mode `unique` reste inchangé'
verifier "ca30_d94_remplace_le_tour_final_a_trois_relecteurs_de_d84_pour_ces_issues" 0 "" tv_e 'D-94 remplace le tour final à trois relecteurs de D-84 pour ces issues'
verifier "ca30_le_reste_de_d84_s_applique_toujours" 0 "" tv_e 'le reste de D-84 (aucune itération au-delà de `MAX_ITERATIONS_REVUE`, garde de texte vers F-23, BLOQUANT réel remonté) s'"'"'applique toujours'
verifier "ca30_l_etape_3_bis_renvoie_d_abord_a_l_etape_3_quater" 0 "" tv_a "Avant de lancer les relecteurs, suis l'étape 3 quater"
verifier "ca30_le_tour_final_de_l_etape_3_ter_excepte_revue_reduite" 0 "" tv_a 'sauf pour une issue `REVUE REDUITE` (étape 3 quater)'
tv_noyau_renvois() { tv_noyau | grep -c -F 'taille-revue.sh'; return 0; }
verifier "ca30_le_noyau_cite_taille_revue_sh_sur_une_ligne_au_plus" 0 "" test "$(tv_noyau_renvois)" -le 1
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
