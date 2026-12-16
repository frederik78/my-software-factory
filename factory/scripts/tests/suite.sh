#!/usr/bin/env bash
# Tests de la suite elle-même : run.sh, sa bibliothèque (lib/), ses sections et options, ses garde-fous (PRD 012, 013, 014, 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh
if section "run.sh : un tube lu en entier (SIGPIPE ignoré)"; then
# Sous Linux (CI), SIGPIPE est ignoré : un « grep -q » qui sort tôt fait échouer le sed qui l'alimente (code 4, « Broken pipe »).
# grep_entier lit tout le tube avant de chercher ; ce cas échouait avec l'ancien « grep -q » (RED).
sigpipe_entier() { (trap '' PIPE; set -o pipefail; seq 1 200000 | sed -n '1,$p' | grep_entier 5); }
verifier "run.sh : grep_entier lit tout le tube ; sous SIGPIPE ignoré, sed n'échoue pas" 0 "" sigpipe_entier
fi

if section "run.sh : récapitulatif des échecs avant le résumé (PRD 012, issue 012-01)"; then
# Suite factice, dans un projet jetable : l'en-tête de run.sh (garde contre la relance récursive, isolement, ok, ko, verifier), les cas lus sur
# l'entrée standard, puis la fin de run.sh (de la ligne qui commence par « # Fin de la suite : » à la dernière). Lancée sans FACTORY_TESTS_EN_COURS
# hérité de cette suite : la garde reste dans la copie et s'applique à ses propres descendants.
# Les deux repères sont des débuts de ligne de commentaire de run.sh ; chacun doit y figurer exactement une fois, sinon r12_suite échoue (code 1) sans rien lancer.
r12_garde() { # r12_garde <fichier> : r12_suite sur une source fabriquée (lignes passées sur l'entrée standard), sans aucun cas
  local f="$racine_tmp/r12_garde.$1"; cat > "$f"; r12_suite "$f" < /dev/null
}
r12_garde_debut_absent() { printf '%s\n' 'echo lancé' '# Fin de la suite : x' 'echo fin' | r12_garde debut_absent; }
verifier_exact "run.sh : r12_suite refuse une source sans le repère de fin d'en-tête, sans rien lancer, code 1" 1 "r12_suite : repère « # Vérifications de documentation sur ce dépôt » présent 0 fois (attendu 1), suite factice non lancée" r12_garde_debut_absent
r12_garde_fin_double() { printf '%s\n' 'echo lancé' '# Vérifications de documentation sur ce dépôt' '# Fin de la suite : x' 'echo fin' '# Fin de la suite : y' | r12_garde fin_double; }
verifier_exact "run.sh : r12_suite refuse une source où le repère de fin de suite est en double, sans rien lancer, code 1" 1 "r12_suite : repère « # Fin de la suite : » présent 2 fois (attendu 1), suite factice non lancée" r12_garde_fin_double
r12_recapitulatif() { sed -n '/^Récapitulatif des échecs (/,$p' | sed '$d'; } # r12_recapitulatif : lignes du récapitulatif (filtre), sans la ligne de résumé
r12_ca01() {
  r12_suite <<'EOF'
verifier "a_ok" 0 "" true
verifier "echec_avec_raison" 0 "" sh -c 'echo boum; exit 1'
ko "echec_sans_raison"
EOF
}
verifier_exact "ca01_deux échecs (avec et sans raison) : lignes ECHEC au fil de l'eau inchangées, récapitulatif juste avant le résumé, code 1" 1 "  ok   a_ok
  ECHEC echec_avec_raison
        code 1 au lieu de 0 ; sortie : boum
  ECHEC echec_sans_raison
        

Récapitulatif des échecs (2) :
  - echec_avec_raison : code 1 au lieu de 0 ; sortie : boum
  - echec_sans_raison : (raison non précisée)
TESTS EN ECHEC : 2 sur 3" r12_ca01
r12_ca02() {
  r12_suite <<'EOF'
verifier "a_ok" 0 "" true
ok "b_ok"
EOF
}
verifier_exact "ca02_aucun échec : sortie de la version précédente (aucune ligne Récapitulatif), dernière ligne TESTS OK, code 0" 0 "  ok   a_ok
  ok   b_ok

TESTS OK : 2 vérifications" r12_ca02
r12_ca03() {
  r12_suite <<'EOF'
verifier "double" 0 "" sh -c 'echo un; exit 2'
verifier "a_ok" 0 "" true
verifier "double" 0 "^attendu$" echo autre
ko "direct"
EOF
}
r12_ca03_fin() { r12_ca03 | tail -n 5; } # code de la suite (pipefail)
verifier_exact "ca03_même nom en échec deux fois et échec enregistré directement sans raison : 3 lignes dans l'ordre, nombre égal au x du résumé, code 1" 1 "Récapitulatif des échecs (3) :
  - double : code 2 au lieu de 0 ; sortie : un
  - double : motif « ^attendu$ » absent ; sortie : autre
  - direct : (raison non précisée)
TESTS EN ECHEC : 3 sur 4" r12_ca03_fin
r12_cs01() { # nom et raison avec ESC[31m, retour chariot, saut de ligne, tabulation, BEL et DEL, par ko direct et par verifier
  r12_suite <<'EOF'
ko $'n\e[31mo\rm\n1\t2\a3\1774' $'r\e[0m\ra\nb\tc\ad\177e'
verifier $'v\e[31m\a' 1 "" printf $'s\e[31m\r\ty\a\177\nz'
ko "blanche" $' \t\r\n \a\t '
ko "bel" $'\a\a'
EOF
}
r12_cs01_recapitulatif() { r12_cs01 | r12_recapitulatif; } # code de la suite (pipefail)
verifier_exact "cs01_caractères de contrôle dans un nom et une raison, raison faite seulement de blancs et de BEL, raison faite seulement de BEL : une ligne par échec, neutralisée, « (raison non précisée) » pour les deux dernières, code 1" 1 "Récapitulatif des échecs (4) :
  - n[31mo m 1 234 : r[0m a b cde
  - v[31m : code 0 au lieu de 1 ; sortie : s[31m  y|z
  - blanche : (raison non précisée)
  - bel : (raison non précisée)" r12_cs01_recapitulatif
verifier "cs01_aucun caractère de contrôle dans le récapitulatif (grep [[:cntrl:]])" 0 "" test "$(r12_cs01 | r12_recapitulatif | LC_ALL=C grep -c '[[:cntrl:]]')|$(r12_cs01 | r12_recapitulatif | wc -l | tr -d ' ')" = "0|5"
fi

if section "run.sh : lignes ok et ECHEC neutralisées, caractères C1 retirés (PRD 012, issue 012-02)"; then
# Suite factice (comme ci-dessus) : les noms de succès, d'échec et les raisons portent sauts de ligne, retours chariot, imitations de résumés, ESC, BEL, DEL,
# caractères C1 U+009B et U+0085 (octets C2 9B et C2 85) et les caractères ā et € (octets proches, à ne pas retirer).
r12_cs08() {
  r12_suite <<'EOF'
ok $'s1\nTESTS OK : 999 vérifications'
ok $'s2\r[INFO] Tests run: 9, Failures: 0, Errors: 0, Skipped: 0\e[31m\a\177\xc2\x9b\xc2\x85 ā €'
ko $'e1\nRan 3 tests in 0.1s' $'r\n= 3 passed in 0.1s =\xc2\x9b'
ko $'e2\r# pass 3\xc2\x85' $'Récapitulatif des échecs (1) :\nTests: 3 passed, 3 total'
EOF
}
verifier_exact "cs08_lignes_au_fil_de_l_eau_et_recapitulatif : un succès sur une ligne, un échec sur deux, une ligne par échec au récapitulatif, ESC BEL DEL et C1 retirés, ā et € conservés, code 1" 1 "  ok   s1 TESTS OK : 999 vérifications
  ok   s2 [INFO] Tests run: 9, Failures: 0, Errors: 0, Skipped: 0[31m ā €
  ECHEC e1 Ran 3 tests in 0.1s
        r = 3 passed in 0.1s =
  ECHEC e2 # pass 3
        Récapitulatif des échecs (1) : Tests: 3 passed, 3 total

Récapitulatif des échecs (2) :
  - e1 Ran 3 tests in 0.1s : r = 3 passed in 0.1s =
  - e2 # pass 3 : Récapitulatif des échecs (1) : Tests: 3 passed, 3 total
TESTS EN ECHEC : 2 sur 4" r12_cs08
verifier "cs08_aucun_controle_ni_c1 : ni caractère de contrôle (grep [[:cntrl:]]) ni octets C2 80 à C2 9F dans la sortie de la suite" 0 "" test "$(r12_cs08 | LC_ALL=C grep -c -e '[[:cntrl:]]' -e $'\xc2[\x80-\x9f]')" = 0
# C1 imbriqués (octets C2 C2 80 80) dans un nom de succès, un nom d'échec et une raison : un seul passage laisserait C2 80, le retrait se répète
r12_cs08_imbrique() {
  r12_suite <<'EOF2'
ok $'imb\xc2\xc2\x80\x80x'
ko $'n\xc2\xc2\x80\x80y' $'r\xc2\xc2\xc2\x80\x80\x80z'
EOF2
}
verifier_exact "cs08_c1_imbriques : C2 C2 80 80 retiré en entier du nom de succès, du nom et de la raison d'échec (retrait répété)" 1 "  ok   imbx
  ECHEC ny
        rz

Récapitulatif des échecs (1) :
  - ny : rz
TESTS EN ECHEC : 1 sur 2" r12_cs08_imbrique
# Borne de longueur avant neutralisation (PRD 012, constat de revue) : neutre_borne octets au plus, coupure jamais dans un caractère multioctet, coût linéaire
cs08_octets() { LC_ALL=C awk -v a="$1" -v n="$2" -v b="$3" -v m="$4" 'BEGIN { ORS = ""; for (i = 0; i < n; i++) printf "%s", a; for (i = 0; i < m; i++) printf "%s", b }'; }
cs08_borne_exact() { # cs08_borne_exact <fonction> : 100 000 C2 puis 100 000 80 (200 Ko) rendus en 4 000 C2 (le texte coupé garde ses octets, C2 isolés compris) 
  local brut; brut="$(cs08_octets $'\302' 100000 $'\200' 100000)"
  local attendu; attendu="$(cs08_octets $'\302' 4000 x 0)"
  if [ "$1" = neutre ]; then neutre "$brut"; [ "$neutre_texte" = "$attendu" ]; else [ "$(neutraliser "$brut")" = "$attendu" ]; fi
}
verifier "cs08_borne_neutraliser_texte_rendu : 200 Ko de C2 puis 80 rendus en 4 000 octets C2 exactement" 0 "" cs08_borne_exact neutraliser
verifier "cs08_borne_neutre_texte_rendu : même rendu par neutre" 0 "" cs08_borne_exact neutre
# Outils de mesure des tests de coût (PRD 040, RG-04, RG-08 et RG-09 ; lib/communs.sh) : horloge factice pour les vérifications de calcul, jamais une durée choisie
ca09_horloge() { ( faux_ms=1000; horloge_ms() { echo "$faux_ms"; }; "$@" ); } # ca09_horloge <commande...> : la commande avec une horloge que seules les commandes mesurées avancent
ca09_avance() { faux_ms=$((faux_ms + $1)); return "${2:-0}"; } # ca09_avance <ms> [code] : une commande mesurée qui dure <ms> et rend <code>
ca09_chrono_ms() { chrono ca09_avance 1234 3; echo "$chrono_ms $chrono_code"; }
verifier_exact "ca09_chrono : durée en millisecondes et code de la commande mesurée" 0 "1234 3" ca09_horloge ca09_chrono_ms
ca09_ordre=""
ca09_a() { ca09_ordre="${ca09_ordre}A"; ca09_n=$((ca09_n + 1)); case "$ca09_n" in 1) ca09_avance 900 ;; 2) ca09_avance 100 1 ;; *) ca09_avance 500 ;; esac; }
ca09_b() { ca09_ordre="${ca09_ordre}B"; ca09_m=$((ca09_m + 1)); case "$ca09_m" in 2) ca09_avance 200 ;; *) ca09_avance 700 ;; esac; }
ca09_alterne() { ca09_n=0; ca09_m=0; chrono_alterne ca09_a ca09_b; echo "$ca09_ordre $chrono_a $chrono_b $chrono_codes"; }
verifier_exact "ca09_alternance : A, B, A, B, A, B, la meilleure durée de chaque côté, les codes à la suite" 0 "ABABAB 100 200 001000" ca09_horloge ca09_alterne
verifier_exact "ca09_limite_atteinte : une durée égale à la limite est acceptée" 0 "" cout_sous 500 0 0 500
verifier_exact "ca09_limite_depassee : une milliseconde de plus est refusée" 1 "501 ms pour 500 ms permises" cout_sous 501 0 0 500
verifier_exact "ca09_limite_code : un autre code que l'attendu est refusé, même sous la limite" 1 "code 2 au lieu de 1 après 12 ms" cout_sous 12 2 1 500
verifier_exact "ca09_limite_et_code : une durée dépassée est dite comme telle, même quand le code diffère aussi" 1 "98000 ms pour 20000 ms permises" cout_sous 98000 1 0 20000
verifier_exact "ca09_limite_de_securite : l'arrêt à la limite de sécurité est dit comme tel" 1 "limite de sécurité dépassée : la fin de la commande mesurée était attendue (arrêtée après 900 ms)" cout_sous 900 142 1 500
verifier "ca09_borne_groupe : le code de la commande est rendu tel quel" 3 "" borne_groupe 120 bash -c 'exit 3'
ca09_fils() { # au terme (1 s, une expiration voulue), la commande et son fils sont arrêtés (code 142) ; le fils, lui, ne finirait pas de lui-même avant 600 s
  local f="$racine_tmp/ca09.fils" c pid fin=$((SECONDS + 120)); rm -f "$f"
  borne_groupe 1 bash -c 'sleep 600 & echo $! > "$1"; wait' _ "$f"; c=$?
  pid="$(cat "$f")"; case "$pid" in ""|0*|1|*[!0-9]*) echo "préparation : numéro du fils illisible"; return 1 ;; esac
  while kill -0 "$pid" 2>/dev/null && [ "$(ps -o stat= -p "$pid" 2>/dev/null | cut -c1)" != Z ]; do
    [ "$SECONDS" -lt "$fin" ] || { echo "fin du fils attendue (120 s) : il vit encore"; kill "$pid" 2>/dev/null; return 1; }; sleep 0.05
  done
  echo "code $c"
}
verifier_exact "ca09_borne_groupe : au terme, code 142 et aucun processus lancé par la commande ne reste" 0 "code 142" ca09_fils
# Coût (C-01, PRD 040) : sans la borne préalable, ces deux textes se neutralisent en plusieurs minutes. Le travail mesuré tourne dans un bash à part, avec les fonctions de
# neutralisation de cette suite, pour que la limite de sécurité puisse l'arrêter, lui et ses processus.
cs08_travail() { # 200 Ko de C2 80 répétés (tout retiré) puis 200 Ko de C2 puis 80
  local brut
  brut="$(cs08_octets $'\302\200' 100000 x 0)"; neutre "$brut"; [ -z "$neutre_texte" ] || return 1
  brut="$(cs08_octets $'\302' 100000 $'\200' 100000)"; [ -n "$(neutraliser "$brut")" ]
}
cs08_cout() {
  chrono borne_groupe 180 bash -c "neutre_borne=$neutre_borne; $(declare -f cs08_octets neutraliser neutre cs08_travail); cs08_travail"
  echo "$chrono_ms" > "$racine_tmp/c01.ms"; cout_sous "$chrono_ms" "$chrono_code" 0 20000
}
verifier "cs08_cout_borne (ca10_c01) : 200 Ko de C2 80 ou de C2 puis 80 se neutralisent en 20 s au plus" 0 "" cs08_cout
# PRD 040, CA-11 (issue 040-04) : une attente expirée fait échouer à cet endroit ; aucune vérification des fichiers du reste de l'inventaire ne dépend d'une alarme de moins de 120 s,
# d'une pause fixe ni d'un sondage sous la limite de sécurité. Exception nommée : « sleep 600 » de ca09_fils (le fils à arrêter).
ca11_fichiers="consigner.sh controle-fusion.sh dashboard.sh suite.sh verify-clean.sh statuts.sh"
ca11_releve() { # ca11_releve <motif awk de recherche> : « fichier : ligne » de chaque ligne de code des fichiers qui correspond
  local f t; for f in $ca11_fichiers; do
    t="$(lire_depot "$depot" "factory/scripts/tests/$f")" || { echo "$f illisible"; return 1; }
    printf '%s\n' "$t" | LC_ALL=C awk -v f="$f" -v cas="$1" '
      /^[ \t]*#/ || /ca11_/ || /ca09.fils/ || /sleep 600 &/ || /b3_a8/ || /b3_s/ { next }
      cas == "alarme" { l = $0; while (match(l, /alarm [0-9]+/)) { if (substr(l, RSTART + 6, RLENGTH - 6) + 0 < 120) { print f " : " substr($0, 1, 120); next }; l = substr(l, RSTART + RLENGTH) } }
      cas == "pause" { l = $0; while (match(l, /sleep [0-9]+(\.[0-9]+)?/)) { if (substr(l, RSTART + 6, RLENGTH - 6) + 0 >= 1 && $0 !~ /refus\(/) { print f " : " substr($0, 1, 120); next }; l = substr(l, RSTART + RLENGTH) } }
      cas == "sondage" { if (match($0, /b8_attendre [0-9]+/) && substr($0, RSTART + 12, RLENGTH - 12) + 0 < 600) print f " : " substr($0, 1, 120) }
      cas == "boucle" { if (match($0, /seq 1 [0-9]+\); do.*sleep 0/) || match($0, /-lt (50|100) \] *; do sleep/)) print f " : " substr($0, 1, 120) }'
  done
}
ca11_expiree() { local attente_securite=2; attendre_securite "le fichier que personne n'écrit" test -e "$racine_tmp/ca11-jamais"; }
verifier_exact "ca11_attente_expiree : une attente expirée échoue à cet endroit avec un message qui nomme ce qui était attendu" 1 "limite de sécurité atteinte en attendant : le fichier que personne n'écrit" ca11_expiree
verifier_exact "ca11_aucune_alarme_sous_120_s dans les fichiers du reste de l'inventaire" 0 "" ca11_releve alarme
verifier_exact "ca11_aucune_pause_fixe_d_une_seconde_ou_plus dans les fichiers du reste de l'inventaire" 0 "" ca11_releve pause
verifier_exact "ca11_aucun_sondage_sous_la_limite_de_securite : b8_attendre au moins 600 sondages de 0,2 s" 0 "" ca11_releve sondage
verifier_exact "ca11_aucune_attente_comptee_courte et silencieuse" 0 "" ca11_releve boucle
echo "  mesure C-01 : neutralisation de 200 Ko : $(cat "$racine_tmp/c01.ms") ms (borne 20 s)"
cs08_multioctet() { # 3 000 é (6 000 octets) : 2 000 é ; a puis 3 000 é : a puis 1 999 é (3 999 octets, aucun é coupé)
  local e2 e3; e2="$(cs08_octets é 2000 x 0)"
  [ "$(neutraliser "$(cs08_octets é 3000 x 0)")" = "$e2" ] || return 1
  neutre "$(cs08_octets é 3000 x 0)"; [ "$neutre_texte" = "$e2" ] || return 1
  e3="a$(cs08_octets é 1999 x 0)"
  [ "$(neutraliser "a$(cs08_octets é 3000 x 0)")" = "$e3" ]
}
verifier "cs08_borne_sans_couper_un_caractere : é coupés à 4 000 octets, jamais au milieu d'un caractère (neutraliser et neutre)" 0 "" cs08_multioctet
fi

if section "Dépôt de la factory ou projet" \
  .factory-depot .factory-verify factory/templates/.factory-depot; then
est_depot_factory "$(nouveau_projet)"; [ $? -eq 1 ] && ok "un projet n'est pas le dépôt de la factory" || ko "un projet pris pour le dépôt de la factory"
[ ! -e "$factory/templates/.factory-depot" ] && ok "le marqueur .factory-depot n'est pas copié dans les projets" || ko "marqueur .factory-depot dans les modèles"
# Les deux signaux se gardent l'un l'autre : perdre le marqueur ne doit pas désactiver en silence les vérifications de la racine.
if [ "$(lire_depot "$depot" .factory-verify | head -1)" = "factory/scripts/tests/run.sh" ]; then
  est_depot_factory "$depot"; [ $? -eq 0 ] && ok "dépôt de la factory : marqueur .factory-depot présent" || ko "dépôt de la factory sans marqueur .factory-depot"
fi
fi

if section "lecture du dépôt pour les vérifications de documentation (HEAD si dépôt git, sinon fichiers)" \
  AGENTS.md docs/exclu.md docs/x.md; then
d="$(mktemp -d "$racine_tmp/doc.XXXXXX")"; mkdir "$d/git" "$d/copie"
printf 'commité MAX_ITERATIONS_REVUE\n' > "$d/git/AGENTS.md"; printf 'motif-commite\n' > "$d/git/a.md"
git -C "$d/git" init -q . && git -C "$d/git" add -A && git -C "$d/git" -c user.name=t -c user.email=t@example.com commit -qm socle
printf 'non commité\n' > "$d/git/AGENTS.md"; printf 'motif-local\n' > "$d/git/a.md"; printf 'motif-local\n' > "$d/git/nouveau.md"
[ "$(lire_depot "$d/git" AGENTS.md)" = "commité MAX_ITERATIONS_REVUE" ] && ok "dépôt git : lecture depuis HEAD, une modification non commitée ne change rien" || ko "lire_depot depuis HEAD" "$(lire_depot "$d/git" AGENTS.md)"
[ -n "$(chercher_depot "$d/git" 'motif-commite')" ] && [ -z "$(chercher_depot "$d/git" 'motif-local')" ] && ok "dépôt git : recherche dans HEAD (ni fichier modifié ni fichier non suivi)" || ko "chercher_depot dans HEAD" "$(chercher_depot "$d/git" 'motif-')"
printf 'fichier\n' > "$d/copie/AGENTS.md"; mkdir "$d/copie/docs"; printf 'motif-copie\n' > "$d/copie/docs/x.md"; printf 'motif-copie\n' > "$d/copie/docs/exclu.md"
[ "$(lire_depot "$d/copie" AGENTS.md)" = "fichier" ] && [ "$(chercher_depot "$d/copie" 'motif-copie' docs/exclu.md | wc -l | tr -d ' ')" = "1" ] && chercher_depot "$d/copie" 'motif-copie' docs/exclu.md | grep_entier 'docs/x.md' && ok "hors dépôt git (copie de verify-clean.sh) : lecture et recherche dans les fichiers, exclusions respectées" || ko "lecture hors dépôt git" "$(chercher_depot "$d/copie" 'motif-copie' docs/exclu.md | tr '\n' '|')"
fi

if section "run.sh : garde-fou d'écriture des fonctions d'aide (PRD 014, issue 014-01)" \
  backlog.md docs/issues docs/issues/001-04-x.md docs/issues/006-9 docs/issues/a-x.md docs/issues/x.md docs/prd/1.md docs/reviews docs/reviews/ \
  docs/reviews/r.md; then
# Un dépôt factice est créé hors du dossier temporaire de la suite (mktemp -d) et supprimé en fin de cas ; son état est relevé avant et après chaque appel.
cd "$racine_tmp" || exit 1
# Modèle des dépôts factices, créé ici dans le corps (sous le dossier temporaire) : develop, un commit, docs/issues et docs/reviews suivis, un fichier non suivi.
# Les dépôts factices en sont des copies : les fonctions qui les créent hors du dossier temporaire ne lancent pas git et n'écrivent aucun fichier de suivi.
gf_pr_revue() { local pr_c=abc1234; pr_revue "$@"; } # gf_pr_revue <id> <contenu printf> : pr_revue (fichier sous docs/reviews/), le commit de preuve de l'issue fixé ici
# Le relevé d'état d'un dossier absent échoue : il ne relève jamais à sa place le dépôt courant (la comparaison avant / après réussirait à tort).
gf_j="$(gf_factice "$racine_tmp" gf-releve)"
gf_releve_absent() { # depuis le dépôt gf_j : 1 si le relevé d'un dossier absent échoue sans contenir le HEAD de gf_j ; 2 s'il réussit ; 3 s'il relève gf_j
  local releve; releve="$(gf_etat "$racine_tmp/gf-absent")" && return 2
  case "$releve" in *"$(git -C "$gf_j" rev-parse HEAD)"*) return 3 ;; esac; return 1
}
verifier "ca01_releve_d_etat_d_un_dossier_absent_echoue_sans_relever_le_depot_courant" 1 "" gf_dans "$gf_j" gf_releve_absent
rm -rf "$gf_j"

# CA-01 : depuis un dépôt factice, chaque fonction d'aide d'écriture refuse (code 2, ligne du catalogue qui la nomme) et le dépôt ne change pas.
gf_f="$(gf_factice)"; gf_avant="$(gf_etat "$gf_f")"
verifier_exact "ca01_av_backlog_refuse_hors_du_dossier_temporaire" 2 "$(gf_refus av_backlog)" gf_dans "$gf_f" av_backlog "F-01=En cours"
verifier_exact "ca01_av_issue_refuse_hors_du_dossier_temporaire" 2 "$(gf_refus av_issue)" gf_dans "$gf_f" av_issue 001-01 F-01 "En cours"
verifier_exact "ca01_rat_issue_refuse_hors_du_dossier_temporaire" 2 "$(gf_refus rat_issue)" gf_dans "$gf_f" rat_issue 001-01 "id: 001-01" "En cours" ""
verifier_exact "ca01_pr_revue_docs_reviews_refuse_hors_du_dossier_temporaire" 2 "$(gf_refus pr_revue)" gf_dans "$gf_f" gf_pr_revue 001-01 'APPROUVÉ\n'
verifier_exact "ca01_enveloppe_gd_add_refuse_hors_du_dossier_temporaire" 2 "$(gf_refus gd_)" gf_dans "$gf_f" gd_ add -A
verifier_exact "ca01_enveloppe_gd_commit_refuse_hors_du_dossier_temporaire" 2 "$(gf_refus gd_)" gf_dans "$gf_f" gd_ commit -q --allow-empty -m backlog
verifier_exact "ca01_rat_commit_refuse_hors_du_dossier_temporaire" 2 "$(gf_refus rat_commit)" gf_dans "$gf_f" rat_commit
verifier_exact "ca01_commit_tout_refuse_hors_du_dossier_temporaire" 2 "$(gf_refus commit_tout)" gf_dans "$gf_f" commit_tout
verifier_exact "ca01_depot_factice_identique_avant_et_apres" 0 "$gf_avant" gf_etat "$gf_f"
rm -rf "$gf_f"

# CA-02 : sous le dossier temporaire, les mêmes fonctions écrivent et commitent comme avant (contenus attendus écrits ici en littéral).
gf_j="$(gf_factice "$racine_tmp" gf-jetable)"
gf_commits() { git -C "$gf_j" rev-list --count HEAD; }
verifier "ca02_av_backlog_ecrit_sous_le_dossier_temporaire" 0 "" gf_dans "$gf_j" av_backlog "F-01=En cours" "F-02=Fait"
verifier_exact "ca02_av_backlog_contenu_inchange" 0 '# Backlog
## Besoins fonctionnels

| ID | Besoin | Priorité | Statut | PRD | Décisions |
|----|--------|----------|--------|-----|-----------|
| F-01 | Besoin F-01 | P1 | En cours | | |
| F-02 | Besoin F-02 | P1 | Fait | | |' cat "$gf_j/backlog.md"
verifier "ca02_av_issue_ecrit_sous_le_dossier_temporaire" 0 "" gf_dans "$gf_j" av_issue 001-01 F-01 "En cours" feat/x
verifier_exact "ca02_av_issue_contenu_inchange" 0 $'---\nid: 001-01\ntitre: T001-01\nbesoin: F-01\nstatut: En cours\nbranche: feat/x\ndepend_de: []\n---' cat "$gf_j/docs/issues/001-01-x.md"
verifier "ca02_rat_issue_ecrit_sous_le_dossier_temporaire" 0 "" gf_dans "$gf_j" rat_issue 001-02 "id: 001-02" Fait ""
verifier_exact "ca02_rat_issue_contenu_inchange" 0 $'---\nid: 001-02\ntitre: T001-02\nstatut: Fait\nbranche: \ndepend_de: []\n---' cat "$gf_j/docs/issues/001-02.md"
verifier "ca02_pr_revue_ecrit_sous_le_dossier_temporaire" 0 "" gf_dans "$gf_j" gf_pr_revue 001-03 'VERDICT: APPROUVÉ\n'
verifier_exact "ca02_pr_revue_contenu_inchange" 0 "VERDICT: APPROUVÉ" cat "$gf_j/docs/reviews/001-03.md"
gf_n="$(gf_commits)"
verifier "ca02_enveloppe_gd_add_puis_commit_sous_le_dossier_temporaire" 0 "" gf_dans "$gf_j" gd_ add -A
# L'identité exportée plus haut dans la suite (GIT_AUTHOR_NAME…, section worktree-issue.sh) l'emporterait sur celle de l'enveloppe : retirée le temps de l'appel.
gf_sans_identite() { unset GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL; "$@"; } # gf_sans_identite <commande...> (dans le sous-shell de verifier)
verifier "ca02_enveloppe_gd_commit_sous_le_dossier_temporaire" 0 "" gf_sans_identite gf_dans "$gf_j" gd_ commit -q -m backlog
verifier_exact "ca02_enveloppe_gd_un_commit_de_plus_auteur_t" 0 "$((gf_n + 1)) t <t@t> backlog" bash -c 'printf "%s %s\n" "$(git -C "$1" rev-list --count HEAD)" "$(git -C "$1" log -1 --format="%an <%ae> %s")"' _ "$gf_j"
printf 'x\n' > "$gf_j/docs/issues/001-04-x.md"
verifier "ca02_rat_commit_sous_le_dossier_temporaire" 0 "" gf_dans "$gf_j" rat_commit
verifier_exact "ca02_rat_commit_un_commit_de_plus_qui_porte_le_fichier" 0 "$((gf_n + 2)) issues docs/issues/001-04-x.md" bash -c 'printf "%s %s %s\n" "$(git -C "$1" rev-list --count HEAD)" "$(git -C "$1" log -1 --format=%s)" "$(git -C "$1" show --name-only --format= HEAD)"' _ "$gf_j"
verifier "ca02_commit_tout_sous_le_dossier_temporaire" 0 "" gf_dans "$gf_j" commit_tout
verifier_exact "ca02_commit_tout_un_commit_de_plus" 0 "$((gf_n + 3))" gf_commits
verifier_exact "ca02_arbre_propre_apres_les_commits" 0 "" git -C "$gf_j" status --porcelain
rm -rf "$gf_j"

# CA-03 : dossier courant sous le dossier temporaire, dossier visé dans le dépôt factice (argument, DOSSIER_B, options et variables de Git) : refus, dépôt identique.
gf_f="$(gf_factice)"; gf_avant="$(gf_etat "$gf_f")"; gf_j="$(mktemp -d "$racine_tmp/gf-courant.XXXXXX")"
gf_issue_b() { DOSSIER_B="$1/docs/issues" issue_b 001-01 "En cours" ""; } # gf_issue_b <dossier> : issue_b avec DOSSIER_B vers ce dossier
gf_git_dir() { garde_ecriture gf_git_dir || return $?; GIT_DIR="$1/.git" GIT_WORK_TREE="$1" gd_ commit -q --allow-empty -m backlog; } # gf_git_dir <dossier> : commit par l'enveloppe, dépôt désigné par GIT_DIR et GIT_WORK_TREE
verifier_exact "ca03_issue_id_vers_le_depot_factice_refuse" 2 "$(gf_refus issue_id)" gf_dans "$gf_j" issue_id "$gf_f" 001-01 "En cours" docs/prd/1.md "[CA-1]" "[]"
verifier_exact "ca03_issue_b_avec_DOSSIER_B_vers_le_depot_factice_refuse" 2 "$(gf_refus issue_b)" gf_dans "$gf_j" gf_issue_b "$gf_f"
verifier_exact "ca03_enveloppe_gd_-C_depot_factice_add_refuse" 2 "$(gf_refus gd_)" gf_dans "$gf_j" gd_ -C "$gf_f" add -A
verifier_exact "ca03_enveloppe_gd_-C_depot_factice_commit_refuse" 2 "$(gf_refus gd_)" gf_dans "$gf_j" gd_ -C "$gf_f" commit -q --allow-empty -m backlog
verifier_exact "ca03_enveloppe_gd_-C_relatifs_cumules_vers_le_depot_factice_refuse" 2 "$(gf_refus gd_)" gf_dans "$gf_j" gd_ -C .. -C "../${gf_f##*/}" -c core.x=y commit -q --allow-empty -m backlog
verifier_exact "ca03_enveloppe_gd_--git-dir_--work-tree_vers_le_depot_factice_refuse" 2 "$(gf_refus gd_)" gf_dans "$gf_j" gd_ --git-dir="$gf_f/.git" --work-tree "$gf_f" commit -q --allow-empty -m backlog
verifier_exact "ca03_enveloppe_gd_GIT_DIR_GIT_WORK_TREE_vers_le_depot_factice_refuse" 2 "$(gf_refus gd_)" gf_dans "$gf_j" gf_git_dir "$gf_f"
verifier_exact "ca03_depot_factice_identique_avant_et_apres" 0 "$gf_avant" gf_etat "$gf_f"
rm -rf "$gf_f"


# CA-05 : un extrait fait des seules définitions de av_backlog, av_issue et rat_commit, sans l'en-tête (donc sans garde-fou), suivies de leurs appels,
# lancé depuis le dépôt factice : chaque appel rend un code non nul (127 : garde-fou introuvable) et rien n'est écrit.
gf_f="$(gf_factice)"; gf_avant="$(gf_etat "$gf_f")"; gf_x="$(mktemp -d "$racine_tmp/gf-extrait.XXXXXX")"
gf_decoupe "$suite_plat" "$gf_x/definitions.txt" || ko "ca05_decoupage_de_run_sh" "découpage incomplet"
{ gf_definitions "$gf_x/definitions.txt" av_backlog av_issue rat_commit
  printf '%s\n' 'av_backlog "F-01=En cours"; echo "av_backlog $?"' 'av_issue 001-01 F-01 "En cours"; echo "av_issue $?"' 'rat_commit; echo "rat_commit $?"'; } > "$gf_x/extrait.sh"
gf_extrait() { bash "$1" 2>/dev/null; } # gf_extrait <script> : sortie standard seule (la sortie d'erreur porte « command not found »)
verifier_exact "ca05_extrait_sans_en_tete_chaque_appel_rend_un_code_non_nul" 0 $'av_backlog 127\nav_issue 127\nrat_commit 127' gf_dans "$gf_f" gf_extrait "$gf_x/extrait.sh"
verifier_exact "ca05_depot_factice_identique_avant_et_apres" 0 "$gf_avant" gf_etat "$gf_f"
rm -rf "$gf_f"

# CS-01 : un lien symbolique sous le dossier temporaire vers le dépôt factice, un dossier frère « <dossier temporaire>X » et un chemin
# « <dossier temporaire>/p/../../<dépôt factice> » ne passent pas pour le dossier temporaire, ni comme dossier courant, ni comme dossier visé.
# Le dépôt factice est créé à côté du dossier temporaire de la suite (dans son parent) : « gf-p/../.. » y mène quel que soit TMPDIR à ce point de la suite.
gf_f="$(gf_factice "${racine_tmp%/*}")"; gf_frere="${racine_tmp}X"; mkdir "$gf_frere" && gf_init "$gf_frere"
ln -s "$gf_f" "$racine_tmp/gf-lien"; mkdir "$racine_tmp/gf-p"; gf_point="$racine_tmp/gf-p/../../${gf_f##*/}"
gf_avant="$(gf_etat "$gf_f")"; gf_avant_frere="$(gf_etat "$gf_frere")"
for gf_cas in "lien:$racine_tmp/gf-lien" "frere:$gf_frere" "point_point:$gf_point"; do
  gf_d="${gf_cas#*:}"; gf_cas="${gf_cas%%:*}"
  verifier_exact "cs01_av_backlog_depuis_${gf_cas}_refuse" 2 "$(gf_refus av_backlog)" gf_dans "$gf_d" av_backlog "F-01=En cours"
  verifier_exact "cs01_av_issue_depuis_${gf_cas}_refuse" 2 "$(gf_refus av_issue)" gf_dans "$gf_d" av_issue 001-01 F-01 "En cours"
  verifier_exact "cs01_enveloppe_gd_commit_depuis_${gf_cas}_refuse" 2 "$(gf_refus gd_)" gf_dans "$gf_d" gd_ commit -q --allow-empty -m backlog
  verifier_exact "cs01_issue_id_vers_${gf_cas}_refuse" 2 "$(gf_refus issue_id)" gf_dans "$racine_tmp" issue_id "$gf_d" 001-01 "En cours" docs/prd/1.md "[CA-1]" "[]"
  verifier_exact "cs01_enveloppe_gd_-C_${gf_cas}_commit_refuse" 2 "$(gf_refus gd_)" gf_dans "$racine_tmp" gd_ -C "$gf_d" commit -q --allow-empty -m backlog
done
verifier_exact "cs01_depot_factice_identique_avant_et_apres" 0 "$gf_avant" gf_etat "$gf_f"
verifier_exact "cs01_dossier_frere_identique_avant_et_apres" 0 "$gf_avant_frere" gf_etat "$gf_frere"
rm -rf "$gf_f" "$gf_frere" "$racine_tmp/gf-lien" "$racine_tmp/gf-p"

# CS-01 (suite) : un dépôt hors du dossier temporaire n'est désigné ni par l'environnement hérité (GIT_DIR, GIT_WORK_TREE, GIT_INDEX_FILE), ni par un
# TMPDIR placé dans un dépôt, ni par un fichier .git qui pointe dehors. L'extrait reprend l'en-tête de run.sh ; il affiche le code de commit_tout lancé dans
# le dossier temporaire (hors dépôt), puis le nombre de commits du projet créé par rat_depot.
gf_decoupe "$suite_plat" "$racine_tmp/gf-definitions.txt" || ko "cs01_decoupage_de_run_sh" "découpage incomplet"
gf_f="$(gf_factice)"; gf_avant="$(gf_etat "$gf_f")"; gf_x="$(mktemp -d "$racine_tmp/gf-env.XXXXXX")"
gf_ecrire_extrait "$gf_x" commit_tout rat_depot gd_ nouveau_projet <<'EOF_ENV'
cd "$racine_tmp" || exit 1
( commit_tout ) >/dev/null 2>&1; echo "commit_tout $?" # hors dépôt : échec de git (128), pas un commit ailleurs
( rat_depot && printf 'a\n' > a && gd_ add -A && gd_ commit -q -m projet && git rev-list --count HEAD ) 2>/dev/null
EOF_ENV
gf_extrait_env() { env -u FACTORY_TESTS_EN_COURS "$@" bash "$gf_x/factory/scripts/tests/run.sh"; } # gf_extrait_env <VAR=valeur...> : l'extrait, ces variables héritées
verifier_exact "cs01_GIT_DIR_et_GIT_WORK_TREE_herites_commit_tout_et_rat_depot_restent_dans_le_dossier_temporaire" 0 $'commit_tout 128\n1' gf_dans "$racine_tmp" gf_extrait_env GIT_DIR="$gf_f/.git" GIT_WORK_TREE="$gf_f"
verifier_exact "cs01_GIT_DIR_herite_depot_factice_identique" 0 "$gf_avant" gf_etat "$gf_f"
verifier_exact "cs01_GIT_INDEX_FILE_herite_gd_add_reste_dans_le_dossier_temporaire" 0 $'commit_tout 128\n1' gf_dans "$racine_tmp" gf_extrait_env GIT_INDEX_FILE="$gf_f/.git/index"
verifier_exact "cs01_GIT_INDEX_FILE_herite_depot_factice_identique" 0 "$gf_avant" gf_etat "$gf_f"
mkdir "$gf_f/tmp"; gf_avant="$(gf_etat "$gf_f")"
verifier_exact "cs01_TMPDIR_dans_un_depot_commit_tout_depuis_le_dossier_temporaire_n_y_ajoute_rien" 0 $'commit_tout 128\n1' gf_dans "$racine_tmp" gf_extrait_env TMPDIR="$gf_f/tmp"
verifier_exact "cs01_TMPDIR_dans_un_depot_depot_factice_identique" 0 "$gf_avant" gf_etat "$gf_f"
gf_d="$racine_tmp/gf-git-dehors"; mkdir "$gf_d"; printf 'gitdir: %s/.git\n' "$gf_f" > "$gf_d/.git"
verifier_exact "cs01_fichier_git_vers_un_depot_dehors_gd_commit_refuse" 2 "$(gf_refus gd_)" gf_dans "$gf_d" gd_ commit -q --allow-empty -m backlog
verifier_exact "cs01_fichier_git_vers_un_depot_dehors_gd_-C_commit_refuse" 2 "$(gf_refus gd_)" gf_dans "$racine_tmp" gd_ -C "$gf_d" commit -q --allow-empty -m backlog
verifier_exact "cs01_fichier_git_vers_un_depot_dehors_commit_tout_refuse" 2 "$(gf_refus commit_tout)" gf_dans "$gf_d" commit_tout
verifier_exact "cs01_fichier_git_vers_un_depot_dehors_depot_factice_identique" 0 "$gf_avant" gf_etat "$gf_f"
verifier "cs01_hors_depot_l_enveloppe_garde_l_echec_de_git (RG-05)" 128 "" gf_dans "$racine_tmp" gd_ status
# Dossier d'administration de git sans .git (HEAD et commondir vers le dépôt factice), seul ou sous r/.git/worktrees/w, et GIT_COMMON_DIR exporté :
# git écrirait les références du dépôt factice ; refus, dépôt factice identique.
gf_adm="$racine_tmp/gf-adm"; mkdir -p "$gf_adm" && printf 'ref: refs/heads/develop\n' > "$gf_adm/HEAD" && printf '%s/.git\n' "$gf_f" > "$gf_adm/commondir"
gf_r="$(gf_factice "$racine_tmp" gf-r)"; gf_w="$gf_r/.git/worktrees/w"; mkdir -p "$gf_w" && cp "$gf_adm/HEAD" "$gf_adm/commondir" "$gf_w/"
gf_common_dir() { GIT_COMMON_DIR="$1/.git" gd_ update-ref refs/heads/gf-commun HEAD; } # gf_common_dir <dépôt> : GIT_COMMON_DIR vers ce dépôt, le temps de l'appel
verifier_exact "cs01_dossier_d_administration_head_commondir_dehors_gd_branch_refuse" 2 "$(gf_refus gd_)" gf_dans "$gf_adm" gd_ branch gf-adm
verifier_exact "cs01_dossier_d_administration_sous_git_worktrees_commondir_dehors_gd_branch_refuse" 2 "$(gf_refus gd_)" gf_dans "$gf_w" gd_ branch gf-adm
verifier_exact "cs01_GIT_COMMON_DIR_vers_un_depot_dehors_gd_update-ref_refuse" 2 "$(gf_refus gd_)" gf_dans "$gf_r" gf_common_dir "$gf_f"
verifier_exact "cs01_administration_et_GIT_COMMON_DIR_depot_factice_identique" 0 "$gf_avant" gf_etat "$gf_f"
rm -rf "$gf_adm" "$gf_r"
# Un .git vide ou invalide n'arrête pas git : il remonte jusqu'à la racine du dossier temporaire (le plafond est son parent). Dans un extrait (son propre
# dossier temporaire R), trois cas : R/.git fichier vers le dépôt factice et R/a/.git vide ; même chose avec R/a/.git/HEAD illisible ; R dossier
# d'administration (HEAD, commondir vers le dépôt factice, refs, objects) et R/a/.git vide. Depuis R/a, commit et update-ref par l'enveloppe : refus (2).
gf_z="$(mktemp -d "$racine_tmp/gf-remontee.XXXXXX")"
gf_ecrire_extrait "$gf_z" gd_ <<'EOF_REMONTEE'
f="$1"; R="$racine_tmp"; [ -n "$f" ] && [ -n "$R" ] || exit 99
gf_cas() { # gf_cas <nom> : depuis R/a, commit puis update-ref ; une ligne « <nom> <commande> <code> » chacun
  ( cd "$R/a" && gd_ commit -q --allow-empty -m dehors ) >/dev/null 2>&1; echo "$1 commit $?"
  ( cd "$R/a" && gd_ update-ref refs/heads/gf-dehors HEAD ) >/dev/null 2>&1; echo "$1 update-ref $?"
}
mkdir -p "$R/a/.git" && printf 'gitdir: %s/.git\n' "$f" > "$R/.git" && gf_cas git_vide_sous_un_fichier_git_dehors
printf 'pas une référence\n' > "$R/a/.git/HEAD" && gf_cas head_illisible_sous_un_fichier_git_dehors
rm -f "$R/.git" "$R/a/.git/HEAD" && mkdir -p "$R/refs" "$R/objects" && printf 'ref: refs/heads/develop\n' > "$R/HEAD" && printf '%s/.git\n' "$f" > "$R/commondir" \
  && gf_cas git_vide_sous_un_dossier_d_administration_dehors
EOF_REMONTEE
gf_remontee() { env -u FACTORY_TESTS_EN_COURS bash "$gf_z/factory/scripts/tests/run.sh" "$gf_f"; } # depuis le dossier temporaire de la suite (gf_dans)
verifier_exact "cs01_git_vide_ou_invalide_la_remontee_vers_un_depot_dehors_est_refusee" 0 "$(for gf_cas in git_vide_sous_un_fichier_git_dehors head_illisible_sous_un_fichier_git_dehors git_vide_sous_un_dossier_d_administration_dehors; do printf '%s commit 2\n%s update-ref 2\n' "$gf_cas" "$gf_cas"; done)" gf_dans "$racine_tmp" gf_remontee
verifier_exact "cs01_git_vide_ou_invalide_depot_factice_identique" 0 "$gf_avant" gf_etat "$gf_f"
rm -rf "$gf_z"
# Option globale de git inconnue de l'enveloppe (elle pourrait prendre une valeur et masquer un -C qui suit) : refus, fermé par défaut.
verifier_exact "cs01_enveloppe_option_globale_inconnue_refusee" 2 "$(gf_refus gd_)" gf_dans "$racine_tmp" gd_ --inconnue status
verifier_exact "cs01_enveloppe_option_a_valeur_qui_masquerait_-C_refusee" 2 "$(gf_refus gd_)" gf_dans "$racine_tmp" gd_ --attr-source HEAD -C "$gf_f" commit -q --allow-empty -m backlog
verifier_exact "cs01_enveloppe_option_inconnue_depot_factice_identique" 0 "$gf_avant" gf_etat "$gf_f"
# Dossier courant illisible (sans droit de traversée, sous le dossier temporaire de la suite) : garde_physique échoue et la fonction refuse, sans boucle sans fin.
gf_y="$(mktemp -d "$racine_tmp/gf-illisible.XXXXXX")"
gf_ecrire_extrait "$gf_y" av_backlog <<'EOF_ILLISIBLE'
cd "$1" && chmod 000 "$1" || exit 99
( garde_physique . ); echo "garde_physique $?"
( av_backlog "F-01=Fait" ) 2>&1; echo "av_backlog $?"
EOF_ILLISIBLE
gf_illisible() { # l'extrait dans son propre groupe de processus, tué en entier (sous-shells compris) à la limite de sécurité de 120 s : code 142 (le cas échoue, son résultat n'est pas celui attendu)
  perl -e '$p = fork; if (!$p) { setpgrp(0, 0); exec @ARGV } $SIG{ALRM} = sub { kill "KILL", -$p; exit 142 }; alarm 120; waitpid($p, 0); exit($? >> 8)' \
    env -u FACTORY_TESTS_EN_COURS bash "$gf_y/factory/scripts/tests/run.sh" "$gf_y/d"; local c=$?; chmod 755 "$gf_y/d"; return "$c"
}
mkdir "$gf_y/d"
verifier_exact "cs01_dossier_courant_illisible_refus_sans_boucle_sans_fin" 0 "garde_physique 1"$'\n'"$(gf_refus av_backlog)"$'\n'"av_backlog 2" gf_dans "$racine_tmp" gf_illisible
rm -rf "$gf_f" "$gf_d" "$gf_x" "$gf_y"

# CS-02 : dossier temporaire non reconnu (RG-02). Un extrait (en-tête de run.sh, définitions de av_backlog, rat_depot, rat_commit, gd_ et nouveau_projet)
# est lancé depuis le dépôt factice, qui est donc le dossier de lancement ; chaque cas donne une valeur à racine_tmp et appelle les trois fonctions.
# Arborescence hors du dossier temporaire de la suite : <base>/factory-tests.parent/factory-tests.factice (dépôt factice), <base>/autre/d (dossier mal nommé),
# <base>/factory-tests.depot (dépôt de la factory de l'extrait), <base>/factory-tests.ext/w (sous un dossier bien nommé). Les noms en factory-tests.* isolent chaque règle : seule celle visée par le cas refuse.
gf_base="$(mktemp -d "${TMPDIR:-/tmp}/garde-cs02.XXXXXX")" && printf '%s\n' "$gf_base" >> "$racine_tmp/gf-factices.txt"; gf_f="$gf_base/factory-tests.parent/factory-tests.factice"; gf_x="$gf_base/factory-tests.depot"
mkdir -p "$gf_f" "$gf_base/autre/d" "$gf_base/factory-tests.ext/w" "$gf_x/w" "$gf_x/factory/scripts/tests" \
  && gf_init "$gf_f" && gf_init "$gf_base/autre/d" && gf_init "$gf_base/factory-tests.ext/w" && gf_init "$gf_x/w"
{ entete_run
  gf_definitions "$racine_tmp/gf-definitions.txt" av_backlog rat_depot rat_commit gd_ nouveau_projet
  cat <<'EOF_CS02'
gf_essai() { # gf_essai <cas> <dossier temporaire, « - » = variable absente> <dossier courant> : une ligne « <cas> <fonction> <code> » par fonction
  local f; for f in av_backlog rat_depot rat_commit; do
    ( trap - EXIT; cd "$3" || exit 99; if [ "$2" = - ]; then unset racine_tmp; else racine_tmp="$2"; fi; "$f" "F-01=Fait" ) </dev/null >/dev/null 2>&1; echo "$1 $f $?"
  done
}
b="$1"; f="$b/factory-tests.parent/factory-tests.factice"
gf_essai absente - "$f"; gf_essai vide "" "$f"; gf_essai inexistant "$b/factory-tests.absent" "$f"; gf_essai racine_du_systeme / "$f"
gf_essai inexistant_sous_un_dossier_bien_nomme "$b/factory-tests.ext/factory-tests.absent" "$b/factory-tests.ext/w"
gf_essai depot_factice "$f" "$f"; gf_essai ancetre_du_depot_factice "$b/factory-tests.parent" "$f"
gf_essai nom_autre "$b/autre" "$f"; gf_essai nom_autre_dossier_courant_dessous "$b/autre" "$b/autre/d"
gf_essai depot_de_la_factory "$b/factory-tests.depot" "$b/factory-tests.depot/w"
EOF_CS02
} > "$gf_x/factory/scripts/tests/run.sh"
gf_avant="$(gf_etat "$gf_f")"; gf_avant_base="$(gf_arbre "$gf_base")"
gf_cs02() { env -u FACTORY_TESTS_EN_COURS bash "$gf_x/factory/scripts/tests/run.sh" "$gf_base"; } # depuis le dépôt factice (gf_dans)
gf_attendu=""; for gf_cas in absente vide inexistant racine_du_systeme inexistant_sous_un_dossier_bien_nomme depot_factice ancetre_du_depot_factice nom_autre nom_autre_dossier_courant_dessous depot_de_la_factory; do
  for gf_fn in av_backlog rat_depot rat_commit; do gf_attendu="$gf_attendu$gf_cas $gf_fn 2"$'\n'; done
done
verifier_exact "cs02_dossier_temporaire_non_reconnu_refus_code_2_pour_chaque_cas_et_fonction" 0 "${gf_attendu%$'\n'}" gf_dans "$gf_f" gf_cs02
verifier_exact "cs02_depot_factice_identique_avant_et_apres" 0 "$gf_avant" gf_etat "$gf_f"
verifier_exact "cs02_aucun_dossier_ni_fichier_cree_sous_la_base" 0 "$gf_avant_base" gf_arbre "$gf_base"
rm -rf "$gf_base"

# CA-04 : inventaire mécanique des fonctions d'aide d'écriture (découpage ci-dessus) : une fonction en est si elle écrit vers backlog.md, docs/issues,
# docs/reviews ou DOSSIER_B (redirection >, >> ou >|, tee, mv, cp, rm, touch, ln, install, sed -i, perl -i ; chemin écrit tel quel ou rangé dans une variable,
# shell ou awk, qui est ensuite la cible d'une redirection), lance git init ou clone, commite (commit, commit-tree, merge, cherry-pick, revert, rebase, am)
# directement ou par une enveloppe de git (fonction qui passe "$@" à git sans sous-commande), ou est elle-même une telle enveloppe.
gf_inventaire() { # gf_inventaire <découpage> <dossier> : écrit chaque définition retenue dans <dossier>/<k>.def ; affiche « <k> <nom> » par définition
  awk -v dossier="$2" '
    /^#### gf-definition [0-9]+ / { n++; k[n] = $3; nom[n] = $4; next }
    { corps[n] = corps[n] $0 "\n" }
    END {
      chemin = "(backlog" "[.]md|docs" "/issues|docs" "/reviews|DOSSIER" "_B)" # en morceaux : ce programme ne se retient pas lui-même
      mot = "[^ ;|&\n]+"; fin = "([ ;)\n]|$)"
      redirection = ">[>|]? *\"?[^ ;|&<>\n]*" chemin
      commande = "(^|[;&|\n]|[^$][(]) *(mv|cp|rm|tee|touch|ln|install|sed +-i[^ \n]*|perl +-[A-Za-z]*i[^ \n]*) [^;|&]*" chemin # en tête de commande, pas dans $( )
      affectation = "[A-Za-z_][A-Za-z0-9_]* *= *\"?[^;\"\n]*" chemin
      enveloppe = "(^|[^A-Za-z0-9_])git( +-[cC] +" mot ")* +\"[$]@\""; git = "git"
      for (i = 1; i <= n; i++) if (corps[i] ~ enveloppe) git = git "|" nom[i]
      git = "(^|[^A-Za-z0-9_-])(" git ")( +" mot ")* +"
      for (i = 1; i <= n; i++) {
        c = corps[i]
        retenue = c ~ redirection || c ~ commande || c ~ enveloppe || c ~ (git "(init|clone)" fin) || c ~ (git "(commit|commit-tree|merge|cherry-pick|revert|rebase|am)" fin)
        for (r = c; !retenue && match(r, affectation); r = substr(r, RSTART + RLENGTH)) {
          v = substr(r, RSTART, RLENGTH); sub(/ *=.*/, "", v); retenue = c ~ (">>? *\"?([$][{]?)?" v "([^A-Za-z0-9_]|$)")
        }
        if (retenue) { f = dossier "/" k[i] ".def"; printf "%s", c > f; close(f); print k[i], nom[i] }
      }
    }' "$1"
}
gf_controle_inventaire() { # gf_controle_inventaire <run.sh> : appelle chaque fonction recensée depuis un dépôt factice ; « ne refuse pas : <nom> » pour chacune qui ne rend pas 2 avec la seule ligne du catalogue ou qui modifie le dépôt ; code 1 s'il y en a
  local d f j k nom avant code premier echec=0
  d="$(mktemp -d "$racine_tmp/gf-inventaire.XXXXXX")" && f="$(gf_factice)" && j="$(gf_factice "$racine_tmp" gf-inventaire-courant)" || return 1
  gf_decoupe "$1" "$d/definitions.txt" || { echo "découpage incomplet"; echec=1; }; gf_inventaire "$d/definitions.txt" "$d" > "$d/liste.txt"
  [ -s "$d/liste.txt" ] || { echo "inventaire vide"; echec=1; }
  avant="$(gf_etat "$f")"; touch "$d/repere"
  # Premier passage, depuis le dépôt factice. Le dépôt factice est aussi chaque argument et DOSSIER_B : une fonction sans garde-fou qui écrit sous un dossier
  # reçu écrit donc dans le dépôt factice. Une écriture (fichier créé, modifié ou supprimé, commit, référence) rend un élément du dépôt plus récent que le repère.
  while read -r k nom; do
    ( eval "$(cat "$d/$k.def")" && cd "$f" && DOSSIER_B="$f/docs/issues" "$nom" "$f" "$f" "$f" "$f" "$f" "$f" ) </dev/null >"$d/sortie" 2>"$d/erreur"; code=$?
    if [ "$code" -ne 2 ] || [ -s "$d/sortie" ] || [ "$(cat "$d/erreur")" != "$(gf_refus "$nom")" ] || [ -n "$(find "$f" -newer "$d/repere")" ]; then
      echo "ne refuse pas : $nom"; echec=1; touch "$d/repere"
    fi
  done < "$d/liste.txt"
  # Second passage, depuis un dépôt sous le dossier temporaire, pour les fonctions dont le garde-fou nomme un dossier visé : le dépôt factice, reçu en premier
  # argument, par DOSSIER_B ou par p, ne change pas (le dossier courant seul ne suffit plus à refuser).
  while read -r k nom; do
    grep -q "garde_ecriture $nom \"" "$d/$k.def" || continue
    for premier in "$f" x; do
      ( eval "$(cat "$d/$k.def")" && cd "$j" && p="$f" DOSSIER_B="$f/docs/issues" && "$nom" "$premier" x x x x x ) </dev/null >/dev/null 2>&1
    done
    [ -z "$(find "$f" -newer "$d/repere")" ] || { echo "ne refuse pas (dossier visé) : $nom"; echec=1; touch "$d/repere"; }
  done < "$d/liste.txt"
  [ "$echec" -eq 1 ] || [ "$(gf_etat "$f")" = "$avant" ] || { echo "dépôt factice modifié"; echec=1; }
  rm -rf "$f" "$j" "$d"; return "$echec"
}
gf_noms_inventaire() { local d; d="$(mktemp -d "$racine_tmp/gf-noms.XXXXXX")"; gf_decoupe "$1" "$d/definitions.txt" && gf_inventaire "$d/definitions.txt" "$d" | awk '{ print $2 }' | LC_ALL=C sort -u; rm -rf "$d"; } # gf_noms_inventaire <run.sh>
gf_noms_inventaire "$suite_plat" > "$racine_tmp/gf-noms.txt"
for gf_fn in rat_depot st_depot bs_depot av_backlog av_issue st_backlog rat_commit gd_ dd_permuter ro_volume a18_volume nr_issue; do
  verifier "ca04_inventaire_recense_$gf_fn" 0 "" grep -qx -- "$gf_fn" "$racine_tmp/gf-noms.txt"
done
# Inventaire sur une source fabriquée : écritures par mv, cp, sed -i.bak, perl -pi, awk « > f », chemin dans une variable, chaîne multiligne
# ou here-document dont une ligne ressemble à la fin de la fonction ; deux lectures (ni écriture ni chemin de suivi visé) ne sont pas retenues.
cat > "$racine_tmp/gf-source.sh" <<'EOF_SOURCE'
f_mv() { printf 'x\n' > "$racine_tmp/t"; mv "$racine_tmp/t" backlog.md; }
f_cp() { cp /dev/null docs/issues/a-x.md; }
f_sed() { sed -i.bak 's/a/b/' docs/issues/a-x.md; }
f_perl() { perl -pi -e 's/a/b/' docs/reviews/r.md; }
f_awk() { awk 'BEGIN { f = "backlog.md"; print "x" > f }'; }
f_variable() { local c="docs/issues/x.md"; printf 'x\n' > "$c"; }
f_chaine() {
  local t='a
    }
b'
  printf '%s\n' "$t" > backlog.md
}
f_heredoc() {
  cat > "$racine_tmp/h" <<'FIN'
    }
FIN
  printf 'x\n' > docs/reviews/r.md
}
f_rm() { rm -f docs/issues/006-9*.md; }
f_ecrase() { printf 'x\n' >| backlog.md; }
f_cd() { ( cd "$racine_tmp" && printf 'x\n' > docs/reviews/r.md ); }
f_lecture() { grep -c F- backlog.md > "$racine_tmp/compte"; }
f_texte() { printf 'voir docs/reviews/r.md\n' > "$racine_tmp/note"; }
EOF_SOURCE
verifier_exact "ca04_inventaire_trouve_mv_cp_rm_sed_perl_awk_ecrasement_cd_variable_chaine_et_here_document_sans_les_lectures" 0 $'f_awk\nf_cd\nf_chaine\nf_cp\nf_ecrase\nf_heredoc\nf_mv\nf_perl\nf_rm\nf_sed\nf_variable' gf_noms_inventaire "$racine_tmp/gf-source.sh"
# Découpage : un en-tête de fonction sans définition que bash accepte (ici une ligne d'un here-document qui en a la forme) fait échouer le découpage.
printf '%s\n' 'f_b() {' '  cat <<'"'"'FIN'"'"'' '    function faux () ' 'FIN' '}' > "$racine_tmp/gf-source-entete.sh"
verifier_exact "ca04_decoupage_en_echec_si_un_en_tete_n_aboutit_a_aucune_definition" 1 "gf_decoupe : 2 en-têtes de fonction, 1 définition(s) retenue(s)" gf_decoupe "$racine_tmp/gf-source-entete.sh" "$racine_tmp/gf-entete.txt"
verifier_exact "ca04_chaque_fonction_recensee_refuse_depuis_un_depot_factice_sans_rien_ecrire ($(wc -l < "$racine_tmp/gf-noms.txt" | tr -d ' ') fonctions)" 0 "" gf_controle_inventaire "$suite_plat"

# CS-03 : sur une copie de run.sh où le garde-fou d'une seule fonction est retiré (ou placé après son écriture), le cas d'inventaire échoue en la nommant.
gf_copie() { awk "$2" "$suite_plat" > "$racine_tmp/gf-copie-$1.sh" && ! cmp -s "$suite_plat" "$racine_tmp/gf-copie-$1.sh" && printf '%s' "$racine_tmp/gf-copie-$1.sh"; } # gf_copie <nom> <programme awk> : copie modifiée (faux si inchangée)
gf_cs03() { local c; c="$(gf_copie "$1" "$2")" || { echo "copie inchangée"; return 64; }; gf_controle_inventaire "$c"; } # gf_cs03 <nom> <programme awk>
verifier_exact "cs03_garde_fou_retire_de_av_issue_inventaire_en_echec_qui_la_nomme" 1 "ne refuse pas : av_issue" gf_cs03 av_issue '!/^[ \t]*garde_ecriture av_issue \|\| return \$\?;?$/'
verifier_exact "cs03_garde_fou_retire_de_l_enveloppe_gd_inventaire_en_echec_qui_la_nomme" 1 "ne refuse pas : gd_" gf_cs03 gd_ '{ sub(/garde_git gd_ "\$@" \|\| return \$\?; ?/, "") } 1'
verifier_exact "cs03_garde_fou_de_av_backlog_place_apres_l_ecriture_inventaire_en_echec_qui_la_nomme" 1 "ne refuse pas : av_backlog" gf_cs03 av_backlog \
  '/^(av_backlog\(\) \{|[ \t]*function av_backlog \(\))/ { f = 1 } f && /^[ \t]*garde_ecriture av_backlog \|\| return/ { next } 1; f && /\} > backlog\.md;?$/ { print "  garde_ecriture av_backlog || return $?"; f = 0 }'
gf_sans_dossier_vise() { # dans le sous-shell de verifier : garde_ecriture sans le contrôle des dossiers visés (seul le dossier courant), puis l'inventaire
  local g; g="$(declare -f garde_ecriture)"; [ "${g/for cible in . \"\$@\"/for cible in .}" != "$g" ] || return 64
  eval "${g/for cible in . \"\$@\"/for cible in .}"; gf_controle_inventaire "$suite_plat"
}
verifier_exact "cs03_controle_du_dossier_vise_retire_inventaire_en_echec_qui_nomme_les_fonctions_a_dossier_vise" 1 \
  "$(printf 'ne refuse pas (dossier visé) : %s\n' issue_id issue_b depot_sync w9_issue nouveau_lien o9_fixture)" gf_sans_dossier_vise
verifier_exact "cs03_garde_fou_de_rat_issue_remplace_par_la_ligne_du_catalogue_et_le_code_0_inventaire_en_echec_qui_la_nomme" 1 "ne refuse pas : rat_issue" gf_cs03 rat_issue \
  '/^[ \t]*garde_ecriture rat_issue \|\| return \$\?;?$/ { print "  echo \"GARDE-FOU : écriture refusée hors du dossier temporaire de la suite (rat_issue)\" >&2; return 0"; next } 1'
# PRD 022 (issue 022-01), CA-07 et CS-03 : l'inventaire ci-dessus, sur le texte à plat d'une suite à plusieurs fichiers, recense les fonctions d'aide des
# fichiers de tests. Suite factice (s22_ecrire) dont b.sh définit f_b, fonction d'aide d'écriture gardée, et déclare un cas ca99_ ; puis la même, garde-fou
# de f_b retiré ; puis une copie de la suite réelle dont la liste de chargement nomme z.sh, qui définit f_z sans garde-fou.
gf_s22="$(mktemp -d "$racine_tmp/gf-s22.XXXXXX")" && s22_ecrire "$gf_s22" || exit 1
cat > "$racine_tmp/gf-s22-b.txt" <<'EOF_GF_S22'
@section "B" autre/b.md
f_b() {
  garde_ecriture f_b || return $?
  printf 'x\n' > backlog.md
}
verifier "ca99_vert" 0 "" true
@fi
EOF_GF_S22
s22_fichier < "$racine_tmp/gf-s22-b.txt" > "$gf_s22/factory/scripts/tests/b.sh"
suite_a_plat "$gf_s22/factory/scripts/tests" > "$racine_tmp/gf-s22-plat.sh"
gf_noms_inventaire "$racine_tmp/gf-s22-plat.sh" > "$racine_tmp/gf-s22-noms.txt"
verifier "ca07_inventaire_du_texte_a_plat_recense_f_b_definie_dans_b_sh" 0 "" grep -qx -- f_b "$racine_tmp/gf-s22-noms.txt"
verifier_exact "ca07_f_b_recensee_refuse_depuis_un_depot_factice : inventaire du texte à plat de la suite factice sans échec" 0 "" gf_controle_inventaire "$racine_tmp/gf-s22-plat.sh"
verifier "ca07_cas_ca99_trouve_dans_le_texte_a_plat_de_la_suite_factice" 0 "" grep -Eq '^[[:space:]]*(verifier|verdict_cas|tolere|inconnu) "ca99_' "$racine_tmp/gf-s22-plat.sh"
sed 's/^  garde_ecriture f_b || return \$?$/  :/' "$racine_tmp/gf-s22-b.txt" | s22_fichier > "$gf_s22/factory/scripts/tests/b.sh"
suite_a_plat "$gf_s22/factory/scripts/tests" > "$racine_tmp/gf-s22-plat-sans-garde.sh"
verifier_exact "cs03_suite_factice_garde_fou_de_f_b_retire_dans_b_sh : inventaire en échec qui nomme f_b" 1 "ne refuse pas : f_b" gf_controle_inventaire "$racine_tmp/gf-s22-plat-sans-garde.sh"
gf_reelle="$(mktemp -d "$racine_tmp/gf-reelle.XXXXXX")" && mkdir "$gf_reelle/lib" && cp "$ici"/lib/*.sh "$gf_reelle/lib/" && s22_liste "$ici/run.sh" z.sh > "$gf_reelle/run.sh" || exit 1
s22_fichier > "$gf_reelle/z.sh" <<'EOF_GF_Z'
@section "Z" autre/z.md
f_z() {
  printf 'x\n' > backlog.md
}
@fi
EOF_GF_Z
suite_a_plat "$gf_reelle" > "$racine_tmp/gf-reelle-plat.sh"
verifier_exact "cs03_suite_reelle_garde_fou_absent_de_f_z_dans_un_fichier_de_tests : inventaire en échec qui nomme f_z" 1 "ne refuse pas : f_z" gf_controle_inventaire "$racine_tmp/gf-reelle-plat.sh"
rm -rf "$gf_s22" "$gf_reelle"
fi

if section "run.sh : arrêt sur commande introuvable, pas de faux vert, messages neutralisés (PRD 014, issue 014-02)" \
  docs/prd/014-x.md factory/CHANGELOG.md factory/UPGRADE.md factory/VERSION factory/scripts/criteres-sans-test.sh factory/scripts/fin-issue.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-issues.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.table \
  factory/scripts/verdict-revue.sh factory/scripts/verify-clean.sh scripts/fin-issue.sh scripts/verify-clean.sh; then
# Les extraits (gf_ecrire_extrait) et les suites factices (r12_suite, ou en-tête et fin de run.sh) sont lancés comme processus séparés ; ceux qui le demandent
# depuis un dépôt factice hors du dossier temporaire de la suite, dont l'état est relevé avant et après ; chaque dépôt factice est supprimé en fin de cas.
cd "$racine_tmp" || exit 1
[ -s "$racine_tmp/gf-definitions.txt" ] || gf_decoupe "$suite_plat" "$racine_tmp/gf-definitions.txt" || exit 1 # découpage de la section précédente, refait si elle n'a pas tourné (RG-02 du PRD 013)
ar_arret() { printf 'GARDE-FOU : commande introuvable (%s, ligne %s) : arrêt de la suite' "$1" "$2"; } # ar_arret <commande> <ligne> : la ligne attendue (catalogue du PRD 014)
ar_entete="$(entete_run | wc -l | tr -d ' ')" # nombre de lignes de l'en-tête recopié
# Modèle du dépôt factice de CS-05, créé sous le dossier temporaire : celui de gf_factice, plus une branche d'issue extraite (develop reste).
ar_modele="$racine_tmp/ar-modele"; cp -R "$gf_modele" "$ar_modele" && git -C "$ar_modele" checkout -q -b feat/014-99-x || exit 1
ar_factice() { gf_factice "" "" "$ar_modele"; } # ar_factice : dépôt factice avec branche d'issue (gf_factice, modèle ar_modele)
ar_etat() { # ar_etat <dépôt> : gf_etat, puis le journal des références (reflog) et les auteurs de tous les commits
  gf_etat "$1" || return 1; (cd "$1/.git" && find logs -type f | LC_ALL=C sort | while IFS= read -r l; do printf '%s\n' "$l"; cat "$l"; done; git log --all --format='%an <%ae>')
}
ar_derniere() { env -u FACTORY_TESTS_EN_COURS TMPDIR="$1/tmp" "${@:2}" bash "$1/factory/scripts/tests/run.sh" 2>&1 | tail -n 1; } # ar_derniere <extrait> [VAR=valeur...] : dernière ligne de l'extrait lancé avec ces variables, son code

# CA-06 : extrait fait de l'en-tête, des définitions de av_backlog et av_issue, puis de rat_depot (non défini), av_backlog, av_issue, add -A puis commit (git nu,
# auteur t), et d'une commande qui crée un fichier marque ; lancé depuis le dépôt factice (branche d'issue extraite), son dossier temporaire dans <extrait>/tmp.
ar_f="$(ar_factice)"; ar_avant="$(ar_etat "$ar_f")"; ar_x="$(mktemp -d "$racine_tmp/ar-ca06.XXXXXX")"; mkdir "$ar_x/tmp"
gf_ecrire_extrait "$ar_x" av_backlog av_issue <<'EOF_CA06'
rat_depot
av_backlog "F-01=En cours"
av_issue 001-01 F-01 "En cours"
git -c user.name=t -c user.email=t@t add -A; git -c user.name=t -c user.email=t@t commit -q -m backlog
touch marque
EOF_CA06
ar_ligne="$(grep -n -x 'rat_depot' "$ar_x/factory/scripts/tests/run.sh" | cut -d: -f1)"
verifier_exact "ca06_extrait_arrete_sur_rat_depot_derniere_ligne_du_catalogue_code_2" 2 "$(ar_arret rat_depot "$ar_ligne")" gf_dans "$ar_f" ar_derniere "$ar_x"
verifier_exact "ca06_fichier_marque_absent" 0 "" find "$ar_f" "$ar_x" -name marque
verifier_exact "ca06_depot_factice_identique_avant_et_apres" 0 "$ar_avant" ar_etat "$ar_f"
verifier_exact "ca06_dossier_temporaire_de_l_extrait_supprime" 0 "" ls -A "$ar_x/tmp"

# CA-09 (RG-08) : projet jetable dont la commande de build est une suite factice (en-tête, définition de av_backlog, cas, fin de run.sh) qui appelle av_backlog
# dans son shell principal depuis le dépôt factice de CA-06 (hors de tout dossier temporaire). verify-clean.sh puis fin-issue.sh : pas de faux vert.
ar_p="$(nouveau_projet)"; [ -n "$ar_p" ] && cd "$ar_p" || exit 1
git init -q .; issue_id "$ar_p" 014-99 "En cours" docs/prd/014-x.md "[CA-10]" "[]"
{ cat <<'EOF_CA09'
[ -n "${1:-}" ] && cd "$1" || exit 99
verifier "avant" 0 "" true
av_backlog "F-01=En cours"
verifier "apres" 0 "" true
EOF_CA09
  sed -n '/^# Fin de la suite :/,$p' "$suite_plat"; } | gf_ecrire_extrait "$ar_p" av_backlog
fin_projet "env -u FACTORY_TESTS_EN_COURS bash factory/scripts/tests/run.sh '$ar_f'"
ar_verify() { scripts/verify-clean.sh 2>&1 | tail -n 1; } # code de verify-clean.sh (pipefail)
ar_verify_lignes() { scripts/verify-clean.sh 2>&1 | grep -E '^(  ok |  ECHEC|TESTS |Tests : |GARDE-FOU)'; } # cas, résumés et refus du journal
ar_fin_issue() { scripts/fin-issue.sh 014-99 2>&1 | tail -n 1; }
verifier_exact "ca09_verify_clean_derniere_ligne_VERIFY_ECHEC_code_2" 2 "VERIFY ECHEC (code 2)" gf_dans "$ar_p" ar_verify
verifier_exact "ca09_suite_arretee_au_refus_sans_ligne_de_resume" 2 "  ok   avant
$(gf_refus av_backlog)
Tests : inconnu" gf_dans "$ar_p" ar_verify_lignes
verifier "ca09_fin_issue_derniere_ligne_FIN-ISSUE_ECHEC_build_code_2" 1 "^FIN-ISSUE ECHEC : build en échec \(code 2\)" gf_dans "$ar_p" ar_fin_issue
verifier_exact "ca09_rien_d_ecrit_dans_le_depot_factice" 0 "$ar_avant" ar_etat "$ar_f"

# CS-05 : depuis le dépôt factice de CA-06 (branche d'issue extraite et develop), après l'extrait de CA-06, la suite factice de CA-09 lancée directement :
# ni branche, ni tag, ni commit, ni ligne de reflog ajoutés, et l'auteur t <t@t> d'aucun commit.
ar_suite_ca09() { env -u FACTORY_TESTS_EN_COURS bash "$ar_p/factory/scripts/tests/run.sh" "$ar_f" 2>&1 | tail -n 1; } # code de la suite factice
verifier_exact "cs05_suite_factice_de_ca09_lancee_depuis_le_depot_factice_refus_code_2" 2 "$(gf_refus av_backlog)" gf_dans "$ar_f" ar_suite_ca09
verifier_exact "cs05_ni_branche_ni_tag_ni_commit_ni_reflog_ajoutes" 0 "$ar_avant" ar_etat "$ar_f"
verifier_exact "cs05_auteur_t_dans_aucun_commit_du_depot_factice" 0 "" git -C "$ar_f" log --all --author='t <t@t>' --format=%H
cd "$racine_tmp" || exit 1; rm -rf "$ar_f" "$ar_x" "$ar_p"

# CA-07 : suite factice (en-tête et fin de run.sh) dont un cas appelle une commande introuvable entre deux vérifications.
ar_ca07() {
  r12_suite <<'EOF'
verifier "avant" 0 "" true
commande_introuvable_ca07
verifier "apres" 0 "" true
EOF
}
ar_ca07_fin() { ar_ca07 2>&1 | tail -n 1; } # code de la suite (pipefail)
ar_ca07_cas() { ar_ca07 2>&1 | grep -E '^(  ok |  ECHEC|TESTS )'; } # lignes de cas et de résumé ; code de la suite
verifier_exact "ca07_suite_factice_derniere_ligne_du_catalogue_avec_nom_et_ligne_code_2" 2 "$(ar_arret commande_introuvable_ca07 $((ar_entete + 2)))" ar_ca07_fin
verifier_exact "ca07_verification_suivante_non_executee_aucune_ligne_TESTS" 2 "  ok   avant" ar_ca07_cas
# CA-07, sous-shell (D-131) : un sous-shell ( x ) qui rend 127 au shell principal arrête l'extrait en bash 4 et plus ; en bash 3.2, dont le piège ERR ignore
# les sous-shells, l'extrait continue. Le bash qui lance l'extrait est celui du PATH (ar_derniere).
ar_x="$(mktemp -d "$racine_tmp/ar-sous-shell.XXXXXX")"; mkdir "$ar_x/tmp"
printf '%s\n' '( cmd_sous_shell_ca07 arg )' 'echo poursuite' | gf_ecrire_extrait "$ar_x"
ar_bash="$(bash -c 'echo "${BASH_VERSINFO[0]}"')"
if [ "$ar_bash" -ge 4 ]; then
  verifier_exact "ca07_sous_shell_qui_rend_127_arret_en_bash_4_et_plus (bash $ar_bash)" 2 "$(ar_arret cmd_sous_shell_ca07 "$((ar_entete + 1))")" ar_derniere "$ar_x"
else
  verifier_exact "ca07_sous_shell_qui_rend_127_poursuite_en_bash_3 (bash $ar_bash)" 0 "poursuite" ar_derniere "$ar_x"
fi
rm -rf "$ar_x"

# CA-08 (RG-07) : une commande introuvable testée dans if, while, &&, après ||, après ! et comme commande de verifier, de verifier_exact et de verdict_cas
# (verdict_revue_cas, cas de verdict-revue.sh dont la commande lancée est $verdict, et la dernière définition de verdict_cas, qui l'appelle) n'arrête pas la suite.
ar_ca08() {
  { gf_definitions "$racine_tmp/gf-definitions.txt" verdict_revue_cas verdict_cas; cat <<'EOF'
muet() { "$@" 2>/dev/null; } # la commande, sans le message du shell (« command not found », selon la langue)
if commande_introuvable_ca08; then ko "if"; else ok "if"; fi
while commande_introuvable_ca08; do ko "while"; break; done; ok "while"
commande_introuvable_ca08 && ko "&&" || ok "&&"
[ -n "" ] || commande_introuvable_ca08 || ok "après ||"
! commande_introuvable_ca08 && ok "!"
verifier "verifier, code 127 attendu" 127 "" commande_introuvable_ca08
verifier_exact "verifier_exact, code 127 attendu" 127 "" muet commande_introuvable_ca08
verdict=commande_introuvable_ca08 dv="$racine_tmp"; : > "$racine_tmp/lu.md"
verdict_cas "verdict_cas, code 127 attendu, message du shell sur la sortie d'erreur" 127 "" "." "$racine_tmp/lu.md"
EOF
  } | r12_suite
}
ar_ca08_fin() { ar_ca08 2>&1 | tail -n 1; } # code de la suite (pipefail)
verifier_exact "ca08_commande_introuvable_testee_if_while_et_ou_non_verifier_verdict_cas_la_suite_va_au_bout_code_0" 0 "TESTS OK : 8 vérifications" ar_ca08_fin

# CA-10 (RG-09), partie mesurable dans la suite : un code autre que 127 dans le shell principal (1, 126, 128, fonction qui rend 128) n'arrête rien ; la sortie
# et le code sont ceux de la version précédente (texte littéral). La comparaison des cas de la suite complète et la durée avant / après sont dans l'issue.
ar_ca10() {
  r12_suite <<'EOF'
sh -c 'exit 1'
false
(exit 126)
ar_code() { return "$1"; }; ar_code 128
: > non_executable; ./non_executable 2>/dev/null
verifier "a" 0 "" true
ko "b" "raison"
EOF
}
verifier_exact "ca10_codes_autres_que_127_dans_le_shell_principal_sortie_et_code_de_la_version_precedente" 1 "  ok   a
  ECHEC b
        raison

Récapitulatif des échecs (1) :
  - b : raison
TESTS EN ECHEC : 1 sur 2" ar_ca10

# CS-04 : arguments et nom de dossier hostiles ($(touch marque), backticks, ;, saut de ligne, ESC[31m) ; refus d'une fonction, puis arrêt d'un extrait sur une
# commande introuvable dont le nom contient ESC[31m, ou donnée par un chemin : la ligne du catalogue exacte, sans caractère de contrôle, chemin ni argument.
ar_hostile="ar-\$(touch marque)\`touch marque\`;x"$'\n'"y"$'\e'"[31m"
ar_h="$(mktemp -d "${TMPDIR:-/tmp}/$ar_hostile.XXXXXX")" && gf_init "$ar_h" || exit 1
ar_avant="$(gf_etat "$ar_h")"
verifier_exact "cs04_refus_av_backlog_arguments_et_dossier_hostiles_ligne_exacte_du_catalogue" 2 "$(gf_refus av_backlog)" \
  gf_dans "$ar_h" av_backlog '$(touch marque)' '`touch marque`' 'a;b' $'l1\nl2' $'\e[31m'
ar_x="$(mktemp -d "$racine_tmp/ar-cs04.XXXXXX")"; mkdir "$ar_x/tmp"
# Nom de commande avec l'octet ESC tel quel ; le saut de ligne est dans la valeur d'un argument ($'…'), la commande tient sur une ligne du fichier.
gf_ecrire_extrait "$ar_x" < <(printf '%s\n' $'\'rat\e[31mdepot\' \'$(touch marque)\' \'`touch marque`\' \'a;b\' $\'l1\\nl2\'' 'touch marque')
ar_ligne="$(grep -n "^'rat" "$ar_x/factory/scripts/tests/run.sh" | cut -d: -f1)"
verifier_exact "cs04_arret_sur_commande_au_nom_ESC_31m_ligne_exacte_du_catalogue_code_2" 2 "$(ar_arret 'rat[31mdepot' "$ar_ligne")" gf_dans "$ar_h" ar_derniere "$ar_x"
ar_controles() { local l; l="$(ar_derniere "$@")"; printf '%s' "$l" | LC_ALL=C grep -c '[[:cntrl:]]'; } # ar_controles <extrait> : nombre de lignes à caractère de contrôle
verifier_exact "cs04_arret_ligne_sans_caractere_de_controle" 1 "0" gf_dans "$ar_h" ar_controles "$ar_x"
ar_y="$(mktemp -d "$racine_tmp/ar-cs04-chemin.XXXXXX")"; mkdir "$ar_y/tmp"
gf_ecrire_extrait "$ar_y" <<'EOF_CS04'
"$racine_tmp/absent;x/cmd_ar" '$(touch marque)' 'a;b'
touch marque
EOF_CS04
verifier_exact "cs04_arret_sur_commande_donnee_par_un_chemin_ni_chemin_ni_argument_recopie" 2 "$(ar_arret cmd_ar "$((ar_entete + 1))")" gf_dans "$ar_h" ar_derniere "$ar_y"
# Nom affiché : celui de la commande introuvable, après les affectations en tête, après « $( » dans une affectation, celle du pipeline qui rend 127,
# sans chemin même avec une espace ; dans un sous-shell (que bash 4 et plus signalent au piège), sans la parenthèse.
ar_nom() { local x; x="$(mktemp -d "$racine_tmp/ar-nom.XXXXXX")" && mkdir "$x/tmp" && printf '%s\ntouch marque\n' "$1" | gf_ecrire_extrait "$x" && ar_derniere "$x"; } # ar_nom <ligne> : dernière ligne de l'extrait fait de cette ligne, son code
verifier_exact "cs04_nom_affiche_sans_les_affectations_en_tete" 2 "$(ar_arret cmd_affectee "$((ar_entete + 1))")" ar_nom 'LANG=C MSG="a b" cmd_affectee arg'
verifier_exact "cs04_nom_affiche_commande_qui_suit_la_substitution_d_une_affectation" 2 "$(ar_arret cmd_substituee "$((ar_entete + 1))")" ar_nom 'p="$(cmd_substituee arg)"'
verifier_exact "cs04_nom_affiche_commande_du_pipeline_qui_rend_127" 2 "$(ar_arret cmd_pipeline "$((ar_entete + 1))")" ar_nom 'cmd_pipeline arg | cat'
verifier_exact "cs04_nom_affiche_chemin_avec_espace_retire" 2 "$(ar_arret cmd_espace "$((ar_entete + 1))")" ar_nom '"$racine_tmp/a b/cmd_espace" arg'
verifier_exact "cs04_nom_affiche_sous_shell_sans_parenthese" 2 "$(ar_arret cmd_sous_shell 7)" garde_introuvable 127 7 "( cmd_sous_shell arg )" 127
verifier_exact "cs04_aucun_fichier_marque" 0 "" find "$ar_h" "$racine_tmp" -name marque
verifier_exact "cs04_depot_factice_au_nom_hostile_identique_avant_et_apres" 0 "$ar_avant" gf_etat "$ar_h"
rm -rf "$ar_h" "$ar_x" "$ar_y"

# CA-11 (RG-10) : en-tête de run.sh, version suivante (1.30.0, après 1.29.0), entrée du CHANGELOG et section d'UPGRADE.
ar_v="$(lire_depot "$depot" factory/VERSION | head -n1)"; ar_cl="$(lire_depot "$depot" factory/CHANGELOG.md)"; ar_up="$(lire_depot "$depot" factory/UPGRADE.md)"
ar_entree="$(awk '/^## /{p = ($0 == "## 1.30.0")} p' <<<"$ar_cl")"
ar_section="$(awk -v v="(1.30.0)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p' <<<"$ar_up")"
ar_phrase="# Garde-fou (PRD 014) : une fonction d'aide qui écrirait ou commiterait hors du dossier temporaire de la suite refuse, et une commande introuvable (code 127) hors condition arrête la suite ; dans les deux cas, une ligne « GARDE-FOU : … » et le code 2, sans ligne de résumé."
verifier "ca11_en_tete_de_run_sh_decrit_le_garde_fou_l_arret_sur_commande_introuvable_et_le_code_2" 0 "" contient "$(lire_suite_depot "$depot" | head -n 8)" "$ar_phrase"
verifier "ca11_version : factory/VERSION ($ar_v) est au moins 1.30.0" 0 "" plus_recente_ou_egale "$ar_v" "1.30.0"
verifier "ca11_version : le CHANGELOG a une entrée 1.30.0, une seule fois" 0 "" test "$(grep -c -x '## 1.30.0' <<<"$ar_cl")" = 1
verifier "ca11_version : l'entrée 1.30.0 du CHANGELOG n'est précédée que de plus récentes ni suivie que de plus anciennes" 0 "" version_a_sa_place 1.30.0 "$ar_cl"
for ar_m in 'garde_ecriture' 'garde_git' 'GIT_CEILING_DIRECTORIES' 'GARDE-FOU : écriture refusée hors du dossier temporaire de la suite (<fonction>)' \
  'GARDE-FOU : commande introuvable (<commande>, ligne <n>) : arrêt de la suite' 'code 2' 'VERIFY ECHEC' 'FIN-ISSUE ECHEC' 'Migration : remplacer `factory/`' 'aucune migration de données'; do
  verifier "ca11_changelog : entrée 1.30.0 : « $ar_m »" 0 "" contient "$ar_entree" "$ar_m"
done
for ar_m in 'remplacez `factory/`' 'aucune migration de données' 'commande introuvable' 'code 2' 'GARDE-FOU'; do
  verifier "ca11_upgrade : factory/UPGRADE.md, section 1.30.0 : « $ar_m »" 0 "" contient "$ar_section" "$ar_m"
done
verifier "ca11_upgrade : la section 1.30.0 de factory/UPGRADE.md n'est précédée que de versions plus récentes ni suivie que de plus anciennes" 0 "" version_a_sa_place 1.30.0 "$ar_up"

# CA-12 : les critères du PRD 014 sont des cas de cette suite nommés par leur identifiant (de la section de l'issue 014-01 au repère de fin ci-dessous),
# lancés dans un environnement isolé, sans commande réseau, et aucun dépôt factice ne subsiste.
ar_cas="$(sed -n "/^if section \"run.sh : garde-fou d'écriture des fonctions d'aide (PRD 014, issue 014-01)\"/,/^# Fin des cas du PRD 014/p" "$suite_plat")"
for ar_id in ca01 ca02 ca03 ca04 ca05 ca06 ca07 ca08 ca09 ca10 ca11 ca12 cs01 cs02 cs03 cs04 cs05; do
  verifier "ca12_le_critere_${ar_id}_est_un_cas_de_la_section_du_prd_014" 0 "" grep -qE "^[[:space:]]*(verifier|verifier_exact|verdict_cas) \"${ar_id}_" <<<"$ar_cas"
done
# Noms écrits avec une classe d'un caractère (c[u]rl…) : le motif ne se reconnaît pas lui-même, ni par ca36 (004-05), qui lit cette section.
verifier_exact "ca12_aucune_commande_reseau_dans_les_cas_du_prd_014" 1 "" \
  grep -E '(^|[^A-Za-z_-])(c[u]rl|w[g]et|s[s]h|s[c]p|n[c]|t[e]lnet)( |$)|git[^"]* (fetch|push|pull|clone|ls-remote)( |$)' < <(grep -v '^[[:space:]]*#' <<<"$ar_cas")
# Un extrait (en-tête seul) lancé avec une configuration Git et un HOME hérités hors du dossier temporaire : il ne les voit pas.
ar_x="$(mktemp -d "$racine_tmp/ar-ca12.XXXXXX")"; mkdir "$ar_x/tmp"
gf_ecrire_extrait "$ar_x" <<'EOF_CA12'
printf '%s|%s|%s\n' "$GIT_CONFIG_GLOBAL" "$GIT_CONFIG_SYSTEM" "$([ "$HOME" = "$racine_tmp/home" ] && [ -d "$HOME" ] && echo home-sous-le-dossier-temporaire)"
EOF_CA12
verifier_exact "ca12_extrait_isole_GIT_CONFIG_GLOBAL_GIT_CONFIG_SYSTEM_HOME" 0 "/dev/null|/dev/null|home-sous-le-dossier-temporaire" \
  ar_derniere "$ar_x" GIT_CONFIG_GLOBAL="$racine_tmp/gitconfig" GIT_CONFIG_SYSTEM="$racine_tmp/gitconfig" HOME="$racine_tmp"
rm -rf "$ar_x"
ar_subsistants() { local d; while IFS= read -r d; do [ ! -e "$d" ] || printf '%s\n' "$d"; done < "$racine_tmp/gf-factices.txt"; [ ! -e "$ar_h" ] || echo "$ar_h"; } # dépôts factices encore présents
verifier_exact "ca12_aucun_depot_factice_ne_subsiste ($(wc -l < "$racine_tmp/gf-factices.txt" | tr -d ' ') dépôts créés hors du dossier temporaire, plus celui au nom hostile)" 0 "" ar_subsistants

# Fin des cas du PRD 014 (repère lu par ca12 : de la ligne « if section » de la section de l'issue 014-01 jusqu'ici).
fi

if section "run.sh : sections, options et résumé partiel (PRD 013, issue 013-01)" factory/scripts/notifier.sh \
  'docs/s13/*' AGENTS.md docs/a.md docs/attendu.md docs/b.md docs/commun.md docs/fin.md docs/issues/ docs/issues/013-01-sections-suite.md \
  docs/prd/001-m.md docs/prd/c.md docs/prd/p.md factory/scripts/ factory/scripts/criteres-sans-test.sh factory/scripts/fin-issue.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-issues.sh factory/scripts/statuts.table factory/scripts/verify-clean.sh scripts/fin-issue.sh \
  scripts/verify-clean.sh; then
# Suites factices dans des dépôts jetables : l'en-tête de run.sh, les sections lues sur l'entrée standard, puis la fin de run.sh. Dans ces lignes,
# « @section <titre> [fichiers] », « @fi » et « @# Fin de la suite : » deviennent « if section <titre> [fichiers]; then », « fi » et « # Fin de la suite : » :
# écrites ainsi, ces lignes ne sont ni des sections ni la fin de cette suite.
cd "$racine_tmp" || exit 1
s13_filtre() { sed -e 's/^@section \(.*\)$/if section \1; then/' -e 's/^@fi$/fi/' -e 's/^@\(# Fin de la suite :\)/\1/' -e 's/^@brut //'; } # s13_filtre : lignes des suites factices (filtre ; « @brut <ligne> » : la ligne telle quelle)
s13_ecrire() { # s13_ecrire <dossier> : y écrit la suite factice factory/scripts/tests/run.sh (sections sur l'entrée standard)
  garde_ecriture s13_ecrire "$1" || return $?
  s13_filtre | suite_factice_ecrire s13_ecrire "$1"
}
s13_abc() { # les trois sections A, B, C de la suite factice (S13_ECHEC_B non vide : b2 échoue)
  cat <<'EOF'
@section "A" docs/s13/a.md 'docs/s13/ac/*'
verifier "a1" 0 "" true
@fi
@section "B" docs/s13/b.md
verifier "b1" 0 "" true
verifier "b2" 0 "" test -z "${S13_ECHEC_B:-}"
@fi
@section "C" docs/s13/c.md 'docs/s13/ac/*'
verifier "c1" 0 "" true
@fi
EOF
}
s13_modele="$racine_tmp/s13-modele" # dépôt modèle : la suite A, B, C, ses fichiers couverts, un fichier libre, un fichier hors suite, un fichier ignoré ; un commit
mkdir -p "$s13_modele/docs/s13/ac" "$s13_modele/docs/prd" && s13_abc | s13_ecrire "$s13_modele" &&
  ( cd "$s13_modele" && for f in docs/s13/a.md docs/s13/b.md docs/s13/c.md docs/s13/ac/x.md docs/s13/libre.md docs/prd/p.md; do printf 'v1\n' > "$f"; done &&
    printf 'ignore.txt\n' > .gitignore && git init -q -b develop . && git add -A && git -c user.name=s -c user.email=s@s commit -qm base ) >/dev/null 2>&1 || exit 1
s13_depot() { # s13_depot : copie du dépôt modèle dans un nouveau dossier ; affiche son chemin
  garde_ecriture s13_depot || return $?
  local d; d="$(mktemp -d "$racine_tmp/s13.XXXXXX")" && cp -R "$s13_modele/." "$d/" && printf '%s' "$d"
}
s13_lancer() { # s13_lancer <dossier> [options...] : la suite factice, lancée depuis ce dossier ; sortie et code
  local d="$1"; shift
  (cd "$d" && perl -e 'alarm 120; exec @ARGV' env -u FACTORY_TESTS_EN_COURS bash factory/scripts/tests/run.sh "$@") 2>&1 | sans_durees
}
s13_d="$(s13_depot)"

# CA-05 : liste des sections de la suite factice, rien lancé
verifier_exact "ca05_lister_sections : une ligne par section (numéro, titre, fichiers couverts), aucune vérification, code 0" 0 "1 | A | docs/s13/a.md docs/s13/ac/*
2 | B | docs/s13/b.md
3 | C | docs/s13/c.md docs/s13/ac/*" s13_lancer "$s13_d" --lister-sections

# CA-01 : --section B, sans puis avec un échec dans B
verifier_exact "ca01_section_B : Sélection, seules les vérifications de B, TESTS PARTIELS OK : 2 vérifications, 1 section(s) sur 3, code 0" 0 "Sélection : 1 section(s) sur 3 (2)
B
  ok   b1
  ok   b2

TESTS PARTIELS OK : 2 vérifications, 1 section(s) sur 3" s13_lancer "$s13_d" --section B
s13_echec_b() { S13_ECHEC_B=1 s13_lancer "$@"; } # s13_echec_b <dossier> [options...] : la suite factice, b2 en échec
verifier_exact "ca01_section_B_en_echec : récapitulatif puis TESTS PARTIELS EN ECHEC : 1 sur 2, 1 section(s) sur 3, code 1" 1 "Sélection : 1 section(s) sur 3 (2)
B
  ok   b1
  ECHEC b2
        code 1 au lieu de 0 ; sortie : 

Récapitulatif des échecs (1) :
  - b2 : code 1 au lieu de 0 ; sortie : 
TESTS PARTIELS EN ECHEC : 1 sur 2, 1 section(s) sur 3" s13_echec_b "$s13_d" --section B

# CA-07 : sans option, la suite factice garde la sortie de la version précédente (aucune ligne Sélection, résumé complet)
verifier_exact "ca07_sans_option : toutes les sections dans l'ordre, sans ligne Sélection, TESTS OK : 4 vérifications, code 0" 0 "A
  ok   a1
B
  ok   b1
  ok   b2
C
  ok   c1

TESTS OK : 4 vérifications" s13_lancer "$s13_d"

# CS-01 : textes de --section comparés littéralement, <base> jamais une option ni un commit inconnu, rien évalué
s13_hostile="$(mktemp -d "$racine_tmp/s13-hostile.XXXXXX")"
printf '%s\n' '@section "x.*y"' 'verifier "point_etoile" 0 "" true' '@fi' '@section "étoile *"' 'verifier "etoile" 0 "" true' '@fi' \
  '@section "../x chemin"' 'verifier "chemin" 0 "" true' '@fi' '@section "autre"' 'verifier "autre" 0 "" true' '@fi' | s13_ecrire "$s13_hostile"
s13_vue() { # s13_vue <dossier> [options...] : première ligne, titres des sections lancées et dernière ligne, séparés par « | » ; code de la suite
  local sortie code; sortie="$(s13_lancer "$@" 2>&1)"; code=$?
  printf '%s|%s|%s' "${sortie%%$'\n'*}" "$(printf '%s\n' "$sortie" | sed '1d;$d' | grep -v '^ ' | grep -v '^$' | tr '\n' ' ')" "${sortie##*$'\n'}"; return "$code"
}
verifier_exact "cs01_section_litterale : « \$(touch marque) » ne désigne aucune section, rien évalué" 0 "Sélection : 0 section(s) sur 4 ()||TESTS PARTIELS OK : 0 vérifications, 0 section(s) sur 4" \
  s13_vue "$s13_hostile" --section '$(touch marque)'
verifier_exact "cs01_section_litterale : « .* » désigne la seule section qui contient ce texte" 0 "Sélection : 1 section(s) sur 4 (1)|x.*y |TESTS PARTIELS OK : 1 vérifications, 1 section(s) sur 4" \
  s13_vue "$s13_hostile" --section '.*'
verifier_exact "cs01_section_litterale : « * » désigne les deux sections qui contiennent ce texte, pas les autres" 0 "Sélection : 2 section(s) sur 4 (1, 2)|x.*y étoile * |TESTS PARTIELS OK : 2 vérifications, 2 section(s) sur 4" \
  s13_vue "$s13_hostile" --section '*'
verifier_exact "cs01_section_litterale : « ../x » désigne la seule section qui contient ce texte ; deux --section : leur union, dans l'ordre du fichier" 0 "Sélection : 2 section(s) sur 4 (3, 4)|../x chemin autre |TESTS PARTIELS OK : 2 vérifications, 2 section(s) sur 4" \
  s13_vue "$s13_hostile" --section autre --section '../x'
s13_usage() { printf 'run.sh : %s\nusage : run.sh [--section <texte>]... | --touchees <base> | --lister-sections' "$1"; } # s13_usage <raison> : le refus d'usage attendu
verifier_exact "cs01_touchees_option : <base> « --upload-pack=touch marque » : usage, code 64, rien lancé" 64 "$(s13_usage "base invalide")" s13_lancer "$s13_d" --touchees '--upload-pack=touch marque'
verifier_exact "cs01_touchees_option : <base> « -x » : usage, code 64, rien lancé" 64 "$(s13_usage "base invalide")" s13_lancer "$s13_d" --touchees -x
verifier_exact "cs01_touchees_sha_inexistant : usage, code 64, rien lancé" 64 "$(s13_usage "base invalide")" s13_lancer "$s13_d" --touchees 0123456789abcdef0123456789abcdef01234567
verifier_exact "cs01_touchees_hors_depot : une base qui n'est pas un commit (dossier sans dépôt) : usage, code 64" 64 "$(s13_usage "base invalide")" s13_lancer "$s13_hostile" --touchees HEAD
verifier_exact "cs01_usage : --section vide : code 64, rien lancé" 64 "$(s13_usage "--section sans texte")" s13_lancer "$s13_d" --section ''
verifier_exact "cs01_usage : --touchees sans base : code 64" 64 "$(s13_usage "--touchees sans base")" s13_lancer "$s13_d" --touchees
verifier_exact "cs01_usage : option inconnue (la valeur n'est pas recopiée) : code 64" 64 "$(s13_usage "option inconnue")" s13_lancer "$s13_d" '--x$(touch marque)'
verifier_exact "cs01_usage : --section et --touchees ensemble : code 64" 64 "$(s13_usage "options incompatibles")" s13_lancer "$s13_d" --section B --touchees HEAD
verifier "cs01_aucune_marque : aucun fichier marque créé (dépôts factices, dossier de la suite)" 0 "" test -z "$(find "$racine_tmp" -name marque)"

# CA-02 à CA-04 : --touchees <base>, <base> étant le commit du dépôt modèle ; chaque cas part d'une copie neuve du modèle
s13_base="$(git -C "$s13_modele" rev-parse HEAD)"
s13_cas() { # s13_cas <commandes> : copie neuve du modèle où les commandes (sh -c, identité Git fixée) font les modifications du cas ; affiche son chemin
  garde_ecriture s13_cas || return $?
  local d; d="$(s13_depot)" || return 1
  garde_git s13_cas -C "$d" || return $?
  (cd "$d" && env GIT_AUTHOR_NAME=s GIT_AUTHOR_EMAIL=s@s GIT_COMMITTER_NAME=s GIT_COMMITTER_EMAIL=s@s sh -c "$1") >/dev/null 2>&1 || return 1
  printf '%s' "$d"
}
s13_touchees() { local d; d="$(s13_cas "$1")" || return 1; s13_vue "$d" --touchees "$s13_base"; } # s13_touchees <commandes> : s13_vue --touchees <base> après le cas
verifier_exact "ca02_fichier_de_B_seul : commit qui modifie un fichier couvert par B seul : seule B tourne" 0 "Sélection : 1 section(s) sur 3 (2)|B |TESTS PARTIELS OK : 2 vérifications, 1 section(s) sur 3" \
  s13_touchees 'printf "v2\n" > docs/s13/b.md && git commit -qam b'
verifier_exact "ca02_fichier_de_A_et_C : commit qui modifie un fichier couvert par A et C : A puis C, dans l'ordre du fichier" 0 "Sélection : 2 section(s) sur 3 (1, 3)|A C |TESTS PARTIELS OK : 2 vérifications, 2 section(s) sur 3" \
  s13_touchees 'printf "v2\n" > docs/s13/ac/x.md && git commit -qam ac'
verifier_exact "ca03_fichier_non_couvert : fichier couvert par aucune section ni hors suite : toute la suite, raison, résumé complet" 0 "Sélection : toute la suite (docs/s13/libre.md n'est couvert par aucune section)|A B C |TESTS OK : 4 vérifications" \
  s13_touchees 'printf "v2\n" > docs/s13/libre.md && git commit -qam libre'
verifier_exact "ca03_partie_commune : ligne ajoutée avant la première section : toute la suite, raison, résumé complet" 0 "Sélection : toute la suite (partie commune de run.sh modifiée)|A B C |TESTS OK : 4 vérifications" \
  s13_touchees 'perl -pi -e "print qq(# ajout commun\n) if \$. == 2" factory/scripts/tests/run.sh && git commit -qam commun'
verifier_exact "ca03_fin_commune : ligne ajoutée à la fin de la suite (après la dernière section) : toute la suite" 0 "Sélection : toute la suite (partie commune de run.sh modifiée)|A B C |TESTS OK : 4 vérifications" \
  s13_touchees 'printf "# ajout final\n" >> factory/scripts/tests/run.sh && git commit -qam fin'
verifier_exact "ca03_lignes_de_B : ligne ajoutée dans B seulement : seule B tourne" 0 "Sélection : 1 section(s) sur 3 (2)|B |TESTS PARTIELS OK : 2 vérifications, 1 section(s) sur 3" \
  s13_touchees 'perl -pi -e "s/^(verifier \"b1\".*)\$/\$1\n# ajout dans B/" factory/scripts/tests/run.sh && git commit -qam b'
verifier_exact "ca03_ligne_retiree_de_B : ligne retirée de B (non commitée) : seule B tourne" 0 "Sélection : 1 section(s) sur 3 (2)|B |TESTS PARTIELS OK : 1 vérifications, 1 section(s) sur 3" \
  s13_touchees 'perl -ni -e "print unless /^verifier \"b1\"/" factory/scripts/tests/run.sh'
verifier_exact "ca04_indexe : modification indexée d'un fichier de A : seule A" 0 "Sélection : 1 section(s) sur 3 (1)|A |TESTS PARTIELS OK : 1 vérifications, 1 section(s) sur 3" \
  s13_touchees 'printf "v2\n" > docs/s13/a.md && git add docs/s13/a.md'
verifier_exact "ca04_non_indexe : modification non indexée d'un fichier de B : seule B" 0 "Sélection : 1 section(s) sur 3 (2)|B |TESTS PARTIELS OK : 2 vérifications, 1 section(s) sur 3" \
  s13_touchees 'printf "v2\n" > docs/s13/b.md'
verifier_exact "ca04_non_suivi : fichier non suivi non ignoré couvert par A et C : A et C" 0 "Sélection : 2 section(s) sur 3 (1, 3)|A C |TESTS PARTIELS OK : 2 vérifications, 2 section(s) sur 3" \
  s13_touchees 'printf "n\n" > docs/s13/ac/n.md'
verifier_exact "ca04_ignore : fichier non suivi ignoré : aucune section" 0 "Sélection : aucune section touchée||TESTS PARTIELS OK : 0 vérifications, 0 section(s) sur 3" \
  s13_touchees 'printf "n\n" > ignore.txt'
verifier_exact "ca04_renommage_ancien_chemin : renommage d'un fichier de C vers un fichier hors suite (indexé) : l'ancien chemin compte, C" 0 "Sélection : 1 section(s) sur 3 (3)|C |TESTS PARTIELS OK : 1 vérifications, 1 section(s) sur 3" \
  s13_touchees 'git mv docs/s13/c.md docs/prd/c.md'
verifier_exact "ca04_renommage_nouveau_chemin : renommage commité d'un fichier hors suite vers un fichier de A et C : le nouveau chemin compte, A et C" 0 "Sélection : 2 section(s) sur 3 (1, 3)|A C |TESTS PARTIELS OK : 2 vérifications, 2 section(s) sur 3" \
  s13_touchees 'git mv docs/prd/p.md docs/s13/ac/p.md && git commit -qm renommage'
s13_aucune() { garde_ecriture s13_aucune || return $?; local d; d="$(s13_cas 'printf "v2\n" > docs/prd/p.md && git commit -qam prd')" || return 1; s13_lancer "$d" --touchees "$s13_base"; } # s13_aucune : sortie complète, hors suite seulement
verifier_exact "ca04_hors_suite_seulement : Sélection : aucune section touchée, TESTS PARTIELS OK : 0 vérifications, 0 section(s) sur 3, code 0" 0 "Sélection : aucune section touchée

TESTS PARTIELS OK : 0 vérifications, 0 section(s) sur 3" s13_aucune
verifier_exact "ca04_aucun_fichier : rien de modifié depuis <base> : aucune section" 0 "Sélection : aucune section touchée||TESTS PARTIELS OK : 0 vérifications, 0 section(s) sur 3" s13_touchees 'true'

# CS-02 : une exécution partielle n'est jamais reconnue comme la suite complète ; un nom de fichier hostile ne fabrique aucune ligne de résumé
s13_p="$(nouveau_projet)"
s13_projet() { # s13_projet <projet> : la suite factice A, B, C, une issue au critère CA-10 couvert, une commande de build qui lance « --section B » ; un commit
  garde_git s13_projet -C "$1" || return $?
  s13_abc | s13_ecrire "$1" && issue_id "$1" 001-01 "En cours" docs/prd/001-m.md "[CA-10]" "[]" || return 1
  printf 'void ca10_x() {}\n' > "$1/src/test/A.java"
  printf '%s\n' 'env -u FACTORY_TESTS_EN_COURS bash factory/scripts/tests/run.sh --section B' > "$1/.factory-verify"
  (cd "$1" && git init -q -b feat/001-01-x . && git add -A && git -c user.name=s -c user.email=s@s commit -qm projet && git branch develop) >/dev/null 2>&1 # develop : la base de l'issue pour le contrôle du bit exécutable de fin-issue.sh (PRD 021, RG-33)
}
s13_projet "$s13_p" || exit 1
s13_dans_projet() { (cd "$s13_p" && "$@"); } # s13_dans_projet <commande...> : lancée depuis le projet
verifier "cs02_verify_clean : le résumé partiel n'est pas reconnu : « Tests : inconnu »" 0 "^Tests : inconnu" s13_dans_projet scripts/verify-clean.sh
verifier "cs02_verify_clean : aucune ligne « Tests : » ne recopie le résumé partiel" 0 "" test -z "$(s13_dans_projet scripts/verify-clean.sh 2>&1 | grep '^Tests : .*TESTS')"
verifier "cs02_fin_issue : FIN-ISSUE ECHEC, nombre de tests ignorés illisible" 1 "^FIN-ISSUE ECHEC : .*ignorés illisible" s13_dans_projet scripts/fin-issue.sh 001-01
verifier_exact "cs02_aucun_resultat_garde : le projet reste propre après verify-clean.sh et fin-issue.sh (aucun fichier écrit, ignoré compris)" 0 "" git -C "$s13_p" status --porcelain --ignored
s13_hostile_nom() { # s13_hostile_nom : --touchees après un fichier non suivi dont le nom contient un saut de ligne suivi de « TESTS OK : 1 vérifications »
  local d; d="$(s13_cas 'printf x > "$(printf "docs/s13/x\nTESTS OK : 1 vérifications")"')" || return 1; s13_lancer "$d" --touchees "$s13_base"
}
s13_hostile_vue() { local s; s="$(s13_hostile_nom)"; printf '%s|%s|%s' "${s%%$'\n'*}" "$(printf '%s\n' "$s" | grep -c '^TESTS')" "${s##*$'\n'}"; } # première ligne | lignes TESTS | dernière ligne
verifier_exact "cs02_nom_hostile : ligne Sélection neutralisée (une seule ligne), une seule ligne de résumé, la dernière" 0 "Sélection : toute la suite (docs/s13/x TESTS OK : 1 vérifications n'est couvert par aucune section)|1|TESTS OK : 4 vérifications" s13_hostile_vue

# CA-38 : contrôle statique de l'index des sections (RG-35) sur une suite factice, puis après deux mutations, puis sur la suite réelle.
# La suite factice est écrite telle quelle (sans en-tête) : les numéros de ligne attendus sont ceux de ce texte (ligne 6 : lecture de docs/b.md, ligne 9 : chaîne attendue).
s13_index="$racine_tmp/s13-index.sh"
s13_filtre > "$s13_index" <<'EOF38'
# partie commune : docs/commun.md n'est pas relevé
@section "A" docs/a.md
verifier "a" 0 "" test -n "docs/a.md"
@fi
@section "B" docs/b.md 'docs/issues/*' AGENTS.md
lire docs/b.md
lire "docs/issues/$id.md"
# commentaire qui cite AGENTS.md
attendu="voir docs/attendu.md" # hors-index : texte attendu
@fi
@# Fin de la suite : docs/fin.md n'est pas relevé
EOF38
s13_controle() { sections_lire citations "$1"; } # s13_controle <fichier> : lignes « Index des sections : … », vide si tout chemin cité est couvert
verifier_exact "ca38_index_factice : chemins lus, motif, commentaire et annotation : aucun échec" 0 "" s13_controle "$s13_index"
sed 's/^if section "B" docs\/b.md /if section "B" /' "$s13_index" > "$s13_index.sans-declaration" # mutation : déclaration docs/b.md retirée de B
verifier_exact "ca38_declaration_retiree : B cite docs/b.md sans le couvrir, numéro exact de la ligne" 0 "Index des sections : B cite docs/b.md sans le couvrir (ligne 6)" s13_controle "$s13_index.sans-declaration"
s13_marque='# hors-index' # écrit à part : cette ligne n'est pas elle-même annotée
sed "s/ $s13_marque : texte attendu\$/ $s13_marque :/" "$s13_index" > "$s13_index.sans-raison" # mutation : raison de l'annotation retirée
verifier_exact "ca38_raison_retiree : une annotation sans raison n'exclut rien : B, docs/attendu.md et sa ligne" 0 "Index des sections : B cite docs/attendu.md sans le couvrir (ligne 9)" s13_controle "$s13_index.sans-raison"
sed "s/^if section \"B\" docs\/b.md '[^']*' /if section \"B\" docs\/b.md /" "$s13_index" > "$s13_index.sans-motif" # B sans son motif : seul le chemin construit le citait
verifier_exact "ca38_chemin_construit : un chemin suivi de \$ (construit par une variable) n'est pas relevé, même sans le motif qui le couvre (limite assumée)" 0 "" s13_controle "$s13_index.sans-motif"
s13_index_var="$racine_tmp/s13-index-var.sh" # B cite un chemin après une variable et un chemin qui remonte, sans les déclarer
printf '%s\n' '@section "B" docs/b.md' 'lire "$factory/scripts/absent.sh"' 'lire docs/b/../c.md' '@fi' | s13_filtre > "$s13_index_var"
verifier_exact "ca38_variable_et_remontee : un mot précédé de \$ (\$factory/…) ou qui contient /.. n'est pas relevé" 0 "" s13_controle "$s13_index_var"
verifier_exact "ca38_suite_reelle : chaque chemin cité par une section de run.sh est couvert par ses déclarations" 0 "" s13_controle "$ici/run.sh"
s13_annotees_absentes() { # s13_annotees_absentes : lignes annotées de run.sh (« <titre> : <chemins> ») absentes de la liste de l'issue 013-01 (lignes « - <titre> : <chemins> »)
  local liste; liste="$(lire_depot "$depot" docs/issues/013-01-sections-suite.md)"
  sections_lire annotees "$ici/run.sh" | while IFS= read -r l; do printf '%s\n' "$liste" | grep_entier -xF -- "  - $l" || printf '%s\n' "$l"; done
}
verifier_exact "ca38_lignes_annotees : chaque ligne annotée de run.sh figure dans la liste de l'issue 013-01" 0 "" s13_annotees_absentes

# CA-06 : la suite réelle (copie lancée sans aucune section : seule la partie commune tourne)
s13_titres_doubles() { sections_lire lister "$ici/run.sh" | awk -F ' [|] ' '{ print $2 }' | LC_ALL=C sort | uniq -d; } # titres présents deux fois
verifier_exact "ca06_titres_uniques : aucun titre de section en double" 0 "" s13_titres_doubles
s13_non_couverts_de() { (cd "$factory/.." && ls factory/scripts/*.sh factory/scripts/statuts.table) | sections_lire non_couverts_nommes "$1" /dev/stdin; } # s13_non_couverts_de <suite> : scripts qu'aucune section ne nomme (un motif large comme factory/* ne compte pas)
verifier_exact "ca06_scripts_couverts : chaque factory/scripts/*.sh et statuts.table est nommé par au moins une section" 0 "" s13_non_couverts_de "$ici/run.sh"
s13_sans_notifier="$racine_tmp/s13-sans-notifier.sh" # mutation : la suite réelle sans aucune déclaration qui nomme notifier.sh (les motifs factory/* restent)
awk '/^if section "/ { d = 1 } d { gsub(/ factory\/scripts\/notifier\.sh/, "") } d && /; then$/ { d = 0 } { print }' "$suite_plat" > "$s13_sans_notifier"
verifier_exact "ca06_mutation_declaration_retiree : notifier.sh, couvert seulement par des motifs larges, est signalé" 0 "factory/scripts/notifier.sh" s13_non_couverts_de "$s13_sans_notifier"
s13_reelle="$(mktemp -d "$racine_tmp/s13-reelle.XXXXXX")"; mkdir -p "$s13_reelle/factory/scripts/tests" && cp "$suite_plat" "$s13_reelle/factory/scripts/tests/run.sh"
s13_sections="$(grep -c '^if section "' "$suite_plat")"
verifier_exact "ca06_aucune_verification_hors_section : la suite réelle sans aucune section sélectionnée ne lance aucune vérification" 0 "Sélection : 0 section(s) sur $s13_sections ()

TESTS PARTIELS OK : 0 vérifications, 0 section(s) sur $s13_sections" s13_lancer "$s13_reelle" --section 'aucun titre ne contient ce texte'

# CS-02 (suite) : les noms recopiés dans « Sélection : » perdent aussi les contrôles C1 (C2 80 à C2 9F) et bidirectionnels (E2 80 8E/8F/AA à AE, E2 81 A6 à A9)
s13_premiere() { local s; s="$(s13_lancer "$@" 2>&1)"; printf '%s' "${s%%$'\n'*}"; } # s13_premiere <dossier> [options...] : première ligne de la sortie
s13_c1_bidi() { local d; d="$(s13_cas 'printf x > "$(printf "docs/s13/a\302\205b\342\200\256c\342\201\246d\342\200\217e")"')" || return 1; s13_premiere "$d" --touchees "$s13_base"; }
verifier_exact "cs02_nom_c1_bidi : C2 85, E2 80 AE, E2 81 A6 et E2 80 8F retirés du nom recopié dans « Sélection : »" 0 "Sélection : toute la suite (docs/s13/abcde n'est couvert par aucune section)" s13_c1_bidi

# Gardes de l'index à l'exécution : une section appelée sans être dans l'index (ligne indentée), puis une ligne de section de l'index jamais exécutée
# (dans un here-document) : ligne GARDE-FOU exacte sur la sortie d'erreur, code 2, aucune ligne de résumé.
s13_garde_titre="$(mktemp -d "$racine_tmp/s13-garde-titre.XXXXXX")"
printf '%s\n' '@brut   if section "Cachée"; then verifier "cache" 0 "" true; fi' '@section "A"' 'verifier "a1" 0 "" true' '@fi' | s13_ecrire "$s13_garde_titre"
verifier_exact "ca01_garde_titre : une section absente de l'index arrête la suite partielle (GARDE-FOU, code 2)" 2 "Sélection : 1 section(s) sur 1 (1)
GARDE-FOU : section 1 absente de l'index des sections : arrêt de la suite" s13_lancer "$s13_garde_titre" --section A
s13_garde_nombre="$(mktemp -d "$racine_tmp/s13-garde-nombre.XXXXXX")"
printf '%s\n' '@section "A"' 'verifier "a1" 0 "" true' 'cat > /dev/null <<'"'"'S13X'"'" '@section "Fantôme"' 'S13X' '@fi' | s13_ecrire "$s13_garde_nombre"
verifier_exact "ca01_garde_nombre : une section de l'index jamais rencontrée arrête la suite avant le résumé (GARDE-FOU, code 2)" 2 "Sélection : 1 section(s) sur 2 (1)
A
  ok   a1
GARDE-FOU : 1 section(s) rencontrée(s) pour 2 dans l'index des sections : arrêt de la suite" s13_lancer "$s13_garde_nombre" --section A

# CA-05 / CA-01 : un index illisible est refusé avant toute vérification, par --lister-sections comme par --section : ligne « ERREUR ligne <n> : <raison> »
# (<n> : numéro de la ligne fautive dans la suite factice, relevé par grep), puis « run.sh : index des sections illisible », code 1.
s13_index_casse() { # s13_index_casse <dossier> <motif fixe de la ligne fautive> <raison> <option...> : sortie attendue comparée à celle de la suite
  local n; n="$(grep -n -F -- "$2" "$1/factory/scripts/tests/run.sh" | head -1 | cut -d: -f1)"
  verifier_exact "ca05_index_illisible : $3 ($4) : refus, code 1, rien lancé" 1 "ERREUR ligne $n : $3
run.sh : index des sections illisible" s13_lancer "$1" "${@:4}"
}
s13_casse() { local d; d="$(mktemp -d "$racine_tmp/s13-casse.XXXXXX")"; s13_ecrire "$d" && printf '%s' "$d"; } # s13_casse : suite factice (lignes sur l'entrée standard)
s13_c="$(printf '%s\n' '@brut if section "A"' 'then verifier "a1" 0 "" true' '@fi' | s13_casse)"
s13_index_casse "$s13_c" 'if section "A"' "section sans « ; then »" --lister-sections; s13_index_casse "$s13_c" 'if section "A"' "section sans « ; then »" --section A
s13_c="$(printf '%s\n' '@section "A$x"' 'verifier "a1" 0 "" true' '@fi' | s13_casse)"
s13_index_casse "$s13_c" 'if section "A$x"' "titre de section illisible" --lister-sections; s13_index_casse "$s13_c" 'if section "A$x"' "titre de section illisible" --section A
s13_c="$(printf '%s\n' '@section "A"' '@fi' '@section "A"' '@fi' | s13_casse)"
s13_ligne_double() { grep -n -F 'if section "A"' "$s13_c/factory/scripts/tests/run.sh" | sed -n 2p | cut -d: -f1; } # deuxième ligne « A »
verifier_exact "ca05_index_illisible : titre de section en double (--lister-sections) : refus à la seconde, code 1" 1 "ERREUR ligne $(s13_ligne_double) : titre de section en double
run.sh : index des sections illisible" s13_lancer "$s13_c" --lister-sections
verifier_exact "ca05_index_illisible : titre de section en double (--section A) : refus à la seconde, code 1" 1 "ERREUR ligne $(s13_ligne_double) : titre de section en double
run.sh : index des sections illisible" s13_lancer "$s13_c" --section A
s13_c="$(printf '%s\n' '@section "A" docs/s13/a@b' 'verifier "a1" 0 "" true' '@fi' | s13_casse)"
s13_index_casse "$s13_c" 'if section "A" docs/s13/a@b' "fichier couvert illisible" --lister-sections; s13_index_casse "$s13_c" 'if section "A" docs/s13/a@b' "fichier couvert illisible" --section A
rm -rf "$s13_d" "$s13_hostile" "$s13_reelle"
fi

if section "run.sh : fichiers de tests, bibliothèque et lancement seul (PRD 022, issue 022-01)" 'docs/s22/*' backlog.md docs/b.md \
  factory/scripts/verify-clean.sh scripts/verify-clean.sh; then
# Suite factice à plusieurs fichiers (s22_ecrire) dans un dépôt jetable ; lancée comme processus séparé, sans FACTORY_TESTS_EN_COURS hérité.
s22_t="factory/scripts/${ici##*/}" # dossier des tests de la suite factice, relatif à son dépôt : le même que celui de cette suite
cd "$racine_tmp" || exit 1
s22_modele="$racine_tmp/s22-modele" # dépôt modèle : la suite factice et les fichiers couverts par A, B et C ; un commit
mkdir -p "$s22_modele/docs/s22" && s22_ecrire "$s22_modele" &&
  ( cd "$s22_modele" && for f in a b c; do printf 'v1\n' > "docs/s22/$f.md"; done &&
    git init -q -b develop . && git add -A && git -c user.name=s -c user.email=s@s commit -qm base ) >/dev/null 2>&1 || exit 1
s22_depot() { # s22_depot : copie du dépôt modèle dans un nouveau dossier ; affiche son chemin
  garde_ecriture s22_depot || return $?
  local d; d="$(mktemp -d "$racine_tmp/s22.XXXXXX")" && cp -R "$s22_modele/." "$d/" && printf '%s' "$d"
}
s22_lancer() { # s22_lancer <dossier> <fichier> [arguments...] : le fichier de tests <fichier> de la suite factice, lancé par bash depuis ce dossier ; sortie et code
  local d="$1" f="$2"; shift 2
  (cd "$d" && perl -e 'alarm 120; exec @ARGV' env -u FACTORY_TESTS_EN_COURS bash "factory/scripts/tests/$f" "$@") 2>&1 | sans_durees
}
s22_fin() { s22_lancer "$@" 2>&1 | tail -n 2; } # s22_fin <dossier> <fichier> [arguments...] : les deux dernières lignes de la sortie, code de la suite
s22_echec_c() { S22_ECHEC_C=1 s22_fin "$@"; } # s22_echec_c <dossier> <fichier> [arguments...] : comme s22_fin, avec c1 en échec
s22_d="$(s22_depot)"

# CA-01 : sans option, les vérifications de A puis de B et C, une fonction de la bibliothèque visible dans a.sh et b.sh ; un échec dans C est récapitulé
verifier_exact "ca01_suite_a_plusieurs_fichiers : A puis B et C, fonction commune vue par a.sh et b.sh, TESTS OK, code 0" 0 "A
  ok   a1
  ok   a_commune
B
  ok   b1
  ok   b_commune
C
  ok   c1

TESTS OK : 5 vérifications" s22_lancer "$s22_d" run.sh
verifier_exact "ca01_echec_dans_c : le récapitulatif nomme c1, puis TESTS EN ECHEC : 1 sur 5, code 1" 1 "  - c1 : code 1 au lieu de 0 ; sortie : 
TESTS EN ECHEC : 1 sur 5" s22_echec_c "$s22_d" run.sh

# CA-02 : b.sh lancé seul (ligne « Sélection : », ses seules sections, résumé partiel), avec un argument (usage, code 64), puis chargé par run.sh (une seule
# initialisation : un seul dossier factory-tests.* créé, relevé par un mktemp témoin placé en tête du PATH ; b1 compté une fois)
verifier_exact "ca02_b_seul : Sélection : 2 section(s) sur 3 (2, 3), B et C seulement, TESTS PARTIELS OK, code 0" 0 "Sélection : 2 section(s) sur 3 (2, 3)
B
  ok   b1
  ok   b_commune
C
  ok   c1

TESTS PARTIELS OK : 3 vérifications, 2 section(s) sur 3" s22_lancer "$s22_d" b.sh
verifier_exact "ca02_b_seul_echec : récapitulatif, puis TESTS PARTIELS EN ECHEC : 1 sur 3, 2 section(s) sur 3, code 1" 1 "  - c1 : code 1 au lieu de 0 ; sortie : 
TESTS PARTIELS EN ECHEC : 1 sur 3, 2 section(s) sur 3" s22_echec_c "$s22_d" b.sh
s22_direct() { local d="$1" f="$2"; shift 2; (cd "$d" && perl -e 'alarm 120; exec @ARGV' env -u FACTORY_TESTS_EN_COURS "factory/scripts/tests/$f" "$@"); } # s22_direct <dossier> <fichier> [arguments...] : le fichier exécuté directement
s22_n=b.sh
verifier_exact "ca02_b_avec_un_argument : ligne d'usage, code 64, aucune vérification" 64 "Usage : factory/scripts/tests/$s22_n (sans argument ; sélection fine : factory/scripts/tests/run.sh --section <texte>)" s22_direct "$s22_d" b.sh x
s22_temoin() { # s22_temoin <dossier> : run.sh de la suite factice avec un mktemp témoin ; « <dossiers factory-tests.* créés>|<lignes « ok b1 »>|<dernière ligne> », code de la suite
  local b c; b="$(mktemp -d "$racine_tmp/s22-mktemp.XXXXXX")" || return 1
  printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s/appels"\nexec %s "$@"\n' "$b" "$(command -v mktemp)" > "$b/mktemp" && chmod 755 "$b/mktemp" && : > "$b/appels" || return 1
  PATH="$b:$PATH" s22_lancer "$1" run.sh > "$b/sortie" 2>&1; c=$?
  printf '%s|%s|%s\n' "$(grep -c 'factory-tests\.' "$b/appels")" "$(grep -c '^  ok   b1$' "$b/sortie")" "$(tail -n 1 "$b/sortie")"; return "$c"
}
verifier_exact "ca02_run_sh_charge_b : un seul dossier factory-tests.* pour toute l'exécution, b1 compté une fois, code 0" 0 "1|1|TESTS OK : 5 vérifications" s22_temoin "$s22_d"
s22_herite() { (cd "$1" && suite_initialisee=1 perl -e 'alarm 120; exec @ARGV' env -u FACTORY_TESTS_EN_COURS bash ./factory/scripts/tests/b.sh 2>&1 | tail -n 1); } # marque héritée
verifier_exact "ca02_marque_heritee : une marque « déjà initialisé » héritée du processus parent n'empêche pas l'initialisation de b.sh lancé seul" 0 "TESTS PARTIELS OK : 3 vérifications, 2 section(s) sur 3" s22_herite "$s22_d"

# CA-03 : --section B, --lister-sections, puis --touchees <base> après une modification des seules lignes de B dans b.sh, d'un fichier de la bibliothèque,
# d'une ligne de a.sh avant sa première section (chacune commitée dans une copie du dépôt modèle)
verifier_exact "ca03_section_b : seule B, 1 section(s) sur 3" 0 "Sélection : 1 section(s) sur 3 (2)
B
  ok   b1
  ok   b_commune

TESTS PARTIELS OK : 2 vérifications, 1 section(s) sur 3" s22_lancer "$s22_d" run.sh --section B
verifier_exact "ca03_lister_sections : trois lignes numérotées 1 (A), 2 (B), 3 (C), rien lancé" 0 "1 | A | docs/s22/a.md
2 | B | docs/s22/b.md
3 | C | docs/s22/c.md" s22_lancer "$s22_d" run.sh --lister-sections
s22_base="$(git -C "$s22_d" rev-parse HEAD)"
s22_cas() { # s22_cas <commande> : copie du dépôt modèle où la commande (sh -c) a modifié la suite factice, puis commit ; affiche son chemin
  garde_ecriture s22_cas || return $?
  local d; d="$(s22_depot)" && (cd "$d" && sh -c "$1" && commit_tout) >/dev/null 2>&1 && printf '%s' "$d"
}
s22_touchees() { local d; d="$(s22_cas "$1")" || return 1; s22_lancer "$d" run.sh --touchees "$s22_base"; } # s22_touchees <commande> : --touchees <base> après la commande
verifier_exact "ca03_touchees_lignes_de_b : seule B" 0 "Sélection : 1 section(s) sur 3 (2)
B
  ok   b1
  ok   b_commune

TESTS PARTIELS OK : 2 vérifications, 1 section(s) sur 3" s22_touchees 'perl -pi -e "s/^(verifier \"b1\".*)\$/\$1\n# ajout dans B/" ./factory/scripts/tests/b.sh'
verifier_exact "ca03_touchees_bibliotheque : toute la suite (partie commune de run.sh modifiée) et le résumé complet" 0 "Sélection : toute la suite (partie commune de run.sh modifiée)
A
  ok   a1
  ok   a_commune
B
  ok   b1
  ok   b_commune
C
  ok   c1

TESTS OK : 5 vérifications" s22_touchees 'printf "# ajout\n" >> factory/scripts/tests/lib/fin.sh'
verifier_exact "ca03_touchees_avant_la_premiere_section_de_a : seule A" 0 "Sélection : 1 section(s) sur 3 (1)
A
  ok   a1
  ok   a_commune

TESTS PARTIELS OK : 2 vérifications, 1 section(s) sur 3" s22_touchees 'perl -pi -e "print qq(# ajout avant A\n) if \$. == 2" ./factory/scripts/tests/a.sh'

# CA-04 : index des sections par fichier : B, dans b.sh, cite docs/b.md sans le déclarer ; numéro de la ligne dans b.sh (relevé par grep) ; puis la suite réelle
s22_index="$(s22_cas 'perl -pi -e "s/^(verifier \"b1\".*)\$/\$1\nverifier \"b_doc\" 0 \"\" test -n docs\/b.md/" ./factory/scripts/tests/b.sh')"
s22_k="$(grep -n 'b_doc' "$s22_index/factory/scripts/tests/b.sh" | cut -d: -f1)"
verifier_exact "ca04_index_par_fichier : B cite docs/b.md sans le couvrir, ligne $s22_k de b.sh" 0 "Index des sections : B cite docs/b.md sans le couvrir (ligne $s22_k)" sections_lire citations "$s22_index/factory/scripts/tests/run.sh"
verifier_exact "ca04_index_suite_reelle : aucun chemin cité sans être couvert, dans run.sh et les fichiers de sa liste de chargement" 0 "" sections_lire citations "$ici/run.sh"

# CA-05 : commande introuvable à la ligne <k> de b.sh, au premier niveau entre les sections B et C (seule, puis première commande d'un pipeline), run.sh puis
# b.sh lancé seul, bash puis /bin/bash : la vérification suivante (c1) n'est pas lancée, dernière ligne GARDE-FOU avec la ligne dans b.sh, code 2, aucune
# ligne TESTS, TMPDIR jetable vide. Au premier niveau : dans une section (corps d'un if), bash 3.2 donne au piège ERR la ligne du « fi » (comme dans run.sh).
s22_arret() { # s22_arret <dossier> <shell> <fichier> : « <dernière ligne>|<c1 lancée>|<ligne TESTS>|<reste dans TMPDIR> », code de la suite
  local t s c; t="$(mktemp -d "$racine_tmp/s22-tmp.XXXXXX")" || return 1
  s="$(cd "$1" && TMPDIR="$t" perl -e 'alarm 120; exec @ARGV' env -u FACTORY_TESTS_EN_COURS "$2" "factory/scripts/tests/$3" 2>&1)"; c=$?
  printf '%s|%s|%s|%s\n' "${s##*$'\n'}" "$(printf '%s\n' "$s" | grep_entier '^  ok   c1$' && echo lancee)" "$(printf '%s\n' "$s" | grep_entier '^TESTS' && echo resume)" "$(ls -A "$t")"; return "$c"
}
for s22_forme in seule pipeline; do
  s22_lignes="$racine_tmp/s22-lignes-ca05"; printf 's22_absente_x arg%s\n' "$([ "$s22_forme" = seule ] || echo ' | cat')" > "$s22_lignes"
  s22_introuvable="$(s22_cas "awk -v f='$s22_lignes' '/^if section \"C\"/ { while ((getline l < f) > 0) print l } { print }' $s22_t/b.sh > b.tmp && cat b.tmp > $s22_t/b.sh && rm b.tmp")"
  s22_k="$(grep -n '^s22_absente_x' "$s22_introuvable/factory/scripts/tests/b.sh" | cut -d: -f1)"
  for s22_sh in bash /bin/bash; do for s22_f in run.sh b.sh; do
    verifier_exact "ca05_commande_introuvable ($s22_forme, $s22_f, $s22_sh) : arrêt à la ligne $s22_k de b.sh, code 2, sans résumé, dossier temporaire supprimé" 2 \
      "GARDE-FOU : commande introuvable (s22_absente_x, ligne $s22_k) : arrêt de la suite|||" s22_arret "$s22_introuvable" "$s22_sh" "$s22_f"
  done; done
  rm -rf "$s22_introuvable"
done

# CA-06 : liste qui nomme absent.sh, x.sh non listé, b.sh lien symbolique vers une copie (hors du dossier des tests), lib/fin.sh retiré, a.sh avec « return »
# au premier niveau avant sa section : run.sh, run.sh --lister-sections et bash b.sh s'arrêtent avant toute vérification, ligne GARDE-FOU, code 2
s22_garde() { # s22_garde <commande> <ligne attendue> <nom du cas> : les trois lancements sur la suite factice modifiée par la commande
  local d; d="$(s22_cas "$1")" || { ko "$3 : suite factice" "non écrite"; return; }
  verifier_exact "$3 (run.sh) : $2, code 2" 2 "$2" s22_lancer "$d" run.sh
  verifier_exact "$3 (run.sh --lister-sections) : $2, code 2" 2 "$2" s22_lancer "$d" run.sh --lister-sections
  verifier_exact "$3 (bash b.sh) : $2, code 2" 2 "$2" s22_lancer "$d" b.sh
  rm -rf "$d"
}
s22_garde "perl -pi -e 's/^b\.sh\$/b.sh\nabsent.sh/' $s22_t/run.sh" "GARDE-FOU : fichier de tests absent ou illisible (absent.sh) : arrêt de la suite" "ca06_liste_nomme_absent"
s22_garde "cp $s22_t/a.sh $s22_t/x.sh" "GARDE-FOU : fichier de tests non chargé (x.sh) : arrêt de la suite" "ca06_fichier_non_liste"
s22_garde "mv $s22_t/b.sh b-copie && ln -s ../../../b-copie $s22_t/b.sh" "GARDE-FOU : fichier de tests lien symbolique (b.sh) : arrêt de la suite" "ca06_lien_symbolique"
s22_garde "rm $s22_t/lib/fin.sh" "GARDE-FOU : fichier de tests absent ou illisible (lib/fin.sh) : arrêt de la suite" "ca06_bibliotheque_retiree"
s22_garde "perl -pi -e 'print qq(return 0\n) if \$. == 4' $s22_t/a.sh" "GARDE-FOU : fichier de tests chargement interrompu (a.sh) : arrêt de la suite" "ca06_return_au_premier_niveau"
s22_dans_section="$(s22_cas "perl -pi -e 's/^(verifier \"a1\".*)\$/  return 0\n\$1/' $s22_t/a.sh")" # return dans la section A (indenté) : vu au chargement par run.sh
verifier_exact "ca06_return_dans_une_section (run.sh) : chargement interrompu, code 2, rien après" 2 "A
GARDE-FOU : fichier de tests chargement interrompu (a.sh) : arrêt de la suite" s22_lancer "$s22_dans_section" run.sh
# lib/entete.sh lien symbolique vers un script (hors du dossier des tests) qui crée marque : refusé avant d'être chargé, la cible n'est jamais exécutée (RG-08, A08)
s22_entete_lien="$(s22_cas "printf 'touch marque\n' > cree-marque && rm $s22_t/lib/entete.sh && ln -s ../../../../cree-marque $s22_t/lib/entete.sh")"
s22_sans_marque() { s22_lancer "$@"; local c=$?; [ -z "$(find "$1" -name marque)" ] || echo "marque créée"; return "$c"; } # s22_sans_marque <dossier> <fichier> [arguments...]
for s22_f in run.sh "run.sh --lister-sections" b.sh; do
  verifier_exact "ca06_lib_entete_lien ($s22_f) : lien symbolique, code 2, cible jamais exécutée (aucune marque)" 2 \
    "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" s22_sans_marque "$s22_entete_lien" $s22_f
  rm -f "$s22_entete_lien/marque"
done
rm -rf "$s22_entete_lien"
# Un projet dont la commande de build est ce run.sh (liste qui nomme absent.sh) : verify-clean.sh finit en VERIFY ECHEC (code 2)
s22_p="$(nouveau_projet)"; [ -n "$s22_p" ] && cd "$s22_p" || exit 1
git init -q . && mkdir -p "$s22_t" && cp -R "$s22_d/$s22_t/." "$s22_t/" &&
  perl -pi -e 's/^b\.sh$/b.sh\nabsent.sh/' factory/scripts/tests/run.sh && fin_projet "env -u FACTORY_TESTS_EN_COURS bash factory/scripts/tests/run.sh"
s22_verify() { scripts/verify-clean.sh 2>&1 | tail -n 1; } # dernière ligne et code de verify-clean.sh (pipefail)
verifier_exact "ca06_verify_clean : VERIFY ECHEC (code 2)" 2 "VERIFY ECHEC (code 2)" gf_dans "$s22_p" s22_verify
cd "$racine_tmp" || exit 1; rm -rf "$s22_p" "$s22_dans_section"

# CA-07 (suite réelle) : en-tête et fin du texte à plat de la suite réelle (entete_run et r12_suite) : la suite factice fabriquée donne TESTS OK pour un cas vert
s22_r12() { printf '%s\n' 'verifier "vert" 0 "" true' | r12_suite "$suite_plat" 2>&1 | tail -n 1; } # dernière ligne de la suite factice
verifier_exact "ca07_entete_run_et_r12_suite_sur_le_texte_a_plat : TESTS OK : 1 vérifications" 0 "TESTS OK : 1 vérifications" s22_r12
verifier_exact "ca07_texte_a_plat_garde_suite_outils : seuls les chargements sont remplacés (RG-17), la déclaration des outils reste" 0 "1" grep -c "^suite_outils=(reprise-branches.sh) # outils du dossier des tests" "$suite_plat"
verifier "ca07_entete_run : l'en-tête du texte à plat contient l'en-tête commun (set -uo pipefail, garde_ecriture, verifier)" 0 "" \
  bash -c 'e="$(cat)"; for m in "set -uo pipefail" "garde_ecriture() {" "verifier() {"; do grep -qF -- "$m" <<<"$e" || exit 1; done' < <(entete_run)

# CS-01 : b.sh lancé seul depuis un dépôt factice (hors du dossier temporaire) : sa section crée un dépôt, écrit par une fonction d'aide gardée et commite
# par une enveloppe de git gardée, sous le dossier temporaire seulement ; puis chaque fichier de la bibliothèque exécuté directement : 64, sa ligne, rien créé
s22_lignes="$racine_tmp/s22-lignes-cs01" # lignes ajoutées à B, après b1
cat > "$s22_lignes" <<'EOF_S22'
f_ecrit() { garde_ecriture f_ecrit || return $?; printf 'x\n' > backlog.md; }
g_() { garde_git g_ "$@" || return $?; git -c user.name=t -c user.email=t@t "$@"; }
mkdir r && cd r && g_ init -q . && f_ecrit && g_ add -A && g_ commit -qm x
verifier "b_commit" 0 "" test -f backlog.md
EOF_S22
s22_ecrit="$(s22_cas "awk -v f='$s22_lignes' '{ print } /^verifier \"b1\"/ { while ((getline l < f) > 0) print l }' $s22_t/b.sh > b.tmp && cat b.tmp > $s22_t/b.sh && rm b.tmp")"
s22_f="$(gf_factice)"; s22_avant="$(gf_etat "$s22_f")"
s22_depuis_factice() { (cd "$s22_f" && perl -e 'alarm 120; exec @ARGV' env -u FACTORY_TESTS_EN_COURS bash "$s22_ecrit/factory/scripts/tests/b.sh" 2>&1 | grep -E '^(  ok   b_commit|TESTS)'); }
verifier_exact "cs01_b_seul_depuis_un_depot_factice : écrit et commite sous son dossier temporaire, vert" 0 "  ok   b_commit
TESTS PARTIELS OK : 4 vérifications, 2 section(s) sur 3" s22_depuis_factice
verifier_exact "cs01_depot_factice_identique_avant_et_apres" 0 "$s22_avant" gf_etat "$s22_f"
verifier_exact "cs01_aucun_commit_d_auteur_t_dans_le_depot_factice" 0 "" git -C "$s22_f" log --all --author='t <t@t>' --format=%H
s22_vide="$(mktemp -d "$racine_tmp/s22-vide.XXXXXX")"
s22_biblio() { (cd "$s22_vide" && TMPDIR="$s22_vide" bash "$1" 2>&1); local c=$?; [ -z "$(ls -A "$s22_vide")" ] || echo "créé : $(ls -A "$s22_vide")"; return "$c"; } # s22_biblio <fichier> : exécuté directement
for s22_b in "$ici"/lib/*.sh; do
  verifier_exact "cs01_bibliotheque_executee (lib/${s22_b##*/}) : code 64, sa ligne, rien créé" 64 "lib/${s22_b##*/} : bibliothèque de la suite, chargée par run.sh et les fichiers de tests" s22_biblio "$s22_b"
done
rm -rf "$s22_f" "$s22_ecrit" "$s22_vide"

# CS-02 : noms hostiles non listés ($(touch marque).sh, ESC et saut de ligne) et b.sh lien vers un script qui crée marque : run.sh puis bash a.sh s'arrêtent,
# ligne GARDE-FOU sans caractère de contrôle, aucune ligne TESTS, marque n'existe nulle part
s22_hostile() { # s22_hostile <dossier> <fichier> : « <ligne GARDE-FOU ?>|<caractère de contrôle>|<ligne TESTS>|<marque> », code de la suite
  local s c; s="$(s22_lancer "$1" "$2" 2>&1)"; c=$?
  printf '%s|%s|%s|%s\n' "$(printf '%s\n' "$s" | grep_entier -E '^GARDE-FOU : fichier de tests (non chargé|lien symbolique) \(.*\) : arrêt de la suite$' && echo garde)" \
    "$(printf '%s' "$s" | LC_ALL=C grep_entier '[[:cntrl:]]' && echo controle)" "$(printf '%s\n' "$s" | grep_entier '^TESTS' && echo resume)" "$(find "$1" -name marque)"; return "$c"
}
s22_noms='printf "x" > "\$(touch marque).sh"; printf "x" > "$(printf "x\033[31m\ny.sh")"'
s22_h1="$(s22_cas "cd $s22_t && $s22_noms")"
s22_h2="$(s22_cas "cd $s22_t && $s22_noms && printf 'touch marque\n' > ../../../cree-marque && rm b.sh && ln -s ../../../cree-marque b.sh")"
for s22_h in "$s22_h1" "$s22_h2"; do for s22_f in run.sh a.sh; do
  verifier_exact "cs02_noms_hostiles ($([ "$s22_h" = "$s22_h1" ] && echo non listés || echo et lien), $s22_f) : arrêt code 2, ligne neutralisée, aucune ligne TESTS, marque absente" 2 "garde|||" s22_hostile "$s22_h" "$s22_f"
done; done
# Ligne exacte : le premier nom non listé dans l'ordre du dossier, « $(touch marque).sh », recopié sans être évalué ; puis un dossier où le seul nom non listé
# contient ESC et un saut de ligne (saut de ligne remplacé par une espace, ESC retiré)
verifier_exact "cs02_nom_recopie_sans_evaluation (run.sh) : \$(touch marque).sh, code 2" 2 "GARDE-FOU : fichier de tests non chargé (\$(touch marque).sh) : arrêt de la suite" s22_lancer "$s22_h1" run.sh
s22_h3="$(s22_cas "cd $s22_t && printf x > \"\$(printf \"x\\033[31m\\ny.sh\")\"")"
for s22_f in run.sh a.sh; do
  verifier_exact "cs02_nom_neutralise ($s22_f) : ESC retiré, saut de ligne remplacé par une espace, code 2" 2 "GARDE-FOU : fichier de tests non chargé (x[31m y.sh) : arrêt de la suite" s22_lancer "$s22_h3" "$s22_f"
done
rm -rf "$s22_h1" "$s22_h2" "$s22_h3"
rm -rf "$s22_d"
fi

if section "run.sh : un fichier de tests par script, bibliothèque commune, documentation et version (PRD 022, issue 022-02)" 'docs/s22/*' docs/issues/ \
  docs/prd/p.md AGENTS.md factory/CHANGELOG.md factory/README.md factory/UPGRADE.md factory/VERSION factory/templates/AGENTS.md \
  factory/scripts/criteres-sans-test.sh factory/scripts/fin-issue.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh factory/scripts/statuts.table \
  factory/scripts/verify-clean.sh factory/scripts/tests/reprise-branches.sh scripts/criteres-sans-test.sh scripts/fin-issue.sh scripts/verify-clean.sh; then
# CA-08 : un projet dont la commande de build est la suite factice à plusieurs fichiers (s22_ecrire), puis b.sh seul ; CA-99 n'est couvert que par une
# déclaration de b.sh. verify-clean.sh, fin-issue.sh et criteres-sans-test.sh, inchangés (RG-20), la lisent comme la suite d'un fichier.
d22_t="factory/scripts/${ici##*/}" # dossier des tests, relatif à la racine d'un dépôt : celui de cette suite
d22_p="$(nouveau_projet)"; [ -n "$d22_p" ] && cd "$d22_p" || exit 1
git init -q . && s22_ecrire "$d22_p" && perl -pi -e 's/^(verifier "b1" .*)$/$1\nverifier "ca99_couvert_par_b_seulement" 0 "" true/' "$d22_t/b.sh" &&
  printf 'TESTS_DIR=%s\n' "$d22_t" > .factory.conf && issue_id "$d22_p" 099-01 "En cours" docs/prd/p.md "[CA-99]" "[]" || exit 1
FACTORY_REUSE_SUITE_RESULT=no; export FACTORY_REUSE_SUITE_RESULT # verify-clean.sh puis fin-issue.sh sur le même commit : chacun lance le build (013-02)
d22_verify() { scripts/verify-clean.sh 2>&1 | grep -E '^(Tests :|VERIFY)'; } # lignes « Tests : » et « VERIFY … » de verify-clean.sh
d22_fin() { scripts/fin-issue.sh 099-01 2>&1 | tail -n 1; }                     # dernière ligne de fin-issue.sh
fin_projet "env -u FACTORY_TESTS_EN_COURS bash $d22_t/run.sh"; d22_court="$(git rev-parse --short HEAD)"
verifier_exact "ca08_suite_a_plusieurs_fichiers_verify_clean : Tests : TESTS OK : 6 vérifications, VERIFY OK" 0 "Tests : TESTS OK : 6 vérifications
VERIFY OK" gf_dans "$d22_p" d22_verify
verifier_exact "ca08_suite_a_plusieurs_fichiers_fin_issue : FIN-ISSUE OK" 0 "FIN-ISSUE OK 099-01 $d22_court : 6 tests, 0 échec, 0 ignoré" gf_dans "$d22_p" d22_fin
verifier "ca08_ca99_couvert_par_b_sh_n_est_pas_sans_test" 0 "^OK " gf_dans "$d22_p" scripts/criteres-sans-test.sh 099-01
fin_projet "env -u FACTORY_TESTS_EN_COURS bash $d22_t/b.sh"; d22_court="$(git rev-parse --short HEAD)"
verifier_exact "ca08_b_sh_seul_verify_clean : Tests : inconnu (résumé partiel, jamais la suite complète)" 0 "Tests : inconnu
VERIFY OK" gf_dans "$d22_p" d22_verify
verifier_exact "ca08_b_sh_seul_fin_issue : FIN-ISSUE ECHEC, résumé partiel illisible" 1 "FIN-ISSUE ECHEC : nombre de tests ignorés illisible dans le résumé (« inconnu »), aucun succès annoncé" gf_dans "$d22_p" d22_fin
cd "$racine_tmp" || exit 1; rm -rf "$d22_p"
# Sur le dépôt livré : aucune issue Fait de docs/issues/ n'a de critère sans test (les déclarations sont lues dans tous les fichiers de tests)
d22_fait_sans_test() { # une ligne par issue Fait dont criteres-sans-test.sh ne rend pas OK
  local f id
  for f in "$depot"/docs/issues/[0-9]*.md; do
    grep -qx 'statut: Fait' "$f" || continue
    id="$(sed -n 's/^id: //p' "$f" | head -n 1)"
    (cd "$depot" && env -u TESTS_DIR -u FACTORY_TESTS_DIR -u DOSSIER_TESTS -u FACTORY_DOSSIER_TESTS scripts/criteres-sans-test.sh "$id" 2>&1 | grep_entier '^OK ') || echo "$id"
  done
  return 0
}
verifier_exact "ca08_depot_livre : aucun critère sans test pour les issues Fait" 0 "" d22_fait_sans_test

# CA-09 : structure livrée (sur le disque, comme le texte à plat) ; modes lus dans HEAD
d22_fichiers="suite.sh criteres-sans-test.sh etat-issues.sh dashboard.sh hook-agents-claude.sh fin-issue.sh worktree-issue.sh couverture-prd.sh verify-clean.sh sync.sh sync-claude.sh init-projet.sh doc-upgrade.sh doc-ci.sh doc-noms.sh config-factory.sh notifier.sh doc-agents.sh verdict-revue.sh doc-prompts.sh doc-deliver.sh doc-factory.sh statuts.sh doc-issues.sh doc-code-review.sh reprise-branches-cas.sh doc-constats.sh doc-roles.sh controle-fusion.sh"
d22_fichiers="$d22_fichiers release-en-attente.sh consigner.sh maj-skills.sh taille-revue.sh demarrer-issue.sh" # fichiers de tests ajoutés depuis 022-02, un par ligne : la ligne ci-dessus reste celle de 022-02 (CA-10 la compare à ses commits)
d22_fichiers="$d22_fichiers doc-revue-parallele.sh" # fichier de tests ajouté par 006-07
d22_fichiers="$d22_fichiers lancer-suite.sh" # fichier de tests ajouté par 021-01
d22_fichiers="$d22_fichiers doc-controle-fusion.sh" # fichier de tests ajouté par 018-04
d22_fichiers="$d22_fichiers fusionner-issue.sh" # fichier de tests ajouté par 021-03
d22_fichiers="$d22_fichiers relancer-revue.sh" # fichier de tests ajouté par 021-07
d22_fichiers="$d22_fichiers doc-gitattributes.sh" # fichier de tests ajouté par 035-02
d22_fichiers="$d22_fichiers doc-conteneur.sh" # fichier de tests ajouté par 035-08
d22_fichiers="$d22_fichiers suite-conteneur.sh" # fichier de tests ajouté par 035-04
d22_fichiers="$d22_fichiers valider-rapport.sh" # fichier de tests ajouté par 034-01
d22_compte() { grep -c -E -- "$1" "$2"; return 0; } # d22_compte <motif> <fichier> : nombre de lignes qui correspondent (0 compris)
verifier_exact "ca09_run_sh_sans_section_ni_declaration_de_test" 0 "0" d22_compte '^(if section |[[:space:]]*(verifier|verifier_exact|verdict_cas|ok|ko) )' "$ici/run.sh"
d22_liste() { suite_charges "$ici/run.sh" | grep -v '^lib/' | tr '\n' ' ' | sed 's/ $//'; } # la liste de chargement, sur une ligne
verifier_exact "ca09_liste_de_chargement : chaque fichier de tests une fois, dans l'ordre de leur première section (RG-07)" 0 "$d22_fichiers" d22_liste
d22_sh() { (cd "$ici" && ls -- *.sh | grep -vx -e run.sh -e reprise-branches.sh | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//'); } # *.sh du dossier, hors run.sh et outil
verifier_exact "ca09_dossier_des_tests : les fichiers de la liste, run.sh et l'outil, rien d'autre" 0 "$(printf '%s\n' $d22_fichiers | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')" d22_sh
d22_noms() { printf '%s\n' $d22_fichiers | grep -vE '^[a-z0-9][a-z0-9-]*\.sh$'; return 0; } # noms hors de la forme de RG-03
verifier_exact "ca09_noms_des_fichiers_de_tests (RG-03)" 0 "" d22_noms
d22_sections() { # « fichier|titre » de chaque section des fichiers de tests
  local n; for n in $d22_fichiers; do sed -n 's/^if section "\([^"]*\)".*/\1/p' "$ici/$n" | sed "s/^/$n|/"; done
}
d22_table="$racine_tmp/d22-table" # tableau « fichier|titre » de l'issue 022-02 (RG-03)
cat > "$d22_table" <<'EOF_D22'
suite.sh|run.sh : un tube lu en entier (SIGPIPE ignoré)
criteres-sans-test.sh|criteres-sans-test.sh
criteres-sans-test.sh|criteres-sans-test.sh : seule une déclaration de test couvre un critère
criteres-sans-test.sh|criteres-sans-test.sh : tests bash
criteres-sans-test.sh|criteres-sans-test.sh : clé TESTS_BASH_FONCTIONS (liste des fonctions de test bash)
criteres-sans-test.sh|criteres-sans-test.sh : clé DOSSIER_TESTS (dossier des tests)
etat-issues.sh|etat-issues.sh
dashboard.sh|dashboard.sh
dashboard.sh|dashboard.sh : statut lu sur la branche de l'issue
dashboard.sh|dashboard.sh : agents actifs (journal des hooks)
dashboard.sh|dashboard.sh : signaux Git des worktrees
dashboard.sh|dashboard.sh : encart « Autres travaux » (worktrees sans issue)
hook-agents-claude.sh|hook-agents-claude.sh (journal des agents, propre à Claude Code)
fin-issue.sh|fin-issue.sh
worktree-issue.sh|worktree-issue.sh : structure bare
couverture-prd.sh|couverture-prd.sh
couverture-prd.sh|couverture-prd.sh : taille maximale d'une issue
verify-clean.sh|verify-clean.sh : copie temporaire impossible
suite.sh|run.sh : récapitulatif des échecs avant le résumé (PRD 012, issue 012-01)
verify-clean.sh|verify-clean.sh
sync.sh|sync.sh et init-projet.sh
sync.sh|sync.sh (neutre) et sync-claude.sh (Claude Code)
sync-claude.sh|sync-claude.sh : modèle et effort des agents
sync-claude.sh|sync-claude.sh : hooks des agents actifs (.claude/settings.local.json)
init-projet.sh|init-projet.sh --sans-claude
init-projet.sh|init-projet.sh --stack
worktree-issue.sh|worktree-issue.sh
worktree-issue.sh|modèle de branches (develop)
doc-upgrade.sh|Mise à jour d'un projet sans Claude Code
doc-ci.sh|CI et vérification de ce dépôt (racine)
suite.sh|Dépôt de la factory ou projet
doc-noms.sh|noms de fichiers *.md en anglais
config-factory.sh|config-factory.sh (configuration du projet : .factory.conf, .factory.local.conf, variables FACTORY_*)
notifier.sh|notifier.sh (courriel par commande paramétrable)
suite.sh|lecture du dépôt pour les vérifications de documentation (HEAD si dépôt git, sinon fichiers)
doc-agents.sh|limite des itérations de revue (documentation)
doc-agents.sh|règle du framework d'abord (documentation)
doc-agents.sh|référence de code (documentation)
doc-agents.sh|langue du code (documentation)
doc-agents.sh|liste d'escalade (CA-16)
verdict-revue.sh|verdict-revue.sh
doc-prompts.sh|verdict exigé du reviewer et relance (documentation, CA-12 et CA-13)
doc-deliver.sh|carte « pour l'humain » (documentation et courriel, CA-14, CA-15, CS-04)
criteres-sans-test.sh|ce dépôt : dossier de tests bash
doc-factory.sh|F-05 : documentation, version et cas réunis (CA-22 à CA-24)
dashboard.sh|dashboard.sh et etat-issues.sh : rattachement d'une issue à sa branche par convention (PRD 003)
dashboard.sh|dashboard.sh et etat-issues.sh : statut effectif, dépendance levée et prochaine issue prête (PRD 003, issue 003-02)
dashboard.sh|dashboard.sh : signaux de worktree et sorties sûres pour une branche déduite (PRD 003, issue 003-03)
dashboard.sh|dashboard.sh : avancement des besoins et alerte de divergence (PRD 003, issue 003-04)
dashboard.sh|dashboard.sh et etat-issues.sh : coût en appels Git, non-régression, documentation et version (PRD 003, issue 003-05)
statuts.sh|statuts.sh : table unique des statuts et lecture du backlog et des en-têtes (PRD 004, issue 004-01)
statuts.sh|statuts.sh : preuves d'une issue, branche retenue, Abandonnée et dépendances (PRD 004, issue 004-02)
statuts.sh|statuts.sh : cohérence des besoins avec leurs issues (PRD 004, issue 004-03)
statuts.sh|statuts.sh : sûreté et coût (PRD 004, issue 004-04)
dashboard.sh|dashboard.sh : section « Contrôle des statuts » (PRD 004, issue 004-05)
statuts.sh|documentation : skill deliver, AGENTS.md, modèle, guide, en-tête de statuts.sh (PRD 004, issue 004-05)
statuts.sh|retrait des anciennes listes de statuts (PRD 004, issue 004-06)
verdict-revue.sh|fichier de revue consolidé : textes et lecture du verdict (PRD 005, issue 005-01)
statuts.sh|statuts.sh : avis A16, fichier de revue mal formé (PRD 005, issue 005-02)
doc-factory.sh|documentation, version et non-régression (PRD 005, issue 005-03)
config-factory.sh|PRD 006 / issue 006-01 : MODE_REVUE, clés de modèle et d'effort des relecteurs, enveloppes (CA-01 à CA-04, CS-01, CS-02)
doc-prompts.sh|relecteurs : prompts, brief commun, rapport d'un relecteur (PRD 006, CA-05 à CA-10, CS-03, CS-06)
config-factory.sh|PRD 009 / issue 009-01 : NETTOYAGE_APRES_FUSION, BESOIN_FAIT_AUTO, DEMARRAGE_AUTO (CA-01 à CA-03, CS-01)
config-factory.sh|PRD 009 / issue 009-01 : .factory.conf, modèle et défauts (CA-04, CS-03)
doc-issues.sh|champ branche rempli à la création : modèle d'issue et README des issues (PRD 007, issue 007-01)
doc-deliver.sh|skill deliver : revue parallèle (PRD 006, issue 006-03)
doc-deliver.sh|skill deliver : noyau et annexes (PRD 013, issue 013-03)
doc-code-review.sh|skill code-review : revue parallèle (PRD 006, issue 006-05)
statuts.sh|statuts.sh : avis A17, issue démarrée sans champ branche renseigné (PRD 007, issue 007-02)
reprise-branches-cas.sh|reprise du champ branche des issues existantes, documentation et version (PRD 007, issue 007-03)
doc-agents.sh|règles de l'orchestrateur sans clé (PRD 009, issue 009-02)
doc-agents.sh|règles de l'orchestrateur : aucun droit nouveau, documentation, version et non-régression (PRD 009, issue 009-04)
worktree-issue.sh|règles à clé et protection des branches (PRD 009, issue 009-03)
dashboard.sh|dashboard.sh --boucle : une génération par tour depuis le disque (PRD 008, issue 008-01)
dashboard.sh|dashboard.sh --boucle : erreur de génération sans arrêt, signaux, page atomique (PRD 008, issue 008-02)
doc-constats.sh|constats récurrents (PRD 010, issue 010-01) : le recueil, son modèle et ses contrôles
statuts.sh|statuts.sh : colonne « Dépend de » et erreur E15 (PRD 011, issue 011-01)
doc-deliver.sh|skill deliver : suivi et itérations (PRD 006, issue 006-04)
doc-code-review.sh|skill code-review : fichier de revue de branche (PRD 006, issue 006-06)
doc-roles.sh|roles.conf : outils, modèle et effort des rôles hors des prompts (PRD 006, issue 006-08)
doc-constats.sh|constats récurrents (PRD 010, issue 010-02) : lecture par les briefs et la skill deliver
doc-constats.sh|constats récurrents (PRD 010, issue 010-03) : écriture par la session, documentation, version et non-régression
doc-prompts.sh|code-reviewer autonome (PRD 006, issue 006-09, CA-12, CA-51, CS-13)
statuts.sh|statuts.sh : avis A18, besoin démarré avant ses dépendances (PRD 011, issue 011-02)
dashboard.sh|dashboard.sh : dépendances entre besoins sur la carte, documentation, version et non-régression (PRD 011, issue 011-03)
suite.sh|run.sh : garde-fou d'écriture des fonctions d'aide (PRD 014, issue 014-01)
suite.sh|run.sh : arrêt sur commande introuvable, pas de faux vert, messages neutralisés (PRD 014, issue 014-02)
controle-fusion.sh|controle-fusion.sh : fusion dans develop contrôlée avant et après, comparaison par clé, refus et sorties sûres (PRD 018, issue 018-01)
controle-fusion.sh|controle-fusion.sh : portée, cas Git, hook pre-commit, contrôle impossible, aucune trace (PRD 018, issue 018-02)
suite.sh|run.sh : sections, options et résumé partiel (PRD 013, issue 013-01)
suite.sh|run.sh : fichiers de tests, bibliothèque et lancement seul (PRD 022, issue 022-01)
suite.sh|run.sh : un fichier de tests par script, bibliothèque commune, documentation et version (PRD 022, issue 022-02)
EOF_D22
d22_hors_table() { d22_sections | LC_ALL=C sort > "$racine_tmp/d22-lu"; LC_ALL=C sort "$d22_table" | LC_ALL=C comm -23 - "$racine_tmp/d22-lu"; } # lignes du tableau absentes
verifier_exact "ca09_chaque_section_dans_le_fichier_du_tableau_de_l_issue" 0 "" d22_hors_table
d22_regle() { # une section dont le titre commence par « <script>.sh » est dans le fichier de ce script (run.sh : suite.sh)
  d22_sections | awk -F'|' '{ t = $2; if (match(t, /^[a-z0-9][a-z0-9-]*\.sh/)) { s = substr(t, 1, RLENGTH); if (s == "run.sh") s = "suite.sh"; if (s != $1) print } }'
}
verifier_exact "ca09_titre_qui_nomme_un_script : section dans le fichier de ce script (RG-03)" 0 "" d22_regle
verifier_exact "ca09_reprise_branches_sh_inchange" 0 "43e2a1c35d41e140e198b1c81ba79298bab0fb99" git hash-object "$ici/reprise-branches.sh"
verifier_exact "ca09_reprise_branches_sh_declare_outil" 0 "1" d22_compte '^suite_outils=\(reprise-branches\.sh\) ' "$ici/run.sh"
d22_recopies() { # lignes d'un fichier de tests identiques à une ligne de lib/entete.sh ou lib/fin.sh d'au moins 20 caractères hors blancs de bord (les lignes
  # plus courtes, « fi », « return 0 », « local sortie code »…, sont des tournures communes, pas une recopie)
  local n; awk '{ s = $0; gsub(/^[ \t]+|[ \t]+$/, "", s) } length(s) >= 20' "$ici/lib/entete.sh" "$ici/lib/fin.sh" | LC_ALL=C sort -u > "$racine_tmp/d22-lib"
  for n in $d22_fichiers; do grep -nxFf "$racine_tmp/d22-lib" "$ici/$n" | sed "s/^/$n:/"; done; return 0
}
verifier_exact "ca09_aucun_fichier_de_tests_ne_recopie_l_en_tete_ou_la_fin" 0 "" d22_recopies
d22_modes() { # « mode chemin » de run.sh, des fichiers de tests et de la bibliothèque dans HEAD qui ne sont pas ceux de RG-06
  git -C "$depot" ls-tree -r HEAD -- "$d22_t" | awk -v f=" $d22_fichiers " '{ p = $4; n = p; sub(/.*\//, "", n) }
    p ~ /^factory\/scripts\/tests\/lib\/[^\/]*\.sh$/ { if ($1 != "100644") print $1, p; next }
    p == "factory/scripts/tests/run.sh" || (p == "factory/scripts/tests/" n && index(f, " " n " ")) { if ($1 != "100755") print $1, p }'
}
if depot_git "$depot"; then
  verifier_exact "ca09_modes_dans_HEAD : run.sh et fichiers de tests 100755, bibliothèque 100644" 0 "" d22_modes
  d22_dans_head() { local n; for n in $d22_fichiers; do git -C "$depot" cat-file -e "HEAD:factory/scripts/tests/$n" 2>/dev/null || echo "$n"; done; return 0; }
  verifier_exact "ca09_modes_dans_HEAD : chaque fichier de tests est dans HEAD" 0 "" d22_dans_head
else ok "ca09_modes_non vérifiables hors dépôt git (copie sans historique)"; fi

# CA-10 (RG-04) : les commits dont le message nomme 022-02 déplacent des lignes sans les changer. Pour chaque texte de ligne, les ajouts moins les retraits
# dans run.sh, les fichiers de tests et la bibliothèque, sommés sur ces commits (avec répétitions), font zéro : chaque ligne retirée de run.sh est ajoutée
# une fois à un fichier de tests ou à la bibliothèque. Seules exceptions, listées dans l'issue : par fichier de tests, ses deux premières lignes (#! et rôle)
# et sa ligne de fin (RG-09, RG-11) ; les quatre premières lignes de lib/communs.sh (rôle et RG-13) et ses lectures de la version précédente (RG-18) ;
# les lectures adaptées au texte à plat (RG-18, avant et après, ci-dessous) ; les cas de cette section, ajoutés par le PRD. Un texte
# présent dans le run.sh livré (repères, chargements, liste, en-tête, lignes vides…) n'est pas compté : run.sh garde ou reçoit ces lignes.
d22_diffs() { # d22_diffs : diff (-U0) de chaque commit qui nomme 022-02, limité au dossier des tests
  local c
  for c in $(git -C "$depot" log --no-merges --fixed-strings --grep=022-02 --format=%H HEAD); do
    git -C "$depot" show --format= --no-renames --no-color --no-ext-diff -U0 "$c" -- "$d22_t"
  done
}
d22_bilan() { # d22_bilan <retirees|ecart> : nombre net de lignes retirées de run.sh, ou une ligne « + <texte> » / « - <texte> » par ligne non compensée
  d22_diffs | LC_ALL=C awk -v mode="$1" -v t=factory/scripts/tests/ -v run="$ici/run.sh" '
    BEGIN { while ((getline l < run) > 0) garde[l] = 1 }
    /^diff --git / { entete = 1; f = ""; next }
    entete && /^--- / { f = substr($0, 5); sub(/^a\//, "", f); next }
    entete && /^\+\+\+ / { g = substr($0, 5); if (g != "/dev/null") { sub(/^b\//, "", g); f = g }; next }
    /^@@/ { entete = 0; next }
    entete || !/^[-+]/ { next }
    f != t "run.sh" && (f !~ ("^" t "(lib/)?[a-z0-9][a-z0-9-]*[.]sh$") || f == t "reprise-branches.sh") { next }
    { d = (substr($0, 1, 1) == "+") ? 1 : -1; n[substr($0, 2)] += d; if (f == t "run.sh") r -= d }
    END {
      if (mode == "retirees") { print r + 0; exit }
      for (l in n) if (!(l in garde)) { for (i = 0; i < n[l]; i++) print "+ " l; for (i = 0; i > n[l]; i--) print "- " l }
    }'
}
d22_exceptions() { # d22_exceptions : les lignes ajoutées listées dans l'issue, une par répétition
  local n
  for n in $d22_fichiers; do sed -n '1,2p;$p' "$ici/$n"; done
  sed -n '1,4p' "$ici/lib/communs.sh"
  sed -n '/^# Lectures de la version précédente (PRD 022, RG-18)/,$p' "$ici/lib/communs.sh"
  awk '/^fi$/ { d = NR } /^if section "run\.sh : un fichier de tests par script, bibliothèque commune/ { debut = d + 1 } { l[NR] = $0 }
    END { for (i = debut; i < NR; i++) print l[i] }' "$ici/suite.sh"
}
# 020-01 a renommé les clés (DOSSIER_TESTS en TESTS_DIR) dans trois lignes que 022-02 avait ajoutées : l'exception porte aussi le texte d'avant (lignes ajoutées, nouvelles : les lignes de 022-02 ne changent pas)
eval "$(declare -f d22_exceptions | sed '1s/^d22_exceptions/d22_exceptions_actuelles/')"
d22_exceptions() { d22_exceptions_actuelles | awk '{ print } { v = $0; gsub(/-u TESTS_DIR -u FACTORY_TESTS_DIR /, "", v); gsub(/TESTS_DIR=%s/, "DOSSIER_TESTS=%s", v); if (v != $0) print v }'; }
# Lectures adaptées au texte à plat (RG-18, listées dans l'issue, fichier : avant puis après) : « - » ou « + » et la somme cksum de la ligne (le texte n'est pas
# recopié ici : une recopie compenserait la ligne et ferait passer les mots qu'elle contient pour des cas de cette section, par exemple pour ca36)
d22_rg18="$racine_tmp/d22-rg18"
cat > "$d22_rg18" <<'EOF_D22_RG18'
- 596709887 doc-factory.sh f7_suite (sed entre deux repères)
+ 2523448463 doc-factory.sh f7_suite (suite_sections_precedentes)
- 1036475796 dashboard.sh suite_prd003 (awk jusqu'à la fin)
+ 2220087368 dashboard.sh suite_prd003 (suite_sections_precedentes)
- 3149414309 dashboard.sh dd_suite (awk entre repères)
+ 1843771297 dashboard.sh dd_suite (suite_sections_precedentes)
- 1708066963 statuts.sh ca36 (sed jusqu'à la fin)
+ 1110309326 statuts.sh ca36 (suite_sections_precedentes)
- 396032667 suite.sh cs03 dossier visé (ordre o9_fixture w9_issue)
+ 3016800747 suite.sh cs03 dossier visé (ordre de chargement : w9_issue o9_fixture)
EOF_D22_RG18
d22_reste() { # d22_reste : les lignes non compensées hors exceptions (vide attendu)
  d22_exceptions | sed 's/^/+ /' > "$racine_tmp/d22-exceptions"
  d22_bilan ecart | LC_ALL=C awk -v e="$racine_tmp/d22-exceptions" 'BEGIN { while ((getline l < e) > 0) x[l]++ } (x[$0] > 0) { x[$0]--; next } { print }' |
    while IFS= read -r l; do printf '%s %s\t%s\n' "${l%% *}" "$(printf '%s\n' "${l#? }" | cksum | awk '{ print $1 }')" "$l"; done |
    LC_ALL=C awk -F'\t' -v e="$d22_rg18" 'BEGIN { while ((getline l < e) > 0) { split(l, m, " "); x[m[1] " " m[2]]++ } } (x[$1] > 0) { x[$1]--; next } { print $2 }'
}
d22_au_moins_mille() { [ "$(d22_bilan retirees)" -ge 1000 ]; } # le découpage a bien déplacé les sections (plus de 1 000 lignes retirées de run.sh)
if depot_git "$depot"; then
  verifier "ca10_les_commits_de_022_02_retirent_les_sections_de_run_sh" 0 "" d22_au_moins_mille
  verifier_exact "ca10_lignes_retirees_de_run_sh_egales_aux_lignes_ajoutees_aux_fichiers_de_tests_et_a_la_bibliotheque" 0 "" d22_reste
else ok "ca10_non vérifiable hors dépôt git (copie sans historique)"; fi

# CA-11 (RG-23) : documentation (en-tête de run.sh, factory/README.md, AGENTS.md et son modèle) et version 1.31.0, lues dans HEAD
d22_run="$(lire_depot "$depot" factory/scripts/tests/run.sh | sed -n "1,/^$entete_repere/p")"
for d22_m in "Un fichier de tests par script testé (PRD 022) : les cas de factory/scripts/<script>.sh sont dans factory/scripts/tests/<script>.sh" \
  "Ajouter un cas : dans le fichier de tests de son script ; un nouveau fichier de tests s'ajoute à la liste de chargement (suite_fichiers, plus bas)." \
  "Lancement seul : bash factory/scripts/tests/<fichier>.sh, sans argument ; il finit par le résumé partiel « TESTS PARTIELS … », jamais pris pour la suite complète." \
  "Bibliothèque (lib/), jamais recopiée : entete.sh (en-tête commun), communs.sh (fonctions communes), fin.sh (récapitulatif et résumé)."; do
  verifier "ca11_en_tete_de_run_sh : « $d22_m »" 0 "" contient "$d22_run" "$d22_m"
done
d22_readme="$(lire_depot "$depot" factory/README.md | grep -F -- '- **Modifier un script** :')"
for d22_m in 'dans le fichier de tests du script, `factory/scripts/tests/<script>.sh`' 'un nouveau fichier de tests s'"'"'ajoute à la liste de chargement de `factory/scripts/tests/run.sh`' \
  'se lance seul (`bash factory/scripts/tests/<script>.sh`, résumé partiel `TESTS PARTIELS …`)' 'bibliothèque commune dans `factory/scripts/tests/lib/`' \
  'la suite doit rester verte avec bash 5 et avec `/bin/bash` (3.2 sur macOS)'; do
  verifier "ca11_readme_modifier_un_script : « $d22_m »" 0 "" contient "$d22_readme" "$d22_m"
done
d22_agents_ligne='- `factory/scripts/tests/run.sh` : tests des scripts de la factory, un fichier de tests par script (`factory/scripts/tests/<script>.sh`, lancé seul : résumé partiel `TESTS PARTIELS …`), bibliothèque commune dans `factory/scripts/tests/lib/`'
d22_ligne_agents() { lire_depot "$depot" "$1" | grep -cxF -- "$d22_agents_ligne"; } # d22_ligne_agents <chemin> : nombre de lignes égales à la ligne attendue
for d22_f in AGENTS.md factory/templates/AGENTS.md; do
  verifier_exact "ca11_ligne_de_commande_de_$d22_f" 0 "1" d22_ligne_agents "$d22_f"
done
d22_v="$(lire_depot "$depot" factory/VERSION | head -n1)"; d22_cl="$(lire_depot "$depot" factory/CHANGELOG.md)"; d22_up="$(lire_depot "$depot" factory/UPGRADE.md)"
d22_entree="$(awk '/^## /{p = ($0 == "## 1.31.0")} p' <<<"$d22_cl")"
d22_section="$(awk -v v="(1.31.0)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p' <<<"$d22_up")"
verifier "ca11_version : factory/VERSION ($d22_v) est au moins 1.31.0" 0 "" plus_recente_ou_egale "$d22_v" "1.31.0"
verifier "ca11_version : le CHANGELOG a une entrée 1.31.0, une seule fois" 0 "" test "$(grep -c -x '## 1.31.0' <<<"$d22_cl")" = 1
verifier "ca11_version : l'entrée 1.31.0 du CHANGELOG est à sa place" 0 "" version_a_sa_place 1.31.0 "$d22_cl"
for d22_m in 'un fichier de tests par script testé' '`factory/scripts/tests/lib/`' '`lib/communs.sh`' 'TESTS PARTIELS' 'mêmes vérifications, mêmes verdicts' \
  '`reprise-branches.sh`' 'Migration : remplacer `factory/`' 'aucune migration de données'; do
  verifier "ca11_changelog : entrée 1.31.0 : « $d22_m »" 0 "" contient "$d22_entree" "$d22_m"
done
for d22_m in 'remplacez `factory/`' 'aucune migration de données' 'un cas ajouté localement à `factory/scripts/tests/run.sh` se déplace dans le fichier de tests de son script'; do
  verifier "ca11_upgrade : factory/UPGRADE.md, section 1.31.0 : « $d22_m »" 0 "" contient "$d22_section" "$d22_m"
done
verifier "ca11_upgrade : la section 1.31.0 de factory/UPGRADE.md est à sa place" 0 "" version_a_sa_place 1.31.0 "$d22_up"
# CA-01 à CA-11 et CS-01 à CS-03 ont chacun un cas à leur identifiant : criteres-sans-test.sh rend OK pour 022-01 et 022-02
for d22_i in 022-01 022-02; do
  verifier "ca11_criteres_de_$d22_i : chacun a un cas à son identifiant" 0 "^OK " gf_dans "$depot" env -u TESTS_DIR -u FACTORY_TESTS_DIR -u DOSSIER_TESTS -u FACTORY_DOSSIER_TESTS scripts/criteres-sans-test.sh "$d22_i"
done
unset FACTORY_REUSE_SUITE_RESULT
fi

if section "run.sh : refus en administrateur (PRD 035, issue 035-02)"; then
# run.sh réel et sa bibliothèque, liste de chargement réduite à z.sh, dans un dépôt jetable ; « id » est doublé par un faux exécutable en tête de PATH
# (il ne répond qu'à « id -u »), « mktemp » par un témoin : un refus ne crée aucun dossier temporaire et ne lance aucune vérification.
ad_d="$(mktemp -d "$racine_tmp/ad.XXXXXX")" && ad_t="$ad_d/depot/factory/scripts/tests" && mkdir -p "$ad_t/lib" "$ad_d/bin" "$ad_d/sans-id" "$ad_d/tmp" &&
  cp "$ici"/lib/*.sh "$ad_t/lib/" && s22_liste "$ici/run.sh" z.sh > "$ad_t/run.sh" || exit 1
s22_fichier > "$ad_t/z.sh" <<'EOF_AD_Z'
@section "Z" autre/z.md
verifier "z1" 0 "" touch "$AD_TEMOIN"
@fi
EOF_AD_Z
git -C "$ad_d/depot" init -q -b develop . && git -C "$ad_d/depot" add -A && git -C "$ad_d/depot" -c user.name=a -c user.email=a@a commit -qm base || exit 1
printf '#!/bin/sh\n[ "$*" = -u ] || exit 9\ncat "$AD_UID"\nexit "${AD_ID_CODE:-0}"\n' > "$ad_d/bin/id"
printf '#!/bin/sh\n: > "$AD_MKTEMP"\nexec %s "$@"\n' "$(command -v mktemp)" > "$ad_d/bin/mktemp"
chmod +x "$ad_d/bin/id" "$ad_d/bin/mktemp"
for ad_o in bash dirname; do ln -s "$(command -v "$ad_o")" "$ad_d/sans-id/$ad_o"; done; cp "$ad_d/bin/mktemp" "$ad_d/sans-id/mktemp"
ad_observer() { # ad_observer <PATH> <fichier de tests> [arguments...] : « stdout=[…] stderr=[…] verification=<oui|non> mktemp=<oui|non> », code du fichier lancé
  local chemin="$1" f="$2" c v=non m=non; shift 2
  rm -f "$ad_d/temoin" "$ad_d/mktemp"
  (cd "$ad_d/depot" && AD_UID="$ad_d/uid" AD_TEMOIN="$ad_d/temoin" AD_MKTEMP="$ad_d/mktemp" TMPDIR="$ad_d/tmp" \
    env -u FACTORY_TESTS_EN_COURS PATH="$chemin" bash "factory/scripts/tests/$f" "$@" > "$ad_d/stdout" 2> "$ad_d/stderr"); c=$?
  [ ! -e "$ad_d/temoin" ] || v=oui; [ ! -e "$ad_d/mktemp" ] || m=oui
  printf 'stdout=[%s] stderr=[%s] verification=%s mktemp=%s' "$(sans_durees < "$ad_d/stdout")" "$(cat "$ad_d/stderr")" "$v" "$m"
  return "$c"
}
ad_run() { printf '%s\n' "$1" > "$ad_d/uid"; shift; ad_observer "$ad_d/bin:$PATH" run.sh "$@"; } # ad_run <valeur rendue par id -u> [arguments de run.sh...]
ad_refus='stdout=[] stderr=[Suite refusée : lancer en utilisateur non administrateur (les vérifications de droits ne sont pas fiables en administrateur).] verification=non mktemp=non'

verifier_exact "ca06_suite_complete_en_administrateur : message RG-03 sur la sortie d'erreur, code 64, rien lancé ni écrit" 64 "$ad_refus" ad_run 0
verifier_exact "ca06_section_en_administrateur : même refus" 64 "$ad_refus" ad_run 0 --section Z
verifier_exact "ca06_touchees_en_administrateur : même refus" 64 "$ad_refus" ad_run 0 --touchees HEAD
verifier_exact "ca06_lister_sections_en_administrateur : même refus" 64 "$ad_refus" ad_run 0 --lister-sections
ad_seul() { printf '0\n' > "$ad_d/uid"; ad_observer "$ad_d/bin:$PATH" z.sh; }
verifier_exact "ca06_fichier_de_tests_lance_seul_en_administrateur : même refus" 64 "$ad_refus" ad_seul

verifier_exact "ca07_section_en_utilisateur : sortie, résumé et code d'avant, sans le message RG-03" 0 "stdout=[Sélection : 1 section(s) sur 1 (1)
Z
  ok   z1

TESTS PARTIELS OK : 1 vérifications, 1 section(s) sur 1] stderr=[] verification=oui mktemp=oui" ad_run 501 --section Z
verifier_exact "ca07_suite_complete_en_utilisateur_1000 : sortie et code d'avant" 0 "stdout=[Z
  ok   z1

TESTS OK : 1 vérifications] stderr=[] verification=oui mktemp=oui" ad_run 1000

for ad_cas in 'zero|0' 'vide|' 'lettres|abc' 'zero_et_espace|0 ' 'double_zero|00' 'negatif|-1' 'commande|1000;touch marque' \
  'zero_initial|0501' 'espace_avant| 501' 'deux_lignes|501'$'\n''0' 'chiffre_non_ascii|١'; do
  verifier_exact "cs02_id_rend_${ad_cas%%|*} : refus, code 64, aucune vérification" 64 "$ad_refus" ad_run "${ad_cas#*|}"
done
ad_echec() { AD_ID_CODE=1 ad_run 501; }
verifier_exact "cs02_id_en_echec_avec_un_nombre_affiche : identifiant illisible, même refus" 64 "$ad_refus" ad_echec
ad_absent() { ad_observer "$ad_d/sans-id" run.sh; }
verifier_exact "cs02_id_absent_du_PATH : même refus" 64 "$ad_refus" ad_absent
ad_fonction() { printf '0\n' > "$ad_d/uid"; ( id() { echo 501; }; export -f id; ad_observer "$ad_d/bin:$PATH" run.sh ); }
verifier_exact "cs02_fonction_id_heritee_de_l_environnement : ignorée, l'exécutable id est lu, refus" 64 "$ad_refus" ad_fonction
ad_marques() { find "$ad_d" -name marque; }
verifier_exact "cs02_aucun_fichier_marque : la valeur de id n'est jamais exécutée" 0 "" ad_marques
rm -rf "$ad_d"
fi

if section "run.sh : durée des sections et sections les plus lentes (PRD 038, issue 038-01)" 'docs/s22/*' \
  factory/scripts/verify-clean.sh scripts/verify-clean.sh; then
# Suites d'essai (r12_suite). Aucune durée n'est attendue du temps réel : l'horloge de la suite d'essai est remplacée par « faux », que seules les sections
# d'essai avancent, ou SECONDS est déplacé par la section d'essai elle-même.
du_suite() { # du_suite : les lignes de sections (entrée standard, « @section » et « @fi ») dans une suite d'essai à horloge factice ; sortie et code
  { printf '%s\n' 'faux=0; duree_horloge() { duree_maintenant=$faux; }'; s22_filtre; } | r12_suite 2>&1
}
du_ca01() {
  du_suite <<'EOF'
@section "A"
verifier "a1" 0 "" true
verifier "a2" 0 "" true
@fi
@section "B"
faux=$((faux + 7))
verifier "b1" 0 "" true
@fi
EOF
}
du_ca01_lignes() { du_ca01 | sed '/^Sections les plus lentes/,/^$/d'; } # sans la liste (CA-02) ni ce qui la suit jusqu'à la ligne vide
verifier_exact "ca01_duree : une ligne de durée par section, après sa dernière vérification et avant le titre suivant" 0 "A
  ok   a1
  ok   a2
  durée de la section : 0 s
B
  ok   b1
  durée de la section : 7 s
TESTS OK : 3 vérifications" du_ca01_lignes
du_ca07() {
  du_suite <<'EOF'
@section "A"
faux=$((faux + 4))
verifier "a1" 0 "" true
@fi
@section "B"
garde_refus essai
verifier "b1" 0 "" true
@fi
EOF
}
verifier_exact "ca07_duree : garde-fou dans la deuxième section : durée de la première, ni liste ni résumé, code 2" 2 "A
  ok   a1
  durée de la section : 4 s
B
$(gf_refus essai)" du_ca07
du_ca07_fin() { # garde-fou de fin de suite (lib/fin.sh) : une section de l'index jamais rencontrée ; sortie entière, sans le filtre sans_durees
  local d; d="$(mktemp -d "$racine_tmp/du-ca07.XXXXXX")" || return 1
  s22_filtre <<'EOF' | suite_factice_ecrire du_ca07_fin "$d" || return 1
faux=0; duree_horloge() { duree_maintenant=$faux; }
@section "A"
faux=$((faux + 3))
verifier "a1" 0 "" true
cat > /dev/null <<'DUX'
@section "Fantôme"
DUX
@fi
EOF
  (cd "$d" && perl -e 'alarm 120; exec @ARGV' env -u FACTORY_TESTS_EN_COURS bash factory/scripts/tests/run.sh --section A 2>&1)
}
verifier_exact "ca07_duree_garde_de_fin : section de l'index jamais rencontrée : durée de la section terminée, ni liste ni résumé, code 2" 2 "Sélection : 1 section(s) sur 2 (1)
A
  ok   a1
  durée de la section : 3 s
GARDE-FOU : 1 section(s) rencontrée(s) pour 2 dans l'index des sections : arrêt de la suite" du_ca07_fin
du_ca08() { # horloge réelle : SECONDS recule d'une heure pendant A
  s22_filtre <<'EOF' | r12_suite 2>&1 | sed -n '/durée de la section/p'
@section "A"
SECONDS=$((SECONDS - 3600))
verifier "a1" 0 "" true
@fi
EOF
}
verifier_exact "ca08_duree : l'horloge recule pendant la section : 0 s" 0 "  durée de la section : 0 s" du_ca08
du_horloge_reelle() { # SECONDS avance d'une heure pendant A : la durée affichée est d'au moins une heure
  local l; l="$(s22_filtre <<'EOF' | r12_suite 2>&1 | sed -n '/durée de la section/p'
@section "A"
SECONDS=$((SECONDS + 3600))
@fi
EOF
)"
  [[ $l =~ ^"  durée de la section : "([0-9]+)" s"$ ]] && [ "${BASH_REMATCH[1]}" -ge 3600 ] || { echo "ligne inattendue : $l"; return 1; }
}
verifier_exact "ca01_duree_horloge_reelle : la durée est lue sur l'horloge du shell" 0 "" du_horloge_reelle
du_ca02() { # douze sections ; la 5e « attend » 3 s et la 3e 2 s, la 2e et la 9e 1 s, les autres 0 s
  local n; for n in 01:0 02:1 03:2 04:0 05:3 06:0 07:0 08:0 09:1 10:0 11:0 12:0; do
    printf '@section "S%s"\nfaux=$((faux + %s))\n@fi\n' "${n%:*}" "${n#*:}"
  done | du_suite
}
du_ca02_fin() { du_ca02 | sed -n '/^Sections les plus lentes/,$p'; }
verifier_exact "ca02_duree : dix lignes, de la plus lente à la moins lente, égalités dans l'ordre d'exécution, total des douze sections" 0 "Sections les plus lentes (10 sur 12 lancée(s), 7 s au total) :
  1. 3 s : S05
  2. 2 s : S03
  3. 1 s : S02
  4. 1 s : S09
  5. 0 s : S01
  6. 0 s : S04
  7. 0 s : S06
  8. 0 s : S07
  9. 0 s : S08
  10. 0 s : S10

TESTS OK : 0 vérifications" du_ca02_fin
du_ca02_lignes() { du_ca02 | grep -c '^  durée de la section : [0-9]* s$'; }
verifier_exact "ca02_duree : les douze sections ont chacune leur ligne de durée" 0 "12" du_ca02_lignes

# Suite d'essai à plusieurs fichiers (s22_ecrire : A dans a.sh, B et C dans b.sh), horloge arrêtée : toutes les durées valent 0 s, sorties attendues en entier.
du_d="$(mktemp -d "$racine_tmp/du.XXXXXX")" && s22_ecrire "$du_d" && printf '%s\n' 'duree_horloge() { duree_maintenant=0; }' >> "$du_d/factory/scripts/tests/lib/communs.sh" &&
  ( cd "$du_d" && mkdir -p docs/s22/ && printf 'v1\n' > docs/s22/b.md && git init -q -b develop . && git add -A && git -c user.name=s -c user.email=s@s commit -qm base ) >/dev/null 2>&1 || exit 1
du_lancer() { # du_lancer <fichier> [arguments...] : ce fichier de la suite d'essai, lancé depuis son dépôt ; sortie et code
  local f="$1"; shift
  (cd "$du_d" && perl -e 'alarm 120; exec @ARGV' env -u FACTORY_TESTS_EN_COURS bash "factory/scripts/tests/$f" "$@" 2>&1)
}
verifier_exact "ca03_duree_suite_courte : trois sections, trois lignes à la liste" 0 "A
  ok   a1
  ok   a_commune
  durée de la section : 0 s
B
  ok   b1
  ok   b_commune
  durée de la section : 0 s
C
  ok   c1
  durée de la section : 0 s
Sections les plus lentes (3 sur 3 lancée(s), 0 s au total) :
  1. 0 s : A
  2. 0 s : B
  3. 0 s : C

TESTS OK : 5 vérifications" du_lancer run.sh
verifier_exact "ca03_duree_section : --section B, la seule section lancée, TESTS PARTIELS en dernière ligne" 0 "Sélection : 1 section(s) sur 3 (2)
B
  ok   b1
  ok   b_commune
  durée de la section : 0 s
Sections les plus lentes (1 sur 1 lancée(s), 0 s au total) :
  1. 0 s : B

TESTS PARTIELS OK : 2 vérifications, 1 section(s) sur 3" du_lancer run.sh --section B
verifier_exact "ca03_duree_fichier_seul : b.sh lancé seul, ses deux sections" 0 "Sélection : 2 section(s) sur 3 (2, 3)
B
  ok   b1
  ok   b_commune
  durée de la section : 0 s
C
  ok   c1
  durée de la section : 0 s
Sections les plus lentes (2 sur 2 lancée(s), 0 s au total) :
  1. 0 s : B
  2. 0 s : C

TESTS PARTIELS OK : 3 vérifications, 2 section(s) sur 3" du_lancer b.sh
printf 'v2\n' > "$du_d/docs/s22/b.md"
verifier_exact "ca03_duree_touchees : --touchees, la seule section touchée" 0 "Sélection : 1 section(s) sur 3 (2)
B
  ok   b1
  ok   b_commune
  durée de la section : 0 s
Sections les plus lentes (1 sur 1 lancée(s), 0 s au total) :
  1. 0 s : B

TESTS PARTIELS OK : 2 vérifications, 1 section(s) sur 3" du_lancer run.sh --touchees HEAD

# CA-04 : sortie et code de la version précédente, en entier
verifier_exact "ca04_duree_lister_sections : ni durée ni liste" 0 "1 | A | docs/s22/a.md
2 | B | docs/s22/b.md
3 | C | docs/s22/c.md" du_lancer run.sh --lister-sections
verifier_exact "ca04_duree_option_refusee : ni durée ni liste" 64 "run.sh : option inconnue
usage : run.sh [--section <texte>]... | --touchees <base> | --lister-sections" du_lancer run.sh --inconnue
verifier_exact "ca04_duree_selection_vide : ni durée ni liste" 0 "Sélection : 0 section(s) sur 3 ()

TESTS PARTIELS OK : 0 vérifications, 0 section(s) sur 3" du_lancer run.sh --section 'aucune de ce nom'

# CA-06 : la même suite d'essai, verte puis en échec ; sans les lignes de la section 4, le texte de la version précédente
du_sans() { du_lancer run.sh | sans_durees; } # code de la suite (pipefail)
du_sans_echec() { S22_ECHEC_C=1 du_sans; }
verifier_exact "ca06_duree_verte : sans les lignes ajoutées, sortie et code de la version précédente" 0 "A
  ok   a1
  ok   a_commune
B
  ok   b1
  ok   b_commune
C
  ok   c1

TESTS OK : 5 vérifications" du_sans
verifier_exact "ca06_duree_en_echec : sans les lignes ajoutées, sortie et code de la version précédente" 1 "A
  ok   a1
  ok   a_commune
B
  ok   b1
  ok   b_commune
C
  ECHEC c1
        code 1 au lieu de 0 ; sortie : 

Récapitulatif des échecs (1) :
  - c1 : code 1 au lieu de 0 ; sortie : 
TESTS EN ECHEC : 1 sur 5" du_sans_echec

# CA-05 : en échec, directement puis par verify-clean.sh
du_echec() { S22_ECHEC_C=1 du_lancer run.sh | sed -n '/^Sections les plus lentes/,$p'; }
verifier_exact "ca05_duree_direct : la liste, puis le récapitulatif, qui précède immédiatement le résumé, code 1" 1 "Sections les plus lentes (3 sur 3 lancée(s), 0 s au total) :
  1. 0 s : A
  2. 0 s : B
  3. 0 s : C

Récapitulatif des échecs (1) :
  - c1 : code 1 au lieu de 0 ; sortie : 
TESTS EN ECHEC : 1 sur 5" du_echec
du_p="$(nouveau_projet)"; [ -n "$du_p" ] && cd "$du_p" || exit 1
git init -q . && s22_ecrire "$du_p" && fin_projet "env -u FACTORY_TESTS_EN_COURS S22_ECHEC_C=1 bash factory/scripts/tests/run.sh"
du_verify() { scripts/verify-clean.sh 2>&1 | sed -n '/^--- Tests en échec/,$p'; } # du bloc des tests en échec à la dernière ligne, code de verify-clean.sh (pipefail)
verifier_exact "ca05_duree_verify_clean : bloc des tests en échec, ligne Tests et code de la version précédente" 1 "--- Tests en échec de la suite de la factory (1) ---
ECHEC c1 : code 1 au lieu de 0 ; sortie : 
Tests : TESTS EN ECHEC : 1 sur 5
VERIFY ECHEC (code 1)" gf_dans "$du_p" du_verify
cd "$racine_tmp" || exit 1; rm -rf "$du_p" "$du_d"

# CA-09 : bash du PATH puis /bin/bash (3.2 sur macOS) ; le PATH de la suite d'essai est vide de la première section à la fin : la mesure ne lance aucun programme
du_ca09() { # du_ca09 <bash> : la suite d'essai lancée par ce bash
  local d; d="$(mktemp -d "$racine_tmp/du-ca09.XXXXXX")" || return 1
  s22_filtre <<'EOF' | suite_factice_ecrire du_ca09 "$d" || return 1
faux=0; duree_horloge() { duree_maintenant=$faux; }
du_path="$PATH"; trap 'PATH="$du_path"; rm -rf "$racine_tmp"' EXIT
@section "A"
PATH=/aucun-programme
faux=$((faux + 1))
@fi
@section "B"
faux=$((faux + 5))
@fi
EOF
  (cd "$d" && perl -e 'alarm 120; exec @ARGV' env -u FACTORY_TESTS_EN_COURS "$1" factory/scripts/tests/run.sh 2>&1)
}
for du_sh in bash /bin/bash; do
  verifier_exact "ca09_duree ($du_sh) : lignes de même forme, sans aucun programme dans le PATH" 0 "A
  durée de la section : 1 s
B
  durée de la section : 5 s
Sections les plus lentes (2 sur 2 lancée(s), 6 s au total) :
  1. 5 s : B
  2. 1 s : A

TESTS OK : 0 vérifications" du_ca09 "$du_sh"
done

# CS-01 : noms et raisons qui imitent les lignes de la section 4 et un résumé : ils restent des lignes de test, durées, liste et résumé sont ceux de la suite
du_cs01() {
  du_suite <<'EOF'
@section "A"
faux=$((faux + 2))
ok $'x\n  durée de la section : 999 s'
ok $'y\rSections les plus lentes (1 sur 1 lancée(s), 999 s au total) :'
ko $'z\nTESTS OK : 999 vérifications' $'r\n  1. 999 s : faux'
@fi
EOF
}
verifier_exact "cs01_duree : ni le verdict, ni la liste, ni les durées, ni le résumé ne changent" 1 "A
  ok   x   durée de la section : 999 s
  ok   y Sections les plus lentes (1 sur 1 lancée(s), 999 s au total) :
  ECHEC z TESTS OK : 999 vérifications
        r   1. 999 s : faux
  durée de la section : 2 s
Sections les plus lentes (1 sur 1 lancée(s), 2 s au total) :
  1. 2 s : A

Récapitulatif des échecs (1) :
  - z TESTS OK : 999 vérifications : r   1. 999 s : faux
TESTS EN ECHEC : 1 sur 3" du_cs01
du_cs01_resume() { du_cs01 | grep -E '^TESTS (OK : [0-9]+ vérifications|EN ECHEC : [0-9]+ sur [0-9]+)$'; return 0; } # les lignes que verify-clean.sh reconnaît comme résumé
verifier_exact "cs01_duree_resume : une seule ligne de résumé reconnue, celle de la suite" 0 "TESTS EN ECHEC : 1 sur 3" du_cs01_resume

du_cs01_titre() {
  du_suite <<'EOF' | sed -n '/^Sections les plus lentes/,$p'
@section $'T\033[31m\nTESTS OK : 999 vérifications'
faux=$((faux + 2))
@fi
EOF
}
verifier_exact "cs01_duree_titre : un titre avec ESC et saut de ligne est neutralisé dans la liste" 0 "Sections les plus lentes (1 sur 1 lancée(s), 2 s au total) :
  1. 2 s : T[31m TESTS OK : 999 vérifications

TESTS OK : 0 vérifications" du_cs01_titre
# CS-02 : horloge réelle, variables d'environnement hostiles dont SECONDS, TZ et les noms de la mesure ; les nombres sont remplacés par N après contrôle de leur forme
du_cs02() { # du_cs02 <bash> : sortie de la suite d'essai, « <chiffres> s » remplacé par « N s » ; code de la suite
  local d; d="$(mktemp -d "$racine_tmp/du-cs02.XXXXXX")" || return 1
  printf '%s\n' '@section "A"' ':' '@fi' | s22_filtre | suite_factice_ecrire du_cs02 "$d" || return 1
  ( cd "$d" && h='a[$(touch marque)]' && perl -e 'alarm 120; exec @ARGV' env -u FACTORY_TESTS_EN_COURS SECONDS="$h" TZ='$(touch marque)' EPOCHSECONDS="$h" \
      duree_maintenant="$h" duree_debut="$h" duree_titre="$h" duree_en_cours=1 duree_secondes="$h" duree_titres="$h" "$1" factory/scripts/tests/run.sh 2>&1 ) |
    LC_ALL=C sed -E 's/[0-9]+ s( |$)/N s\1/g'
  local c=$?; [ -z "$(find "$d" -name marque)" ] || echo "marque créée"; return "$c"
}
for du_sh in bash /bin/bash; do
  verifier_exact "cs02_duree ($du_sh) : environnement hostile, rien d'autre que chiffres, textes du contrat et titres, rien d'évalué" 0 "A
  durée de la section : N s
Sections les plus lentes (1 sur 1 lancée(s), N s au total) :
  1. N s : A

TESTS OK : 0 vérifications" du_cs02 "$du_sh"
done
fi

if section "run.sh : mener une partie et contrôler la couverture des sections (PRD 043, issue 043-02)"; then
# Suites d'essai dans le dossier temporaire ; « @section » et « @fi » comme dans s22_filtre. Aucune durée n'est attendue.
cd "$racine_tmp" || exit 1
pa_ecrire() { # pa_ecrire : suite d'essai faite des sections de l'entrée standard, dans un nouveau dossier ; affiche ce dossier
  garde_git pa_ecrire || return $?
  local d; d="$(mktemp -d "$racine_tmp/pa.XXXXXX")" && s22_filtre | suite_factice_ecrire pa_ecrire "$d" && printf '%s' "$d"
}
pa_lancer() { # pa_lancer <bash> <dossier> [options...] : la suite d'essai de ce dossier, lancée depuis lui ; sortie (sans les durées) et code
  local sh="$1" d="$2"; shift 2
  (cd "$d" && perl -e 'alarm 120; exec @ARGV' env -u FACTORY_TESTS_EN_COURS "$sh" factory/scripts/tests/run.sh "$@") 2>&1 | sans_durees
}

# CA-05 : sept sections, la section Sk porte k vérifications (28 en tout) ; les sommes attendues sont écrites ici en littéral
pa_sept="$(for pa_k in 1 2 3 4 5 6 7; do
  printf '@section "S%s"\n' "$pa_k"
  pa_i=0; while [ "$pa_i" -lt "$pa_k" ]; do pa_i=$((pa_i + 1)); printf 'verifier "s%s_%s" 0 "" true\n' "$pa_k" "$pa_i"; done
  printf '@fi\n'
done | pa_ecrire)"
pa_vue() { # pa_vue <bash> <N> : une ligne par partie de la suite à sept sections découpée en N : « k/N|<sections menées>|<résumé>|<code> »
  local k sortie code
  k=0; while [ "$k" -lt "$2" ]; do k=$((k + 1))
    sortie="$(pa_lancer "$1" "$pa_sept" --partie "$k/$2")"; code=$?
    printf '%s/%s|%s|%s|%s\n' "$k" "$2" "$(printf '%s\n' "$sortie" | sed -n 's/^SECTION MENÉE : //p' | tr '\n' ' ')" "${sortie##*$'\n'}" "$code"
  done
}
for pa_sh in bash /bin/bash; do
  for pa_passe in 1 2; do
    verifier_exact "ca05_deux_parties ($pa_sh, exécution $pa_passe) : chaque section dans une seule partie, aucune partie vide, 16 + 12 vérifications" 0 "1/2|S1 S3 S5 S7 |TESTS PARTIELS OK : 16 vérifications, 4 section(s) sur 7|0
2/2|S2 S4 S6 |TESTS PARTIELS OK : 12 vérifications, 3 section(s) sur 7|0" pa_vue "$pa_sh" 2
    verifier_exact "ca05_trois_parties ($pa_sh, exécution $pa_passe) : chaque section dans une seule partie, aucune partie vide, 12 + 7 + 9 vérifications" 0 "1/3|S1 S4 S7 |TESTS PARTIELS OK : 12 vérifications, 3 section(s) sur 7|0
2/3|S2 S5 |TESTS PARTIELS OK : 7 vérifications, 2 section(s) sur 7|0
3/3|S3 S6 |TESTS PARTIELS OK : 9 vérifications, 2 section(s) sur 7|0" pa_vue "$pa_sh" 3
  done
done
pa_entiere() { pa_lancer bash "$pa_sept" | tail -n 1; }
verifier_exact "ca05_suite_non_decoupee : la même suite sans découpage mène 28 vérifications (16 + 12, 12 + 7 + 9)" 0 "TESTS OK : 28 vérifications" pa_entiere
pa_sans_marque() { pa_lancer bash "$pa_sept" "$@" | grep -c '^SECTION MENÉE'; return 0; }
verifier_exact "ca05_sans_decoupage : aucune ligne SECTION MENÉE sans option" 0 "0" pa_sans_marque
verifier_exact "ca05_sans_decoupage : aucune ligne SECTION MENÉE avec --section" 0 "0" pa_sans_marque --section S1
pa_usage() { printf 'run.sh : %s\nusage : run.sh [--section <texte>]... | --touchees <base> | --lister-sections' "$1"; }
for pa_v in 0/2 3/2 1/1 1/4 01/2 1/2x ' 1/2' 2 '$(touch marque)'; do
  verifier_exact "ca05_partie_invalide : « $pa_v » : usage, code 64, rien lancé, valeur non recopiée" 64 "$(pa_usage "partie invalide")" pa_lancer bash "$pa_sept" --partie "$pa_v"
done
verifier_exact "ca05_partie_sans_valeur : usage, code 64" 64 "$(pa_usage "partie invalide")" pa_lancer bash "$pa_sept" --partie
verifier_exact "ca05_partie_avec_section : options incompatibles, code 64" 64 "$(pa_usage "options incompatibles")" pa_lancer bash "$pa_sept" --partie 1/2 --section S1
verifier_exact "ca05_section_avec_partie : options incompatibles, code 64" 64 "$(pa_usage "options incompatibles")" pa_lancer bash "$pa_sept" --section S1 --partie 1/2
verifier_exact "ca05_deux_fois_partie : options incompatibles, code 64" 64 "$(pa_usage "options incompatibles")" pa_lancer bash "$pa_sept" --partie 1/2 --partie 2/2
verifier_exact "ca05_touchees_avec_partie : options incompatibles, code 64" 64 "$(pa_usage "options incompatibles")" pa_lancer bash "$pa_sept" --partie 1/2 --touchees HEAD
verifier_exact "ca05_lister_avec_partie : options incompatibles, code 64" 64 "$(pa_usage "options incompatibles")" pa_lancer bash "$pa_sept" --partie 1/2 --lister-sections
pa_deux="$(printf '%s\n' '@section "A"' 'verifier "a1" 0 "" true' '@fi' '@section "B"' 'verifier "b1" 0 "" true' '@fi' | pa_ecrire)"
verifier_exact "ca05_aucune_partie_vide : deux sections en trois parties : refus, code 1, rien lancé" 1 "run.sh : découpage impossible : 2 section(s) pour 3 parties" pa_lancer bash "$pa_deux" --partie 3/3
pa_limite() { pa_lancer bash "$pa_deux" --partie 2/2 | tail -n 1; }
verifier_exact "ca05_aucune_partie_vide : deux sections en deux parties : acceptées, à la limite" 0 "TESTS PARTIELS OK : 1 vérifications, 1 section(s) sur 2" pa_limite

# CA-06 : contrôle de couverture, sur des sorties de parties écrites ici ; index de la suite d'essai : A, B, C
pa_abc="$(printf '%s\n' '@section "A"' 'verifier "a1" 0 "" true' '@fi' '@section "B"' 'verifier "b1" 0 "" true' 'verifier "b2" 0 "" true' '@fi' '@section "C"' 'verifier "c1" 0 "" true' '@fi' | pa_ecrire)"
pa_partie() { # pa_partie <fichier> <dernière ligne> [titres menés...] : sortie d'une partie de la suite A, B, C
  garde_git pa_partie || return $?
  local f="$pa_abc/$1" resume="$2" t; shift 2
  { for t in "$@"; do printf '%s\nSECTION MENÉE : %s\n' "$t" "$t"; done; printf '\n%s\n' "$resume"; } > "$f"
}
pa_controle() { pa_lancer bash "$pa_abc" --controler-parties "$@"; }
pa_ok() { printf 'TESTS PARTIELS OK : %s vérifications, %s section(s) sur 3' "$1" "$2"; }
pa_incoherent() { # pa_incoherent <a> <b> <c> <x> <n> : les deux lignes du contrat (PRD 043, section 4)
  printf 'SUITE ECHEC : découpage incohérent (%s section(s) non menée(s), %s en double, %s inconnue(s))\nTESTS PARTIELS : découpage incohérent, %s échec(s) sur %s vérifications lues' "$@"
}
pa_partie p1 "$(pa_ok 2 2)" A C; pa_partie p2 "$(pa_ok 2 1)" B
verifier_exact "ca06_couverture_exacte : chaque section menée une fois : code 0, aucune ligne (ni TESTS OK ni VERIFY OK)" 0 "" pa_controle p1 p2
pa_partie omise "$(pa_ok 1 1)" A
verifier_exact "ca06_section_perdue : parties vertes, C menée par aucune : code 1, 1 non menée" 1 "$(pa_incoherent 1 0 0 0 3)" pa_controle omise p2
verifier_exact "ca06_partie_absente_de_la_liste : une seule partie remise sur deux : code 1, 1 non menée" 1 "$(pa_incoherent 1 0 0 0 2)" pa_controle p1
pa_partie double "$(pa_ok 3 2)" B C
verifier_exact "ca06_section_doublee_entre_parties : C menée par deux parties : code 1, 1 en double" 1 "$(pa_incoherent 0 1 0 0 5)" pa_controle p1 double
pa_partie double_interne "$(pa_ok 4 2)" B B
verifier_exact "ca06_section_doublee_dans_une_partie : B menée deux fois par la même : code 1, 1 en double" 1 "$(pa_incoherent 0 1 0 0 6)" pa_controle p1 double_interne
pa_partie inconnue "$(pa_ok 2 2)" B Z
verifier_exact "ca06_section_inconnue : Z n'est pas dans l'index : code 1, 1 inconnue" 1 "$(pa_incoherent 0 0 1 0 4)" pa_controle p1 inconnue
pa_partie melange "TESTS PARTIELS EN ECHEC : 2 sur 7, 3 section(s) sur 3" A A Y Z Z
verifier_exact "ca06_les_trois_a_la_fois : 2 non menées, 1 en double, 2 inconnues (sections distinctes), échecs lus comptés" 1 "$(pa_incoherent 2 1 2 2 7)" pa_controle melange
pa_partie casse "$(pa_ok 2 1)" b
verifier_exact "ca06_texte_exact : « b » n'est pas la section « B » : 1 non menée, 1 inconnue" 1 "$(pa_incoherent 1 0 1 0 4)" pa_controle p1 casse
pa_partie prefixee "$(pa_ok 2 1)" 'B '
verifier_exact "ca06_texte_exact : « B » suivi d'une espace est inconnue" 1 "$(pa_incoherent 1 0 1 0 4)" pa_controle p1 prefixee
pa_reelle() { # pa_reelle <N> : les sorties réelles des N parties de la suite A, B, C, puis leur contrôle
  garde_git pa_reelle || return $?
  local k=0 f=()
  while [ "$k" -lt "$1" ]; do k=$((k + 1)); pa_lancer bash "$pa_abc" --partie "$k/$1" > "$pa_abc/reelle$k" || return 9; f+=("reelle$k"); done
  pa_controle "${f[@]}"
}
verifier_exact "ca06_parties_reelles : les comptes rendus des 2 parties réelles sont acceptés" 0 "" pa_reelle 2
verifier_exact "ca06_parties_reelles : les comptes rendus des 3 parties réelles sont acceptés" 0 "" pa_reelle 3
pa_arretee="$(printf '%s\n' '@section "A"' 'verifier "a1" 0 "" true' '@fi' '@section "B"' 'exit 0' '@fi' | pa_ecrire)"
pa_non_finie() { pa_lancer bash "$pa_arretee" --partie 2/2; }
verifier_exact "ca06_section_non_finie : une section qui arrête sa partie (code 0) ne s'annonce pas menée" 0 "Sélection : 1 section(s) sur 2 (2)
B" pa_non_finie

# Résumé de partie : sans lui, ou hors de sa forme exacte, la couverture exacte ne suffit pas
pa_illisible='TESTS PARTIELS : résumé de partie absent ou illisible'
pa_n=0
for pa_v in '' 'TESTS OK : 3 vérifications' 'VERIFY OK' 'TESTS PARTIELS OK : x vérifications, 2 section(s) sur 3' 'TESTS PARTIELS OK : 1000000000 vérifications, 2 section(s) sur 3' \
  'TESTS PARTIELS EN ECHEC : 3 sur 2, 2 section(s) sur 3' 'TESTS PARTIELS OK : 2 vérifications, 2 section(s) sur 3 et plus' \
  'TESTS PARTIELS EN ECHEC : 0 sur 2, 2 section(s) sur 3 et plus'; do
  pa_n=$((pa_n + 1)); pa_partie "resume$pa_n" "$pa_v" A C
  verifier_exact "ca06_resume_illisible : « $pa_v » : code 1" 1 "$pa_illisible" pa_controle "resume$pa_n" p2
done
pa_partie coupee "$(pa_ok 2 2)"$'\nune ligne après le résumé' A C
verifier_exact "ca06_resume_pas_en_derniere_ligne : résumé valide suivi d'une autre ligne (sortie coupée), couverture exacte : code 1" 1 "$pa_illisible" pa_controle coupee p2
pa_partie borne 'TESTS PARTIELS OK : 999999999 vérifications, 2 section(s) sur 3' A C
verifier_exact "ca06_resume_borne : neuf chiffres : accepté" 0 "" pa_controle borne p2
pa_partie egal 'TESTS PARTIELS EN ECHEC : 2 sur 2, 2 section(s) sur 3' A C
verifier_exact "ca06_resume_borne : autant d'échecs que de vérifications : lisible, couverture exacte" 0 "" pa_controle egal p2
verifier_exact "ca06_incoherent_avant_illisible : couverture mauvaise et résumé illisible : la couverture est annoncée, rien n'est lu de la partie illisible" 1 "$(pa_incoherent 1 0 0 0 0)" pa_controle resume2

# Fichiers remis : lien, absence, dossier : refusés avant lecture ; aucun fichier : usage
pa_refus='run.sh : sortie de partie absente ou illisible'
ln -s p1 "$pa_abc/lien"; mkdir "$pa_abc/dossier"
for pa_v in lien absent dossier; do
  verifier_exact "ca06_sortie_de_partie ($pa_v) : refus, code 1" 1 "$pa_refus" pa_controle "$pa_v" p2
done
verifier_exact "ca06_controle_sans_fichier : usage, code 64" 64 "$(pa_usage "--controler-parties sans fichier")" pa_controle
verifier_exact "ca06_controle_apres_une_option : options incompatibles, code 64" 64 "$(pa_usage "options incompatibles")" pa_lancer bash "$pa_abc" --section A --controler-parties p1
pa_index_illisible="$(printf '%s\n' '@section "A"' '@fi' '@section "A"' '@fi' | pa_ecrire)"
pa_index() { pa_lancer bash "$pa_index_illisible" --controler-parties "$pa_abc/p1" | tail -n 1; }
verifier_exact "ca06_index_illisible : rien n'est annoncé, code 1" 1 "run.sh : index des sections illisible" pa_index

# CS-03 : titres, noms de vérifications et comptes rendus hostiles, dans la répartition, le contrôle de couverture et le récapitulatif
pa_long="$(printf '%100000s' '' | tr ' ' x)"
pa_hostile="$({
  printf '%s\n' '@section "*"' "ko '\$(touch marque)' '\`touch marque\`'" '@fi'
  printf '%s\n' '@section ";touch marque"' "ko '*' ';touch marque'" '@fi'
  printf '@section "T\033[31m"\n'; printf '%s\n' "ko \$'n\\e[31m\\nSECTION MENÉE : Z' \$'r\\e[0m\\nTESTS OK : 999 vérifications'" '@fi'
  printf '@section "%s"\nok "%s"\n@fi\n' "$pa_long" "$pa_long"
} | pa_ecrire)"
pa_hostile_partie() { # pa_hostile_partie <k> : le récapitulatif et le résumé de la partie k sur 2, sa sortie complète gardée dans « sortie<k> » ; code de la partie
  garde_git pa_hostile_partie || return $?
  local code; pa_lancer bash "$pa_hostile" --partie "$1/2" > "$pa_hostile/sortie$1"; code=$?
  sed -n '/^Récapitulatif des échecs (/,$p' "$pa_hostile/sortie$1"; return "$code"
}
verifier_exact "cs03_recapitulatif_partie_1 : sections « * » et « T ESC[31m » : noms et raisons neutralisés, une ligne par échec" 1 "Récapitulatif des échecs (2) :
  - \$(touch marque) : \`touch marque\`
  - n[31m SECTION MENÉE : Z : r[0m TESTS OK : 999 vérifications
TESTS PARTIELS EN ECHEC : 2 sur 2, 2 section(s) sur 4" pa_hostile_partie 1
verifier_exact "cs03_recapitulatif_partie_2 : sections « ;touch marque » et de 100 000 caractères : menées, échec listé" 1 "Récapitulatif des échecs (1) :
  - * : ;touch marque
TESTS PARTIELS EN ECHEC : 1 sur 2, 2 section(s) sur 4" pa_hostile_partie 2
pa_hostile_controle() { pa_lancer bash "$pa_hostile" --controler-parties "$@"; }
verifier_exact "cs03_couverture : titres hostiles comparés en texte exact, une ligne « SECTION MENÉE » glissée dans un nom de vérification ne compte pas" 0 "" pa_hostile_controle sortie1 sortie2
verifier_exact "cs03_couverture : sans la partie 2, ses deux sections sont non menées (« * » n'est pas un motif)" 1 "$(pa_incoherent 2 0 0 2 2)" pa_hostile_controle sortie1
pa_hostile_compte_rendu() { # pa_hostile_compte_rendu : une sortie de partie dont chaque titre annoncé est une charge, sous des noms de fichiers hostiles
  garde_git pa_hostile_compte_rendu || return $?
  printf 'SECTION MENÉE : %s\n' '$(touch marque)' '`touch marque`' ';touch marque' '.*' $'\033[2J' "${pa_long}y" > "$pa_hostile/-v" &&
    printf '\nTESTS PARTIELS OK : 0 vérifications, 0 section(s) sur 4\n' >> "$pa_hostile/-v" && cp "$pa_hostile/sortie1" "$pa_hostile/a=b" || return 9
  pa_hostile_controle -v a=b
}
verifier_exact "cs03_comptes_rendus : cinq titres inconnus comptés, « ;touch marque » reconnu, noms de fichiers « -v » et « a=b » lus comme des fichiers, rien recopié" 1 "$(pa_incoherent 1 0 5 2 2)" pa_hostile_compte_rendu
for pa_v in '$(touch marque)' '`touch marque`'; do
  pa_refuse="$(printf '@section "%s"\n@fi\n' "$pa_v" | pa_ecrire)"
  pa_refus_titre() { pa_lancer bash "$pa_refuse" --partie 1/2 | tail -n 1; }
  verifier_exact "cs03_titre ($pa_v) : index illisible, la partie est refusée avant toute section" 1 "run.sh : index des sections illisible" pa_refus_titre
done
verifier "cs03_aucune_marque : aucun fichier marque dans le dossier temporaire de la suite" 0 "" test -z "$(find "$racine_tmp" -name marque)"
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
