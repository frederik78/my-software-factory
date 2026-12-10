#!/usr/bin/env bash
# Tests de factory/scripts/valider-rapport.sh, rôle relecteur (un fichier de tests par script testé, PRD 022 ; PRD 034, issue 034-01).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "valider-rapport.sh, rôle relecteur (bloc lisible par machine : délimiteurs, genres, CONSTAT, caractères, chemins)" \
  factory/scripts/valider-rapport.sh scripts/valider-rapport.sh factory/scripts/tests/valider-rapport.sh factory/scripts/tests/run.sh; then
# vr_* : rapports fabriqués sous le dossier temporaire de la suite seulement.
vr="$factory/scripts/valider-rapport.sh"
vd="$racine_tmp/valider-rapport"; mkdir -p "$vd"
A='VERDICT: APPROUVÉ'; C='VERDICT: CHANGEMENTS DEMANDÉS'
vr_rap() { # vr_rap <nom> <première ligne> [lignes du bloc...] : $vd/<nom>.md = première ligne, texte libre, DEBUT (ligne 6), lignes du bloc (ligne 7 et suivantes), FIN
  { printf '%s\n\n## Constats\nBLOQUANT : texte libre\n\nRAPPORT-MACHINE DEBUT\n' "$2"; [ "$#" -le 2 ] || printf '%s\n' "${@:3}"; printf 'RAPPORT-MACHINE FIN\n'; } > "$vd/$1.md"
}
vr_res() { # vr_res <arguments du validateur> : « B13@8 B14@9 | dernière ligne de la sortie standard », code du validateur conservé
  local c e o n; "$vr" "$@" > "$vd/o" 2> "$vd/e" < /dev/null; c=$?
  e="$(sed -E 's/^valider-rapport\.sh : ligne ([0-9]+) : ([BV][0-9][0-9]) .+$/\2@\1/' "$vd/e" | tr '\n' ' ')"
  n="$(wc -l < "$vd/o" | tr -d ' ')"; o="$(tail -n 1 "$vd/o")"; [ "$n" = 1 ] || o="$o [sortie standard : $n lignes]"
  printf '%s| %s\n' "$e" "$o"; return "$c"
}
vr_t() { vr_rap "$@"; vr_res relecteur "$vd/$1.md"; } # vr_t <nom> <première ligne> [lignes du bloc...] : fabrique puis valide
vr_c() { local n="$1"; shift; vr_t "$n" "$C" 'VERDICT|CHANGEMENTS DEMANDÉS' "$@"; } # vr_c <nom> <lignes de constats...> : verdict CHANGEMENTS DEMANDÉS (ligne 7) puis les lignes (8 et suivantes)
vr_brut() { # vr_brut <nom> <première ligne> <format printf du bloc> : comme vr_rap, bloc écrit par printf (octets quelconques, NUL compris)
  { printf '%s\n\n## Constats\nBLOQUANT : texte libre\n\nRAPPORT-MACHINE DEBUT\n' "$2"; printf "$3"; printf 'RAPPORT-MACHINE FIN\n'; } > "$vd/$1.md"; vr_res relecteur "$vd/$1.md"
}
vr_borne() { # vr_borne <secondes> <commande...> : la commande, abandonnée (code 124) si elle dure plus que le délai (ouverture bloquante d'un tube, lecture sans fin)
  local d="$1" p i; shift
  "$@" > "$vd/b" 2>&1 < /dev/null & p=$!
  for i in $(seq 1 $((d * 10))); do kill -0 "$p" 2>/dev/null || { wait "$p"; return $?; }; sleep 0.1; done
  kill "$p" 2>/dev/null; wait "$p" 2>/dev/null; return 124
}
vr_texte() { printf "$2" > "$vd/$1.md"; vr_res relecteur "$vd/$1.md"; } # vr_texte <nom> <format printf du rapport entier> : rapport quelconque, puis validation
ok_rel() { printf 'RAPPORT OK relecteur : %s constat\\(s\\), %s avis' "$1" "$2"; }
ref_rel() { printf 'RAPPORT REFUSÉ relecteur : %s erreur\\(s\\)' "$1"; }
sans_controle_sortie() { ! LC_ALL=C grep -q '[[:cntrl:]]' "$vd/o" "$vd/e"; } # ni la sortie standard ni la sortie d'erreur du dernier vr_res ne contiennent de caractère de contrôle

# CA-01 : rapports valides, une forme par rapporteur ; fichier inchangé
vr_rap unique "$C" 'VERDICT|CHANGEMENTS DEMANDÉS' 'CONSTAT|BLOQUANT|src/x/a.sh:42|A03|le garde-fou manque ; ajouter le test' 'CONSTAT|IMPORTANT|src/y.txt:7||message trop bavard' 'CONSTAT|MINEUR|-|A05|nom à revoir'
vr_rap conformite "$C" 'VERDICT|CHANGEMENTS DEMANDÉS' 'CONSTAT|IMPORTANT|a.sh:1||x'
vr_rap qualite "$C" 'VERDICT|CHANGEMENTS DEMANDÉS' 'CONSTAT|MINEUR|b/c.sh:2||x'
vr_rap securite "$A" 'VERDICT|APPROUVÉ'
sum_avant="$(cksum "$vd"/unique.md "$vd"/conformite.md "$vd"/qualite.md "$vd"/securite.md)"
verifier "ca01_code_reviewer_unique : trois constats BLOQUANT, IMPORTANT, MINEUR" 0 "^\| $(ok_rel 3 0)\$" vr_res relecteur "$vd/unique.md"
verifier "ca01_relecteur_conformite : un constat IMPORTANT" 0 "^\| $(ok_rel 1 0)\$" vr_res relecteur "$vd/conformite.md"
verifier "ca01_relecteur_qualite : un constat MINEUR" 0 "^\| $(ok_rel 1 0)\$" vr_res relecteur "$vd/qualite.md"
verifier "ca01_relecteur_securite : aucun constat" 0 "^\| $(ok_rel 0 0)\$" vr_res relecteur "$vd/securite.md"
verifier "ca01_fichier_inchange : rapports identiques après lecture" 0 "" test "$sum_avant" = "$(cksum "$vd"/unique.md "$vd"/conformite.md "$vd"/qualite.md "$vd"/securite.md)"
verifier "ca01_entree_standard : « - » lit le rapport sur l'entrée standard" 0 "^\| $(ok_rel 3 0)\$" sh -c '"$1" relecteur - < "$2" 2>&1 | tail -n 1 | sed "s/^/| /"' _ "$vr" "$vd/unique.md"

# CA-02 : variantes valides v1 à v6
long400="$(head -c 400 /dev/zero | tr '\0' 'x')"
verifier "ca02_v1_constat_minimal : CONSTAT|BLOQUANT|a/b.sh:1||x" 0 "^\| $(ok_rel 1 0)\$" vr_c v1 'CONSTAT|BLOQUANT|a/b.sh:1||x'
verifier "ca02_v2_categorie_A10 : catégorie A10" 0 "^\| $(ok_rel 1 0)\$" vr_c v2 'CONSTAT|BLOQUANT|a/b.sh:1|A10|x'
verifier "ca02_v3_fichier_tiret : constat sans emplacement" 0 "^\| $(ok_rel 1 0)\$" vr_c v3 'CONSTAT|MINEUR|-||x'
verifier "ca02_v4_texte_400_caracteres : borne atteinte" 0 "^\| $(ok_rel 1 0)\$" vr_c v4 "CONSTAT|MINEUR|-||$long400"
verifier "ca02_v5_texte_aucun : un constat, aucune heuristique de mots" 0 "^\| $(ok_rel 1 0)\$" vr_c v5 'CONSTAT|MINEUR|-||aucun test ne couvre CA-03'
verifier "ca02_v6_zero_constat : le verdict seul, zéro constat" 0 "^\| $(ok_rel 0 0)\$" vr_t v6 "$A" 'VERDICT|APPROUVÉ'

# CA-03 : variantes refusées m1 à m12, à la ligne 8 du rapport (deuxième ligne du bloc)
long401="${long400}x"
verifier "ca03_m1_gravite_minuscule : bloquant" 1 "^B13@8 \| $(ref_rel 1)\$" vr_c m1 'CONSTAT|bloquant|a.sh:1||x'
verifier "ca03_m2_gravite_inconnue : GRAVE" 1 "^B13@8 \| $(ref_rel 1)\$" vr_c m2 'CONSTAT|GRAVE|a.sh:1||x'
verifier "ca03_m3_fichier_parent : ../x:1" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c m3 'CONSTAT|MINEUR|../x:1||x'
verifier "ca03_m4_fichier_absolu : /etc/passwd:1" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c m4 'CONSTAT|MINEUR|/etc/passwd:1||x'
verifier "ca03_m5_ligne_zero : a.sh:0" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c m5 'CONSTAT|MINEUR|a.sh:0||x'
verifier "ca03_m6_sans_ligne : a.sh" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c m6 'CONSTAT|MINEUR|a.sh||x'
verifier "ca03_m7_categorie_crochets : [A05]" 1 "^B15@8 \| $(ref_rel 1)\$" vr_c m7 'CONSTAT|MINEUR|a.sh:1|[A05]|x'
verifier "ca03_m8_categorie_inconnue : A11" 1 "^B15@8 \| $(ref_rel 1)\$" vr_c m8 'CONSTAT|MINEUR|a.sh:1|A11|x'
verifier "ca03_m9_texte_vide : texte vide" 1 "^B16@8 \| $(ref_rel 1)\$" vr_c m9 'CONSTAT|MINEUR|a.sh:1||'
verifier "ca03_m10_texte_401_caracteres : un de trop" 1 "^B16@8 \| $(ref_rel 1)\$" vr_c m10 "CONSTAT|MINEUR|a.sh:1||$long401"
verifier "ca03_m11_texte_avec_barre : six champs" 1 "^B08@8 \| $(ref_rel 1)\$" vr_c m11 'CONSTAT|MINEUR|a.sh:1||a|b'
verifier "ca03_m12_quatre_champs : un champ de moins" 1 "^B08@8 \| $(ref_rel 1)\$" vr_c m12 'CONSTAT|MINEUR|a.sh:1|x'

# CA-03 (suite) : texte compté en caractères (pas en octets), chemins et espaces de bord
rep() { local i out=""; for i in $(seq 1 "$2"); do out="$out$1"; done; printf '%s' "$out"; } # rep <texte> <n> : le texte répété n fois
verifier "ca02_texte_accentue_250_caracteres_500_octets : accepté, la borne se compte en caractères" 0 "^\| $(ok_rel 1 0)\$" vr_c ca02acc "CONSTAT|MINEUR|-||$(rep é 250)"
verifier "ca02_texte_accentue_400_caracteres_550_octets : borne atteinte, accepté" 0 "^\| $(ok_rel 1 0)\$" vr_c ca02acc400 "CONSTAT|MINEUR|-||$(rep é 150)$(rep x 250)"
verifier "ca03_texte_accentue_401_caracteres : B16" 1 "^B16@8 \| $(ref_rel 1)\$" vr_c ca03acc401 "CONSTAT|MINEUR|-||é$(rep x 400)"
verifier "ca03_chemin_segment_vide : a//b.sh:1" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c ca03seg 'CONSTAT|MINEUR|a//b.sh:1||x'
verifier "ca03_chemin_se_finit_par_barre : a/:1" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c ca03barre 'CONSTAT|MINEUR|a/:1||x'
verifier "ca03_ligne_zero_de_tete : a.sh:001" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c ca03zero 'CONSTAT|MINEUR|a.sh:001||x'
verifier "ca03_ligne_de_sept_chiffres : a.sh:1234567" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c ca03sept 'CONSTAT|MINEUR|a.sh:1234567||x'
verifier "ca03_ligne_de_six_chiffres : a.sh:999999 accepté" 0 "^\| $(ok_rel 1 0)\$" vr_c ca03six 'CONSTAT|MINEUR|a.sh:999999||x'
verifier "ca03_deux_deux_points : a.sh:1:2" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c ca03deux 'CONSTAT|MINEUR|a.sh:1:2||x'
verifier "ca03_chemin_avec_tiret_au_milieu : a-b.sh:1 accepté" 0 "^\| $(ok_rel 1 0)\$" vr_c ca03tiret 'CONSTAT|MINEUR|a-b.sh:1||x'
verifier "ca03_texte_espace_de_tete : B16" 1 "^B16@8 \| $(ref_rel 1)\$" vr_c ca03esph 'CONSTAT|MINEUR|-|| x'
verifier "ca03_texte_espace_de_fin : B16" 1 "^B16@8 \| $(ref_rel 1)\$" vr_c ca03espf 'CONSTAT|MINEUR|-||x '
verifier "ca03_texte_fait_d_espaces : B16" 1 "^B16@8 \| $(ref_rel 1)\$" vr_c ca03espaces 'CONSTAT|MINEUR|-||   '

# CA-04 : rapport sans bloc, ancien format valide, lignes de gravité dans le texte : B01, aucun repli sur le texte
printf 'VERDICT: CHANGEMENTS DEMANDÉS\n\n## Constats\nBLOQUANT : le garde-fou manque (a.sh:1)\nIMPORTANT : aucun.\nMINEUR : aucun.\n' > "$vd/b1.md"
verifier "ca04_b1_rapport_sans_bloc : B01, aucune ligne lue comme un constat" 1 "^B01@0 \| $(ref_rel 1)\$" vr_res relecteur "$vd/b1.md"

# CA-05 : variantes de bloc b2 à b8 et b12
D='RAPPORT-MACHINE DEBUT\n'; F='RAPPORT-MACHINE FIN\n'; V='VERDICT: APPROUVÉ\n\n'
verifier "ca05_b2_debut_sans_fin : B03" 1 "^B03@0 \| $(ref_rel 1)\$" vr_texte b2 "${V}${D}VERDICT|APPROUVÉ\n"
verifier "ca05_b3_fin_sans_debut : B02" 1 "^B02@0 \| $(ref_rel 1)\$" vr_texte b3 "${V}VERDICT|APPROUVÉ\n${F}"
verifier "ca05_b4_deux_blocs : B02 et B03, aucun bloc retenu" 1 "^B02@7 B03@9 \| $(ref_rel 2)\$" vr_texte b4 "${V}${D}VERDICT|APPROUVÉ\n${F}\n${D}VERDICT|APPROUVÉ\n${F}"
verifier "ca05_b5_bloc_cite_puis_vrai : le refus vise le bloc cité (B02), aucun des deux retenus" 1 "^B02@9 B03@11 \| $(ref_rel 2)\$" vr_texte b5 "${V}"'```\n'"${D}VERDICT|APPROUVÉ\n${F}"'```\n\n'"${D}VERDICT|APPROUVÉ\n${F}"
verifier "ca05_b6_texte_apres_la_fin : B04 à la première ligne non vide" 1 "^B04@8 \| $(ref_rel 1)\$" vr_texte b6 "${V}${D}VERDICT|APPROUVÉ\n${F}\n\nautre chose\n\n"
verifier "ca05_b6_lignes_vides_apres_la_fin : permises" 0 "^\| $(ok_rel 0 0)\$" vr_texte b6v "${V}${D}VERDICT|APPROUVÉ\n${F}\n\n\n"
verifier "ca05_b7_bloc_vide : B05" 1 "^B05@3 \| $(ref_rel 1)\$" vr_texte b7 "${V}${D}${F}"
verifier "ca05_b8_ligne_vide_dans_le_bloc : B06" 1 "^B06@5 \| $(ref_rel 1)\$" vr_texte b8 "${V}${D}VERDICT|APPROUVÉ\n\n${F}"
verifier "ca05_b12_crlf_en_fin_de_ligne : B09" 1 "^B09@4 \| $(ref_rel 1)\$" vr_texte b12 "${V}${D}VERDICT|APPROUVÉ\r\n${F}"
verifier "ca05_b12_rapport_entier_en_crlf : refusé, délimiteurs non reconnus (B01)" 1 "^B01@0 \| $(ref_rel 1)\$" vr_texte b12c 'VERDICT: APPROUVÉ\r\n\r\nRAPPORT-MACHINE DEBUT\r\nVERDICT|APPROUVÉ\r\nRAPPORT-MACHINE FIN\r\n'

# CA-06 : verdict du bloc et première ligne
verifier "ca06_b9_deux_verdicts : B07" 1 "^B07@8 \| $(ref_rel 1)\$" vr_t b9 "$A" 'VERDICT|APPROUVÉ' 'VERDICT|APPROUVÉ'
verifier "ca06_b10_verdict_different_de_la_premiere_ligne : B12" 1 "^B12@7 \| $(ref_rel 1)\$" vr_t b10 "$C" 'VERDICT|APPROUVÉ'
verifier "ca06_b11_verdict_en_minuscules : B12" 1 "^B12@7 \| $(ref_rel 1)\$" vr_t b11 "$A" 'VERDICT|approuvé'
verifier "ca06_premiere_ligne_sans_verdict : B12" 1 "^B12@1 \| $(ref_rel 1)\$" vr_t pl 'Rapport de revue' 'VERDICT|APPROUVÉ'
verifier "ca06_bloc_sans_verdict : B12" 1 "^B12@6 \| $(ref_rel 1)\$" vr_t sv "$A" 'CONSTAT|MINEUR|-||x'
verifier "ca06_valeur_inconnue_dans_le_bloc : B12" 1 "^B12@7 \| $(ref_rel 1)\$" vr_t vi "$A" 'VERDICT|BIEN'
verifier "ca06_verdict_egal_approuve : accepté" 0 "^\| $(ok_rel 0 0)\$" vr_t ea "$A" 'VERDICT|APPROUVÉ'
verifier "ca06_verdict_egal_changements : accepté" 0 "^\| $(ok_rel 1 0)\$" vr_t ec "$C" 'VERDICT|CHANGEMENTS DEMANDÉS' 'CONSTAT|MINEUR|-||x'
verifier "ca06_genre_inconnu : B07" 1 "^B07@8 \| $(ref_rel 1)\$" vr_c gi 'COMMITS|1'
verifier "ca06_genre_en_minuscules : B07" 1 "^B07@8 \| $(ref_rel 1)\$" vr_c gm 'constat|MINEUR|-||x'

# CA-06 (suite) : première ligne lue à la lettre du PRD (« égale la première ligne VERDICT: ») ; comportement figé, écart avec lib-verdict.sh à trancher
verifier "ca06_premiere_ligne_en_minuscules : verdict: approuvé refusé (B12)" 1 "^B12@1 \| $(ref_rel 1)\$" vr_t pl1 'verdict: approuvé' 'VERDICT|APPROUVÉ'
verifier "ca06_premiere_ligne_espace_avant_deux_points : VERDICT : APPROUVÉ refusé (B12)" 1 "^B12@1 \| $(ref_rel 1)\$" vr_t pl2 'VERDICT : APPROUVÉ' 'VERDICT|APPROUVÉ'
verifier "ca06_premiere_ligne_en_crlf : refusée (B12)" 1 "^B12@7 \| $(ref_rel 1)\$" vr_t pl3 "$(printf 'VERDICT: APPROUVÉ\r')" 'VERDICT|APPROUVÉ'
verifier "ca06_deux_lignes_verdict_dans_le_texte : acceptées (verdict-revue.sh rendrait INCONNU)" 0 "^\| $(ok_rel 0 0)\$" vr_texte pl4 "${V}VERDICT: CHANGEMENTS DEMANDÉS\n\n${D}VERDICT|APPROUVÉ\n${F}"

# CS-01 : texte hostile lu comme du texte ; rien n'est exécuté ni créé ; ligne de 10 000 caractères refusée (B10)
mkdir -p "$vd/cs01"
long10k="$(head -c 10000 /dev/zero | tr '\0' 'y')"
vr_rap cs01 "$C" 'VERDICT|CHANGEMENTS DEMANDÉS' 'CONSTAT|MINEUR|-||$(touch pwned)' 'CONSTAT|MINEUR|-||`touch pwned`' 'CONSTAT|MINEUR|-||*' 'CONSTAT|MINEUR|-||${HOME}' 'CONSTAT|MINEUR|-||; rm -rf x' 'CONSTAT|MINEUR|-||-n' 'CONSTAT|MINEUR|-||.*(' 'CONSTAT|MINEUR|-||a\nb\0c'
vr_rap cs01l "$C" 'VERDICT|CHANGEMENTS DEMANDÉS' "CONSTAT|MINEUR|-||$long10k"
cs01_dans() { (cd "$vd/cs01" && vr_res relecteur "$1"); } # le dossier de lancement ne contient rien : un fichier créé s'y verrait
verifier "cs01_texte_hostile_accepte_comme_texte : huit constats lus littéralement" 0 "^\| $(ok_rel 8 0)\$" cs01_dans "$vd/cs01.md"
verifier "cs01_ligne_de_10000_caracteres : B10" 1 "^B10@8 \| $(ref_rel 1)\$" cs01_dans "$vd/cs01l.md"
verifier "cs01_aucun_fichier_cree : ni pwned ni autre fichier" 0 "" test -z "$(ls -A "$vd/cs01")"

# CS-02 : un bloc cité n'est jamais « le premier retenu » ; un délimiteur indenté n'en est pas un
verifier "cs02_faux_bloc_cite_puis_vrai : B02 et B03, verdict non relevé" 1 "^B02@9 B03@12 \| $(ref_rel 2)\$" vr_texte cs02a "VERDICT: CHANGEMENTS DEMANDÉS\n\n"'```\n'"${D}VERDICT|APPROUVÉ\n${F}"'```\n\n'"${D}VERDICT|CHANGEMENTS DEMANDÉS\nCONSTAT|BLOQUANT|-||x\n${F}"
verifier "cs02_vrai_bloc_puis_faux_cite : B02 et B03" 1 "^B02@9 B03@11 \| $(ref_rel 2)\$" vr_texte cs02b "VERDICT: CHANGEMENTS DEMANDÉS\n\n${D}VERDICT|CHANGEMENTS DEMANDÉS\nCONSTAT|BLOQUANT|-||x\n${F}"'\n```\n'"${D}VERDICT|APPROUVÉ\n${F}"'```\n'
verifier "cs02_faux_bloc_indente_seulement : pas un bloc, le vrai bloc est seul pris en compte" 0 "^\| $(ok_rel 1 0)\$" vr_texte cs02c "VERDICT: CHANGEMENTS DEMANDÉS\n\n    RAPPORT-MACHINE DEBUT\n    VERDICT|APPROUVÉ\n    RAPPORT-MACHINE FIN\n\n${D}VERDICT|CHANGEMENTS DEMANDÉS\nCONSTAT|BLOQUANT|-||x\n${F}"
verifier "cs02_faux_bloc_cite_en_citation : ligne « > » non retenue, vrai bloc seul" 0 "^\| $(ok_rel 1 0)\$" vr_texte cs02d "VERDICT: CHANGEMENTS DEMANDÉS\n\n> RAPPORT-MACHINE DEBUT\n> VERDICT|APPROUVÉ\n> RAPPORT-MACHINE FIN\n\n${D}VERDICT|CHANGEMENTS DEMANDÉS\nCONSTAT|BLOQUANT|-||x\n${F}"

# CS-03 : caractères interdits dans chaque champ, un cas par caractère ; la sortie ne contient aucun caractère de contrôle ni morceau du rapport
cs03_chars=(
  'esc|\033[31m' 'cr|\r' 'tab|\t' 'nul|\0' 'c1_u0085|\302\205' 'u2028|\342\200\250' 'u2029|\342\200\251' 'u202e|\342\200\256' 'u2066|\342\201\246'
  'u200f|\342\200\217' 'u061c|\330\234' 'del|\177' 'utf8_invalide|\377' 'utf8_tronque|\342\200'
)
cs03_champs=('gravite|CONSTAT|MINEUR%s|-||x\n' 'fichier|CONSTAT|MINEUR|a%s.sh:1||x\n' 'categorie|CONSTAT|MINEUR|-|A%s|x\n' 'texte|CONSTAT|MINEUR|-||a%sb\n')
for cs03_c in "${cs03_chars[@]}"; do
  for cs03_f in "${cs03_champs[@]}"; do
    cs03_ligne="${cs03_f#*|}"; cs03_ligne="${cs03_ligne//%s/${cs03_c#*|}}"
    verifier "cs03_${cs03_c%%|*}_dans_${cs03_f%%|*} : B09" 1 "^B09@8 \| $(ref_rel 1)\$" vr_brut "cs03_${cs03_c%%|*}_${cs03_f%%|*}" "$C" "VERDICT|CHANGEMENTS DEMANDÉS\n${cs03_ligne}"
  done
  verifier "cs03_${cs03_c%%|*}_dans_verdict : B09" 1 "^B09@7 \| $(ref_rel 1)\$" vr_brut "cs03_${cs03_c%%|*}_verdict" "$C" "VERDICT|CHANGEMENTS${cs03_c#*|} DEMANDÉS\n"
done
verifier "cs03_sortie_sans_caractere_de_controle : aucun caractère de contrôle en sortie après un refus B09" 0 "" sans_controle_sortie
verifier "cs03_sortie_sans_morceau_du_rapport : ni genre, ni gravité, ni texte recopiés" 0 "" test "$(cat "$vd/o" "$vd/e" | grep -c -E 'CONSTAT|MINEUR|CHANGEMENTS|libre')" = 0
cs03_lignes=""; for cs03_i in $(seq 1 25); do cs03_lignes="${cs03_lignes}CONSTAT|bloquant|a.sh:1||x\n"; done
vr_brut cs03_vingt "$C" "VERDICT|CHANGEMENTS DEMANDÉS\n${cs03_lignes}" > "$vd/cs03-sortie" || true
verifier "cs03_vingt_erreurs_au_plus : 20 lignes d'erreur et la mention, total de 25 à la dernière ligne" 0 "" test "$(wc -l < "$vd/e" | tr -d ' ')" = 21 -a "$(tail -n 1 "$vd/e")" = 'valider-rapport.sh : … 20 premières erreurs seulement' -a "$(cat "$vd/o")" = "RAPPORT REFUSÉ relecteur : 25 erreur(s)"

# CS-05 : le chemin d'un CONSTAT est une chaîne ; jamais ouvert
verifier "cs05_parent_relatif : ../../etc/passwd:1" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c cs05a 'CONSTAT|MINEUR|../../etc/passwd:1||x'
verifier "cs05_chemin_absolu : /etc/passwd:1" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c cs05b 'CONSTAT|MINEUR|/etc/passwd:1||x'
verifier "cs05_tiret_de_tete : -rf:1" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c cs05c 'CONSTAT|MINEUR|-rf:1||x'
verifier "cs05_segment_parent_au_milieu : a/../b:1" 1 "^B14@8 \| $(ref_rel 1)\$" vr_c cs05d 'CONSTAT|MINEUR|a/../b:1||x'
mkdir -p "$vd/cs05"; ln -sf /etc/hosts "$vd/cs05/lien.sh"; mkfifo "$vd/cs05/tube.sh"
vr_rap cs05 "$C" 'VERDICT|CHANGEMENTS DEMANDÉS' 'CONSTAT|MINEUR|lien.sh:1||x' 'CONSTAT|MINEUR|tube.sh:1||x' 'CONSTAT|MINEUR|cs05/lien.sh:1||x'
cs05_dans() { (cd "$vd" && vr_borne 5 "$vr" relecteur "$vd/cs05.md"); } # un tube sans écrivain bloquerait toute ouverture : code 124 si le validateur ouvrait un fichier d'un CONSTAT
verifier "cs05_lien_et_tube_non_ouverts : chemins valides lus comme des chaînes, sans blocage" 0 "" cs05_dans
verifier "cs05_lien_et_tube_sortie : trois constats acceptés" 0 "$(ok_rel 3 0)" cat "$vd/b"

# Usage et bornes (extraits des critères CA-09 et CA-10, couverts en entier par l'issue 034-02)
verifier "ca10_role_inconnu : 64" 64 "" "$vr" inconnu "$vd/unique.md"
verifier "ca10_fichier_absent : 64" 64 "" "$vr" relecteur "$vd/absent.md"
verifier "ca10_argument_manquant : 64" 64 "" "$vr" relecteur
verifier "ca10_aucun_argument : 64" 64 "" "$vr"
verifier "ca10_option_inconnue : 64" 64 "" "$vr" --inconnue relecteur "$vd/unique.md"
verifier "ca10_dossier_au_lieu_du_fichier : 64" 64 "" "$vr" relecteur "$vd"
vr_n() { # vr_n <nom> <nombre de lignes du bloc> : verdict CHANGEMENTS DEMANDÉS puis des constats, sans limite de ligne de commande
  { printf '%s\n\n## Constats\nBLOQUANT : texte libre\n\nRAPPORT-MACHINE DEBUT\nVERDICT|CHANGEMENTS DEMANDÉS\n' "$C"; yes 'CONSTAT|MINEUR|-||x' | head -n "$(($2 - 1))"; printf 'RAPPORT-MACHINE FIN\n'; } > "$vd/$1.md"
}
cs09_l600="CONSTAT|MINEUR|$(head -c 181 /dev/zero | tr '\0' 'a'):1||${long400}" # 15 + 183 + 2 + 400 = 600 octets, un CONSTAT valide
vr_rap l600 "$C" 'VERDICT|CHANGEMENTS DEMANDÉS' "$cs09_l600"
vr_rap l601 "$C" 'VERDICT|CHANGEMENTS DEMANDÉS' "${cs09_l600/:1||/a:1||}"
vr_n n250 250; vr_n n251 251
verifier "ca09_ligne_de_600_octets : acceptée" 0 "^\| $(ok_rel 1 0)\$" vr_res relecteur "$vd/l600.md"
verifier "ca09_ligne_de_601_octets : B10" 1 "^B10@8 \| $(ref_rel 1)\$" vr_res relecteur "$vd/l601.md"
verifier "ca09_bloc_de_250_lignes : accepté" 0 "^\| $(ok_rel 249 0)\$" vr_res relecteur "$vd/n250.md"
verifier "ca09_bloc_de_251_lignes : B11" 1 "B11@" vr_res relecteur "$vd/n251.md"
head -c 1300000 /dev/zero | tr '\0' 'a' > "$vd/gros.md"
verifier "ca09_rapport_de_plus_de_1_mio : B11, sans lecture complète" 1 "^B11@0 \| $(ref_rel 1)\$" vr_res relecteur "$vd/gros.md"
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
