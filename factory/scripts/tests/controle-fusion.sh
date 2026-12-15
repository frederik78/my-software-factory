#!/usr/bin/env bash
# Tests de factory/scripts/controle-fusion.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "controle-fusion.sh : fusion dans develop contrôlée avant et après, comparaison par clé, refus et sorties sûres (PRD 018, issue 018-01)" \
  backlog.md docs/issues/018-93-x.md docs/issues/018-93-x.md.bak factory/scripts/controle-fusion.sh factory/scripts/lib-besoins.sh \
  factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh \
  factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table scripts/controle-fusion.sh \
  scripts/statuts.sh; then
# Assistants de la section. Les hooks pre-merge-commit et pre-commit sont posés par le test (leur installation est l'issue 018-03) ; les fusions sont réelles (git merge).

# ca01 : une branche sans erreur nouvelle est fusionnée, avec la ligne de succès
cf_depot
verifier "ca01_fusion_acceptee : le dépôt de départ n'a aucune erreur de statut" 0 "^STATUTS : 0 erreur" scripts/statuts.sh
cf_branche feat/cf-legal bs_issue 018-91 "En revue" F-02 feat/b
cf_fusion feat/cf-legal
verifier "ca01_fusion_acceptee : issue En cours -> En revue : commit de fusion créé (deux parents), code 0, ligne « $cf_ok (0 déjà présente(s)) » sur la sortie d'erreur" 0 "" \
  test "$cf_code|$([ "$cf_apres" != "$cf_avant" ] && git rev-parse -q --verify HEAD^2 >/dev/null && echo fusion)|$(grep -cxF "$cf_ok (0 déjà présente(s))" <<<"$cf_err")" = "0|fusion|1"

# ca02 : le cas de F-37 (besoin Spécifié sans PRD) est refusé, la fusion reste en suspens
cf_depot
cf_branche feat/cf-f37 cf_backlog_modifier "$cf_e06_f01"
cf_fusion feat/cf-f37
cf_refus_attendu 1 <<<"$cf_e06_f01_ligne" > "$racine_tmp/cf.attendu"
verifier "ca02_fusion_refusee : F-01 passé à Spécifié sans PRD : code de git merge non nul, aucun commit (HEAD inchangé), fusion en suspens (MERGE_HEAD présent)" 0 "" \
  test "$([ "$cf_code" -ne 0 ] && echo refus)|$([ "$cf_apres" = "$cf_avant" ] && echo inchange)|$(git rev-parse -q --verify MERGE_HEAD >/dev/null && echo suspens)" = "refus|inchange|suspens"
verifier "ca02_fusion_refusee : message exact (« STATUTS FUSION REFUSÉE : 1 nouvelle(s) erreur(s) de statut », la ligne E06 de F-01, les deux lignes de RG-09)" 0 "" diff "$racine_tmp/cf.attendu" <(cf_refus_lu)
verifier "ca02_fusion_refusee : git merge --abort réussit ensuite et rend develop intact" 0 "" test "$(gd_ merge --abort >/dev/null 2>&1 && echo annule)|$(git rev-parse HEAD)|$(git status --porcelain | wc -l | tr -d ' ')" = "annule|$cf_avant|0"

cf_besoin_ajouter() { garde_ecriture cf_besoin_ajouter || return $?; printf '| %s | B | P1 | %s | | |\n' "$1" "$2" >> backlog.md; } # cf_besoin_ajouter <id> <statut> : une ligne de besoin sans PRD à la fin du tableau

# ca03 : une erreur déjà présente dont seul le texte change n'est pas nouvelle (clé = code et objet)
cf_depot
cf_develop cf_backlog_modifier 's/| F-02 | B | P1 | En cours |/| F-02 | B | P1 | Spécifié |/'
verifier "ca03_meme_cle : develop porte E07 sur F-02 (motif : l'issue 018-91 est démarrée)" 1 "^ERREUR E07 besoin F-02 : .*l'issue 018-91 est démarrée" scripts/statuts.sh
cf_ca03() { bs_issue 018-91 "À faire" F-02; bs_issue 018-92 "En cours" F-02 feat/b; }
cf_branche feat/cf-motif cf_ca03
cf_fusion feat/cf-motif
verifier "ca03_meme_cle : motif de E07 changé sans nouvelle clé : fusion acceptée, « (1 déjà présente(s)) »" 0 "" cf_acceptee 1
verifier "ca03_meme_cle : le cas est réel, develop fusionné porte E07 sur F-02 avec le nouveau motif (l'issue 018-92 est démarrée)" 1 "^ERREUR E07 besoin F-02 : .*l'issue 018-92 est démarrée" scripts/statuts.sh

# ca04 : une erreur qui en remplace une autre sur le même objet avec un autre code est nouvelle ; une erreur supprimée ne bloque pas
cf_depot
cf_develop cf_besoin_ajouter F-03 Inconnu
verifier "ca04_autre_code : develop porte E05 sur F-03" 1 "^ERREUR E05 besoin F-03 : " scripts/statuts.sh
cf_branche feat/cf-e06 cf_backlog_modifier 's/| F-03 | B | P1 | Inconnu |/| F-03 | B | P1 | Spécifié |/'
cf_branche feat/cf-sans-erreur cf_backlog_modifier 's/| F-03 | B | P1 | Inconnu |/| F-03 | B | P1 | À faire |/'
cf_fusion feat/cf-e06
verifier "ca04_autre_code : F-03 passe de E05 à E06 : fusion refusée, seule « ERREUR E06 besoin F-03 : … » est listée" 0 "" cf_refusee 1 <<<'ERREUR E06 besoin F-03 : statut Spécifié sans PRD valide (colonne PRD vide)'
gd_ merge --abort
cf_fusion feat/cf-sans-erreur
verifier "ca04_erreur_supprimee : la branche supprime E05 sans rien ajouter : fusion acceptée, « (0 déjà présente(s)) »" 0 "" cf_acceptee 0

# ca05 : les avis ne comptent pas
cf_depot
cf_ca05() { garde_ecriture cf_ca05 || return $?; bs_issue 018-93 "À faire" F-02; sed -i.bak 's/^depend_de: \[\]$/depend_de: [999-99]/' docs/issues/018-93-x.md && rm -f docs/issues/018-93-x.md.bak; }
cf_branche feat/cf-avis cf_ca05
cf_fusion feat/cf-avis
verifier "ca05_avis_ignores : la branche n'ajoute qu'un avis A10 (dépendance inconnue) : fusion acceptée, « (0 déjà présente(s)) »" 0 "" cf_acceptee 0
verifier "ca05_avis_ignores : le cas est réel, develop fusionné porte l'avis A10 de 018-93 et aucune erreur" 0 "" test "$(scripts/statuts.sh | grep -c -e '^AVIS A10 issue 018-93 : ' -e '^STATUTS : 0 erreur')" = 2

# ca06 : mêmes références Git avant et après (RG-03) ; l'arbre de travail ne compte pas (RG-04)
cf_depot
cf_develop bs_issue 018-91 "En revue" F-02 feat/018-91-x
git branch feat/018-91-x
cf_ca06() { bs_issue 018-91 Fait F-02 feat/018-91-x; cf_backlog_modifier 's/| F-02 | B | P1 | En cours |/| F-02 | B | P1 | En revue |/'; }
git checkout -q feat/018-91-x && cf_ca06 && gd_ add -A && gd_ commit -q -m "018-91 Fait, F-02 En revue"; git checkout -q develop
cf_fusion feat/018-91-x
verifier "ca06_memes_references : dernière issue de F-02 passée à Fait sur sa branche, F-02 En revue : fusion acceptée (la branche n'est pas encore fusionnée pour statuts.sh)" 0 "" cf_acceptee 0
verifier "ca06_memes_references : le cas est réel, après la fusion develop porte E07 « attendu : Fait » sur F-02" 1 "^ERREUR E07 besoin F-02 : .*\(attendu : Fait\)" scripts/statuts.sh
cf_depot
cf_branche feat/cf-legal bs_issue 018-91 "En revue" F-02 feat/b
cf_backlog_modifier "$cf_e06_f01"
verifier "ca06_arbre_ignore : la modification non indexée de backlog.md donnerait E06 sur F-01" 1 "^ERREUR E06 besoin F-01 : " scripts/statuts.sh
cf_fusion feat/cf-legal
verifier "ca06_arbre_ignore : fusion d'une branche sans erreur avec cette modification non indexée : acceptée, « (0 déjà présente(s)) », modification conservée" 0 "" \
  test "$(cf_acceptee 0 && echo acceptee)|$(git diff --name-only)" = "acceptee|backlog.md"

# ca07 : les deux lancements utilisent le statuts.sh de l'état après (RG-05)
cf_e99='  while IFS="|" read -r _ id _ _ st _; do [ "$st" = " En clarification " ] && constat_ajouter ERREUR E99 1 0 "besoin ${id// /}" "vérification ajoutée"; done < backlog.md'
cf_statuts_e99() { # cf_statuts_e99 : statuts.sh reçoit une vérification de plus (E99 sur chaque besoin En clarification)
  awk -v l="$cf_e99" '$0 == "  constats_rendre" { print l } { print }' factory/scripts/statuts.sh > "$racine_tmp/cf.statuts" && cat "$racine_tmp/cf.statuts" > factory/scripts/statuts.sh
}
cf_ca07() { cf_statuts_e99 && cf_besoin_ajouter F-04 "En clarification"; }
cf_depot
cf_branche feat/cf-verif cf_statuts_e99
cf_branche feat/cf-verif-donnees cf_ca07
cf_fusion feat/cf-verif
verifier "ca07_statuts_apres : statuts.sh de la branche signale E99 sur F-01, déjà présent dans develop : fusion acceptée, « (1 déjà présente(s)) »" 0 "" cf_acceptee 1
verifier "ca07_statuts_apres : le cas est réel, develop fusionné porte E99 sur F-01" 1 "^ERREUR E99 besoin F-01 : vérification ajoutée" scripts/statuts.sh
cf_depot
cf_branche feat/cf-verif-donnees cf_ca07
cf_fusion feat/cf-verif-donnees
verifier "ca07_statuts_apres : même branche dont les données ajoutent F-04 En clarification : fusion refusée, seule « ERREUR E99 besoin F-04 : … » est listée" 0 "" cf_refusee 1 <<<'ERREUR E99 besoin F-04 : vérification ajoutée'

# ca08 : au plus 50 erreurs nouvelles listées, dans l'ordre de statuts.sh, puis « … et <m> autre(s) »
cf_besoins_specifies() { local i; for i in $(seq 101 "$1"); do cf_besoin_ajouter "F-$i" "Spécifié"; done; } # cf_besoins_specifies <dernier> : F-101 à F-<dernier> Spécifié sans PRD
cf_e06_attendues() { local i; for i in $(seq 101 "$1"); do printf 'ERREUR E06 besoin F-%s : statut Spécifié sans PRD valide (colonne PRD vide)\n' "$i"; done; } # lignes E06 attendues de F-101 à F-<dernier>
cf_depot
cf_branche feat/cf-60 cf_besoins_specifies 160
cf_branche feat/cf-50 cf_besoins_specifies 150
cf_fusion feat/cf-60
verifier "ca08_cinquante_au_plus : 60 erreurs nouvelles : refus « 60 nouvelle(s) », les 50 premières (F-101 à F-150) dans l'ordre puis « … et 10 autre(s) »" 0 "" cf_refusee 60 < <(cf_e06_attendues 150; printf '… et 10 autre(s)\n')
gd_ merge --abort
cf_fusion feat/cf-50
verifier "ca08_cinquante_au_plus : borne, 50 erreurs nouvelles : les 50 listées, sans ligne « … et »" 0 "" cf_refusee 50 < <(cf_e06_attendues 150)

# Doubles de statuts.sh (posés dans factory/scripts/statuts.sh, que vise le lien scripts/statuts.sh) pour CS-01 à CS-03.
cf_double_backlog() { # cf_double_backlog : statuts.sh double, une ligne ERREUR E06 par besoin Spécifié, l'identifiant recopié tel quel (octets bruts)
  garde_ecriture cf_double_backlog || return $?
  cat > factory/scripts/statuts.sh <<'SH'
#!/usr/bin/env bash
cd "$(dirname "$0")/.." || exit 1
n=0
while IFS='|' read -r _ id _ _ st _; do
  [ "$st" = " Spécifié " ] || continue
  printf 'ERREUR E06 besoin %s : brut\n' "${id# }"; n=$((n + 1))
done < backlog.md
echo "STATUTS : $n erreur(s), 0 avis"; [ "$n" -eq 0 ]
SH
}
# cf_hors_controle <texte> : nombre de caractères de contrôle hors fins de ligne (ASCII 0 à 31 et 127, C1 en UTF-8, contrôles bidirectionnels U+200E/F, U+202A à U+202E, U+2066 à U+2069)
cf_hors_controle() { printf '%s' "$1" | LC_ALL=C awk '{ n += gsub(/[\001-\037\177]|\302[\200-\237]|\342\200[\216\217\252-\256]|\342\201[\246-\251]/, "") } END { print n + 0 }'; }
# cf_plus_longue <texte> : longueur en caractères UTF-8 de la plus longue ligne (les octets de suite 0x80 à 0xBF ne comptent pas)
cf_plus_longue() { printf '%s\n' "$1" | LC_ALL=C awk '{ l = $0; n = length(l) - gsub(/[\200-\277]/, "", l); if (n > m) m = n } END { print m + 0 }'; }

# cs01 : identifiant de besoin fait de séquences d'échappement, d'un retour chariot, de C1 et d'un contrôle bidirectionnel, recopié brut par statuts.sh
cf_hostile="F-$(printf '\033[31mROUGE\033]0;titre\007\rEFFACE\302\233\342\200\256')$(printf 'A%.0s' $(seq 1 400))"
cf_cs01() { cf_double_backlog && cf_besoin_ajouter "$cf_hostile" "Spécifié"; }
cf_depot
cf_branche feat/cf-echappement cf_cs01
cf_fusion feat/cf-echappement
verifier "cs01_sortie_neutralisee : la fusion est refusée (1 nouvelle erreur) et le cas est réel (la sortie brute du double contient ESC et CR)" 0 "" \
  test "$cf_code|$(grep -cxF 'STATUTS FUSION REFUSÉE : 1 nouvelle(s) erreur(s) de statut' <<<"$cf_err")|$(git show feat/cf-echappement:backlog.md | LC_ALL=C grep -c "$(printf '\033\\[31m')")" = "1|1|1"
verifier "cs01_sortie_neutralisee : aucun caractère de contrôle dans la sortie de la fusion, hors fins de ligne (ESC, BEL, CR, C1, bidi retirés ou remplacés)" 0 "" test "$(cf_hors_controle "$cf_err")" = 0
verifier "cs01_sortie_neutralisee : chaque ligne fait 300 caractères au plus (identifiant de 400 caractères)" 0 "" test "$(cf_plus_longue "$cf_err")" -le 300
verifier "cs01_sortie_neutralisee : la ligne listée garde le texte lisible (séquences retirées, retour chariot remplacé par une espace)" 0 "" \
  test "$(grep -c '^ERREUR E06 besoin F-\[31mROUGE\]0;titre EFFACEAAAA' <<<"$cf_err")" = 1

# cs03 : une ligne ERREUR de plus de 10 000 caractères : le contrôle conclut selon la clé, la ligne affichée est tronquée à 300 caractères
cf_long="$(printf 'x%.0s' $(seq 1 10001))"
cf_cs03() { cf_double_fichier && cf_erreurs "ERREUR E06 besoin F-01 : court"; } # develop : le double et une erreur déjà présente sur F-01
cf_depot
cf_develop cf_cs03
cf_branche feat/cf-long-meme-cle cf_erreurs "ERREUR E06 besoin F-01 : $cf_long"
cf_fusion feat/cf-long-meme-cle
verifier "cs03_ligne_longue : même clé, texte de 10 001 caractères : fusion acceptée, sortie d'erreur réduite à la ligne de succès (aucune erreur du shell)" 0 "" \
  test "$(cf_acceptee 1 && echo acceptee)|$cf_err" = "acceptee|$cf_ok (1 déjà présente(s))"
cf_depot
cf_develop cf_cs03
cf_branche feat/cf-long-nouvelle cf_erreurs "ERREUR E06 besoin F-01 : court" "ERREUR E06 besoin F-02 : $cf_long"
cf_fusion feat/cf-long-nouvelle
verifier "cs03_ligne_longue : clé nouvelle, texte de 10 001 caractères : refus, ligne tronquée à 300 caractères (274 x puis « … »), aucune erreur du shell" 0 "" \
  cf_refusee 1 <<<"ERREUR E06 besoin F-02 : $(printf 'x%.0s' $(seq 1 274))…"

# cs02 : objets hostiles ($(…), accents graves, ;, *, .*) : jamais évalués, comparés littéralement (F-1. n'est pas F-10, * ne couvre rien)
cf_cs02_hostile='ERREUR E06 besoin $(touch pwned) `touch pwned` : $(touch pwned); touch pwned'
cf_cs02_develop() { cf_double_fichier && cf_erreurs 'ERREUR E06 besoin F-1. : x' 'ERREUR E06 besoin * : x' 'ERREUR E06 besoin .* : x' 'ERREUR E06 besoin a;touch pwned : x'; }
cf_depot
cf_develop cf_cs02_develop
cf_branche feat/cf-hostile cf_erreurs 'ERREUR E06 besoin F-10 : x' 'ERREUR E06 besoin * : x' 'ERREUR E06 besoin .* : x' 'ERREUR E06 besoin a;touch pwned : x' 'ERREUR E06 besoin F-1* : x' "$cf_cs02_hostile"
mkdir -p "$racine_tmp/cf-tmpdir"
TMPDIR="$racine_tmp/cf-tmpdir" cf_fusion feat/cf-hostile
verifier "cs02_comparaison_litterale : « E06 besoin F-1. » avant, « E06 besoin F-10 » après : erreur nouvelle ; les clés *, .* et « a;touch pwned » déjà présentes ne couvrent rien d'autre, « F-1* » après n'est pas « F-1. » ; refus listant F-10, F-1* et l'objet hostile tels quels" 0 "" \
  cf_refusee 3 <<<"ERREUR E06 besoin F-10 : x
ERREUR E06 besoin F-1* : x
$cf_cs02_hostile"
verifier "cs02_comparaison_litterale : aucun fichier pwned créé (dépôt, dossier temporaire du contrôle, dossier de la suite)" 0 "" test -z "$(find "$racine_tmp" -name pwned)"

# ca03 (RG-06) : plusieurs erreurs de même clé comptent comme une seule clé, avant comme après
cf_ca03_repetee() { cf_double_fichier && cf_erreurs 'ERREUR E06 besoin F-01 : un' 'ERREUR E06 besoin F-01 : deux'; } # develop : deux lignes de la clé E06 besoin F-01
cf_depot
cf_develop cf_ca03_repetee
cf_branche feat/cf-repetee-deja cf_erreurs 'ERREUR E06 besoin F-01 : trois' 'ERREUR E06 besoin F-01 : quatre'
cf_fusion feat/cf-repetee-deja
verifier "ca03_cle_repetee : deux lignes de la clé E06 besoin F-01 avant et après : fusion acceptée, « (1 déjà présente(s)) »" 0 "" cf_acceptee 1
cf_depot
cf_develop cf_ca03_repetee
cf_branche feat/cf-repetee-nouvelle cf_erreurs 'ERREUR E06 besoin F-01 : un' 'ERREUR E06 besoin F-02 : cinq' 'ERREUR E06 besoin F-02 : six'
cf_fusion feat/cf-repetee-nouvelle
verifier "ca03_cle_repetee : deux lignes de la clé nouvelle E06 besoin F-02 : refus « 1 nouvelle(s) », une seule ligne listée (la première)" 0 "" cf_refusee 1 <<<'ERREUR E06 besoin F-02 : cinq'
fi

if section "controle-fusion.sh : portée, cas Git, hook pre-commit, contrôle impossible, aucune trace (PRD 018, issue 018-02)" \
  backlog.md factory/scripts/controle-fusion.sh factory/scripts/lib-besoins.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh \
  factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh \
  factory/scripts/statuts-vrai.sh factory/scripts/statuts.sh factory/scripts/statuts.table scripts/controle-fusion.sh scripts/lib-constats.sh \
  scripts/statuts-vrai.sh scripts/statuts.sh; then
# Assistants de la section (mêmes dépôts que 018-01 ; cf_depot pose les deux hooks).
cf_impossible_attendu() { printf 'STATUTS FUSION REFUSÉE : contrôle impossible (%s)\n%s\n%s\n' "$1" "$cf_suspens1" "$cf_suspens2"; } # cf_impossible_attendu <motif> : message exact (section 4)
cf_impossible() { # cf_impossible <motif> : vrai si la dernière fusion est refusée (code non nul, HEAD inchangé, en suspens) avec le message exact du motif
  garde_git cf_impossible || return $?
  [ "$cf_code" -ne 0 ] && [ "$cf_apres" = "$cf_avant" ] && git rev-parse -q --verify MERGE_HEAD >/dev/null && diff <(cf_impossible_attendu "$1") <(cf_refus_lu) >&2
}
# cf_git_double : $racine_tmp/cf-bin/git, double de git qui note chaque appel dans $racine_tmp/cf-git.log, refuse fetch, ls-remote et push (code 97)
# et rend 128 pour un appel dont les arguments correspondent au motif CF_GIT_ECHEC (vide : aucun) ; sinon le vrai git.
cf_git_double() {
  garde_ecriture cf_git_double || return $?
  local vrai; vrai="$(command -v git)"; mkdir -p "$racine_tmp/cf-bin"
  cat > "$racine_tmp/cf-bin/git" <<SH
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$racine_tmp/cf-git.log"
for a; do case "\$a" in fetch|ls-remote|push) echo "double de git : \$a refusé" >&2; exit 97 ;; esac; done
if [ -n "\${CF_GIT_ECHEC:-}" ]; then case "\$*" in \$CF_GIT_ECHEC) exit 128 ;; esac; fi
exec "$vrai" "\$@"
SH
  chmod +x "$racine_tmp/cf-bin/git"
}
cf_git_double
cf_direct() { garde_git cf_direct || return $?; env PATH="$racine_tmp/cf-bin:$PATH" "$@" scripts/controle-fusion.sh; } # cf_direct [VAR=valeur...] : le contrôle lancé à la main dans la fusion en suspens, avec le double de git
cf_compte="$racine_tmp/cf-compte" # une ligne par lancement de statuts.sh (double compteur)
cf_compteur() { # cf_compteur : statuts.sh réel renommé statuts-vrai.sh (lien scripts/statuts-vrai.sh) ; statuts.sh devient un double qui note le lancement puis lance le vrai
  garde_git cf_compteur || return $?
  git mv factory/scripts/statuts.sh factory/scripts/statuts-vrai.sh && ln -s ../factory/scripts/statuts-vrai.sh scripts/statuts-vrai.sh \
    && printf '#!/usr/bin/env bash\necho x >> "%s"\nexec "$(dirname "$0")/statuts-vrai.sh" "$@"\n' "$cf_compte" > factory/scripts/statuts.sh && chmod +x factory/scripts/statuts.sh
}
cf_lancements() { if [ -f "$cf_compte" ]; then wc -l < "$cf_compte" | tr -d ' '; else echo 0; fi; } # cf_lancements : nombre de lancements de statuts.sh notés
cf_depot_compte() { garde_git cf_depot_compte || return $?; cf_depot && cf_develop cf_compteur && rm -f "$cf_compte"; } # cf_depot_compte : cf_depot avec le double compteur sur develop, compte à zéro
cf_non_controlee() { # cf_non_controlee : vrai si la dernière fusion a créé son commit de fusion, rendu 0, sans rien sur la sortie d'erreur ni lancement de statuts.sh
  garde_git cf_non_controlee || return $?
  [ "$cf_code" -eq 0 ] && [ "$cf_apres" != "$cf_avant" ] && git rev-parse -q --verify HEAD^2 >/dev/null && [ -z "$cf_err" ] && [ "$(cf_lancements)" = 0 ]
}
cf_commit() { garde_git cf_commit || return $?; cf_capturer gd_ commit -q --no-edit "$@"; } # cf_commit [arguments de git commit] : git commit capturé (--no-edit : message de fusion préparé par Git)
cf_en_suspens() { garde_git cf_en_suspens || return $?; git rev-parse -q --verify MERGE_HEAD >/dev/null; } # cf_en_suspens : vrai si une fusion est en cours

# ca09 : fusion --no-ff dans une branche d'issue, main, hotfix/… et en HEAD détaché : aucun contrôle (RG-01)
cf_depot_compte
cf_branche feat/cf-f37 cf_backlog_modifier "$cf_e06_f01"
for cf_cible in feat/018-99-x main hotfix/x detache; do
  if [ "$cf_cible" = detache ]; then git checkout -q --detach develop; else git checkout -q -b "$cf_cible" develop; fi
  rm -f "$cf_compte"; cf_fusion feat/cf-f37
  verifier "ca09_hors_develop : fusion --no-ff d'une branche qui ajoute E06 dans $cf_cible : commit de fusion créé, code 0, rien sur la sortie d'erreur, statuts.sh lancé 0 fois ($(cf_lancements))" 0 "" cf_non_controlee
  git checkout -q develop
done
rm -f "$cf_compte"; cf_fusion feat/cf-f37
verifier "ca09_hors_develop : le cas est réel, la même fusion dans develop est refusée après deux lancements" 0 "" test "$(cf_refusee 1 <<<"$cf_e06_f01_ligne" && echo refus)|$(cf_lancements)" = "refus|2"
gd_ merge --abort

# ca13 : fusion conclue par git commit (conflit résolu, --no-commit, fusion refusée) : contrôlée par le hook pre-commit ; commit ordinaire : rien (RG-12)
cf_conflit_develop() { cf_backlog_modifier 's/| F-02 | B | P1 |/| F-02 | B develop | P1 |/'; }
cf_conflit_branche() { cf_backlog_modifier 's/| F-02 | B | P1 |/| F-02 | B branche | P1 |/'; }
cf_resoudre() { # cf_resoudre <statut de F-01> : résout le conflit de backlog.md (F-02 « B résolu »), F-01 au statut donné, puis git add
  garde_git cf_resoudre || return $?
  printf '%s\n' "| F-01 | B | P1 | $1 | | |" '| F-02 | B résolu | P1 | En cours | `docs/prd/p.md` | |' | st_backlog && gd_ add backlog.md
}
cf_depot_compte
cf_branche feat/cf-conflit cf_conflit_branche
cf_develop cf_conflit_develop
cf_fusion feat/cf-conflit
verifier "ca13_conclusion_commit : le cas est réel, la fusion s'arrête sur un conflit dans backlog.md (en suspens, statuts.sh non lancé)" 0 "" \
  test "$([ "$cf_code" -ne 0 ] && cf_en_suspens && echo suspens)|$(git diff --name-only --diff-filter=U)|$(cf_lancements)" = "suspens|backlog.md|0"
cf_resoudre "Spécifié"
cf_commit
verifier "ca13_conclusion_commit : conflit résolu avec E06 sur F-01, git commit : refusé (message exact de la section 4), HEAD inchangé, fusion toujours en suspens" 0 "" \
  test "$(cf_refusee 1 <<<"$cf_e06_f01_ligne" && cf_en_suspens && echo refus)|$(cf_lancements)" = "refus|2"
cf_resoudre "En clarification"
cf_commit
verifier "ca13_conclusion_commit : même conclusion après correction de l'erreur : commit de fusion créé, ligne de succès" 0 "" cf_acceptee 0

cf_depot_compte
cf_branche feat/cf-f37 cf_backlog_modifier "$cf_e06_f01"
gd_ merge -q --no-ff --no-commit feat/cf-f37 > /dev/null 2>&1
verifier "ca13_no_commit : le cas est réel, git merge --no-commit s'arrête avant le commit (en suspens, statuts.sh non lancé)" 0 "" test "$(cf_en_suspens && echo suspens)|$(cf_lancements)" = "suspens|0"
cf_commit
verifier "ca13_no_commit : git commit d'une fusion --no-commit qui ajoute E06 : refusé (message exact), fusion toujours en suspens" 0 "" \
  test "$(cf_refusee 1 <<<"$cf_e06_f01_ligne" && cf_en_suspens && echo refus)" = "refus"
cf_backlog_modifier "$cf_e06_f01_inverse" && gd_ add backlog.md
cf_commit
verifier "ca13_no_commit : même conclusion après correction de l'erreur : commit de fusion créé, ligne de succès" 0 "" cf_acceptee 0

cf_depot_compte
cf_branche feat/cf-f37 cf_backlog_modifier "$cf_e06_f01"
cf_fusion feat/cf-f37
cf_commit
verifier "ca13_apres_refus : fusion de CA-02 refusée puis conclue par git commit sans correction : refusé (message exact), fusion toujours en suspens" 0 "" \
  test "$(cf_refusee 1 <<<"$cf_e06_f01_ligne" && cf_en_suspens && echo refus)" = "refus"
cf_backlog_modifier "$cf_e06_f01_inverse" && gd_ add backlog.md
cf_commit
verifier "ca13_apres_refus : même conclusion après correction de l'erreur : commit de fusion créé, ligne de succès" 0 "" cf_acceptee 0

cf_ordinaire() { # cf_ordinaire : commit ordinaire qui ajoute E06 (F-01 Spécifié) ; vrai si créé, code 0, rien sur la sortie d'erreur, statuts.sh non lancé
  garde_git cf_ordinaire || return $?
  rm -f "$cf_compte"; cf_backlog_modifier "$cf_e06_f01" && gd_ add backlog.md && cf_commit -m "commit ordinaire"
  [ "$cf_code" -eq 0 ] && [ "$cf_apres" != "$cf_avant" ] && [ -z "$cf_err" ] && [ "$(cf_lancements)" = 0 ]
}
cf_depot_compte
verifier "ca13_commit_ordinaire : commit ordinaire sur develop (sans fusion en cours) : créé, rien affiché, statuts.sh lancé 0 fois" 0 "" cf_ordinaire
git checkout -q -b feat/cf-autre HEAD~1
verifier "ca13_commit_ordinaire : commit ordinaire sur une autre branche : créé, rien affiché, statuts.sh lancé 0 fois" 0 "" cf_ordinaire
git checkout -q develop

# ca10 : deux lancements par fusion contrôlée, acceptée ou refusée ; aucun fichier ajouté ni laissé (dossier de travail, dossier Git commun hors objets et état de fusion)
cf_traces() { # cf_traces : fichiers du dossier Git commun (hors objets, journaux et état de fusion de Git) ; dossier de travail : fichiers non suivis ou ignorés, et écarts avec l'index (la fusion en suspens écrit l'index et le dossier de travail à l'identique)
  garde_git cf_traces || return $?
  find .git \( -path .git/objects -o -path .git/logs \) -prune -o \( -type f -o -type l \) -print \
    | grep -v -x -e .git/MERGE_HEAD -e .git/MERGE_MSG -e .git/MERGE_MODE -e .git/ORIG_HEAD -e .git/AUTO_MERGE -e .git/index -e .git/COMMIT_EDITMSG | sort
  git status --porcelain --ignored --untracked-files=all | grep -v '^[MADRCU ][MADRCU ] '; git diff --name-only
}
cf_depot_compte
cf_branche feat/cf-legal bs_issue 018-91 "En revue" F-02 feat/b
cf_branche feat/cf-f37 cf_backlog_modifier "$cf_e06_f01"
cf_traces > "$racine_tmp/cf-traces.avant"
cf_fusion feat/cf-f37
verifier "ca10_deux_lancements : fusion refusée : statuts.sh lancé exactement 2 fois ($(cf_lancements))" 0 "" test "$(cf_refusee 1 <<<"$cf_e06_f01_ligne" && echo refus)|$(cf_lancements)" = "refus|2"
verifier "ca10_aucune_trace : fusion refusée : aucun fichier ajouté ni laissé (dossier de travail, dossier Git hors objets et état de fusion)" 0 "" diff "$racine_tmp/cf-traces.avant" <(cf_traces)
gd_ merge --abort; rm -f "$cf_compte"
cf_fusion feat/cf-legal
verifier "ca10_deux_lancements : fusion acceptée : statuts.sh lancé exactement 2 fois ($(cf_lancements))" 0 "" test "$(cf_acceptee 0 && echo acceptee)|$(cf_lancements)" = "acceptee|2"
verifier "ca10_aucune_trace : fusion acceptée : aucun fichier ajouté ni laissé (dossier de travail, dossier Git hors objets et état de fusion)" 0 "" diff "$racine_tmp/cf-traces.avant" <(cf_traces)

# ca11 : une avance rapide (--ff-only) ne crée pas de commit de fusion : aucun contrôle (limite de RG-11)
cf_depot_compte
cf_branche feat/cf-f37 cf_backlog_modifier "$cf_e06_f01"
cf_capturer gd_ merge -q --ff-only feat/cf-f37
verifier "ca11_avance_rapide : git merge --ff-only d'une branche qui ajoute E06 : code 0, develop avancé sur la branche, statuts.sh lancé 0 fois ($(cf_lancements)), rien sur la sortie d'erreur" 0 "" \
  test "$cf_code|$cf_apres|$(cf_lancements)|$cf_err" = "0|$(git rev-parse feat/cf-f37)|0|"
verifier "ca11_avance_rapide : le cas est réel, develop porte E06 sur F-01 après l'avance rapide" 1 "^ERREUR E06 besoin F-01 : " scripts/statuts-vrai.sh

# ca12 : --no-verify (décision de l'utilisateur) saute le contrôle, à la fusion comme à sa conclusion
cf_depot_compte
cf_branche feat/cf-f37 cf_backlog_modifier "$cf_e06_f01"
cf_fusion --no-verify feat/cf-f37
verifier "ca12_no_verify : git merge --no-ff --no-verify d'une branche qui ajoute E06 : commit de fusion créé, statuts.sh lancé 0 fois ($(cf_lancements))" 0 "" cf_non_controlee
for cf_option in --no-verify -n; do
  cf_depot_compte
  cf_branche feat/cf-f37 cf_backlog_modifier "$cf_e06_f01"
  cf_fusion feat/cf-f37
  verifier "ca12_no_verify : le cas est réel, la fusion de CA-02 est refusée" 0 "" cf_refusee 1 <<<"$cf_e06_f01_ligne"
  rm -f "$cf_compte"; cf_commit "$cf_option"
  verifier "ca12_no_verify : fusion refusée puis git commit $cf_option : commit de fusion créé, statuts.sh lancé 0 fois ($(cf_lancements))" 0 "" cf_non_controlee
done

# cs06 : aucune trace (dossier temporaire du système compris), aucune référence créée ni déplacée, aucune commande réseau ; fusion refusée, acceptée, interrompue
cf_tmp="$racine_tmp/cf-tmpdir-cs06"; cf_pid="$racine_tmp/cf-pid"
cf_hooks_double() { # cf_hooks_double : les deux hooks lancent le contrôle avec le double de git en tête du PATH (Git y place d'abord son propre dossier)
  garde_ecriture cf_hooks_double || return $?
  local h; for h in pre-merge-commit pre-commit; do printf '#!/bin/sh\nPATH="%s:$PATH" exec scripts/controle-fusion.sh\n' "$racine_tmp/cf-bin" > ".git/hooks/$h"; done
}
cf_refs() { garde_git cf_refs || return $?; git for-each-ref --format='%(refname) %(objectname)' | grep -v '^refs/heads/develop '; } # cf_refs : références du dépôt, hors develop
cf_reseau() { grep -c -E '(^| )(fetch|ls-remote|push)( |$)' "$racine_tmp/cf-git.log"; } # cf_reseau : appels réseau notés par le double de git
cf_cs06_lent() { # cf_cs06_lent : statuts.sh double qui note le PID du contrôle (l'ancêtre le plus haut qui lance controle-fusion.sh), puis attend le feu vert « $cf_pid.feu » (PRD 040, RG-03) ;
  # sans feu vert à la limite de sécurité (120 s) il laisse la trace « $cf_pid.abandon » (RG-02)
  garde_ecriture cf_cs06_lent || return $?
  cat > factory/scripts/statuts.sh <<SH
#!/usr/bin/env bash
p=\$PPID
while [ "\${p:-1}" -gt 1 ]; do
  case "\$(ps -o command= -p "\$p")" in *controle-fusion.sh*) echo "\$p" > "$cf_pid" ;; *) [ -s "$cf_pid" ] && break ;; esac
  p="\$(ps -o ppid= -p "\$p" | tr -d ' ')"
done
i=0; while [ ! -e "$cf_pid.feu" ]; do [ "\$i" -lt 2400 ] || { : > "$cf_pid.abandon"; break; }; sleep 0.05; i=\$((i + 1)); done
echo "STATUTS : 0 erreur(s), 0 avis"
SH
}
rm -rf "$cf_tmp"; mkdir -p "$cf_tmp"; : > "$racine_tmp/cf-git.log"
cf_depot_compte
cf_hooks_double
cf_branche feat/cf-legal bs_issue 018-91 "En revue" F-02 feat/b
cf_branche feat/cf-f37 cf_backlog_modifier "$cf_e06_f01"
cf_refs > "$racine_tmp/cf-refs.avant"
TMPDIR="$cf_tmp" cf_fusion feat/cf-f37
verifier "cs06_aucune_trace : fusion refusée : dossier temporaire vide, aucune référence créée ni déplacée, develop inchangé" 0 "" \
  test "$(cf_refusee 1 <<<"$cf_e06_f01_ligne" && echo refus)|$(ls -A "$cf_tmp")|$(cf_refs | diff "$racine_tmp/cf-refs.avant" - && echo memes)|$(git rev-parse develop)" = "refus||memes|$cf_avant"
gd_ merge --abort
TMPDIR="$cf_tmp" cf_fusion feat/cf-legal
verifier "cs06_aucune_trace : fusion acceptée : dossier temporaire vide, aucune autre référence créée ni déplacée (develop sur le commit de fusion)" 0 "" \
  test "$(cf_acceptee 0 && echo acceptee)|$(ls -A "$cf_tmp")|$(cf_refs | diff "$racine_tmp/cf-refs.avant" - && echo memes)|$(git rev-parse develop)" = "acceptee||memes|$cf_apres"
# Interruption : la fusion lente tourne dans son propre groupe de processus (comme au terminal, où le signal atteint tout le groupe), signaux remis
# à leur action par défaut (un processus lancé en arrière-plan ignore INT) ; le signal est envoyé au groupe pendant le contrôle (statuts.sh en attente).
cf_fin_controle() { # cf_fin_controle <pid du contrôle> : attend sa fin jusqu'à la limite de sécurité ; échoue si le pid n'est pas un entier positif (préparation manquée) ou si le double a abandonné
  case "$1" in ''|*[!0-9]*|0) echo "préparation : le contrôle n'est pas identifié (« $1 »)"; return 1 ;; esac
  attendre_securite "la fin du contrôle $1" processus_fini "$1" || return 1
  [ ! -e "$cf_pid.abandon" ] || { echo "le statuts.sh double a abandonné faute de feu vert"; return 1; }
}
for cf_sig in TERM INT HUP; do
  cf_depot_compte; cf_hooks_double; cf_branche feat/cf-lent cf_cs06_lent
  cf_refs > "$racine_tmp/cf-refs.avant"; cf_avant="$(git rev-parse HEAD)"; rm -f "$cf_pid" "$cf_pid.feu" "$cf_pid.abandon"
  TMPDIR="$cf_tmp" perl -e 'setpgrp(0, 0); $SIG{$_} = "DEFAULT" for qw(INT HUP TERM); exec @ARGV' git -c user.name=t -c user.email=t@t merge --no-ff -m "fusion lente" feat/cf-lent \
    > "$racine_tmp/cf.out" 2> "$racine_tmp/cf.err" & cf_merge_pid=$!
  verifier "cs06_signal : SIG$cf_sig, préparation : le contrôle de fusion est en cours avant le signal (limite de sécurité)" 0 "" attendre_securite "le contrôle de fusion en cours (préparation)" test -s "$cf_pid"
  cf_controle_pid="$(cat "$cf_pid" 2>/dev/null)"
  verifier "cs06_signal : SIG$cf_sig, le cas est réel, le contrôle est en cours dans le dossier temporaire au moment du signal" 0 "" test -n "$cf_controle_pid" -a -n "$(ls -A "$cf_tmp")"
  if [ -s "$cf_pid" ]; then kill -"$cf_sig" -- "-$cf_merge_pid" 2>/dev/null; else : > "$cf_pid.feu"; fi # préparation manquée : aucun signal, la fusion finit d'elle-même
  wait "$cf_merge_pid"; cf_code=$?
  verifier "cs06_signal : SIG$cf_sig, la fin du contrôle est attendue (limite de sécurité), sans abandon du double faute de feu vert" 0 "" cf_fin_controle "$cf_controle_pid"
  : > "$cf_pid.feu"
  verifier "cs06_signal : SIG$cf_sig envoyé au groupe de la fusion pendant le contrôle : fusion interrompue (code non nul, HEAD inchangé), contrôle terminé, dossier temporaire vide, aucune référence créée ni déplacée" 0 "" \
    test "$([ "$cf_code" -ne 0 ] && echo interrompue)|$(kill -0 "$cf_controle_pid" 2>/dev/null || echo termine)|$(git rev-parse HEAD)|$(ls -A "$cf_tmp")|$(cf_refs | diff "$racine_tmp/cf-refs.avant" - && echo memes)" = "interrompue|termine|$cf_avant||memes"
done
verifier "cs06_reseau : aucune commande réseau (fetch, ls-remote, push) sur les cinq fusions ; le cas est réel, le contrôle est passé par le double de git (deux extractions par fusion)" 0 "" \
  test "$(cf_reseau)|$(grep -c '^checkout-index -a --prefix=' "$racine_tmp/cf-git.log")" = "0|10"

# ca14 : usage ; contrôle impossible (statuts.sh absent ou non exécutable, code autre que 0 ou 1, ligne ERREUR illisible, état illisible) : refus avec le motif exact
cf_depot
verifier_exact "ca14_usage : scripts/controle-fusion.sh x : code 64 et la ligne d'usage seule" 64 "Usage : scripts/controle-fusion.sh" scripts/controle-fusion.sh x
verifier_exact "ca14_usage : argument vide : code 64 et la ligne d'usage seule" 64 "Usage : scripts/controle-fusion.sh" scripts/controle-fusion.sh ''

cf_motif_absent='scripts/statuts.sh absent ou non exécutable'
cf_depot
cf_branche feat/cf-sans-statuts git rm -q scripts/statuts.sh
cf_fusion feat/cf-sans-statuts
verifier "ca14_statuts_absent : état après sans scripts/statuts.sh : fusion refusée, « contrôle impossible ($cf_motif_absent) », en suspens" 0 "" cf_impossible "$cf_motif_absent"
verifier_exact "ca14_statuts_absent : le contrôle relancé dans la fusion en suspens rend 1 avec le même message" 1 "$(cf_impossible_attendu "$cf_motif_absent")" cf_direct
gd_ merge --abort
cf_depot
cf_branche feat/cf-statuts-644 chmod -x factory/scripts/statuts.sh
cf_fusion feat/cf-statuts-644
verifier "ca14_statuts_non_executable : statuts.sh de l'état après en mode 644 : fusion refusée, « contrôle impossible ($cf_motif_absent) »" 0 "" cf_impossible "$cf_motif_absent"
gd_ merge --abort

cf_double_code() { garde_ecriture cf_double_code || return $?; printf '#!/usr/bin/env bash\necho "STATUTS : 0 erreur(s), 0 avis"\n[ -f %s ] && exit %s\nexit 0\n' "$1" "$2" > factory/scripts/statuts.sh; } # cf_double_code <fichier> <code> : statuts.sh double qui rend <code> si <fichier> existe, 0 sinon
cf_depot
cf_branche feat/cf-code-2 cf_double_code backlog.md 2
cf_fusion feat/cf-code-2
verifier "ca14_code_2 : statuts.sh double qui rend 2 : fusion refusée, « contrôle impossible (scripts/statuts.sh a rendu le code 2) »" 0 "" cf_impossible "scripts/statuts.sh a rendu le code 2"
verifier_exact "ca14_code_2 : le contrôle relancé dans la fusion en suspens rend 1 avec le même message" 1 "$(cf_impossible_attendu "scripts/statuts.sh a rendu le code 2")" cf_direct
gd_ merge --abort
cf_ca14_avant() { garde_ecriture cf_ca14_avant || return $?; cf_double_code avant.txt 64 && : > avant.txt; } # develop : double qui rend 64 tant que avant.txt existe
cf_depot
cf_develop cf_ca14_avant
cf_branche feat/cf-code-avant git rm -q avant.txt
cf_fusion feat/cf-code-avant
verifier "ca14_code_avant : code 64 sur l'état avant seulement (la branche supprime avant.txt) : fusion refusée, « contrôle impossible (scripts/statuts.sh a rendu le code 64) »" 0 "" cf_impossible "scripts/statuts.sh a rendu le code 64"
gd_ merge --abort

cf_motif_illisible="ligne d'erreur illisible"
cf_depot
cf_develop cf_double_fichier
: > erreurs.txt; gd_ add -A; gd_ commit -q -m "aucune erreur"
cf_illisible_n=0
for cf_ligne in 'ERREUR E06' 'ERREUR E06 besoin F-01' 'ERREUR X06 besoin F-01 : x' 'ERREUR E besoin F-01 : x' 'ERREUR E0a besoin F-01 : x' 'ERREUR E06  : x' 'ERREUR E06 : x' 'ERREUR'; do
  cf_illisible_n=$((cf_illisible_n + 1))
  cf_branche "feat/cf-illisible-$cf_illisible_n" cf_erreurs 'ERREUR E06 besoin F-01 : lisible' "$cf_ligne"
  cf_fusion "feat/cf-illisible-$cf_illisible_n"
  verifier "ca14_ligne_illisible : « $cf_ligne » dans l'état après : fusion refusée, « contrôle impossible ($cf_motif_illisible) »" 0 "" cf_impossible "$cf_motif_illisible"
  gd_ merge --abort
done
cf_depot
cf_develop cf_double_fichier
cf_erreurs 'ERREUR E06' && gd_ add -A && gd_ commit -q -m "ligne illisible sur develop"
cf_branche feat/cf-illisible-avant cf_erreurs 'ERREUR E06 besoin F-01 : lisible'
cf_fusion feat/cf-illisible-avant
verifier "ca14_ligne_illisible : « ERREUR E06 » dans l'état avant seulement : fusion refusée, « contrôle impossible ($cf_motif_illisible) »" 0 "" cf_impossible "$cf_motif_illisible"
gd_ merge --abort

cf_motif_etat='état avant ou après illisible'
cf_depot
cf_branche feat/cf-f37 cf_backlog_modifier "$cf_e06_f01"
TMPDIR="$racine_tmp/absent" cf_fusion feat/cf-f37
verifier "ca14_etat_illisible : dossier temporaire impossible à créer (TMPDIR absent) : fusion refusée, « contrôle impossible ($cf_motif_etat) »" 0 "" cf_impossible "$cf_motif_etat"
for cf_echec in 'rev-parse --absolute-git-dir' 'read-tree *' 'checkout-index -a --prefix=*/apres/' 'checkout-index -a --prefix=*/avant/'; do
  verifier_exact "ca14_etat_illisible : git rend 128 pour « $cf_echec » : code 1, « contrôle impossible ($cf_motif_etat) »" 1 "$(cf_impossible_attendu "$cf_motif_etat")" cf_direct CF_GIT_ECHEC="$cf_echec"
done
verifier_exact "ca14_etat_illisible : le cas est réel, sans échec de git le même contrôle conclut (refus de l'erreur E06 de F-01)" 1 "$(cf_refus_attendu 1 <<<"$cf_e06_f01_ligne")" cf_direct
gd_ merge --abort

cf_depot
cf_branche feat/cf-sans-lib git rm -q scripts/lib-constats.sh factory/scripts/lib-constats.sh
cf_fusion feat/cf-sans-lib
verifier "ca14_lib_absente : lib-constats.sh absent du dossier de travail : fusion refusée, « contrôle impossible (scripts/lib-constats.sh absent ou illisible) »" 0 "" cf_impossible "scripts/lib-constats.sh absent ou illisible"
gd_ merge --abort

# ca14 (RG-08, D-132) : sortie de statuts.sh incomplète (sans récapitulatif final, ou code 1 sans ligne ERREUR) : « a rendu le code <c> » ; sortie absente : état illisible
cf_double_sortie() { # cf_double_sortie : statuts.sh double qui recopie sortie.txt puis rend le code écrit dans code.txt
  garde_ecriture cf_double_sortie || return $?
  printf '#!/usr/bin/env bash\ncd "$(dirname "$0")/.." || exit 3\ncat sortie.txt\nexit "$(cat code.txt)"\n' > factory/scripts/statuts.sh
}
cf_sortie() { # cf_sortie <code> [ligne...] : code.txt et sortie.txt du double (aucune ligne : sortie vide)
  garde_ecriture cf_sortie || return $?
  printf '%s\n' "$1" > code.txt; shift; : > sortie.txt; [ "$#" -eq 0 ] || printf '%s\n' "$@" > sortie.txt
}
cf_recap0='STATUTS : 0 erreur(s), 0 avis'
cf_ca14_sortie_develop() { cf_double_sortie && cf_sortie 0 "$cf_recap0"; } # develop : double, sortie complète sans erreur
cf_depot
cf_develop cf_ca14_sortie_develop
cf_n=0
while IFS='|' read -r cf_c cf_l1 cf_l2; do
  cf_n=$((cf_n + 1)); cf_lignes=(); [ -z "$cf_l1" ] || cf_lignes+=("$cf_l1"); [ -z "$cf_l2" ] || cf_lignes+=("$cf_l2")
  cf_branche "feat/cf-sortie-$cf_n" cf_sortie "$cf_c" ${cf_lignes[@]+"${cf_lignes[@]}"}
  cf_fusion "feat/cf-sortie-$cf_n"
  verifier "ca14_sortie_incomplete : code $cf_c, sortie « ${cf_lignes[*]-} » : fusion refusée, « contrôle impossible (scripts/statuts.sh a rendu le code $cf_c) »" 0 "" cf_impossible "scripts/statuts.sh a rendu le code $cf_c"
  gd_ merge --abort
done <<'CAS'
1||
1|STATUTS : 1 erreur(s), 0 avis|
0||
0|ERREUR E06 besoin F-01 : x|
0|STATUTS : 0 erreur(s), 0 avis|fin
0|STATUTS : x|
0|STATUTS : 0 erreur(s), 0 avis, x|
CAS
cf_branche feat/cf-sortie-complete cf_sortie 1 'ERREUR E06 besoin F-01 : x' 'STATUTS : 1 erreur(s), 0 avis'
cf_fusion feat/cf-sortie-complete
verifier "ca14_sortie_incomplete : borne, code 1 avec une ligne ERREUR et le récapitulatif : contrôle conclu (refus de l'erreur nouvelle)" 0 "" cf_refusee 1 <<<'ERREUR E06 besoin F-01 : x'
gd_ merge --abort
cf_depot
cf_develop cf_double_sortie
cf_sortie 1 && gd_ add -A && gd_ commit -q -m "statuts.sh en panne sur develop"
cf_branche feat/cf-sortie-avant cf_sortie 0 "$cf_recap0"
cf_fusion feat/cf-sortie-avant
verifier "ca14_sortie_incomplete : code 1 et sortie vide sur l'état avant seulement : fusion refusée, « contrôle impossible (scripts/statuts.sh a rendu le code 1) »" 0 "" cf_impossible "scripts/statuts.sh a rendu le code 1"
gd_ merge --abort
cf_double_efface() { # cf_double_efface : statuts.sh double qui supprime son propre fichier de sortie (<état>.out, à côté de l'état extrait), puis écrit une sortie complète
  garde_ecriture cf_double_efface || return $?
  printf '#!/usr/bin/env bash\nrm -f "../${PWD##*/}.out"\necho "%s"\n' "$cf_recap0" > factory/scripts/statuts.sh
}
cf_depot
cf_branche feat/cf-sortie-absente cf_double_efface
cf_fusion feat/cf-sortie-absente
verifier "ca14_sortie_absente : fichier de sortie de statuts.sh absent : fusion refusée, « contrôle impossible ($cf_motif_etat) »" 0 "" cf_impossible "$cf_motif_etat"
gd_ merge --abort
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
