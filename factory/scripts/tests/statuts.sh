#!/usr/bin/env bash
# Tests de factory/scripts/statuts.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "statuts.sh : table unique des statuts et lecture du backlog et des en-têtes (PRD 004, issue 004-01)" \
  'factory/scripts/tests/golden/*' backlog.md docs/issues/ docs/issues/004-1-x.md docs/issues/004-10-x.md docs/issues/004-91-a.md \
  docs/issues/004-91-b.md docs/issues/004-91-ouvre.md docs/issues/004-91-x.md docs/issues/004-92-ferme.md docs/issues/004-92-x.md \
  docs/issues/004-93-gros.md docs/issues/004-93-x.md docs/issues/004-94-limite.md docs/issues/004-95-lien.md docs/issues/004-96-droits.md docs/prd \
  docs/prd/p.md factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table \
  scripts/dashboard.sh scripts/etat-issues.sh scripts/statuts.sh; then
st_table_attendue() { cat <<'TXT'
Statuts d'une issue (dans l'ordre) :
  À faire
  En cours
  En revue
  Fait
  Abandonnée (hors cycle)
Transitions légales d'une issue :
  À faire -> En cours | déclencheur : /deliver démarre l'issue (commit « docs: issue <id> en cours » sur sa branche) | preuve : une branche retenue pour l'issue
  En cours -> En revue | déclencheur : le developer a livré, vérification de la session faite, avant la première relecture | preuve : la branche porte les commits de code ; le fichier de revue existe ou va être créé
  En revue -> En cours | déclencheur : la revue demande des corrections (BLOQUANT ou IMPORTANT) | preuve : constats ouverts dans le fichier de revue
  En revue -> Fait | déclencheur : /deliver, définition de fini, après FIN-ISSUE OK | preuve : champ revue non vide ; fichier de revue dont la dernière ligne est APPROUVÉ ; ligne FIN-ISSUE OK <id> dans les Notes ; au moins un commit
  À faire -> Abandonnée | déclencheur : décision de l'utilisateur | preuve : raison écrite dans les Notes de l'issue
  En cours -> Abandonnée | déclencheur : décision de l'utilisateur | preuve : raison écrite dans les Notes de l'issue
  En revue -> Abandonnée | déclencheur : décision de l'utilisateur | preuve : raison écrite dans les Notes de l'issue
Statuts d'un besoin (dans l'ordre) :
  À faire
  En clarification
  Spécifié
  En cours
  En revue
  Fait
  Abandonnée (hors cycle)
Transitions légales d'un besoin :
  À faire -> En clarification | déclencheur : l'orchestrateur ouvre le cadrage | preuve : aucune
  En clarification -> Spécifié | déclencheur : l'utilisateur valide le PRD | preuve : colonne PRD renseignée, fichier présent
  Spécifié -> En cours | déclencheur : la première issue du besoin passe En cours | preuve : au moins une issue démarrée
  En cours -> En revue | déclencheur : toutes les issues sont Fait (les Abandonnée ne comptent pas, au moins une Fait) | preuve : au moins une issue Fait, toutes les autres Abandonnée
  En revue -> Fait | déclencheur : l'utilisateur a fusionné : la branche de chaque issue Fait est fusionnée dans develop | preuve : fusion lue dans Git
  À faire -> Abandonnée | déclencheur : décision de l'utilisateur | preuve : raison écrite dans la colonne Décisions
  En clarification -> Abandonnée | déclencheur : décision de l'utilisateur | preuve : raison écrite dans la colonne Décisions
  Spécifié -> Abandonnée | déclencheur : décision de l'utilisateur | preuve : raison écrite dans la colonne Décisions
  En cours -> Abandonnée | déclencheur : décision de l'utilisateur | preuve : raison écrite dans la colonne Décisions
  En revue -> Abandonnée | déclencheur : décision de l'utilisateur | preuve : raison écrite dans la colonne Décisions
TXT
}

# ca01 : la table unique s'affiche
st_depot
st_table_sortie() { scripts/statuts.sh --table > "$racine_tmp/st.out" 2>"$racine_tmp/st.err"; echo "$?" > "$racine_tmp/st.code"; }
st_table_sortie
verifier "ca01_statuts --table : code 0" 0 "" test "$(cat "$racine_tmp/st.code")" = 0
st_table_attendue > "$racine_tmp/st.attendu"
verifier "ca01_statuts --table : 5 statuts d'issue, 7 de besoin dans l'ordre et chaque transition légale (déclencheur, preuve), sortie exacte" 0 "" diff "$racine_tmp/st.attendu" "$racine_tmp/st.out"
verifier "ca01_statuts --table : exactement 17 transitions (7 d'issue, 10 de besoin)" 0 "" test "$(grep -c -e ' -> ' "$racine_tmp/st.out")" = 17
verifier "ca01_statuts --table : aucune transition illégale (pas de « À faire -> Fait » ni de « En cours -> Fait » d'issue)" 1 "" grep -E -e '^  (À faire|En cours) -> Fait \|' "$racine_tmp/st.out"
verifier "ca01_statuts --table : rien sur la sortie d'erreur" 0 "" test ! -s "$racine_tmp/st.err"

# ca02 : source unique, un statut ajouté à la table est connu du dashboard et de la bibliothèque des issues
st_colonnes() { # st_colonnes <section> <fichier> : noms des colonnes du Kanban de la section, séparés par des virgules
  awk -v s="<section id=\"$1\"" 'index($0, s) { on = 1 } on && /<h3/ { c = $0; sub(/<\/h3>.*/, "", c); sub(/.*>/, "", c); sub(/ \([0-9]+\)$/, "", c); r = r (r == "" ? "" : ",") c } on && /<\/section>/ { print r; exit }' "$2"
}
st_depot
printf '| F-01 | B | P1 | Relue | | |\n' | st_backlog; issue_b 004-91 "Relue" ""; gd_ add -A; gd_ commit -qm init
st_page
verifier "ca02_dashboard : un statut hors table (besoin ou issue) va dans « (autre) »" 0 "" test "$(st_colonnes besoins "$racine_tmp/st.html")|$(st_colonnes issues "$racine_tmp/st.html")" = "À faire,En clarification,Spécifié,En cours,En revue,Fait,(autre)|À faire,En cours,En revue,Fait,(autre)"
st_table_inserer besoin "En revue" Relue; st_table_inserer issue "En revue" Relue
st_page
verifier "ca02_dashboard : le statut ajouté à la table devient une colonne du cycle, avant Fait (besoin et issue), sans « (autre) »" 0 "" test "$(st_colonnes besoins "$racine_tmp/st.html")|$(st_colonnes issues "$racine_tmp/st.html")" = "À faire,En clarification,Spécifié,En cours,En revue,Relue,Fait|À faire,En cours,En revue,Relue,Fait"
verifier "ca02_dashboard : la carte de l'issue est dans la colonne ajoutée" 0 "" test "$(colonne_de 004-91 "$racine_tmp/st.html")" = "Relue"
st_depot
issue_b 004-92 "À faire" feat/x; gd_ add -A; gd_ commit -qm init; sur_branche feat/x 004-92 "Relue" feat/x
verifier "ca02_etat-issues --prochaine : sans le statut dans la table, l'issue dont la branche dit « Relue » est prête" 0 "^004-92$" scripts/etat-issues.sh --prochaine
st_table_inserer issue "En revue" Relue
verifier "ca02_etat-issues --prochaine : avec le statut dans la table, « Relue » est plus avancé que « À faire » : aucune issue prête" 1 "" scripts/etat-issues.sh --prochaine

st_depot
rm factory/scripts/statuts.table
for st_cmd in "scripts/dashboard.sh --sortie $racine_tmp/st-sans-table.html" "scripts/etat-issues.sh" "scripts/statuts.sh --table"; do
  verifier_exact "ca02_table absente : « ${st_cmd%% *} » s'arrête avec le message exact, code 1" 1 "Erreur : table des statuts introuvable (factory/scripts/statuts.table)." $st_cmd
done

# ca03 : sans issue « Abandonnée », les sorties du dashboard et de etat-issues.sh sont celles d'avant la table unique (référence figée : tests/golden/ca03-sorties.txt)
st_sorties_ca03 > "$racine_tmp/ca03.sorties" 2>&1
verifier "ca03_sans « Abandonnée » dans les données : page du dashboard (hors date) et sorties de etat-issues.sh identiques à la référence d'avant la livraison" 0 "" diff "$ici/golden/ca03-sorties.txt" "$racine_tmp/ca03.sorties"
verifier "ca03_une issue « Abandonnée » est dans la colonne « (autre) », même quand sa branche dit « Fait » (statut effectif inchangé)" 0 "" test "$(colonne_de 001-05 "$racine_tmp/ca03.html")|$(colonne_de 001-07 "$racine_tmp/ca03.html")" = "(autre)|(autre)"

# Contrôle (sans argument) : cas à sortie exacte

# ca04 : un statut d'issue inconnu est une erreur E10, sans correction ni suggestion
st_depot
printf '| F-01 | B | P1 | À faire | | |\n' | st_backlog
DECOMP=$'A\xcc\x80 faire'
st_issue 004-91 " fait"; st_issue 004-92 " FAIT"; st_issue 004-93 " Fini"; st_issue 004-94 ""; st_issue 004-95 " A faire"; st_issue 004-96 " $DECOMP"
st_cas "ca04_statuts : « fait », « FAIT », « Fini », vide, « A faire » et « À faire » décomposé = E10 par issue, liste des attendus de la table, code 1" 1 <<TXT
ERREUR E10 issue 004-91 : statut inconnu « fait » (attendus : $ATTENDUS_I)
ERREUR E10 issue 004-92 : statut inconnu « FAIT » (attendus : $ATTENDUS_I)
ERREUR E10 issue 004-93 : statut inconnu « Fini » (attendus : $ATTENDUS_I)
ERREUR E10 issue 004-94 : statut inconnu «  » (attendus : $ATTENDUS_I)
ERREUR E10 issue 004-95 : statut inconnu « A faire » (attendus : $ATTENDUS_I)
ERREUR E10 issue 004-96 : statut inconnu « $DECOMP » (attendus : $ATTENDUS_I)
STATUTS : 6 erreur(s), 0 avis
TXT
st_depot
mkdir -p docs/prd; printf '# PRD\n' > docs/prd/p.md; printf '| F-01 | B | P1 | En revue | `docs/prd/p.md` | |\n' | st_backlog
st_issue 004-91 ' "Fait"'; st_issue 004-92 '    Fait   '; st_issue 004-93 " 'Fait'"; st_issue 004-94 ' " Fait "'
st_cas "ca04_statuts : « Fait » entouré de guillemets ou d'espaces est lu comme Fait (aucune erreur ; les avis A01 montrent que ces issues sont lues Fait)" 0 <<'TXT'
AVIS A01 issue 004-91 : Fait sans champ revue renseigné
AVIS A04 issue 004-91 : Fait sans ligne « FIN-ISSUE OK 004-91 » dans les Notes
AVIS A05 issue 004-91 : Fait sans commit déclaré
AVIS A01 issue 004-92 : Fait sans champ revue renseigné
AVIS A04 issue 004-92 : Fait sans ligne « FIN-ISSUE OK 004-92 » dans les Notes
AVIS A05 issue 004-92 : Fait sans commit déclaré
AVIS A01 issue 004-93 : Fait sans champ revue renseigné
AVIS A04 issue 004-93 : Fait sans ligne « FIN-ISSUE OK 004-93 » dans les Notes
AVIS A05 issue 004-93 : Fait sans commit déclaré
AVIS A01 issue 004-94 : Fait sans champ revue renseigné
AVIS A04 issue 004-94 : Fait sans ligne « FIN-ISSUE OK 004-94 » dans les Notes
AVIS A05 issue 004-94 : Fait sans commit déclaré
STATUTS : 0 erreur(s), 12 avis
TXT
st_depot
printf '| F-01 | B | P1 | À faire | | |\n' | st_backlog
st_issue 004-91 " Relue"; st_table_inserer issue "À faire" Relue # avant « En cours » : ni démarré ni en travail, aucune règle de preuve
st_cas "ca02_statuts : un statut ajouté à la table des issues n'est plus une erreur E10" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT
awk '$0 !~ /\| Relue \|/' factory/scripts/statuts.table > "$racine_tmp/table.neuve" && cp "$racine_tmp/table.neuve" factory/scripts/statuts.table
st_cas "ca02_statuts : le statut retiré de la table redevient une erreur E10" 1 <<TXT
ERREUR E10 issue 004-91 : statut inconnu « Relue » (attendus : $ATTENDUS_I)
STATUTS : 1 erreur(s), 0 avis
TXT

# ca05 : un statut de besoin inconnu est une erreur E05
st_depot
printf '%s\n' '| F-01 | B | P1 | Specifie | | |' '| F-02 | B | P1 | en cours | | |' '| F-03 | B | P1 | Fini | | |' '| F-04 | B | P1 | | | |' '| F-05 | B | P1 | À faire | | |' | st_backlog
st_cas "ca05_statuts : « Specifie », « en cours », « Fini » et vide = E05 par besoin, liste des attendus de la table, code 1" 1 <<TXT
ERREUR E05 besoin F-01 : statut inconnu « Specifie » (attendus : $ATTENDUS_B)
ERREUR E05 besoin F-02 : statut inconnu « en cours » (attendus : $ATTENDUS_B)
ERREUR E05 besoin F-03 : statut inconnu « Fini » (attendus : $ATTENDUS_B)
ERREUR E05 besoin F-04 : statut inconnu «  » (attendus : $ATTENDUS_B)
STATUTS : 4 erreur(s), 0 avis
TXT
st_depot
printf '| F-01 | B | P1 | Relue | | |\n' | st_backlog; st_table_inserer besoin "À faire" Relue # avant « En cours » : aucune règle de cohérence
st_cas "ca02_statuts : un statut de besoin ajouté à la table n'est plus une erreur E05" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT
awk '$0 !~ /\| Relue \|/' factory/scripts/statuts.table > "$racine_tmp/table.neuve" && cp "$racine_tmp/table.neuve" factory/scripts/statuts.table
st_cas "ca02_statuts : le statut de besoin retiré de la table redevient une erreur E05" 1 <<TXT
ERREUR E05 besoin F-01 : statut inconnu « Relue » (attendus : $ATTENDUS_B)
STATUTS : 1 erreur(s), 0 avis
TXT

# ca06 : lecture du backlog (RG-04) : E01, E02, E03, E04, colonnes repérées par leur nom, tableau non fonctionnel ignoré
st_depot
st_issue 004-91 " fait"
st_cas "ca06_statuts : backlog.md absent = la seule ligne d'erreur est E01, même avec une issue en erreur, puis le récapitulatif, code 1" 1 <<'TXT'
ERREUR E01 backlog : backlog.md absent ou illisible
STATUTS : 1 erreur(s), 0 avis
TXT
mkdir backlog.md
st_cas "ca06_statuts : backlog.md qui est un dossier = E01" 1 <<'TXT'
ERREUR E01 backlog : backlog.md absent ou illisible
STATUTS : 1 erreur(s), 0 avis
TXT
rmdir backlog.md
printf '# Backlog\n\n## Besoins non fonctionnels\n\n| ID | Besoin | Statut |\n|----|--------|--------|\n| NF-01 | Sécurité | Inconnu |\n' > backlog.md
st_cas "ca06_statuts : backlog sans tableau reconnu (non fonctionnel, sans colonne PRD) = E02 ; les contrôles des issues restent émis ; le tableau non fonctionnel n'est pas lu" 1 <<TXT
ERREUR E02 backlog : tableau des besoins introuvable (colonnes ID, Statut, PRD attendues)
ERREUR E10 issue 004-91 : statut inconnu « fait » (attendus : $ATTENDUS_I)
STATUTS : 2 erreur(s), 0 avis
TXT
printf 'Aucun tableau ici.\n' > backlog.md
st_cas "ca06_statuts : backlog sans aucun tableau = E02" 1 <<TXT
ERREUR E02 backlog : tableau des besoins introuvable (colonnes ID, Statut, PRD attendues)
ERREUR E10 issue 004-91 : statut inconnu « fait » (attendus : $ATTENDUS_I)
STATUTS : 2 erreur(s), 0 avis
TXT
st_depot
printf '# Backlog\n\n## Besoins non fonctionnels\n\n| ID | Besoin | Statut |\n|----|--------|--------|\n| NF-01 | Sécurité | Inconnu |\n\n## Besoins fonctionnels\n\n| Besoin | PRD | Décisions | Statut | ID |\n|---|---|---|---|---|\n| B | | | À faire | F-01 |\n| B | | | Bof | F-02 |\n' > backlog.md
st_cas "ca06_statuts : le tableau non fonctionnel qui précède n'est pas lu ; le premier tableau avec ID, Statut et PRD l'est, colonnes repérées par leur nom (ordre quelconque)" 1 <<TXT
ERREUR E05 besoin F-02 : statut inconnu « Bof » (attendus : $ATTENDUS_B)
STATUTS : 1 erreur(s), 0 avis
TXT
printf '%s\n' '| F-01 | B | P1 | À faire | | |' '| F-02 | B | P1 | Fait |' '| F-03 | B | P1 | Bof | | |' '| F-04 | B | P1 | Fait | | | extra |' | st_backlog
st_cas "ca06_statuts : ligne dont le nombre de colonnes diffère de l'en-tête = E03 pour elle seule ; les autres lignes sont contrôlées" 1 <<TXT
ERREUR E03 besoin F-02 : ligne illisible (nombre de colonnes différent de l'en-tête)
ERREUR E05 besoin F-03 : statut inconnu « Bof » (attendus : $ATTENDUS_B)
ERREUR E03 besoin F-04 : ligne illisible (nombre de colonnes différent de l'en-tête)
STATUTS : 3 erreur(s), 0 avis
TXT
printf '%s\n' '| F-01 | B | P1 | À faire | | |' '| F-02 | B | P1 | À faire | | |' '| F-01 | Copie | P1 | Fait | | |' | st_backlog
st_cas "ca06_statuts : deux lignes de même identifiant = une erreur E04 pour cet identifiant" 1 <<'TXT'
ERREUR E04 besoin F-01 : identifiant en double dans le backlog
STATUTS : 1 erreur(s), 0 avis
TXT
printf '%s\n' '| F-1 | B | P1 | À faire | | |' '| F-10 | B | P1 | À faire | | |' | st_backlog
st_cas "ca06_statuts : F-1 et F-10 sont deux identifiants distincts (pas de doublon)" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT
printf '%s\n' '| F-01 | B \| avec barre | P1 | À faire | | |' | st_backlog
st_cas "ca06_statuts : une barre échappée dans une cellule ne change pas le nombre de colonnes" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT

# ca07 : forme de la sortie, tri, récapitulatif, codes
st_depot
printf '| F-01 | B | P1 | À faire | | |\n' | st_backlog; st_issue 004-91 " À faire"
st_cas "ca07_statuts : dépôt cohérent = la seule ligne « STATUTS : 0 erreur(s), 0 avis », code 0" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT
printf '%s\n' '| F-02 | B | P1 | Bof | | |' '| F-01 | B | P1 | Bof | | |' | st_backlog
st_issue 004-92 " Zut"; st_issue 004-91 " Bof"
st_cas "ca07_statuts : une ligne par constat « GRAVITÉ CODE objet : texte » ; besoins dans l'ordre du tableau (F-02 avant F-01), puis issues dans l'ordre des fichiers ; récapitulatif exact en dernier" 1 <<TXT
ERREUR E05 besoin F-02 : statut inconnu « Bof » (attendus : $ATTENDUS_B)
ERREUR E05 besoin F-01 : statut inconnu « Bof » (attendus : $ATTENDUS_B)
ERREUR E10 issue 004-91 : statut inconnu « Bof » (attendus : $ATTENDUS_I)
ERREUR E10 issue 004-92 : statut inconnu « Zut » (attendus : $ATTENDUS_I)
STATUTS : 4 erreur(s), 0 avis
TXT
st_lib_constats() { # sort les constats ajoutés dans le désordre : un avis, une erreur, deux codes sur le même objet
  ( . "$ici/../lib-constats.sh"
    constat_ajouter AVIS A10 2 1 "issue 004-91" "second"
    constat_ajouter AVIS A02 2 1 "issue 004-91" "premier"
    constat_ajouter ERREUR E10 2 2 "issue 004-92" "erreur après"
    constat_ajouter ERREUR E05 1 1 "besoin F-01" "erreur avant"
    constat_ajouter AVIS A01 1 1 "besoin F-01" "avis du besoin"
    constats_rendre; echo "code $?" )
}
verifier_exact "ca07_constats : les erreurs précèdent les avis ; puis groupe, rang, code ; récapitulatif exact ; code 1 avec une erreur" 0 "ERREUR E05 besoin F-01 : erreur avant
ERREUR E10 issue 004-92 : erreur après
AVIS A01 besoin F-01 : avis du besoin
AVIS A02 issue 004-91 : premier
AVIS A10 issue 004-91 : second
STATUTS : 2 erreur(s), 3 avis
code 1" st_lib_constats
st_lib_avis() { ( . "$ici/../lib-constats.sh"; constat_ajouter AVIS A01 2 1 "issue 004-91" "seul"; constats_rendre; echo "code $?" ); }
verifier_exact "ca07_constats : un avis seul = code 0" 0 "AVIS A01 issue 004-91 : seul
STATUTS : 0 erreur(s), 1 avis
code 0" st_lib_avis
for st_args in "--inconnue" "extra" "--table extra" "--table --table" "-h"; do
  scripts/statuts.sh $st_args > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; st_c=$?
  verifier "ca07_statuts $st_args : usage sur la sortie d'erreur, rien sur la sortie standard, code 64" 0 "" test "$st_c|$(wc -c < "$racine_tmp/st.out" | tr -d ' ')|$(grep -c '^Usage : ' "$racine_tmp/st.err")" = "64|0|1"
done
scripts/statuts.sh "" > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; st_c=$?
verifier "ca07_statuts avec un argument vide : usage, code 64, rien sur la sortie standard" 0 "" test "$st_c|$(wc -c < "$racine_tmp/st.out" | tr -d ' ')|$(grep -c '^Usage : ' "$racine_tmp/st.err")" = "64|0|1"

# ca08 : identifiant d'issue absent ou en double = E11 ; les autres issues restent contrôlées
st_depot
printf '| F-01 | B | P1 | À faire | | |\n' | st_backlog
printf -- '---\nid: 004-91\nstatut: À faire\n---\n' > docs/issues/004-91-a.md; printf -- '---\nid: 004-91\nstatut: Fait\n---\n' > docs/issues/004-91-b.md
printf -- '---\nid:\nstatut: À faire\n---\n' > docs/issues/004-92-x.md; printf -- '---\nstatut: À faire\n---\n' > docs/issues/004-93-x.md
st_issue 004-94 " Bof"; st_issue 004-95 " À faire"
st_cas "ca08_statuts : identifiant absent ou vide = E11 ; deux fichiers de même identifiant = un E11 pour chacun ; ces issues ne donnent aucun autre constat ; les autres sont contrôlées" 1 <<TXT
ERREUR E11 fichier docs/issues/004-91-a.md : identifiant d'issue en double : 004-91
ERREUR E11 fichier docs/issues/004-91-b.md : identifiant d'issue en double : 004-91
ERREUR E11 fichier docs/issues/004-92-x.md : identifiant d'issue absent
ERREUR E11 fichier docs/issues/004-93-x.md : identifiant d'issue absent
ERREUR E10 issue 004-94 : statut inconnu « Bof » (attendus : $ATTENDUS_I)
STATUTS : 5 erreur(s), 0 avis
TXT
st_depot
printf '| F-01 | B | P1 | À faire | | |\n' | st_backlog
printf -- '---\nid: 004-1\nbesoin: F-01\nstatut: À faire\n---\n' > docs/issues/004-1-x.md; printf -- '---\nid: 004-10\nbesoin: F-01\nstatut: À faire\n---\n' > docs/issues/004-10-x.md
st_cas "ca08_statuts : 004-1 et 004-10 sont deux identifiants distincts" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT

st_depot
printf '| F-01 | B | P1 | À faire | | |\n' | st_backlog
printf -- '---\nid: 004-91\nstatut: Bof\n---\n' > docs/issues/004-91-a.md; printf -- '---\nid: 004-91\nstatut: Zut\n---\n' > docs/issues/004-91-b.md
st_cas "ca08_statuts : deux fichiers de même identifiant à statut inconnu = E10 (objet « fichier <chemin> ») et E11 pour chacun, distinguables" 1 <<TXT
ERREUR E10 fichier docs/issues/004-91-a.md : statut inconnu « Bof » (attendus : $ATTENDUS_I)
ERREUR E11 fichier docs/issues/004-91-a.md : identifiant d'issue en double : 004-91
ERREUR E10 fichier docs/issues/004-91-b.md : statut inconnu « Zut » (attendus : $ATTENDUS_I)
ERREUR E11 fichier docs/issues/004-91-b.md : identifiant d'issue en double : 004-91
STATUTS : 4 erreur(s), 0 avis
TXT


# ca09 : fichier d'issue illisible = E14, ignoré ; le contenu du fichier visé n'est reproduit nulle part
st_depot
mkdir -p docs/prd; printf '# PRD\n' > docs/prd/p.md; printf '| F-01 | B | P1 | En revue | `docs/prd/p.md` | |\n' | st_backlog
printf 'id: 004-91\nstatut: Fait\n---\n' > docs/issues/004-91-ouvre.md
printf -- '---\nid: 004-92\nstatut: Fait\n' > docs/issues/004-92-ferme.md
st_entete="$(printf -- '---\nid: 004-93\nbesoin: F-01\nstatut: Fait\n---\n')"
{ printf '%s\n' "$st_entete"; head -c $((1048577 - ${#st_entete} - 1)) /dev/zero | tr '\0' 'x'; } > docs/issues/004-93-gros.md
{ printf '%s\n' "$st_entete" | sed 's/004-93/004-94/'; head -c $((1048576 - ${#st_entete} - 1)) /dev/zero | tr '\0' 'x'; } > docs/issues/004-94-limite.md
printf -- '---\nid: SECRET-ID\nstatut: SECRET-CONTENU\n---\n' > cible-secrete.md; ln -s ../../cible-secrete.md docs/issues/004-95-lien.md
printf -- '---\nid: 004-96\nstatut: Fait\n---\n' > docs/issues/004-96-droits.md; chmod 000 docs/issues/004-96-droits.md
st_issue 004-97 " Bof"
if [ "$(id -u)" -eq 0 ]; then st_droits=""; else st_droits="ERREUR E14 fichier docs/issues/004-96-droits.md : fichier d'issue illisible (lecture impossible)"; chmod 000 docs/issues/004-96-droits.md; fi
verifier "ca09_gros fichier : 1 048 577 octets et 1 048 576 octets (limite) créés à la taille exacte" 0 "" test "$(wc -c < docs/issues/004-93-gros.md | tr -d ' ')|$(wc -c < docs/issues/004-94-limite.md | tr -d ' ')" = "1048577|1048576"
if [ -n "$st_droits" ]; then
  st_cas "ca09_statuts : en-tête ouvrant ou fermant absent, plus de 1 Mio, lien symbolique, lecture impossible = E14 avec le motif ; exactement 1 Mio accepté ; les autres fichiers sont contrôlés ; rien du fichier visé reproduit" 1 <<TXT
ERREUR E14 fichier docs/issues/004-91-ouvre.md : fichier d'issue illisible (en-tête YAML absent ou non fermé)
ERREUR E14 fichier docs/issues/004-92-ferme.md : fichier d'issue illisible (en-tête YAML absent ou non fermé)
ERREUR E14 fichier docs/issues/004-93-gros.md : fichier d'issue illisible (plus de 1 Mio)
ERREUR E14 fichier docs/issues/004-95-lien.md : fichier d'issue illisible (lien symbolique)
$st_droits
ERREUR E10 issue 004-97 : statut inconnu « Bof » (attendus : $ATTENDUS_I)
AVIS A01 issue 004-94 : Fait sans champ revue renseigné
AVIS A04 issue 004-94 : Fait sans ligne « FIN-ISSUE OK 004-94 » dans les Notes
AVIS A05 issue 004-94 : Fait sans commit déclaré
STATUTS : 6 erreur(s), 3 avis
TXT
else
  ok "ca09_lecture impossible (chmod 000) non éprouvable en tant que root : cas ignoré"
fi
verifier "ca09_le contenu du fichier visé par le lien (SECRET) n'apparaît dans aucune sortie" 0 "" test "$(cat "$racine_tmp/st.out" "$racine_tmp/st.err" | grep -c SECRET)" = 0
chmod 644 docs/issues/004-96-droits.md

# Revue 1 : classe CSS d'un statut d'issue ajouté à la table (constat 6)
st_depot
st_issue 004-91 " Relue"; awk '{ print } index($0, "statut | issue | En revue |") == 1 { print "statut | issue | Relue | cycle | relue" }' factory/scripts/statuts.table > "$racine_tmp/table.neuve" && cp "$racine_tmp/table.neuve" factory/scripts/statuts.table
st_page
verifier "ca02_dashboard : le statut d'issue ajouté à la table porte sa classe CSS (statut-relue), pas statut-inconnu" 0 "" grep -q '<h3 class="statut-relue">Relue (1)</h3>' "$racine_tmp/st.html"

# Revue 1 : 0x1F dans une cellule du backlog (constat 1)
st_depot
SEP31=$'\037'
printf '%s\n' "| F-01 | B | P1 | Fait${SEP31}zz | | |" "| F-02${SEP31} | B | P1 | Bof | | |" "| F-03 | B | P1 | Fait${SEP31} | | |" | st_backlog
st_cas "ca06_statuts : 0x1F dans une cellule de statut ou d'identifiant ne rend pas la valeur valide (E05, champs non décalés)" 1 <<TXT
ERREUR E05 besoin F-01 : statut inconnu « Fait�zz » (attendus : $ATTENDUS_B)
ERREUR E05 besoin F-02� : statut inconnu « Bof » (attendus : $ATTENDUS_B)
ERREUR E05 besoin F-03 : statut inconnu « Fait� » (attendus : $ATTENDUS_B)
STATUTS : 3 erreur(s), 0 avis
TXT

# Revue 1 : neutralisation RG-21 (constats 2 et 4)
st_neutre() { ( . "$ici/../lib-constats.sh"; "$@" ); }
st_n() { constat_neutraliser "$1"; printf '%s' "$neutre"; } # st_n <valeur> : la valeur neutralisée
st_neutre_test() { # st_neutre_test <description> <attendu> <valeur> [LC_ALL]
  local r; r="$(LC_ALL="${4:-C}" st_neutre st_n "$3")"
  [ "$r" = "$2" ] && ok "$1" || ko "$1" "obtenu : $(printf '%s' "$r" | od -c | head -3 | tr '\n' '|')"
}
st_neutre_test "ca07_neutralisation : ESC, NUL et caractères de contrôle retirés" "[31mrouge" "$(printf '\033[31mro\001uge')"
st_neutre_test "ca07_neutralisation : retour chariot, saut de ligne et tabulation remplacés par une espace" "a b c d" "$(printf 'a\rb\nc\td')"
st_neutre_test "ca07_neutralisation : 120 caractères acceptés" "$(printf 'x%.0s' $(seq 1 120))" "$(printf 'x%.0s' $(seq 1 120))"
st_neutre_test "ca07_neutralisation : 121 caractères tronqués à 120 avec « … »" "$(printf 'x%.0s' $(seq 1 120))…" "$(printf 'x%.0s' $(seq 1 121))"
st_long="a$(printf 'é%.0s' $(seq 1 130))"; st_cent="a$(printf 'é%.0s' $(seq 1 119))"
st_locs="C"; locale -a 2>/dev/null | grep_entier -ix 'en_US.utf-\{0,1\}8' && st_locs="C en_US.UTF-8"
for st_loc in $st_locs; do
  st_neutre_test "ca07_neutralisation : « a » + 130 « é » coupé sur 120 caractères, UTF-8 valide (LC_ALL=$st_loc)" "${st_cent}…" "$st_long" "$st_loc"
done
st_neutre_test "ca07_neutralisation : 120 caractères multi-octets (240 octets) non tronqués" "$st_cent" "$st_cent"
st_neutre_test "ca07_neutralisation : C1 (U+009B, U+0085) et contrôles bidirectionnels (U+202E, U+2066, U+200F) retirés, accents et guillemets français intacts" "aébcdÉe«x»fg" "$(printf 'a\xc3\xa9\xc2\x9bb\xc2\x85c\xe2\x80\xaed\xc3\x89\xe2\x81\xa6e\xc2\xabx\xc2\xbb\xe2\x80\x8ffg')"
verifier "ca07_neutralisation : la coupe sous LC_ALL=C est acceptée par iconv (UTF-8 valide)" 0 "" sh -c 'printf "%s" "$1" | iconv -f UTF-8 -t UTF-8 >/dev/null' _ "$(LC_ALL=C st_neutre st_n "$st_long")"

# Revue 2 : coût de la neutralisation (constat 10) : 20 000 occurrences d'un caractère retiré dans une cellule du backlog et dans un en-tête d'issue, sous le bash 3.2 de macOS quand il existe
st_repete() { printf "$1%.0s" $(seq 1 20000); } # st_repete <séquence printf> : la séquence répétée 20 000 fois
st_depot
{ printf '| F-01 | B | P1 | Fait%szz | | |\n' "$(st_repete '\302\205')"; printf '| F-02 | B | P1 | Fait%szz | | |\n' "$(st_repete '\342\200\256')"; printf '| F-03 | B | P1 | Fait%szz | | |\n' "$(st_repete '\r')"; } | st_backlog
printf -- '---\nid: 004-91\nstatut: Fait%szz\n---\n' "$(st_repete '\302\205')" > docs/issues/004-91-x.md
printf -- '---\nid: 004-92\nstatut: Fait%szz\n---\n' "$(st_repete '\342\200\256')" > docs/issues/004-92-x.md
printf -- '---\nid: 004-93\nstatut: Fait%szz\n---\n' "$(st_repete '\r')" > docs/issues/004-93-x.md
st_bash=bash; [ -x /bin/bash ] && st_bash=/bin/bash
chrono borne_groupe 180 "$st_bash" scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; st_c=$chrono_code; st_ms=$chrono_ms
echo "  mesure C-06 : 20 000 caractères retirés dans 3 cellules et 3 en-têtes : statuts.sh $st_ms ms (borne 30 s)"
verifier "ca07_cout_neutralisation (ca10_c06) : 20 000 C1, 20 000 U+202E et 20 000 CR dans 3 cellules de backlog et 3 en-têtes d'issue : 30 s au plus ($st_ms ms)" 0 "" cout_sous "$st_ms" "$st_c" 1 30000
verifier "ca07_cout_neutralisation : 6 erreurs, une par cellule et par en-tête, et le récapitulatif" 0 "" test "$(grep -c '^ERREUR E05 besoin F-0[123] : statut inconnu « Fait' "$racine_tmp/st.out")|$(grep -c '^ERREUR E10 issue 004-9[123] : statut inconnu « Fait' "$racine_tmp/st.out")|$(tail -1 "$racine_tmp/st.out")" = "3|3|STATUTS : 6 erreur(s), 0 avis"
verifier "ca07_cout_neutralisation : C1 et U+202E retirés (« Faitzz »), CR remplacés par des espaces puis tronqués à 120 caractères" 0 "" test "$(grep -c '« Faitzz »' "$racine_tmp/st.out")|$(grep -cE '« Fait {116}… »' "$racine_tmp/st.out")" = "4|2"
fi


if section "statuts.sh : preuves d'une issue, branche retenue, Abandonnée et dépendances (PRD 004, issue 004-02)" \
  docs/issues docs/issues/ docs/issues/.gitkeep docs/issues/00 docs/issues/002-01- docs/issues/002-03- docs/issues/004-61-lien.md docs/issues/004-7 \
  docs/issues/004-71-x.md docs/issues/004-71-x.md.bak docs/issues/004-72-x.md docs/issues/004-72-x.md.bak docs/issues/004-80-x.md \
  docs/issues/004-81-x.md docs/issues/004-89-x.md docs/issues/004-89-x.md.bak docs/prd docs/prd/p.md docs/reviews docs/reviews/ \
   docs/reviews/004-63.md docs/reviews/004-64.md docs/reviews/004-65.md docs/reviews/004-66.md docs/reviews/004-68.md \
  docs/reviews/004-71.md docs/reviews/004-72.md docs/reviews/004-73.md docs/reviews/004-74.md docs/reviews/004-75.md docs/reviews/004-76.md \
  docs/reviews/004-77.md docs/reviews/004-79.md docs/reviews/004-83.md docs/reviews/004-84.md docs/reviews/004-85.md docs/reviews/004-91.md \
  docs/reviews/004-92.md docs/reviews/004-93.md docs/reviews/absent.md docs/reviews/d.md docs/reviews/p.md docs/reviews/revue.md docs/reviews/sub/x.md \
  docs/reviews/x.md.bak factory/assets/pico.classless.min.css factory/scripts/ factory/scripts/dashboard.sh \
  factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh \
  factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh \
  factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table scripts/dashboard.sh scripts/etat-issues.sh scripts/statuts.sh; then
PR_OK='- 2026-11-18 : `FIN-ISSUE OK 004-9X abc1234 : 10 tests, 0 échec, 0 ignoré`.'

# ca10 : issue Fait complète = aucun constat, pour chaque forme réelle du champ revue
pr_depot
printf 'VERDICT: APPROUVÉ\n\n# Revue\n\nAPPROUVÉ\n' > docs/reviews/004-91.md
printf 'texte\nAPPROUVÉ\r\n\r\n   \n\n' > docs/reviews/004-92.md
printf 'texte\n\nAPPROUVÉ   \n' > docs/reviews/004-93.md
pr_issue 004-91 Fait "docs/reviews/004-91.md" "[$pr_c]" "$(pr_ok 004-91)"
pr_issue 004-92 Fait "docs/reviews/004-92.md (APPROUVÉ, itération 1/3)" "[$pr_cl]" "$(pr_ok 004-92)"
pr_issue 004-93 Fait "APPROUVÉ (itération 2 sur 2, docs/reviews/004-93.md)" "[$pr_c, $pr_cl]" "$(pr_ok 004-93)"
st_cas "ca10_preuves : issue Fait avec revue approuvée (trois formes du champ, lignes vides, retour chariot, espaces de fin), FIN-ISSUE OK et commits existants = aucun constat" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT

# ca11 : revue vide = A01 ; fichier absent, lien symbolique, plus de 1 Mio, forme invalide = A02 ; dernière ligne autre que APPROUVÉ = A03
pr_depot
pr_cas 004-81 ""
pr_cas 004-82 "docs/reviews/absent.md"
printf 'SECRET\nAPPROUVÉ\n' > "$racine_tmp/cible-revue.md"; ln -s "$racine_tmp/cible-revue.md" docs/reviews/004-83.md; pr_cas 004-83 "docs/reviews/004-83.md"
{ head -c $((1048577 - 11)) /dev/zero | tr '\0' 'x'; printf '\nAPPROUVÉ\n'; } > docs/reviews/004-84.md; pr_cas 004-84 "docs/reviews/004-84.md"
{ head -c $((1048576 - 11)) /dev/zero | tr '\0' 'x'; printf '\nAPPROUVÉ\n'; } > docs/reviews/004-85.md; pr_cas 004-85 "docs/reviews/004-85.md"
verifier "ca11_fichiers de revue de 1 048 577 et 1 048 576 octets créés à la taille exacte" 0 "" test "$(wc -c < docs/reviews/004-84.md | tr -d ' ')|$(wc -c < docs/reviews/004-85.md | tr -d ' ')" = "1048577|1048576"
pr_cas 004-86 "../x.md"; pr_cas 004-87 "/etc/hostname"; pr_cas 004-88 "docs/reviews/sub/x.md"; pr_cas 004-89 "docs/reviews/../../etc/hostname"
pr_cas 004-80 "docs/reviews/x.md.bak"; pr_cas 004-79 "/home/u/docs/reviews/004-79.md"; printf 'APPROUVÉ\n' > docs/reviews/004-79.md
pr_cas 004-78 "revue faite"
pr_revue 004-71 'texte\nCHANGEMENTS DEMANDÉS\n'; pr_revue 004-72 'texte\napprouvé\n'; pr_revue 004-73 'texte\nAPPROUVÉ.\n'; pr_revue 004-74 'texte\nVERDICT: APPROUVÉ\n'
pr_revue 004-75 'APPROUVÉ\ntexte\n'; pr_revue 004-76 ''; pr_revue 004-77 '\n  \n\n'
st_cas "ca11_preuves : revue vide = A01 ; absente, lien symbolique, 1 Mio + 1 octet, ../x.md, chemin absolu, sous-dossier, texte sans chemin = A02 ; dernière ligne autre = A03 (et A16 pour une ligne VERDICT: qui n'est pas la première, issue 005-02) ; 1 Mio exactement accepté ; code 0" 0 <<'TXT'
AVIS A03 issue 004-71 : Fait : la dernière ligne de docs/reviews/004-71.md n'est pas APPROUVÉ
AVIS A03 issue 004-72 : Fait : la dernière ligne de docs/reviews/004-72.md n'est pas APPROUVÉ
AVIS A03 issue 004-73 : Fait : la dernière ligne de docs/reviews/004-73.md n'est pas APPROUVÉ
AVIS A03 issue 004-74 : Fait : la dernière ligne de docs/reviews/004-74.md n'est pas APPROUVÉ
AVIS A16 issue 004-74 : fichier de revue mal formé docs/reviews/004-74.md : la première ligne n'est pas la ligne VERDICT:
AVIS A03 issue 004-75 : Fait : la dernière ligne de docs/reviews/004-75.md n'est pas APPROUVÉ
AVIS A03 issue 004-76 : Fait : la dernière ligne de docs/reviews/004-76.md n'est pas APPROUVÉ
AVIS A03 issue 004-77 : Fait : la dernière ligne de docs/reviews/004-77.md n'est pas APPROUVÉ
AVIS A02 issue 004-78 : Fait : fichier de revue introuvable ou illisible (revue faite)
AVIS A02 issue 004-79 : Fait : fichier de revue introuvable ou illisible (/home/u/docs/reviews/004-79.md)
AVIS A02 issue 004-80 : Fait : fichier de revue introuvable ou illisible (docs/reviews/x.md.bak)
AVIS A01 issue 004-81 : Fait sans champ revue renseigné
AVIS A02 issue 004-82 : Fait : fichier de revue introuvable ou illisible (docs/reviews/absent.md)
AVIS A02 issue 004-83 : Fait : fichier de revue introuvable ou illisible (docs/reviews/004-83.md)
AVIS A02 issue 004-84 : Fait : fichier de revue introuvable ou illisible (docs/reviews/004-84.md)
AVIS A02 issue 004-86 : Fait : fichier de revue introuvable ou illisible (../x.md)
AVIS A02 issue 004-87 : Fait : fichier de revue introuvable ou illisible (/etc/hostname)
AVIS A02 issue 004-88 : Fait : fichier de revue introuvable ou illisible (docs/reviews/sub/x.md)
AVIS A02 issue 004-89 : Fait : fichier de revue introuvable ou illisible (docs/reviews/../../etc/hostname)
STATUTS : 0 erreur(s), 19 avis
TXT


# ca12 : ligne « FIN-ISSUE OK <id> » dans les Notes
pr_depot
printf 'APPROUVÉ\n' > docs/reviews/revue.md
pr_fait() { pr_issue "$1" Fait "docs/reviews/revue.md" "[$pr_c]" "$2" "" "" "${3:-x}"; } # pr_fait <id> <notes> [corps avant les Notes] : issue Fait complète sauf les Notes
pr_fait 004-71 "- 2026-11-18 : une note sans preuve."
pr_fait 004-72 "$(pr_ok 004-99)"
pr_fait 004-73 '- 2026-11-18 : `FIN-ISSUE ECHEC 004-73 abc1234 : 1 échec`'
pr_fait 004-74 "" "$(pr_ok 004-74)"
pr_fait 004-75 "- \`FIN-ISSUE OK 004-751 abc1234 : 10 tests\`"
pr_fait 004-76 "- \`FIN-ISSUE OK 004-76\`"
pr_fait 004-77 "$(pr_ok 004-77)"
pr_fait 004-78 "FIN-ISSUE OK 004-78 abc1234 : sans puce ni accents graves"
pr_fait 004-79 "### Détail
$(pr_ok 004-79)"
pr_fait 004-80 "- une note

## Suite
$(pr_ok 004-80)"
st_cas "ca12_preuves : pas de ligne FIN-ISSUE OK <id> dans les Notes (autre issue, ECHEC, avant les Notes, préfixe d'un autre identifiant, fin de ligne, après la section) = A04 ; la ligne en puce, brute ou sous un sous-titre = aucun avis" 0 <<'TXT'
AVIS A04 issue 004-71 : Fait sans ligne « FIN-ISSUE OK 004-71 » dans les Notes
AVIS A04 issue 004-72 : Fait sans ligne « FIN-ISSUE OK 004-72 » dans les Notes
AVIS A04 issue 004-73 : Fait sans ligne « FIN-ISSUE OK 004-73 » dans les Notes
AVIS A04 issue 004-74 : Fait sans ligne « FIN-ISSUE OK 004-74 » dans les Notes
AVIS A04 issue 004-75 : Fait sans ligne « FIN-ISSUE OK 004-75 » dans les Notes
AVIS A04 issue 004-76 : Fait sans ligne « FIN-ISSUE OK 004-76 » dans les Notes
AVIS A04 issue 004-80 : Fait sans ligne « FIN-ISSUE OK 004-80 » dans les Notes
STATUTS : 0 erreur(s), 7 avis
TXT
printf -- '---\nid: 004-81\nbesoin: F-01\nstatut: Fait\ndepend_de: []\ncommits: [%s]\nrevue: docs/reviews/revue.md\n---\n\n## Objectif\nx\n' "$pr_c" > docs/issues/004-81-x.md
rm -f docs/issues/004-7[1-9]-x.md docs/issues/004-80-x.md
st_cas "ca12_preuves : sans section Notes = A04" 0 <<'TXT'
AVIS A04 issue 004-81 : Fait sans ligne « FIN-ISSUE OK 004-81 » dans les Notes
STATUTS : 0 erreur(s), 1 avis
TXT


# ca13 : commits déclarés
pr_depot
printf 'APPROUVÉ\n' > docs/reviews/revue.md
pr_commits() { pr_issue "$1" Fait "docs/reviews/revue.md" "$2" "$(pr_ok "$1")"; } # pr_commits <id> <valeur brute de commits:> : issue Fait complète sauf les commits
git branch 0000001 HEAD
pr_maj="$(printf '%s' "$pr_c" | tr 'a-f' 'A-F')"
PR_41="$(printf 'a%.0s' $(seq 1 41))"
pr_commits 004-71 "[]"; pr_commits 004-72 "[deadbee]"; pr_commits 004-73 "[zzz]"; pr_commits 004-74 '[$(x)]'; pr_commits 004-75 "[--help]"; pr_commits 004-76 "[$PR_41]"
pr_commits 004-77 "[$pr_c]"; pr_commits 004-78 "[abcdef]"; pr_commits 004-79 "[$pr_maj]"; pr_commits 004-80 "
  - $pr_cl
  - deadbee2"
pr_commits 004-81 "[0000001]"; pr_commits 004-82 ""
pr_commits 004-83 "[abcdefg]"; pr_commits 004-84 '[$(touch${IFS}marque)]'; pr_commits 004-85 "[--output=x1234]"
pr_shim_git
PATH="$racine_tmp/shim:$PATH" st_cas "ca13_preuves : commits: vide = A05 ; hexadécimal absent, non hexadécimal, 6 ou 41 caractères, nom de branche = A06 ; commit existant (court, complet, majuscules) = aucun avis" 0 <<TXT
AVIS A05 issue 004-71 : Fait sans commit déclaré
AVIS A06 issue 004-72 : commit déclaré introuvable : deadbee
AVIS A06 issue 004-73 : commit déclaré introuvable : zzz
AVIS A06 issue 004-74 : commit déclaré introuvable : \$(x)
AVIS A06 issue 004-75 : commit déclaré introuvable : --help
AVIS A06 issue 004-76 : commit déclaré introuvable : $PR_41
AVIS A06 issue 004-78 : commit déclaré introuvable : abcdef
AVIS A06 issue 004-80 : commit déclaré introuvable : deadbee2
AVIS A06 issue 004-81 : commit déclaré introuvable : 0000001
AVIS A05 issue 004-82 : Fait sans commit déclaré
AVIS A06 issue 004-83 : commit déclaré introuvable : abcdefg
AVIS A06 issue 004-84 : commit déclaré introuvable : \$(touch\${IFS}marque)
AVIS A06 issue 004-85 : commit déclaré introuvable : --output=x1234
STATUTS : 0 erreur(s), 13 avis
TXT
verifier "ca13_preuves : une seule vérification groupée par Git (cat-file --batch-check), pas d'autre appel à cause des commits" 0 "" test "$(grep -c '^cat-file --batch-check' "$racine_tmp/git.args")|$(grep -vc '^cat-file\|^for-each-ref' "$racine_tmp/git.args")" = "1|0"
verifier "ca13_preuves : seules des valeurs hexadécimales de 7 à 40 caractères parviennent à Git (zzz, \$(x), --help, 41 caractères : aucun appel sur ces valeurs)" 0 "" test "$(grep -c . "$racine_tmp/git.stdin")|$(grep -vc '^[0-9a-f]\{7,40\}$' "$racine_tmp/git.stdin")" = "6|0"


# ca14 : les issues réelles terminées avant ce besoin (copie de celles du dépôt de la factory) ne produisent que des avis
pr_depot
pr_reel() { # pr_reel <dossier> : chemins des fichiers 001-* à 003-* du dossier dans le dépôt de la factory (HEAD, ou fichiers hors dépôt Git)
  if depot_git "$depot"; then git -C "$depot" ls-tree --name-only HEAD "$1/"; else (cd "$depot" && ls "$1"/*); fi | grep -E "^$1/00[123]-"
}
for pr_f in $(pr_reel docs/issues) $(pr_reel docs/reviews); do lire_depot "$depot" "$pr_f" > "$pr_f"; done
# 002-01 et 002-03 ont été rattrapées depuis (commits et revue renseignés) : la copie rétablit leur état d'avant F-09 (champs vides), pour garder la garde « Fait d'avant F-09 à champs vides = avis, jamais erreur »
for pr_f in docs/issues/002-01-*.md docs/issues/002-03-*.md; do sed -e 's/^commits: .*/commits: []/' -e 's/^revue: .*/revue:/' "$pr_f" > "$pr_f.tmp" && mv "$pr_f.tmp" "$pr_f"; done
# leurs besoins (F-01, F-05, F-08) et PRD, dans un état cohérent avec des issues terminées et non fusionnées : « En revue »
for pr_f in 001-verdict-revue 002-criteres-tests-bash 003-dashboard-a-jour; do lire_depot "$depot" "docs/prd/$pr_f.md" > "docs/prd/$pr_f.md"; done
printf '%s\n' '| F-01 | B | P1 | En revue | `docs/prd/001-verdict-revue.md` | |' '| F-05 | B | P1 | En revue | `docs/prd/002-criteres-tests-bash.md` | |' '| F-08 | B | P1 | En revue | `docs/prd/003-dashboard-a-jour.md` | |' | st_backlog
scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; pr_code=$?
verifier "ca14_issues réelles 001-01 à 003-05 : copiées dans un dépôt jetable (17 issues)" 0 "" test "$(ls docs/issues/00[123]-*.md | wc -l | tr -d ' ')" = 17
verifier "ca14_issues réelles : aucune erreur, le code de sortie est celui des seules erreurs (0), avis présents" 0 "" test "$pr_code|$(grep -c '^ERREUR' "$racine_tmp/st.out")|$(grep -Ec '^STATUTS : 0 erreur\(s\), [1-9][0-9]* avis$' "$racine_tmp/st.out")|$(wc -c < "$racine_tmp/st.err" | tr -d ' ')" = "0|0|1|0"
verifier "ca14_issues réelles : 002-01 et 002-03 (revue vide) = avis A01, et rien d'autre ne les concerne comme erreur" 0 "" test "$(grep -c '^AVIS A01 issue 002-0[13] : Fait sans champ revue renseigné$' "$racine_tmp/st.out")" = 2


# ca15 : issue En revue sans fichier de revue lisible = A07
pr_depot; pr_besoin "En cours"
git branch feat/b HEAD
pr_er() { pr_issue "$1" "${3:-En revue}" "$2" "[]" "" "" feat/b; } # pr_er <id> <revue> [statut] : issue sur la branche feat/b (existante), sans commits ni notes
pr_er 004-71 ""; pr_er 004-72 "docs/reviews/absent.md"; pr_er 004-75 "docs/reviews/x/../y.md"
printf 'texte\nCHANGEMENTS DEMANDÉS\n' > docs/reviews/004-73.md; pr_er 004-73 "docs/reviews/004-73.md"
: > docs/reviews/004-74.md; pr_er 004-74 "APPROUVÉ (itération 1, docs/reviews/004-74.md)"
ln -s "$racine_tmp/cible-revue.md" docs/reviews/004-76.md; pr_er 004-76 "docs/reviews/004-76.md"
pr_er 004-77 "docs/reviews/absent.md" "À faire"; pr_er 004-78 "docs/reviews/absent.md" "En cours"; pr_er 004-79 "" "En cours"
st_cas "ca15_preuves : En revue sans revue, avec fichier absent, sans forme valide ou lien symbolique = A07 (chemin ou champ) ; fichier lisible quelle que soit sa dernière ligne = aucun avis ; À faire et En cours avec un champ revue = aucun avis" 0 <<'TXT'
AVIS A07 issue 004-71 : En revue sans fichier de revue ()
AVIS A07 issue 004-72 : En revue sans fichier de revue (docs/reviews/absent.md)
AVIS A07 issue 004-75 : En revue sans fichier de revue (docs/reviews/x/../y.md)
AVIS A07 issue 004-76 : En revue sans fichier de revue (docs/reviews/004-76.md)
STATUTS : 0 erreur(s), 4 avis
TXT


# ca16 : issue En cours ou En revue (statut effectif) sans branche retenue = A08
pr_depot; pr_besoin "En cours"
printf 'APPROUVÉ\n' > docs/reviews/revue.md
pr_enc 004-71 "En cours"; pr_enc 004-72 "En revue" feat/absente
pr_enc 004-74 "En cours"; git branch feat/004-74-a; git branch fix/004-74-b
pr_enc 004-75 "En cours" feat/b; git branch feat/b
pr_enc 004-76 "En cours"; git branch feat/004-76-x
pr_issue 004-77 Fait docs/reviews/revue.md "[$pr_c]" "$(pr_ok 004-77)"
pr_enc 004-78 "À faire"; pr_enc 004-79 "À faire" feat/absente
pr_enc 004-73 "À faire" feat/c; sur_branche feat/c 004-73 "En cours" feat/c
pr_enc 004-70 "À faire"; git branch feat/004-70-a; git branch fix/004-70-b
st_cas "ca16_branche : En cours ou En revue sans branche (absente, déclarée inexistante) = A08 « sans branche retenue » ; branches ambiguës = A08 avec la liste ; branche déclarée, déduite, Fait sans branche, À faire (même ambiguë) = aucun avis ; statut effectif En cours lu sur la branche = aucun avis" 0 <<'TXT'
AVIS A08 issue 004-71 : En cours sans branche retenue
AVIS A17 issue 004-71 : En cours sans champ branche renseigné
AVIS A08 issue 004-72 : En revue sans branche retenue
AVIS A08 issue 004-74 : En cours : branche ambiguë : feat/004-74-a, fix/004-74-b
AVIS A17 issue 004-74 : En cours sans champ branche renseigné
AVIS A17 issue 004-76 : En cours sans champ branche renseigné
STATUTS : 0 erreur(s), 6 avis
TXT
# valeurs hostiles dans les noms de branche : lues comme du texte (CS-02)
pr_depot; pr_besoin "En cours"
printf 'APPROUVÉ\n' > docs/reviews/revue.md
pr_enc 004-71 "En cours"; git branch 'feat/004-71-$(touch${IFS}marque)'; git branch 'fix/004-71-;touch${IFS}marque'
st_cas "ca16_branche : noms de branche hostiles dans la liste ambiguë : écrits tels quels, rien n'est exécuté" 0 <<'TXT'
AVIS A08 issue 004-71 : En cours : branche ambiguë : feat/004-71-$(touch${IFS}marque), fix/004-71-;touch${IFS}marque
AVIS A17 issue 004-71 : En cours sans champ branche renseigné
STATUTS : 0 erreur(s), 2 avis
TXT
verifier "ca16_branche : le fichier « marque » n'existe pas" 0 "" test ! -e marque


# ca16 : un fichier d'issue refusé (lien symbolique) n'est jamais lu pour rattacher les branches (CS-03)
pr_depot; pr_besoin "En cours"
printf -- '---\nid: 004-60\nbranche:\nstatut: Fait\n---\nSECRET\n' > "$racine_tmp/cible-issue.md"
pr_enc 004-60 "En cours"; git branch feat/004-60-z; ln -s "$racine_tmp/cible-issue.md" docs/issues/004-61-lien.md
st_cas "ca16_branche : un lien symbolique d'issue (E14) qui porte le même identifiant ne rend pas la branche déduite ambiguë ni absente ; son contenu n'apparaît pas" 1 <<'TXT'
ERREUR E14 fichier docs/issues/004-61-lien.md : fichier d'issue illisible (lien symbolique)
AVIS A17 issue 004-60 : En cours sans champ branche renseigné
STATUTS : 1 erreur(s), 1 avis
TXT


# ca17 : issue Abandonnée = raison écrite dans les Notes (E13) ; jamais promue ni rétrogradée par sa branche
pr_depot; pr_besoin Abandonnée Abandonné
pr_ab() { pr_issue "$1" "Abandonnée" "" "[]" "$2" "" "" "${3:-x}"; } # pr_ab <id> <notes> [corps avant les Notes] : issue Abandonnée
pr_ab 004-71 "- 2026-11-18 : une note sans raison."
pr_ab 004-72 "Abandonnée par l'utilisateur, sans puce."
pr_ab 004-73 "- 2026-11-18 : abandonnee (sans accent)."
pr_ab 004-74 "" "- Abandonnée avant les Notes"
pr_ab 004-75 "- 2026-11-18 : Abandonnée par l'utilisateur (périmètre retiré)."
pr_ab 004-76 "  * Abandonnée, indentée"
pr_ab 004-77 "+ Abandonnée"
pr_ab 004-78 "- une note

## Suite
- Abandonnée mais hors des Notes"
st_cas "ca17_abandonnee : sans ligne à puce contenant « Abandonnée » dans les Notes (sans puce, sans accent, avant les Notes, après la section) = E13, code 1 ; avec la ligne (puces - * +, indentée) = aucun constat" 1 <<'TXT'
ERREUR E13 issue 004-71 : statut Abandonnée sans raison dans les Notes
ERREUR E13 issue 004-72 : statut Abandonnée sans raison dans les Notes
ERREUR E13 issue 004-73 : statut Abandonnée sans raison dans les Notes
ERREUR E13 issue 004-74 : statut Abandonnée sans raison dans les Notes
ERREUR E13 issue 004-78 : statut Abandonnée sans raison dans les Notes
STATUTS : 5 erreur(s), 0 avis
TXT
# statut effectif : Abandonnée local reste Abandonnée même si sa branche dit Fait ; Fait local reste Fait même si sa branche dit Abandonnée
pr_depot
pr_ab 004-71 "- 2026-11-18 : Abandonnée." "x"; printf 'APPROUVÉ\n' > docs/reviews/revue.md
sed -i.bak 's/^branche:.*/branche: feat\/a/' docs/issues/004-71-x.md; rm docs/issues/004-71-x.md.bak
pr_issue 004-72 Fait docs/reviews/revue.md "[$pr_c]" "$(pr_ok 004-72)" "" feat/f; sed -i.bak 's/^branche:.*/branche: feat\/f/' docs/issues/004-72-x.md; rm docs/issues/004-72-x.md.bak
gd_ add -A; gd_ commit -qm fixtures
sur_branche feat/a 004-71 "Fait" feat/a; sur_branche feat/f 004-72 "Abandonnée" feat/f
scripts/dashboard.sh --sortie "$racine_tmp/ca17.html" >/dev/null 2>&1
verifier "ca17_abandonnee : Abandonnée local dont la branche dit Fait reste dans « (autre) » ; Fait local dont la branche dit Abandonnée reste dans « Fait » (statut effectif)" 0 "" test "$(colonne_de 004-71 "$racine_tmp/ca17.html")|$(colonne_de 004-72 "$racine_tmp/ca17.html")" = "(autre)|Fait"
st_cas "ca17_abandonnee : Abandonnée avec sa raison et Fait complet : aucun constat" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT


# ca18 : dépendances d'une issue
pr_depot; pr_besoin "En cours"
printf 'APPROUVÉ\n' > docs/reviews/revue.md; git branch feat/b HEAD
pr_full() { pr_issue "$1" Fait docs/reviews/revue.md "[$pr_c]" "$(pr_ok "$1")" "${2:-}" "${3:-}"; } # pr_full <id> [depend_de] [branche] : issue Fait complète
pr_ab 004-70 "- 2026-11-18 : Abandonnée."
pr_issue 004-71 "À faire" "" "[]" "" "004-70"
pr_issue 004-72 "En cours" "" "[]" "" "004-70" feat/b
pr_issue 004-73 "En revue" docs/reviews/revue.md "[]" "" "004-70" feat/b
pr_issue 004-74 "À faire" "" "[]" "" "004-99"
pr_full 004-75 "004-76"; pr_issue 004-76 "En cours" "" "[]" "" "" feat/b
pr_full 004-77 "004-70"; pr_full 004-78 "004-99"
pr_issue 004-79 "À faire" "" "[]" "" "004-80"; pr_issue 004-80 "À faire" "" "[]" "" "" feat/c; sur_branche feat/c 004-80 "Fait" feat/c
pr_issue 004-81 "À faire" "" "[]" "" "004-70, 004-99"
pr_issue 004-82 "À faire" "" "[]" "" "004-83"; pr_issue 004-83 "Bof" "" "[]" "" ""
pr_issue 004-84 "À faire" "" "[]" "" "004-7"
pr_full 004-85 "004-86"; pr_full 004-86
pr_full 004-87 "004-80" # dépendance À faire en local mais Fait sur sa branche (statut effectif) : terminée
pr_issue 004-88 "À faire" "" "[]" "" "004-89"; pr_ab 004-89 "- 2026-11-18 : Abandonnée."; sed -i.bak 's/^branche:.*/branche: feat\/g/' docs/issues/004-89-x.md; rm docs/issues/004-89-x.md.bak; sur_branche feat/g 004-89 "Fait" feat/g # Abandonnée en local, Fait sur sa branche : reste Abandonnée
pr_issue 004-90 "À faire" "" "[]" "" "004-99" feat/h; sur_branche feat/h 004-90 "Fait" feat/h # Fait sur sa branche (statut effectif) : une dépendance inconnue ne lui est pas reprochée
pr_issue 004-91 "Abandonnée" "" "[]" "- Abandonnée" "004-99" # Abandonnée : aucune dépendance contrôlée
st_cas "ca18_dependances : dépendance Abandonnée d'une issue À faire, En cours ou En revue = A09 ; inexistante = A10 (et 004-7 n'est pas 004-70) ; Fait avec une dépendance En cours = A11 ; Fait avec une dépendance Abandonnée ou inexistante, dépendance Fait sur sa branche, dépendance d'une issue en E10 = aucun avis" 1 <<'TXT'
ERREUR E10 issue 004-83 : statut inconnu « Bof » (attendus : À faire, En cours, En revue, Fait, Abandonnée)
AVIS A09 issue 004-71 : dépend de l'issue Abandonnée 004-70
AVIS A09 issue 004-72 : dépend de l'issue Abandonnée 004-70
AVIS A09 issue 004-73 : dépend de l'issue Abandonnée 004-70
AVIS A10 issue 004-74 : dépend de 004-99, issue inconnue
AVIS A11 issue 004-75 : Fait alors que la dépendance 004-76 n'est pas terminée
AVIS A09 issue 004-81 : dépend de l'issue Abandonnée 004-70
AVIS A10 issue 004-81 : dépend de 004-99, issue inconnue
AVIS A10 issue 004-84 : dépend de 004-7, issue inconnue
AVIS A09 issue 004-88 : dépend de l'issue Abandonnée 004-89
STATUTS : 1 erreur(s), 9 avis
TXT
# la dépendance Abandonnée n'est pas levée : etat-issues --prochaine ne rend pas l'issue, le dashboard la marque bloquée (comportement inchangé)
pr_depot
pr_ab 004-70 "- 2026-11-18 : Abandonnée."; pr_issue 004-71 "À faire" "" "[]" "" "004-70"
verifier_exact "ca18_dependances : etat-issues --prochaine ne rend pas l'issue dont la dépendance est Abandonnée (code 1, rien d'écrit)" 1 "" scripts/etat-issues.sh --prochaine
scripts/dashboard.sh --sortie "$racine_tmp/ca18.html" >/dev/null 2>&1
verifier "ca18_dependances : le dashboard marque l'issue bloquée" 0 "bloquée" carte_de 004-71 "$racine_tmp/ca18.html"
# valeurs hostiles dans depend_de : lues comme du texte
pr_depot; pr_besoin "À faire"
pr_issue 004-71 "À faire" "" "[]" "" '$(touch${IFS}marque)'; pr_issue 004-72 "À faire" "" "[]" "" '*'; pr_issue 004-73 "À faire" "" "[]" "" '--help'; pr_issue 004-74 "À faire" "" "[]" "" "004-7$(printf '\037')1"
pr_issue 004-75 "À faire" "" "[]" "" '[a-z]'; pr_issue 004-76 "À faire" "" "[]" "" '.*'
st_cas "ca18_dependances : dépendances hostiles (\$(…), *, --help, 0x1F, [a-z], .*) = A10 avec la valeur neutralisée, jamais un motif ni une commande" 0 <<'TXT'
AVIS A10 issue 004-71 : dépend de $(touch${IFS}marque), issue inconnue
AVIS A10 issue 004-72 : dépend de *, issue inconnue
AVIS A10 issue 004-73 : dépend de --help, issue inconnue
AVIS A10 issue 004-74 : dépend de 004-71, issue inconnue
AVIS A10 issue 004-75 : dépend de [a-z], issue inconnue
AVIS A10 issue 004-76 : dépend de .*, issue inconnue
STATUTS : 0 erreur(s), 6 avis
TXT
verifier "ca18_dependances : le fichier « marque » n'existe pas" 0 "" test ! -e marque


# Sûreté des preuves : valeurs hostiles, dossier de revues en lien symbolique, fichiers spéciaux, nombre d'appels Git
pr_depot
pr_cas 004-71 "$(printf 'a\rERREUR E13 issue 004-71 : forgé\tx\033[31m')"
pr_cas 004-72 "$(printf 'x%.0s' $(seq 1 130))"
pr_cas 004-73 '$(touch${IFS}marque)'
pr_issue 004-74 Fait "" "[$(printf '1\033[31m2\rERREUR E13 forgé')]" "$(pr_ok 004-74)"
st_cas "ca11_sûreté :  champ revue et commit à caractères de contrôle, retour chariot ou 130 caractères : une seule ligne par constat, neutralisés, tronqués à 120 caractères, rien de forgé" 0 <<TXT
AVIS A02 issue 004-71 : Fait : fichier de revue introuvable ou illisible (a ERREUR E13 issue 004-71 : forgé x[31m)
AVIS A02 issue 004-72 : Fait : fichier de revue introuvable ou illisible ($(printf 'x%.0s' $(seq 1 120))…)
AVIS A02 issue 004-73 : Fait : fichier de revue introuvable ou illisible (\$(touch\${IFS}marque))
AVIS A01 issue 004-74 : Fait sans champ revue renseigné
AVIS A06 issue 004-74 : commit déclaré introuvable : 1[31m2 ERREUR E13 forgé
STATUTS : 0 erreur(s), 5 avis
TXT
verifier "ca13_sûreté : le fichier « marque » n'existe pas" 0 "" test ! -e marque
pr_depot
mkdir "$racine_tmp/hors-revues"; printf 'SECRET\nAPPROUVÉ\n' > "$racine_tmp/hors-revues/004-71.md"; rm -rf docs/reviews; ln -s "$racine_tmp/hors-revues" docs/reviews
pr_cas 004-71 "docs/reviews/004-71.md"
st_cas "ca11_sûreté : docs/reviews en lien symbolique : le fichier de revue vers l'extérieur n'est pas lu (A02), son contenu n'apparaît nulle part" 0 <<'TXT'
AVIS A02 issue 004-71 : Fait : fichier de revue introuvable ou illisible (docs/reviews/004-71.md)
STATUTS : 0 erreur(s), 1 avis
TXT
verifier "ca11_sûreté : SECRET absent des sorties" 0 "" test "$(cat "$racine_tmp/st.out" "$racine_tmp/st.err" | grep -c SECRET)" = 0
pr_depot
mkdir docs/reviews/d.md; mkfifo docs/reviews/p.md; pr_cas 004-71 "docs/reviews/d.md"; pr_cas 004-72 "docs/reviews/p.md"
perl -e 'alarm 120; exec @ARGV' scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; pr_code=$?
verifier "ca11_sûreté : un dossier ou un tube nommé x.md n'est pas un fichier de revue (A02), sans blocage (limite de sécurité de 120 s)" 0 "" test "$pr_code|$(grep -c '^AVIS A02 ' "$racine_tmp/st.out")|$(wc -c < "$racine_tmp/st.err" | tr -d ' ')" = "0|2|0"

# nombre d'appels Git : un seul appel groupé pour les commits, quel que soit le nombre d'issues ; aucun appel de vérification sans issue Fait
pr_compte() { # pr_compte <nombre d'issues Fait> : crée n issues Fait complètes (branche vide) et compte les appels Git de statuts.sh
  garde_ecriture pr_compte || return $?
  pr_depot; printf 'APPROUVÉ\n' > docs/reviews/revue.md
  local k; for k in $(seq 1 "$1"); do pr_full "$(printf '004-%02d' "$k")"; done
  pr_shim_git; PATH="$racine_tmp/shim:$PATH" scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"
  wc -l < "$racine_tmp/git.args" | tr -d ' '
}
pr_n3="$(pr_compte 3)"; pr_n30="$(pr_compte 30)"
verifier "ca13_sûreté : appels Git de statuts.sh identiques pour 3 et 30 issues Fait avec commits ($pr_n3 et $pr_n30), au plus 4 (lecture des branches, branches fusionnées dans develop, fichiers dans develop, vérification groupée des commits)" 0 "" test "$pr_n3|$pr_n30" = "4|4"
pr_depot; pr_issue 004-71 "À faire" "" "[]" ""; pr_issue 004-72 "Abandonnée" "" "[]" "- Abandonnée"
pr_shim_git; PATH="$racine_tmp/shim:$PATH" scripts/statuts.sh > /dev/null 2>&1
verifier "ca13_sûreté : aucune issue Fait = aucune vérification de commit (pas d'appel cat-file)" 0 "" test "$(grep -c '^cat-file' "$racine_tmp/git.args")" = 0



# ca13 : hors dépôt Git (copie de verify-clean), « git cat-file » sort sans lire son entrée. SIGPIPE ignoré (CI Linux) et entrée plus grande que le tampon de tube (2500 commits, 100 Ko) :
# l'écriture dans le tube fermé échoue à coup sûr, elle ne doit rien écrire sur la sortie d'erreur ; les commits non vérifiés restent A06.
pr_depot; printf 'APPROUVÉ\n' > docs/reviews/revue.md
pr_issue 004-71 Fait "docs/reviews/revue.md" "[$(awk 'BEGIN { for (i = 1; i <= 2500; i++) printf "%s%040d", (i > 1 ? ", " : ""), i }')]" "$(pr_ok 004-71)"
mkdir -p "$racine_tmp/shim-muet"
printf '#!/bin/sh\n[ "$1" = cat-file ] && exit 128\nexec "%s" "$@"\n' "$(command -v git)" > "$racine_tmp/shim-muet/git"; chmod +x "$racine_tmp/shim-muet/git"
( trap '' PIPE; PATH="$racine_tmp/shim-muet:$PATH" perl -e 'alarm 120; exec @ARGV' scripts/statuts.sh ) > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; pr_code=$?
verifier "ca13_sûreté : git cat-file qui sort sans lire son entrée, SIGPIPE ignoré : code 0, rien sur la sortie d'erreur, A06 pour chaque commit ($(head -n 1 "$racine_tmp/st.err"))" 0 "" test "$pr_code|$(wc -c < "$racine_tmp/st.err" | tr -d ' ')|$(grep -c '^AVIS A06 issue 004-71 : commit déclaré introuvable : ' "$racine_tmp/st.out")" = "0|0|2500"

# ca13 : le wrapper scripts/statuts.sh du dépôt (liens vers factory/scripts/) trouve toutes ses bibliothèques
"$depot/scripts/statuts.sh" > "$racine_tmp/w.out" 2> "$racine_tmp/w.err"; pr_code=$?
verifier "ca13_wrapper : scripts/statuts.sh du dépôt réel : code 0 ou 1, rien sur la sortie d'erreur, récapitulatif présent" 0 "" test "$([ "$pr_code" -le 1 ] && echo ok)|$(wc -c < "$racine_tmp/w.err" | tr -d ' ')|$(grep -c '^STATUTS : ' "$racine_tmp/w.out")" = "ok|0|1"


# ca11 : revue au format F-01 (VERDICT en première ligne, lecture de verdict-revue.sh) ou ancienne (dernière ligne APPROUVÉ)
pr_depot
pr_revue 004-61 'VERDICT: APPROUVÉ\n\n# Revue\nune dernière ligne quelconque\n'
pr_revue 004-62 'verdict :  approuvé \r\nsuite\r\nfin\r\n'
pr_revue 004-63 'VERDICT: CHANGEMENTS DEMANDÉS\n\nAPPROUVÉ\n'
pr_revue 004-64 'VERDICT: APPROUVÉ\nsuite\nVERDICT: APPROUVÉ\n'
pr_revue 004-65 'VERDICT: APPROUVE\nsuite\n'
pr_revue 004-66 'VERDICT: INCONNU\nsuite\n'
pr_revue 004-67 'texte\n\nAPPROUVÉ\n'
pr_revue 004-68 'VERDICT: CHANGEMENTS DEMANDÉS\n\nVERDICT: APPROUVÉ\n'
st_cas "ca11_verdict : première ligne VERDICT: APPROUVÉ (casse, espaces, CRLF tolérés) ou dernière ligne APPROUVÉ = aucun avis ; CHANGEMENTS DEMANDÉS, INCONNU, sans accent, deux lignes VERDICT = A03 (et A16 pour les deux lignes VERDICT, issue 005-02)" 0 <<'TXT'
AVIS A03 issue 004-63 : Fait : la dernière ligne de docs/reviews/004-63.md n'est pas APPROUVÉ
AVIS A03 issue 004-64 : Fait : la dernière ligne de docs/reviews/004-64.md n'est pas APPROUVÉ
AVIS A16 issue 004-64 : fichier de revue mal formé docs/reviews/004-64.md : plus d'une ligne VERDICT:
AVIS A03 issue 004-65 : Fait : la dernière ligne de docs/reviews/004-65.md n'est pas APPROUVÉ
AVIS A03 issue 004-66 : Fait : la dernière ligne de docs/reviews/004-66.md n'est pas APPROUVÉ
AVIS A03 issue 004-68 : Fait : la dernière ligne de docs/reviews/004-68.md n'est pas APPROUVÉ
AVIS A16 issue 004-68 : fichier de revue mal formé docs/reviews/004-68.md : plus d'une ligne VERDICT:
STATUTS : 0 erreur(s), 7 avis
TXT
fi


if section "statuts.sh : cohérence des besoins avec leurs issues (PRD 004, issue 004-03)" \
  'scripts/*' docs/issues/ docs/issues/.gitkeep docs/issues/004-7 docs/issues/004-73-x.md docs/issues/004-74-x.md docs/issues/004-75-x.md docs/prd \
   docs/prd/absent.md docs/prd/lien.md docs/prd/p.md docs/prd/p.md.bak docs/prd/q.md docs/reviews docs/reviews/revue.md \
  factory/scripts factory/scripts/lib- factory/scripts/lib-besoins.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh \
  factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh \
  factory/scripts/statuts.table; then
# ca19 : chaque bibliothèque de factory/scripts a son lien dans scripts/ (le wrapper scripts/statuts.sh les source toutes) ; le wrapper du dépôt réel les trouve
bs_manquants=""
for bs_lib in "$factory"/scripts/lib-*.sh; do
  [ -L "$depot/scripts/$(basename "$bs_lib")" ] && [ -f "$depot/scripts/$(basename "$bs_lib")" ] || bs_manquants="$bs_manquants $(basename "$bs_lib")"
done
verifier "ca19_wrapper : chaque factory/scripts/lib-*.sh a son lien scripts/lib-*.sh (manquants :${bs_manquants:- aucun})" 0 "" test -z "$bs_manquants"
"$depot/scripts/statuts.sh" > "$racine_tmp/w.out" 2> "$racine_tmp/w.err"; bs_code=$?
verifier "ca19_wrapper : scripts/statuts.sh du dépôt réel lance le contrôle des besoins : code 0 ou 1, rien sur la sortie d'erreur, récapitulatif présent" 0 "" test "$([ "$bs_code" -le 1 ] && echo ok)|$(wc -c < "$racine_tmp/w.err" | tr -d ' ')|$(grep -c '^STATUTS : ' "$racine_tmp/w.out")" = "ok|0|1"

# Assistants de la section : dépôt jetable (branche develop, un commit), backlog, issues complètes. $bs_c = identifiant court du premier commit.

# ca19 : issue sans besoin connu = E12, comptée pour aucun besoin
bs_depot
printf '%s\n' '| F-1 | B | P1 | À faire | | |' '| F-10 | B | P1 | À faire | | |' '| F-02 | B | P1 | Spécifié | `docs/prd/p.md` | |' | st_backlog
git branch feat/b
bs_issue 004-71 "En cours" "" feat/b; bs_issue 004-72 "En cours" "F-99" feat/b; bs_issue 004-73 "En cours" "F-02, F-1" feat/b; bs_issue 004-74 "À faire" "F-1" "" none; bs_issue 004-75 "À faire" "F-10" "" none
bs_issue 004-76 "En cours" "F-0" feat/b; bs_issue 004-77 "En cours" "f-02" feat/b; bs_issue 004-78 "À faire" '"F-1"' "" none
bs_issue 004-79 "En cours" "F-02$(printf '\037')x" feat/b; bs_issue 004-80 "En cours" '*' feat/b; bs_issue 004-81 "En cours" '.*' feat/b; bs_issue 004-82 "En cours" '$(touch${IFS}marque)' feat/b
st_cas "ca19_besoin : besoin vide, absent du backlog (F-99, F-0, f-02) ou à plusieurs valeurs = E12 (valeur entre guillemets, vide comprise), l'issue n'est comptée pour aucun besoin (F-02 Spécifié ne reçoit pas d'E07) ; F-1 et F-10 sont deux besoins distincts ; guillemets de bord retirés" 1 <<'TXT'
ERREUR E12 issue 004-71 : besoin «  » inconnu du backlog
ERREUR E12 issue 004-72 : besoin « F-99 » inconnu du backlog
ERREUR E12 issue 004-73 : besoin « F-02, F-1 » inconnu du backlog
ERREUR E12 issue 004-76 : besoin « F-0 » inconnu du backlog
ERREUR E12 issue 004-77 : besoin « f-02 » inconnu du backlog
ERREUR E12 issue 004-79 : besoin « F-02x » inconnu du backlog
ERREUR E12 issue 004-80 : besoin « * » inconnu du backlog
ERREUR E12 issue 004-81 : besoin « .* » inconnu du backlog
ERREUR E12 issue 004-82 : besoin « $(touch${IFS}marque) » inconnu du backlog
STATUTS : 9 erreur(s), 0 avis
TXT
verifier "ca19_besoin : valeurs hostiles (\$(…), *, .*, 0x1F) lues comme du texte : le fichier « marque » n'existe pas" 0 "" test ! -e marque
# CA-08 (PRD 035, RG-04) : la ligne ci-dessus, relue dans ce fichier et évaluée avec un « verifier » qui n'écrit que le titre : le titre sort tel quel, rien d'autre sur les deux flux
st_titre_hostile() { ( verifier() { ok "$1"; }; eval "$(grep '^verifier .ca19_besoin : valeurs hostiles' "$ici/statuts.sh")" ) 2>&1; }
verifier_exact "ca08_titre_de_ca19_besoin_ecrit_tel_quel : aucune commande exécutée, aucun « command not found »" 0 "  ok   ca19_besoin : valeurs hostiles (\$(…), *, .*, 0x1F) lues comme du texte : le fichier « marque » n'existe pas" st_titre_hostile

# ca20 : besoin Spécifié, En cours, En revue ou Fait sans PRD valide = E06 ; les autres statuts n'exigent rien
bs_depot
printf 'x\n' > hors-depot.md; ln -s ../../hors-depot.md docs/prd/lien.md # le lien vise un fichier existant : il n'est pas suivi
printf '%s\n' \
  '| F-01 | B | P1 | Spécifié | | |' \
  '| F-02 | B | P1 | En cours | `docs/prd/absent.md` | |' \
  '| F-03 | B | P1 | En revue | `docs/prd/p.md`, `docs/prd/absent.md` | |' \
  '| F-04 | B | P1 | Fait | à définir | |' \
  '| F-05 | B | P1 | À faire | | |' \
  '| F-06 | B | P1 | En clarification | | |' \
  '| F-07 | B | P1 | Abandonnée | | Abandonné |' \
  '| F-08 | B | P1 | Spécifié | [PRD](docs/prd/p.md) et `docs/prd/q.md` | |' \
  '| F-09 | B | P1 | Spécifié | ../docs/prd/p.md | |' \
  '| F-10 | B | P1 | Spécifié | `docs/prd/lien.md` | |' \
  '| F-11 | B | P1 | Spécifié | docs/prd/p.md.bak | |' | st_backlog
bs_issue 004-71 "En cours" F-02 feat/b none; bs_issue 004-72 "Fait" F-03 feat/nf none; bs_issue 004-73 "Fait" F-04 feat/b none
st_cas "ca20_prd : colonne PRD vide, fichier absent (parmi plusieurs), texte sans chemin, chemin avec .., lien symbolique ou nom plus long = E06 pour Spécifié, En cours, En revue et Fait ; À faire, En clarification, Abandonnée sans PRD, et PRD présent sans issue (plusieurs chemins, lien Markdown) = aucun constat" 1 <<'TXT'
ERREUR E06 besoin F-01 : statut Spécifié sans PRD valide (colonne PRD vide)
ERREUR E06 besoin F-02 : statut En cours sans PRD valide (fichier absent : docs/prd/absent.md)
ERREUR E06 besoin F-03 : statut En revue sans PRD valide (fichier absent : docs/prd/absent.md)
ERREUR E06 besoin F-04 : statut Fait sans PRD valide (fichier absent : à définir)
ERREUR E06 besoin F-09 : statut Spécifié sans PRD valide (fichier absent : ../docs/prd/p.md)
ERREUR E06 besoin F-10 : statut Spécifié sans PRD valide (fichier absent : docs/prd/lien.md)
ERREUR E06 besoin F-11 : statut Spécifié sans PRD valide (fichier absent : docs/prd/p.md.bak)
STATUTS : 7 erreur(s), 0 avis
TXT

# ca21 : besoin À faire, En clarification ou Spécifié dont une issue est démarrée (statut effectif) = E07 « en retard »
bs_depot
printf '%s\n' \
  '| F-01 | B | P1 | À faire | | |' \
  '| F-02 | B | P1 | En clarification | | |' \
  '| F-03 | B | P1 | Spécifié | `docs/prd/p.md` | |' \
  '| F-04 | B | P1 | Spécifié | `docs/prd/p.md` | |' \
  '| F-05 | B | P1 | À faire | | |' \
  '| F-06 | B | P1 | À faire | | |' \
  '| F-07 | B | P1 | Spécifié | `docs/prd/p.md` | |' | st_backlog
bs_issue 004-71 "En cours" F-01 feat/b none
bs_issue 004-72 "À faire" F-02 feat/f none; sur_branche feat/f 004-72 "Fait" feat/f
bs_issue 004-73 "En cours" F-03 feat/b none
bs_issue 004-74 "Abandonnée" F-04 "" none "- 2026-11-18 : Abandonnée."; bs_issue 004-84 "À faire" F-04 "" none
bs_issue 004-75 "Abandonnée" F-05 "" none "- 2026-11-18 : Abandonnée."
bs_issue 004-76 "À faire" F-06 "" none; bs_issue 004-77 "En cours" F-06 feat/b none; bs_issue 004-78 "En cours" F-06 feat/b none
bs_issue 004-79 "À faire" F-07 "" none
st_cas "ca21_retard : À faire, En clarification ou Spécifié avec une issue En cours (statut local) ou Fait seulement sur sa branche (statut effectif) = E07 « l'issue <id> est démarrée » (la première dans l'ordre des fichiers) ; issues Abandonnée ou À faire seules = aucune erreur" 1 <<'TXT'
ERREUR E07 besoin F-01 : statut À faire en retard : l'issue 004-71 est démarrée
ERREUR E07 besoin F-02 : statut En clarification en retard : l'issue 004-72 est démarrée
ERREUR E07 besoin F-03 : statut Spécifié en retard : l'issue 004-73 est démarrée
ERREUR E07 besoin F-06 : statut À faire en retard : l'issue 004-77 est démarrée
STATUTS : 4 erreur(s), 0 avis
TXT

# ca24 : la fusion se lit dans Git, relativement à la branche locale develop (jamais la branche courante)
bs_depot
for bs_n in 1 2 3 4 5 6 7; do printf '| F-0%s | B | P1 | Fait | `docs/prd/p.md` | |\n' "$bs_n"; done | st_backlog
bs_issue 004-71 Fait F-01 feat/b none                                              # branche déclarée, fusionnée
git branch feat/004-72-x feat/nf; bs_issue 004-72 Fait F-02 "" none                 # branche déduite, un commit de plus que develop
bs_issue 004-73 Fait F-03 feat/gone none                                           # branche supprimée, fichier Fait dans develop
bs_issue 004-74 "En revue" F-04 feat/gone none                                     # branche supprimée, fichier encore En revue dans develop
git branch feat/004-75-a feat/nf; git branch fix/004-75-b feat/nf; bs_issue 004-75 Fait F-05 "" none   # branche ambiguë, fichier Fait dans develop
git branch feat/004-76-a feat/nf; git branch fix/004-76-b feat/nf; bs_issue 004-76 Fait F-06 "" none   # branche ambiguë, fichier absent de develop
gd_ add docs/issues/004-73-x.md docs/issues/004-74-x.md docs/issues/004-75-x.md; gd_ commit -q -m "issues terminées dans develop"
git branch feat/same develop; bs_issue 004-77 Fait F-07 feat/same none            # branche au même commit que develop
bs_issue 004-74 Fait F-04 feat/gone none                                           # Fait en local seulement
bs_ca24_attendu() { cat <<'TXT'
ERREUR E08 besoin F-02 : statut Fait non justifié : la branche de l'issue 004-72 n'est pas fusionnée dans develop
ERREUR E08 besoin F-04 : statut Fait non justifié : la branche de l'issue 004-74 n'est pas fusionnée dans develop
ERREUR E08 besoin F-06 : statut Fait non justifié : la branche de l'issue 004-76 n'est pas fusionnée dans develop
STATUTS : 3 erreur(s), 0 avis
TXT
}
bs_ca24_attendu | st_cas "ca24_fusion : branche déclarée fusionnée, au même commit que develop, supprimée avec fichier Fait dans develop, ambiguë avec fichier Fait dans develop = fusionnées ; branche déduite en avance de un commit, supprimée dont le fichier n'est pas Fait dans develop, ambiguë sans fichier dans develop = non fusionnées (E08)" 1
# ca24 : la branche courante n'intervient pas (une branche de travail qui a fusionné feat/nf n'y change rien : la fusion se lit dans develop)
gd_ checkout -q -b feat/cur develop; gd_ merge -q --no-edit feat/nf
verifier "ca24_fusion : prémisse du cas : on est sur feat/cur, où feat/nf est fusionnée alors qu'elle ne l'est pas dans develop" 0 "" test "$(git rev-parse --abbrev-ref HEAD)|$(git merge-base --is-ancestor feat/nf HEAD && echo oui)|$(git merge-base --is-ancestor feat/nf develop || echo non)" = "feat/cur|oui|non"
bs_ca24_attendu | st_cas "ca24_fusion : depuis une autre branche (qui a fusionné feat/nf), même résultat : la fusion est lue relativement à develop, pas à la branche courante" 1
# ca24 : develop absente = A13 une seule fois, ni E07 ni E08 pour cause de fusion ; aucune issue Fait à vérifier = aucun A13
bs_depot
printf '%s\n' '| F-01 | B | P1 | Fait | `docs/prd/p.md` | |' '| F-02 | B | P1 | En revue | `docs/prd/p.md` | |' '| F-03 | B | P1 | En revue | `docs/prd/p.md` | |' | st_backlog
bs_issue 004-71 Fait F-01 feat/nf none; bs_issue 004-72 Fait F-02 feat/b none; bs_issue 004-73 Fait F-03 feat/nf none
git branch -m develop trunk
st_cas "ca24_fusion : branche develop absente = AVIS A13 (une fois), et ni E07 ni E08 pour cause de fusion (Fait non fusionnée, En revue toutes Fait fusionnées ou non), code 0" 0 <<'TXT'
AVIS A13 backlog : branche develop absente : fusion non vérifiable
STATUTS : 0 erreur(s), 1 avis
TXT
bs_depot
printf '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |\n' | st_backlog; bs_issue 004-71 "En cours" F-01 feat/b none; git branch -m develop trunk
st_cas "ca24_fusion : develop absente sans issue Fait à vérifier = pas de lecture de la fusion, donc pas d'A13" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT

# ca22 : besoin En cours ou En revue dont toutes les issues (hors Abandonnée) sont Fait
bs_depot
printf '%s\n' \
  '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |' \
  '| F-02 | B | P1 | En cours | `docs/prd/p.md` | |' \
  '| F-03 | B | P1 | En revue | `docs/prd/p.md` | |' \
  '| F-04 | B | P1 | En revue | `docs/prd/p.md` | |' \
  '| F-05 | B | P1 | En revue | `docs/prd/p.md` | |' \
  '| F-06 | B | P1 | En cours | `docs/prd/p.md` | |' | st_backlog
bs_issue 004-71 Fait F-01 feat/nf none; bs_issue 004-72 Abandonnée F-01 "" none "- 2026-11-18 : Abandonnée."
bs_issue 004-73 Fait F-02 feat/b none
bs_issue 004-74 Fait F-03 feat/nf none
bs_issue 004-75 Fait F-04 feat/b none; bs_issue 004-76 Abandonnée F-04 "" none "- 2026-11-18 : Abandonnée."
bs_issue 004-77 Fait F-05 feat/b none; bs_issue 004-78 Fait F-05 feat/nf none
bs_issue 004-79 Fait F-06 feat/b none; bs_issue 004-80 "En cours" F-06 feat/b none
st_cas "ca22_retard : En cours dont toutes les issues sont Fait non fusionnées = E07 « attendu : En revue » ; toutes fusionnées dans develop (En cours ou En revue) = E07 « attendu : Fait » ; En revue avec des issues Fait non fusionnées (toutes, ou une seule) = aucun constat ; issues Abandonnée écartées ; En cours avec une issue encore En cours = aucun constat" 1 <<'TXT'
ERREUR E07 besoin F-01 : statut En cours en retard : toutes les issues sont Fait (attendu : En revue)
ERREUR E07 besoin F-02 : statut En cours en retard : toutes les issues sont Fait et fusionnées dans develop (attendu : Fait)
ERREUR E07 besoin F-04 : statut En revue en retard : toutes les issues sont Fait et fusionnées dans develop (attendu : Fait)
STATUTS : 3 erreur(s), 0 avis
TXT

# ca23 : besoin Fait non justifié = E08, premier motif dans l'ordre : aucune issue Fait, puis l'issue ni Fait ni Abandonnée, puis la branche non fusionnée
bs_depot
for bs_n in 1 2 3 4 5 6 7 8 9; do printf '| F-0%s | B | P1 | Fait | `docs/prd/p.md` | |\n' "$bs_n"; done | st_backlog
bs_issue 004-71 Fait F-02 feat/b none; bs_issue 004-72 "À faire" F-02 "" none
bs_issue 004-73 Fait F-03 feat/b none; bs_issue 004-74 "En cours" F-03 feat/b none
bs_issue 004-75 Fait F-04 feat/b none; bs_issue 004-76 "En revue" F-04 feat/b none
bs_issue 004-77 Fait F-05 feat/nf none
bs_issue 004-78 Fait F-06 feat/b none; bs_issue 004-79 Abandonnée F-06 "" none "- 2026-11-18 : Abandonnée."
bs_issue 004-80 Abandonnée F-07 "" none "- 2026-11-18 : Abandonnée."
bs_issue 004-81 Fait F-08 feat/nf none; bs_issue 004-82 "À faire" F-08 "" none
bs_issue 004-83 "À faire" F-09 "" none
st_cas "ca23_fait : Fait sans issue, avec seulement des issues À faire ou Abandonnée = E08 « aucune issue Fait » ; avec une issue À faire, En cours ou En revue = E08 « l'issue <id> n'est ni Fait ni Abandonnée » ; avec une issue Fait non fusionnée = E08 « la branche de l'issue <id> n'est pas fusionnée dans develop » (le motif de l'issue vient avant celui de la branche) ; issues Fait fusionnées et Abandonnée = aucun constat" 1 <<'TXT'
ERREUR E08 besoin F-01 : statut Fait non justifié : aucune issue Fait
ERREUR E08 besoin F-02 : statut Fait non justifié : l'issue 004-72 n'est ni Fait ni Abandonnée
ERREUR E08 besoin F-03 : statut Fait non justifié : l'issue 004-74 n'est ni Fait ni Abandonnée
ERREUR E08 besoin F-04 : statut Fait non justifié : l'issue 004-76 n'est ni Fait ni Abandonnée
ERREUR E08 besoin F-05 : statut Fait non justifié : la branche de l'issue 004-77 n'est pas fusionnée dans develop
ERREUR E08 besoin F-07 : statut Fait non justifié : aucune issue Fait
ERREUR E08 besoin F-08 : statut Fait non justifié : l'issue 004-82 n'est ni Fait ni Abandonnée
ERREUR E08 besoin F-09 : statut Fait non justifié : aucune issue Fait
STATUTS : 8 erreur(s), 0 avis
TXT

# ca25 : besoin En cours sans issue démarrée, ou En revue dont les issues ne sont pas toutes Fait = A12 « en avance » (avis, code 0)
bs_depot
printf '%s\n' \
  '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |' \
  '| F-02 | B | P1 | En cours | `docs/prd/p.md` | |' \
  '| F-03 | B | P1 | En cours | `docs/prd/p.md` | |' \
  '| F-04 | B | P1 | En revue | `docs/prd/p.md` | |' \
  '| F-05 | B | P1 | En revue | `docs/prd/p.md` | |' \
  '| F-06 | B | P1 | En revue | `docs/prd/p.md` | |' \
  '| F-07 | B | P1 | En cours | `docs/prd/p.md` | |' \
  '| F-08 | B | P1 | En revue | `docs/prd/p.md` | |' | st_backlog
bs_issue 004-72 "À faire" F-02 "" none
bs_issue 004-73 Abandonnée F-03 "" none "- 2026-11-18 : Abandonnée."
bs_issue 004-75 "En cours" F-05 feat/b none
bs_issue 004-76 Fait F-06 feat/nf none; bs_issue 004-77 "À faire" F-06 "" none
bs_issue 004-78 "En cours" F-07 feat/b none
bs_issue 004-79 Fait F-08 feat/nf none
st_cas "ca25_avance : En cours sans issue ou sans issue démarrée (À faire, Abandonnée seulement) = A12 « aucune issue démarrée » ; En revue sans issue ou dont une issue n'est pas Fait (En cours, À faire) = A12 « toutes les issues ne sont pas Fait » ; En cours avec une issue démarrée et En revue dont toutes les issues sont Fait = aucun constat ; code 0" 0 <<'TXT'
AVIS A12 besoin F-01 : statut En cours en avance : aucune issue démarrée
AVIS A12 besoin F-02 : statut En cours en avance : aucune issue démarrée
AVIS A12 besoin F-03 : statut En cours en avance : aucune issue démarrée
AVIS A12 besoin F-04 : statut En revue en avance : toutes les issues ne sont pas Fait
AVIS A12 besoin F-05 : statut En revue en avance : toutes les issues ne sont pas Fait
AVIS A12 besoin F-06 : statut En revue en avance : toutes les issues ne sont pas Fait
STATUTS : 0 erreur(s), 6 avis
TXT

# ca26 : un besoin réparti sur plusieurs PRD : toutes ses issues comptent ; le PRD d'une issue non listé ou introuvable = A14
bs_depot
printf '%s\n' \
  '| F-01 | B | P1 | Spécifié | `docs/prd/p.md` | |' \
  '| F-02 | B | P1 | En cours | `docs/prd/p.md`, `docs/prd/q.md` | |' \
  '| F-03 | B | P1 | En cours | `docs/prd/p.md` | |' | st_backlog
bs_issue 004-71 "En cours" F-01 feat/b docs/prd/q.md                               # PRD q non listé dans la colonne de F-01 : l'issue compte (E07) et reçoit A14
bs_issue 004-72 "En cours" F-02 feat/b docs/prd/q.md; bs_issue 004-73 "À faire" F-02 "" docs/prd/p.md   # les deux PRD sont listés : rien
bs_issue 004-74 "En cours" F-03 feat/b docs/prd/absent.md                          # ni listé ni présent
bs_issue 004-75 "À faire" F-03 "" ../x.md                                          # pas un chemin de PRD : introuvable
bs_issue 004-76 "À faire" F-03 "" none                                             # pas de PRD : aucun avis
bs_issue 004-77 "À faire" F-03 "" docs/prd/p.md                                    # listé et présent : rien
bs_issue 004-78 "À faire" F-03 "" docs/prd/../prd/p.md                             # chemin avec .. : introuvable (jamais suivi)
st_cas "ca26_prd : les issues de deux PRD comptent toutes dans l'état du besoin (E07 pour F-01 Spécifié) ; PRD d'issue non listé = A14 « non listé dans le backlog pour le besoin <id> » ; PRD absent ou de forme invalide = A14 « introuvable » ; deux PRD listés et présents ou aucun prd: = aucun avis" 1 <<'TXT'
ERREUR E07 besoin F-01 : statut Spécifié en retard : l'issue 004-71 est démarrée
AVIS A14 issue 004-71 : PRD docs/prd/q.md non listé dans le backlog pour le besoin F-01
AVIS A14 issue 004-74 : PRD docs/prd/absent.md non listé dans le backlog pour le besoin F-03
AVIS A14 issue 004-74 : PRD docs/prd/absent.md introuvable
AVIS A14 issue 004-75 : PRD ../x.md introuvable
AVIS A14 issue 004-78 : PRD docs/prd/../prd/p.md introuvable
STATUTS : 1 erreur(s), 5 avis
TXT
printf '%s\n' '| F-01 | B | P1 | En cours | `docs/prd/p.md`, `docs/prd/absent.md` | |' | st_backlog
rm -f docs/issues/004-7[2-8]-x.md
st_cas "ca26_prd : colonne PRD à deux chemins dont un absent = E06 (les deux sont exigés présents)" 1 <<'TXT'
ERREUR E06 besoin F-01 : statut En cours sans PRD valide (fichier absent : docs/prd/absent.md)
AVIS A14 issue 004-71 : PRD docs/prd/q.md non listé dans le backlog pour le besoin F-01
STATUTS : 1 erreur(s), 1 avis
TXT

# ca27 : besoin Abandonnée : raison dans la colonne Décisions (E09), issues encore ouvertes (A15)
bs_depot
printf '%s\n' \
  '| F-01 | B | P1 | Abandonnée | | |' \
  '| F-02 | B | P1 | Abandonnée | | Abandonné par l'"'"'utilisateur (périmètre retiré) |' \
  '| F-03 | B | P1 | Abandonnée | | abandonné, en minuscules |' \
  '| F-04 | B | P1 | Abandonnée | | Abandonnée |' \
  '| F-05 | B | P1 | Abandonnée | | Abandonnée |' \
  '| F-06 | B | P1 | Fait | `docs/prd/p.md` | |' \
  '| F-07 | B | P1 | Abandonnée | | Abandonnée |' | st_backlog
bs_issue 004-71 Fait F-02 feat/b none; bs_issue 004-72 Abandonnée F-02 "" none "- 2026-11-18 : Abandonnée."
bs_issue 004-73 "En cours" F-04 feat/b none
bs_issue 004-74 "À faire" F-05 "" none; bs_issue 004-75 "En revue" F-05 feat/b none
bs_issue 004-76 Fait F-06 feat/b none; bs_issue 004-77 Abandonnée F-06 "" none "- 2026-11-18 : Abandonnée."
st_cas "ca27_abandon : besoin Abandonnée sans le mot « Abandonn » dans Décisions (vide, minuscules) = E09 ; avec le mot = aucun constat ; une issue En cours, À faire ou En revue = A15 (un avis par issue) ; issues Fait ou Abandonnée seules = aucun constat ; besoin Fait avec une issue Abandonnée et une Fait fusionnée = aucun constat" 1 <<'TXT'
ERREUR E09 besoin F-01 : statut Abandonnée sans raison dans la colonne Décisions
ERREUR E09 besoin F-03 : statut Abandonnée sans raison dans la colonne Décisions
AVIS A15 besoin F-04 : Abandonnée alors que l'issue 004-73 est En cours
AVIS A15 besoin F-05 : Abandonnée alors que l'issue 004-74 est À faire
AVIS A15 besoin F-05 : Abandonnée alors que l'issue 004-75 est En revue
STATUTS : 2 erreur(s), 3 avis
TXT

# ca24 : coût Git de la lecture de la fusion : un listage des branches fusionnées et une sonde par lot, quel que soit le nombre d'issues ; aucun appel sans issue Fait à vérifier
bs_compte() { # bs_compte <nombre d'issues Fait> <branche déclarée de chaque issue, vide ou absente> : lance statuts.sh avec un git de comptage ; écrit « appels | listages fusionnées | sondes »
  local k
  bs_depot; printf '| F-01 | B | P1 | Fait | `docs/prd/p.md` | |\n' | st_backlog
  for k in $(seq 1 "$1"); do bs_issue "$(printf '004-%02d' "$k")" Fait F-01 "$2" none; done
  pr_shim_git; PATH="$racine_tmp/shim:$PATH" scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"
  printf '%s|%s|%s' "$(wc -l < "$racine_tmp/git.args" | tr -d ' ')" "$(grep -c '^for-each-ref --merged' "$racine_tmp/git.args")" "$(grep -c '^cat-file --batch$' "$racine_tmp/git.args")"
}
bs_n3="$(bs_compte 3 "")"; bs_n12="$(bs_compte 12 "")"; bs_n50="$(bs_compte 50 "")"
verifier "ca24_coût : issues Fait sans branche retenue, 3, 12 et 50 issues : mêmes appels Git ($bs_n3, $bs_n12, $bs_n50 : appels | listages des fusionnées | sondes par lot), un seul listage et une seule sonde" 0 "" test "$bs_n3|$bs_n12|$bs_n50" = "4|1|1|4|1|1|4|1|1"
bs_n3="$(bs_compte 3 feat/gone)"; bs_n50="$(bs_compte 50 feat/gone)"
verifier "ca24_coût : issues Fait à branche déclarée absente, 3 et 50 issues : mêmes appels Git ($bs_n3, $bs_n50), un seul listage et une seule sonde" 0 "" test "$bs_n3|$bs_n50" = "3|1|1|3|1|1"
bs_n50="$(bs_compte 50 feat/b)"
verifier "ca24_coût : issues Fait à branche déclarée existante, 50 issues : une sonde (existence des branches non fusionnées ou fichier), un seul listage ($bs_n50)" 0 "" test "$bs_n50" = "3|1|1"
bs_depot; printf '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |\n' | st_backlog; bs_issue 004-71 "En cours" F-01 feat/b none; bs_issue 004-72 "À faire" F-01 "" none
pr_shim_git; PATH="$racine_tmp/shim:$PATH" scripts/statuts.sh > /dev/null 2>&1
verifier "ca24_coût : aucune issue Fait à vérifier = ni listage des fusionnées ni sonde" 0 "" test "$(grep -c -e '--merged' "$racine_tmp/git.args")|$(grep -c '^cat-file' "$racine_tmp/git.args")" = "0|0"

# ca24 : noms de branche déclarés hostiles : jamais transmis à Git comme révision, la fusion se lit alors dans le fichier de develop
bs_depot
for bs_n in 1 2 3 4 5 6; do printf '| F-0%s | B | P1 | Fait | `docs/prd/p.md` | |\n' "$bs_n"; done | st_backlog
git branch 'feat/$(touch${IFS}marque)' feat/b
bs_issue 004-71 Fait F-01 '$(touch${IFS}marque)' none; bs_issue 004-72 Fait F-02 '--help' none; bs_issue 004-73 Fait F-03 '../../x' none
bs_issue 004-74 Fait F-04 'feat/b^{commit}' none; bs_issue 004-75 Fait F-05 'feat/b:docs' none; bs_issue 004-76 Fait F-06 'feat/$(touch${IFS}marque)' none
st_cas "ca24_sûreté : branche déclarée \$(…), --help, ../.., feat/b^{commit}, feat/b:docs ou aux caractères interdits : jamais lue comme révision ni option, la fusion se lit dans le fichier de develop (absent : non fusionnée), rien n'est exécuté" 1 <<'TXT'
ERREUR E08 besoin F-01 : statut Fait non justifié : la branche de l'issue 004-71 n'est pas fusionnée dans develop
ERREUR E08 besoin F-02 : statut Fait non justifié : la branche de l'issue 004-72 n'est pas fusionnée dans develop
ERREUR E08 besoin F-03 : statut Fait non justifié : la branche de l'issue 004-73 n'est pas fusionnée dans develop
ERREUR E08 besoin F-04 : statut Fait non justifié : la branche de l'issue 004-74 n'est pas fusionnée dans develop
ERREUR E08 besoin F-05 : statut Fait non justifié : la branche de l'issue 004-75 n'est pas fusionnée dans develop
ERREUR E08 besoin F-06 : statut Fait non justifié : la branche de l'issue 004-76 n'est pas fusionnée dans develop
STATUTS : 6 erreur(s), 0 avis
TXT
verifier "ca24_sûreté : le fichier « marque » n'existe pas" 0 "" test ! -e marque

# ca20 : cellules hostiles du backlog (identifiant, PRD) : neutralisées, tronquées à 120 caractères, jamais évaluées
bs_depot
printf '%s\n' "$(printf '| F-01\033[31m | B | P1 | Fait | \033[31m$(touch${IFS}marque) | ERREUR E13 forgé |')" "| F-02 | B | P1 | Spécifié | $(printf 'x%.0s' $(seq 1 130)) | |" "| F-03 | B | P1 | Spécifié | * | |" | st_backlog
st_cas "ca20_sûreté : identifiant avec ESC, cellule PRD avec ESC et \$(…), PRD de 130 caractères ou « * » : une seule ligne par constat, neutralisés, tronqués à 120 caractères, rien n'est exécuté" 1 <<TXT
ERREUR E06 besoin F-01[31m : statut Fait sans PRD valide (fichier absent : [31m\$(touch\${IFS}marque))
ERREUR E08 besoin F-01[31m : statut Fait non justifié : aucune issue Fait
ERREUR E06 besoin F-02 : statut Spécifié sans PRD valide (fichier absent : $(printf 'x%.0s' $(seq 1 120))…)
ERREUR E06 besoin F-03 : statut Spécifié sans PRD valide (fichier absent : *)
STATUTS : 4 erreur(s), 0 avis
TXT
verifier "ca20_sûreté : le fichier « marque » n'existe pas" 0 "" test ! -e marque
fi

if section "statuts.sh : sûreté et coût (PRD 004, issue 004-04)" \
  backlog.md docs/issues docs/issues/ docs/issues/004- docs/issues/004-0 docs/issues/004-01-x.md docs/issues/004-02-x.md docs/issues/004-03-x.md \
  docs/issues/004-04-x.md docs/issues/004-05-x.md docs/issues/004-06-x.md docs/issues/004-07-x.md docs/issues/004-08-x.md docs/issues/004-09-x.md \
  docs/issues/004-71-x.md docs/issues/004-72-x.md docs/issues/004-73-x.md docs/issues/004-74-x.md docs/issues/004-75-x.md docs/issues/004-76-x.md \
  docs/issues/004-77-x.md docs/issues/004-77-x.md.bak docs/issues/004-78-x.md docs/issues/004-87-x.md docs/prd docs/prd/lien.md docs/prd/non-suivi.md \
  docs/prd/p.md docs/reviews docs/reviews/004- docs/reviews/004-71.md docs/reviews/004-77.md docs/reviews/004-84.md \
  docs/reviews/gros.md docs/reviews/revue.md docs/reviews/x.md factory/assets/pico.classless.min.css factory/scripts/dashboard.sh \
  factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh \
  factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh \
  factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table scripts/dashboard.sh scripts/lib-issues.sh scripts/statuts.sh; then
# Bash 3.2 de macOS (PATH dont « bash » est /bin/bash) : certains cas tournent avec les deux interpréteurs ; le contrôle doit se comporter de même.
ro_statuts() { # ro_statuts <défaut|b32> [arguments] : scripts/statuts.sh du projet courant, avec le bash du PATH (défaut) ou le bash 3.2 de macOS (b32)
  local v="$1"; shift
  if [ "$v" = b32 ]; then PATH="$ro_b32:$PATH" perl -e 'alarm 180; exec @ARGV' scripts/statuts.sh "$@"; else perl -e 'alarm 180; exec @ARGV' scripts/statuts.sh "$@"; fi
}

# ca28 : lecture seule. Dépôt riche : erreurs et avis, branches (fusionnée ou non), worktree, fichier modifié et fichier non suivi dans l'arbre de travail.
ro_riche
mkdir -p "$racine_tmp/ro-dash"; rm -f "$racine_tmp/ro-dash"/*
ro_instantane "$racine_tmp/ro.avant"
ro_surveiller_verrou "$racine_tmp/ro.verrou"
scripts/statuts.sh > "$racine_tmp/ro.out1" 2>&1; ro_c1=$?
scripts/statuts.sh --table > "$racine_tmp/ro.out2" 2>&1; ro_c2=$?
scripts/dashboard.sh --sortie "$racine_tmp/ro-dash/d.html" > "$racine_tmp/ro.out3" 2>&1; ro_c3=$?
sleep 0.1; kill "$ro_veilleur" 2>/dev/null; wait "$ro_veilleur" 2>/dev/null
ro_instantane "$racine_tmp/ro.apres"
verifier "ca28_lecture_seule : le dépôt riche donne des erreurs et des avis (le cas est réel), --table et le dashboard réussissent ($ro_c1 $ro_c2 $ro_c3)" 0 "" test "$ro_c1|$ro_c2|$ro_c3|$(grep -c '^ERREUR' "$racine_tmp/ro.out1" | tr -d ' ' | awk '{ print ($1 >= 5) }')|$(grep -c '^AVIS' "$racine_tmp/ro.out1" | tr -d ' ' | awk '{ print ($1 >= 3) }')" = "1|0|0|1|1"
verifier "ca28_lecture_seule : arbre (dates et sommes de contrôle), .git (index, refs, objets), refs, worktrees et git status identiques avant et après statuts.sh, --table et le dashboard" 0 "" cmp "$racine_tmp/ro.avant" "$racine_tmp/ro.apres"
verifier "ca28_lecture_seule : aucun index.lock observé pendant l'exécution" 1 "" test -e "$racine_tmp/ro.verrou"
verifier "ca28_lecture_seule : le dashboard n'écrit que sa sortie (d.html seul dans son dossier)" 0 "" test "$(ls "$racine_tmp/ro-dash")" = "d.html"
# Commandes Git employées (RG-24 : aucune ne rafraîchit l'index ni n'exécute un programme configuré) : relevées par un git de comptage.
pr_shim_git; PATH="$racine_tmp/shim:$PATH" scripts/statuts.sh > /dev/null 2>&1
ro_inconnues="$(awk '{ print $1 }' "$racine_tmp/git.args" | LC_ALL=C sort -u | grep -v -x -e for-each-ref -e cat-file -e rev-parse -e check-ref-format -e show -e log | tr '\n' ' ')"
verifier "ca28_lecture_seule : statuts.sh n'emploie que for-each-ref, cat-file, rev-parse, check-ref-format, show et log (hors liste : « ${ro_inconnues:-aucune} »)" 0 "" test -z "$ro_inconnues"
pr_shim_git; PATH="$racine_tmp/shim:$PATH" scripts/dashboard.sh --sortie "$racine_tmp/ro-dash/d.html" > /dev/null 2>&1
ro_ecritures="$(sed -E 's/--no-optional-locks //; s/-C [^ ]+ //' "$racine_tmp/git.args" | grep -E '^(add|commit|checkout|reset|restore|clean|gc|fetch|update-index|stash|merge|branch|tag|push|rebase|config|worktree (add|remove|prune|move|lock))' | wc -l | tr -d ' ')"
ro_status_nus="$(grep -E '(^| )status( |$)' "$racine_tmp/git.args" | grep -c -v -e '--no-optional-locks')"
verifier "ca28_lecture_seule : le dashboard n'emploie aucune commande Git d'écriture ($ro_ecritures) et tout « status » porte --no-optional-locks ($ro_status_nus sans)" 0 "" test "$ro_ecritures|$ro_status_nus" = "0|0"
verifier "ca28_lecture_seule : le worktree est intact (git status identique, branche feat/nf)" 0 "" test "$(git -C "$ro_wt" --no-optional-locks status --porcelain | wc -l | tr -d ' ')|$(git -C "$ro_wt" rev-parse --abbrev-ref HEAD)" = "0|feat/nf"

# ca29 : plafond d'appels Git. Dépôts jetables de n issues dont f Fait ; un git de comptage consigne chaque appel.
ro_appels() { # ro_appels <n> <f> <branche déclarée> : n issues dont f Fait (les autres À faire ou En cours si une branche est déclarée) ; écrit « statuts.sh | statut effectif seul »
  local k id statut avec
  bs_depot; printf '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |\n' | st_backlog
  for k in $(seq 1 "$1"); do
    id="$(printf '004-%02d' "$k")"; statut="À faire"; [ -z "$3" ] || statut="En cours"; [ "$k" -gt "$2" ] || statut=Fait
    bs_issue "$id" "$statut" F-01 "$3" none
  done
  pr_shim_git; PATH="$racine_tmp/shim:$PATH" scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"
  avec="$(wc -l < "$racine_tmp/git.args" | tr -d ' ')"
  : > "$racine_tmp/git.args" # le calcul du statut effectif seul, comme le dashboard (PRD 003) : branches locales lues une fois, puis le rattachement de chaque issue des issues dont le statut n'est pas final
  PATH="$racine_tmp/shim:$PATH" bash -c '. scripts/lib-issues.sh; table_exiger; rattachements_charger; for f in $(issue_fichiers); do case "$(issue_champ "$f" statut)" in Fait|Abandonnée) continue ;; esac; issue_statut_effectif "$f" "$(issue_ref_branche "$f")" > /dev/null; done' > /dev/null 2>&1
  printf '%s|%s' "$avec" "$(wc -l < "$racine_tmp/git.args" | tr -d ' ')"
}
ro_n3="$(ro_appels 3 1 "")"; ro_n12="$(ro_appels 12 6 "")"; ro_n50="$(ro_appels 50 25 "")"
verifier "ca29_cout : sans branche à retenir, 3, 12 et 50 issues (1, 6 et 25 Fait) : même nombre d'appels Git (${ro_n3%|*}, ${ro_n12%|*}, ${ro_n50%|*}) et au plus 6" 0 "" test "${ro_n3%|*}" = "${ro_n12%|*}" -a "${ro_n12%|*}" = "${ro_n50%|*}" -a "${ro_n50%|*}" -le 6
ro_b3="$(ro_appels 4 2 feat/b)"; ro_b12="$(ro_appels 12 6 feat/b)"; ro_b50="$(ro_appels 50 25 feat/b)"
ro_d3=$(( ${ro_b3%|*} - ${ro_b3#*|} )); ro_d12=$(( ${ro_b12%|*} - ${ro_b12#*|} )); ro_d50=$(( ${ro_b50%|*} - ${ro_b50#*|} ))
verifier "ca29_cout : issues à branche déclarée, 4, 12 et 50 issues : le contrôle dépasse le statut effectif seul de $ro_d3, $ro_d12 et $ro_d50 appels (appels : ${ro_b3}, ${ro_b12}, ${ro_b50}), au plus 3 et sans croissance" 0 "" test "$ro_d3" -le 3 -a "$ro_d12" -le "$ro_d3" -a "$ro_d50" -le "$ro_d3" -a "$ro_d3" -ge 1
bs_depot; printf '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |\n' | st_backlog; bs_issue 004-71 "En cours" F-01 feat/b none; bs_issue 004-72 "À faire" F-01 "" none; bs_issue 004-73 Abandonnée F-01 "" none "- Abandonnée"; bs_issue 004-74 "En revue" F-01 feat/b none
pr_shim_git; PATH="$racine_tmp/shim:$PATH" scripts/statuts.sh > /dev/null 2>&1
verifier "ca29_cout : aucune issue Fait : ni appel de fusion (--merged, develop:) ni vérification de commit (cat-file)" 0 "" test "$(grep -c -e '--merged' "$racine_tmp/git.args")|$(grep -c '^cat-file' "$racine_tmp/git.args")" = "0|0"
# On compte les exécutions de statuts.sh pendant une génération, avec un statuts.sh de comptage dans le projet jetable (exactement une : voir aussi ca29 de l'issue 004-05, en --boucle).
bs_depot; printf '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |\n' | st_backlog; bs_issue 004-71 "En cours" F-01 feat/b none
rm -f factory/scripts/statuts.sh; printf '#!/usr/bin/env bash\necho x >> "%s/statuts.appels"\necho "STATUTS : 0 erreur(s), 0 avis"\n' "$racine_tmp" > factory/scripts/statuts.sh; chmod +x factory/scripts/statuts.sh; : > "$racine_tmp/statuts.appels"
scripts/dashboard.sh --sortie "$racine_tmp/ro-dash/d.html" > /dev/null 2>&1; ro_dc=$?
verifier "ca29_cout : le dashboard exécute le contrôle exactement une fois par génération ($(wc -l < "$racine_tmp/statuts.appels" | tr -d ' ') exécution(s), code $ro_dc)" 0 "" test "$ro_dc|$(wc -l < "$racine_tmp/statuts.appels" 2>/dev/null | tr -d ' ')" = "0|1"

# ca30 : fichiers absents, vides ou illisibles : pas de message d'erreur de shell, constats de la section 2.6, code 1 seulement s'il y a une erreur.
ro_attendu() { cat > "$racine_tmp/ro.attendu"; } # la sortie standard attendue de statuts.sh vient de l'entrée standard
ro_cas_ok() { # ro_cas_ok <défaut|b32> <code attendu> : statuts.sh du projet courant rend ce code, exactement la sortie attendue (ro_attendu) et rien sur la sortie d'erreur
  local code
  ro_statuts "$1" > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; code=$?
  if [ "$code" -eq "$2" ] && cmp -s "$racine_tmp/ro.attendu" "$racine_tmp/st.out" && [ ! -s "$racine_tmp/st.err" ]; then return 0; fi
  echo "code $code (attendu $2) ; sortie : $(head -c 600 "$racine_tmp/st.out" | tr '\n' '|') ; erreur : $(head -c 300 "$racine_tmp/st.err" | tr '\n' '|')"; return 1
}
bs_depot; printf '%s\n' '| F-01 | B | P1 | À faire | | |' '| F-02 | B | P1 | Spécifié | `docs/prd/p.md` | |' | st_backlog
rm -rf docs/issues
ro_attendu <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT
for ro_sh in $ro_shells; do
  verifier "ca30_fichiers_absents : docs/issues absent : aucune issue, besoins contrôlés, pas d'erreur de shell, code 0 [$ro_sh]" 0 "" ro_cas_ok "$ro_sh" 0
done
mkdir docs/issues
ro_attendu <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT
for ro_sh in $ro_shells; do
  verifier "ca30_fichiers_absents : docs/issues vide : aucune issue, code 0 [$ro_sh]" 0 "" ro_cas_ok "$ro_sh" 0
done
rm -rf docs/prd
ro_attendu <<'TXT'
ERREUR E06 besoin F-02 : statut Spécifié sans PRD valide (fichier absent : docs/prd/p.md)
STATUTS : 1 erreur(s), 0 avis
TXT
for ro_sh in $ro_shells; do
  verifier "ca30_fichiers_absents : docs/prd absent : E06 pour le besoin Spécifié (fichier absent), pas d'erreur de shell, code 1 [$ro_sh]" 0 "" ro_cas_ok "$ro_sh" 1
done
bs_depot; printf '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |\n' | st_backlog
bs_issue 004-71 Fait F-01 feat/b none; bs_issue 004-72 "En revue" F-01 feat/b none
rm -rf docs/reviews
ro_attendu <<'TXT'
AVIS A02 issue 004-71 : Fait : fichier de revue introuvable ou illisible (docs/reviews/revue.md)
AVIS A07 issue 004-72 : En revue sans fichier de revue (docs/reviews/revue.md)
STATUTS : 0 erreur(s), 2 avis
TXT
for ro_sh in $ro_shells; do
  verifier "ca30_fichiers_absents : docs/reviews absent : A02 (Fait) et A07 (En revue), pas d'erreur de shell, code 0 [$ro_sh]" 0 "" ro_cas_ok "$ro_sh" 0
done
bs_depot; printf '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |\n' | st_backlog
bs_issue 004-72 "En cours" F-01 feat/b
rm -rf docs/prd
ro_attendu <<'TXT'
ERREUR E06 besoin F-01 : statut En cours sans PRD valide (fichier absent : docs/prd/p.md)
AVIS A14 issue 004-72 : PRD docs/prd/p.md introuvable
STATUTS : 1 erreur(s), 1 avis
TXT
for ro_sh in $ro_shells; do
  verifier "ca30_fichiers_absents : docs/prd absent, issue qui nomme un PRD : E06 du besoin puis A14 « introuvable » de l'issue, pas d'erreur de shell, code 1 [$ro_sh]" 0 "" ro_cas_ok "$ro_sh" 1
done
# lecture interdite (sans effet pour root : cas ignoré)
if [ "$(id -u)" -ne 0 ]; then
  bs_depot; printf '| F-01 | B | P1 | En revue | `docs/prd/p.md` | |\n' | st_backlog
  bs_issue 004-71 Fait F-01 feat/nf none; chmod 000 docs/reviews/revue.md
  ro_attendu <<'TXT'
AVIS A02 issue 004-71 : Fait : fichier de revue introuvable ou illisible (docs/reviews/revue.md)
STATUTS : 0 erreur(s), 1 avis
TXT
  for ro_sh in $ro_shells; do
    verifier "ca30_fichiers_absents : fichier de revue en lecture interdite : A02, pas d'erreur de shell, code 0 [$ro_sh]" 0 "" ro_cas_ok "$ro_sh" 0
  done
  chmod 644 docs/reviews/revue.md; chmod 000 docs/reviews
  ro_attendu <<'TXT'
AVIS A02 issue 004-71 : Fait : fichier de revue introuvable ou illisible (docs/reviews/revue.md)
STATUTS : 0 erreur(s), 1 avis
TXT
  for ro_sh in $ro_shells; do
    verifier "ca30_fichiers_absents : dossier docs/reviews en lecture interdite : A02, pas d'erreur de shell, code 0 [$ro_sh]" 0 "" ro_cas_ok "$ro_sh" 0
  done
  chmod 755 docs/reviews; chmod 000 docs/prd
  ro_attendu <<'TXT'
ERREUR E06 besoin F-01 : statut En revue sans PRD valide (fichier absent : docs/prd/p.md)
STATUTS : 1 erreur(s), 0 avis
TXT
  for ro_sh in $ro_shells; do
    verifier "ca30_fichiers_absents : dossier docs/prd en lecture interdite : E06 (fichier absent), pas d'erreur de shell, code 1 [$ro_sh]" 0 "" ro_cas_ok "$ro_sh" 1
  done
  chmod 755 docs/prd; chmod 000 docs/issues
  ro_attendu <<'TXT'
AVIS A12 besoin F-01 : statut En revue en avance : toutes les issues ne sont pas Fait
STATUTS : 0 erreur(s), 1 avis
TXT
  for ro_sh in $ro_shells; do
    verifier "ca30_fichiers_absents : dossier docs/issues en lecture interdite : aucune issue lue (A12 : aucune n'est Fait), pas d'erreur de shell, code 0 [$ro_sh]" 0 "" ro_cas_ok "$ro_sh" 0
  done
  chmod 755 docs/issues
fi

# cs01 : valeurs à caractères de contrôle (CR, tabulation, ESC, NUL, LF d'une cellule) et à plus de 120 caractères dans un statut d'issue, un identifiant,
# un « besoin: », une cellule de statut de besoin, un identifiant de commit et un chemin de revue.
ro_forge="$(printf 'a\rERREUR E99 forgé\tb\033[31mc\001d')"
ro_long="$(printf 'y%.0s' $(seq 1 130))"
bs_depot
{ printf '| F-01 | B | P1 | À faire | | |\n'; printf '| F-02 | B | P1 | Fait\r\033[31m\tERREUR E99 forgé | | |\n'; printf '| F-03 | B | P1 | %s | | |\n' "$ro_long"; printf '| F-04 | B | P1 | Sp\000x | | |\n'; } | st_backlog
printf -- '---\nid: 004-71\nbesoin: F-01\nstatut: Fa\000it\r\033[31m\tERREUR E99 forgé\ndepend_de: []\n---\n' > docs/issues/004-71-x.md
printf -- '---\nid: 004-72\033[31m\rAVIS A99 forgé\tz\nbesoin: F-01\nstatut: Fait\ndepend_de: []\nrevue:\ncommits: []\n---\n' > docs/issues/004-72-x.md
printf -- '---\nid: 004-73\nbesoin: F-0\033[1m\rERREUR E99 forgé\nstatut: À faire\ndepend_de: []\n---\n' > docs/issues/004-73-x.md
printf -- '---\nid: 004-74\nbesoin: F-01\nstatut: Fait\nrevue: docs/reviews/revue.md\ncommits: [%s]\n---\n\n## Notes\n- `FIN-ISSUE OK 004-74 abc1234 : 1 test`\n' "$ro_forge" > docs/issues/004-74-x.md
printf -- '---\nid: 004-75\nbesoin: F-01\nstatut: Fait\nrevue: %s\ncommits: []\n---\n' "$ro_forge" > docs/issues/004-75-x.md
printf -- '---\nid: 004-76\nbesoin: F-01\nstatut: %s\n---\n' "$ro_long" > docs/issues/004-76-x.md
for ro_sh in $ro_shells; do
  ro_statuts "$ro_sh" > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; ro_c=$?
  verifier "cs01_neutralisation [$ro_sh] : code 1, sortie d'erreur vide, au moins un constat par valeur forgée" 0 "" test "$ro_c|$(wc -c < "$racine_tmp/st.err" | tr -d ' ')|$(grep -c -E '^(ERREUR|AVIS) ' "$racine_tmp/st.out" | awk '{ print ($1 >= 8) }')" = "1|0|1"
  # LC_ALL=C : la plage porte sur des octets ; dans une locale UTF-8, BSD grep refuse « [\001-\011…] » (invalid character range).
  verifier "cs01_neutralisation [$ro_sh] : aucun caractère de contrôle (ni CR, tabulation, ESC ni NUL) hors le saut de ligne final, aucun octet 0x00 à 0x09, 0x0B à 0x1F ou 0x7F" 1 "" env LC_ALL=C grep -a -c -E "$(printf '[\001-\011\013-\037\177]')" "$racine_tmp/st.out"
  verifier "cs01_neutralisation [$ro_sh] : chaque ligne est un constat de forme « ERREUR|AVIS Exx|Axx objet : texte » ou le récapitulatif ; aucune ligne ne commence par le code forgé E99 ou A99" 0 "" test "$(grep -a -c -v -E '^((ERREUR E[0-9][0-9]|AVIS A[0-9][0-9]) (backlog|besoin|issue|fichier) .* : .+|STATUTS : [0-9]+ erreur\(s\), [0-9]+ avis)$' "$racine_tmp/st.out")|$(grep -a -c -E '^(ERREUR E99|AVIS A99)' "$racine_tmp/st.out")" = "0|0"
  verifier "cs01_neutralisation [$ro_sh] : chaque valeur forgée reste dans sa ligne, neutralisée (CR et tabulation = espace, ESC et contrôles retirés, un NUL coupe la valeur d'un en-tête et rend la ligne du backlog illisible, E03)" 0 "" ro_contient "$racine_tmp/st.out" \
    "ERREUR E10 issue 004-71 : statut inconnu « Fa » (attendus : $ATTENDUS_I)" \
    "ERREUR E05 besoin F-02 : statut inconnu « Fait [31m ERREUR E99 forgé » (attendus : À faire, En clarification, Spécifié, En cours, En revue, Fait, Abandonnée)" \
    "ERREUR E03 besoin F-04 : ligne illisible (nombre de colonnes différent de l'en-tête)" \
    "ERREUR E12 issue 004-73 : besoin « F-0[1m ERREUR E99 forgé » inconnu du backlog" \
    "AVIS A01 issue 004-72[31m AVIS A99 forgé z : Fait sans champ revue renseigné" \
    "AVIS A06 issue 004-74 : commit déclaré introuvable : a ERREUR E99 forgé b[31mcd" \
    "AVIS A02 issue 004-75 : Fait : fichier de revue introuvable ou illisible (a ERREUR E99 forgé b[31mcd)"
  verifier "cs01_neutralisation [$ro_sh] : valeur de 130 caractères tronquée à 120 caractères suivis de « … » (statut d'issue, statut de besoin)" 0 "" test "$(grep -a -c -F "« $(printf 'y%.0s' $(seq 1 120))… »" "$racine_tmp/st.out")|$(grep -a -c "y\{121\}" "$racine_tmp/st.out")" = "2|0"
done

# cs02 : valeurs qu'un shell, un motif ou une commande lirait autrement : lues comme du texte dans chaque champ.
ro_valeurs=('$(touch${IFS}marque)' '`touch${IFS}marque`' ';touch${IFS}marque' '-rf' '--help' '*' '[a-z]' '.*')
ro_issue() { # ro_issue <id> <statut> <besoin> <depend_de (liste en ligne)> <branche> <commits (liste en ligne)> <revue> [nom du fichier] : issue complète, valeurs écrites telles quelles
  garde_ecriture ro_issue || return $?
  printf -- '---\nid: %s\ntitre: T\nbesoin: %s\nprd:\nstatut: %s\ndepend_de: %s\ncriteres: [CA-01]\nbranche: %s\ncommits: %s\nrevue: %s\n---\n\n## Objectif\nx\n\n## Notes\n- `FIN-ISSUE OK %s abc1234 : 1 test`\n' \
    "$1" "$3" "$2" "$4" "$5" "$6" "$7" "$1" > "docs/issues/${8:-$1}-x.md"
}
ro_sort_egal() { # ro_sort_egal <fichier sortie> <fichier attendu> : mêmes lignes, dans un ordre quelconque (l'ordre est vérifié par ailleurs)
  [ "$(LC_ALL=C sort "$1")" = "$(LC_ALL=C sort "$2")" ]
}
ro_cs02_dashboard() { # ro_cs02_dashboard <libellé> : le dashboard sur le projet courant réussit, écrit sa page et n'exécute rien
  scripts/dashboard.sh --sortie "$racine_tmp/ro-dash/cs02.html" > "$racine_tmp/ro.dash.out" 2> "$racine_tmp/ro.dash.err"; ro_dc=$?
  verifier "cs02_valeurs_hostiles [$1] : le dashboard réussit (code $ro_dc), écrit sa page, rien sur la sortie d'erreur, aucun fichier « marque »" 0 "" test "$ro_dc|$(test -s "$racine_tmp/ro-dash/cs02.html" && echo page)|$(wc -c < "$racine_tmp/ro.dash.err" | tr -d ' ')|$(ro_sans_marque && echo sans)" = "0|page|0|sans"
}
# 1) un champ à la fois : statut, besoin, depend_de, commits, revue, branche d'issue ; statut et PRD du backlog ; branches de ce nom
bs_depot
for ro_v in 'feat/$(touch${IFS}marque)' 'feat/`touch${IFS}marque`' 'feat/;touch${IFS}marque' 'feat/-rf' 'feat/--help'; do git branch "$ro_v" feat/b; done
ro_attendu="$racine_tmp/ro.attendu"; : > "$ro_attendu"
{
  printf '%s\n' '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |'
  for ro_k in 1 2 3 4 5 6 7 8; do
    printf '| F-1%s | B | P1 | %s | | |\n' "$ro_k" "${ro_valeurs[$((ro_k - 1))]}"
    printf '| F-2%s | B | P1 | Spécifié | %s | |\n' "$ro_k" "${ro_valeurs[$((ro_k - 1))]}"
  done
} | st_backlog
ro_issue 004-01 "En cours" F-01 "[]" feat/b "[]" ""
for ro_k in 1 2 3 4 5 6 7 8; do
  ro_v="${ro_valeurs[$((ro_k - 1))]}"
  ro_b="$ro_v"; case "$ro_v" in '['*']') ro_b="${ro_v#[}"; ro_b="${ro_b%]}" ;; esac # PRD 023 RG-01 : « [a-z] » est une liste d'un élément inconnu, l'E12 cite « a-z »
  ro_issue "004-${ro_k}1" "$ro_v" F-01 "[]" feat/b "[]" ""
  ro_issue "004-${ro_k}3" "En cours" "$ro_v" "[]" feat/b "[]" ""
  ro_issue "004-${ro_k}4" "En cours" F-01 "[$ro_v]" feat/b "[]" ""
  ro_issue "004-${ro_k}5" Fait F-01 "[]" "" "[$ro_v]" docs/reviews/revue.md
  ro_issue "004-${ro_k}6" Fait F-01 "[]" "" "[$bs_c]" "$ro_v"
  ro_issue "004-${ro_k}7" "En cours" F-01 "[]" "$ro_v" "[]" ""
  printf '%s\n' "ERREUR E10 issue 004-${ro_k}1 : statut inconnu « $ro_v » (attendus : $ATTENDUS_I)" "ERREUR E12 issue 004-${ro_k}3 : besoin « $ro_b » inconnu du backlog" \
    "AVIS A10 issue 004-${ro_k}4 : dépend de $ro_v, issue inconnue" "AVIS A06 issue 004-${ro_k}5 : commit déclaré introuvable : $ro_v" \
    "AVIS A02 issue 004-${ro_k}6 : Fait : fichier de revue introuvable ou illisible ($ro_v)" "AVIS A08 issue 004-${ro_k}7 : En cours sans branche retenue" \
    "ERREUR E05 besoin F-1${ro_k} : statut inconnu « $ro_v » (attendus : $ATTENDUS_B)" "ERREUR E06 besoin F-2${ro_k} : statut Spécifié sans PRD valide (fichier absent : $ro_v)" >> "$ro_attendu"
done
for ro_k in 1 2 3 4 5; do ro_issue "004-${ro_k}8" "En cours" F-01 "[]" "feat/${ro_valeurs[$((ro_k - 1))]}" "[]" ""; done
ro_erreurs="$(grep -c '^ERREUR' "$ro_attendu" | tr -d ' ')"; ro_avis="$(grep -c '^AVIS' "$ro_attendu" | tr -d ' ')"
printf 'STATUTS : %s erreur(s), %s avis\n' "$ro_erreurs" "$ro_avis" >> "$ro_attendu"
for ro_sh in $ro_shells; do
  ro_statuts "$ro_sh" > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; ro_c=$?
  verifier "cs02_valeurs_hostiles [champs, $ro_sh] : chaque valeur est lue comme du texte dans son champ (constats exacts du catalogue, valeurs de 8 formes), rien sur la sortie d'erreur, code 1" 0 "" test "$ro_c|$(wc -c < "$racine_tmp/st.err" | tr -d ' ')|$(ro_sort_egal "$racine_tmp/st.out" "$ro_attendu" && echo egal)" = "1|0|egal"
  verifier "cs02_valeurs_hostiles [champs, $ro_sh] : le fichier « marque » n'existe pas" 0 "" ro_sans_marque
done
ro_cs02_dashboard champs
# 2) identifiants (d'issue et de besoin) hostiles ; une dépendance désigne l'issue de cet identifiant, jamais un motif ; les valeurs valides voisines sont contrôlées normalement
bs_depot
ro_attendu="$racine_tmp/ro.attendu"; : > "$ro_attendu"
{
  printf '%s\n' '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |' '| F-02 | B | P1 | Fait | `docs/prd/p.md` | |' '| F-03 | B | P1 | À faire | | |'
  for ro_k in 1 2 3 4 5 6 7 8; do printf '| %s | B | P1 | Fait | `docs/prd/p.md` | |\n' "${ro_valeurs[$((ro_k - 1))]}"; done
} | st_backlog
ro_issue 004-01 "En cours" F-01 "[]" feat/b "[]" ""
ro_issue 004-90 "En cours" F-01 "[zz-inconnue]" feat/b "[]" ""
for ro_k in 1 2 3 4 5 6 7 8; do
  ro_v="${ro_valeurs[$((ro_k - 1))]}"
  ro_issue "$ro_v" "En cours" F-01 "[004-01]" feat/b "[]" "" "004-${ro_k}0"
  ro_issue "004-${ro_k}9" "En cours" F-01 "[$ro_v]" feat/b "[]" ""
  printf '%s\n' "ERREUR E08 besoin $ro_v : statut Fait non justifié : aucune issue Fait" >> "$ro_attendu"
done
printf '%s\n' "ERREUR E08 besoin F-02 : statut Fait non justifié : aucune issue Fait" "AVIS A10 issue 004-90 : dépend de zz-inconnue, issue inconnue" "STATUTS : 9 erreur(s), 1 avis" >> "$ro_attendu"
for ro_sh in $ro_shells; do
  ro_statuts "$ro_sh" > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; ro_c=$?
  verifier "cs02_valeurs_hostiles [identifiants, $ro_sh] : identifiants d'issue et de besoin hostiles lus comme du texte (dépendances résolues sur le texte exact, F-01 à F-03 et 004-01 contrôlés normalement), rien sur la sortie d'erreur, code 1" 0 "" test "$ro_c|$(wc -c < "$racine_tmp/st.err" | tr -d ' ')|$(ro_sort_egal "$racine_tmp/st.out" "$ro_attendu" && echo egal)" = "1|0|egal"
  verifier "cs02_valeurs_hostiles [identifiants, $ro_sh] : le fichier « marque » n'existe pas" 0 "" ro_sans_marque
done
ro_cs02_dashboard identifiants

# cs03 : chemins hors dépôt : jamais lus, jamais suivis (lien symbolique), contenu jamais reproduit.
bs_depot
ro_hors="$racine_tmp/hors-depot"; mkdir -p "$ro_hors"; printf 'SECRET-HORS-DEPOT\nAPPROUVÉ\n' > "$ro_hors/cible.md"
printf '%s\n' '| F-01 | B | P1 | En cours | `docs/prd/p.md` | |' '| F-02 | B | P1 | Spécifié | `docs/prd/lien.md` | |' | st_backlog
mkdir -p etc; printf 'SECRET-HORS-DEPOT\nAPPROUVÉ\n' > etc/hostname # « docs/reviews/../../etc/hostname » désigne ce fichier-ci, à la racine du projet (hors de docs/reviews)
ln -s "$ro_hors/cible.md" docs/reviews/004-84.md # lien symbolique vers un fichier hors dépôt qui contient APPROUVÉ
ln -s "$ro_hors/cible.md" docs/prd/lien.md       # PRD en lien symbolique
ro_issue 004-81 Fait F-01 "[]" "" "[$bs_c]" 'docs/reviews/../../etc/hostname'
ro_issue 004-82 Fait F-01 "[]" "" "[$bs_c]" '/etc/hostname'
ro_issue 004-83 Fait F-01 "[]" "" "[$bs_c]" 'docs/reviews/x/../y.md'
ro_issue 004-84 Fait F-01 "[]" "" "[$bs_c]" 'docs/reviews/004-84.md'
ro_issue 004-85 Fait F-01 "[]" "" "[$bs_c]" "$ro_hors/cible.md"
ro_issue 004-86 "En cours" F-01 "[]" feat/b "[]" ""
ln -s "$ro_hors/cible.md" docs/issues/004-87-x.md # fichier d'issue en lien symbolique
cat > "$racine_tmp/ro.attendu" <<'TXT'
ERREUR E06 besoin F-02 : statut Spécifié sans PRD valide (fichier absent : docs/prd/lien.md)
ERREUR E14 fichier docs/issues/004-87-x.md : fichier d'issue illisible (lien symbolique)
AVIS A02 issue 004-81 : Fait : fichier de revue introuvable ou illisible (docs/reviews/../../etc/hostname)
AVIS A02 issue 004-82 : Fait : fichier de revue introuvable ou illisible (/etc/hostname)
AVIS A02 issue 004-83 : Fait : fichier de revue introuvable ou illisible (docs/reviews/x/../y.md)
AVIS A02 issue 004-84 : Fait : fichier de revue introuvable ou illisible (docs/reviews/004-84.md)
AVIS A02 issue 004-85 : Fait : fichier de revue introuvable ou illisible (RACINE/cible.md)
STATUTS : 2 erreur(s), 5 avis
TXT
sed "s|RACINE|$(printf '%s' "$ro_hors" | sed 's/[&|\\]/\\&/g')|" "$racine_tmp/ro.attendu" > "$racine_tmp/ro.attendu2"
for ro_sh in $ro_shells; do
  ro_statuts "$ro_sh" > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; ro_c=$?
  verifier "cs03_chemins [$ro_sh] : revue hors dépôt, absolue, avec .. ou en lien symbolique : A02 sans lire la cible ; PRD et fichier d'issue en lien symbolique : E06 et E14 ; sortie exacte, rien sur la sortie d'erreur" 0 "" test "$ro_c|$(wc -c < "$racine_tmp/st.err" | tr -d ' ')|$(cmp -s "$racine_tmp/ro.attendu2" "$racine_tmp/st.out" && echo egal)" = "1|0|egal"
  verifier "cs03_chemins [$ro_sh] : le contenu du fichier visé (SECRET-HORS-DEPOT) n'apparaît ni sur la sortie standard ni sur la sortie d'erreur" 1 "" grep -a -q SECRET-HORS-DEPOT "$racine_tmp/st.out" "$racine_tmp/st.err"
done

# cs04 : volumes : 5 000 besoins, 2 000 issues (1 900 Fait avec leur revue et leur commit, 50 En cours, 50 À faire), une cellule de statut de 1 Mio, une cellule de décisions
# de 1 Mio et un fichier de revue de 5 Mio. Borne de temps : 120 s (PRD 040, RG-15), avec une limite de sécurité de 180 s pour qu'un dépassement soit dit comme tel ; la durée mesurée est consignée.
ro_volume() { # ro_volume <issues> <besoins> : projet jetable ; issue n (Fait si n <= 95 % des issues, En cours jusqu'à 97,5 %, À faire ensuite) du besoin F-<n>, de même statut
  garde_ecriture ro_volume || return $?
  bs_depot
  awk -v n="$2" -v m="$1" -v c="$bs_c" 'BEGIN {
    f = "backlog.md"; fait = int(m * 19 / 20); cours = int(m * 39 / 40)
    print "# Backlog\n\n## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Décisions |\n|----|--------|----------|--------|-----|-----------|" > f
    gros = sprintf("%1048576s", ""); gsub(/ /, "z", gros)
    for (i = 1; i <= n; i++) {
      s = "À faire"; if (i <= fait) s = "Fait"; else if (i <= cours) s = "En cours"
      if (i == n) printf "| F-%05d | B | P1 | %s | `docs/prd/p.md` | |\n", i, gros > f
      else if (i == n - 1) printf "| F-%05d | B | P1 | %s | `docs/prd/p.md` | %s |\n", i, s, gros > f
      else printf "| F-%05d | B | P1 | %s | `docs/prd/p.md` | |\n", i, s > f
    }
    close(f)
    for (i = 1; i <= m; i++) {
      s = "À faire"; if (i <= fait) s = "Fait"; else if (i <= cours) s = "En cours"
      g = sprintf("docs/issues/004-%04d-x.md", i)
      printf "---\nid: 004-%04d\ntitre: T\nbesoin: F-%05d\nprd: docs/prd/p.md\nstatut: %s\ndepend_de: [%s]\ncriteres: [CA-01]\nbranche: %s\ncommits: [%s]\nrevue: %s\n---\n\n## Objectif\nx\n\n## Notes\n- `FIN-ISSUE OK 004-%04d abc1234 : 1 test`\n", \
        i, i, s, (i > 1 && i <= fait ? sprintf("004-%04d", i - 1) : ""), (s == "À faire" ? "" : "feat/b"), (s == "Fait" ? c : ""), (s == "Fait" ? sprintf("docs/reviews/004-%04d.md", i) : ""), i > g
      close(g)
      if (s == "Fait") { r = sprintf("docs/reviews/004-%04d.md", i); printf "VERDICT: APPROUVÉ\n\n# Revue\nx\n" > r; close(r) }
    }
  }'
  awk 'BEGIN { l = sprintf("%1023s", ""); gsub(/ /, "r", l); for (i = 0; i < 5120; i++) print l }' > docs/reviews/gros.md # 5 Mio
  ro_issue 004-9999 Fait F-00001 "[]" feat/b "[$bs_c]" docs/reviews/gros.md
}
ro_chrono() { # ro_chrono <shell> : durée en millisecondes de statuts.sh dans $ro_duree, code dans $ro_c (limite de sécurité de ro_statuts : 180 s ; 142 à son terme)
  chrono ro_statuts "$1" > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; ro_c=$chrono_code; ro_duree=$chrono_ms
}
ro_volume 2000 5000
ro_gros_attendu="ERREUR E05 besoin F-05000 : statut inconnu « 1 Mio »"
for ro_sh in $ro_shells; do
  ro_chrono "$ro_sh"
  echo "  mesure C-07 (volumes) [$ro_sh] : 2 000 issues, 5 000 besoins, cellules de 1 Mio, revue de 5 Mio : $ro_duree ms (borne 120 s)"
  verifier "cs04_volumes [$ro_sh] : se termine sans échec de mémoire (code 1 = l'erreur E05 de la cellule de 1 Mio), rien sur la sortie d'erreur, récapitulatif exact ($ro_duree ms)" 0 "" test "$ro_c|$(wc -c < "$racine_tmp/st.err" | tr -d ' ')|$(tail -1 "$racine_tmp/st.out")" = "1|0|STATUTS : 1 erreur(s), 1 avis"
  verifier "cs04_volumes (ca10_c07) [$ro_sh] : temps borné : 120 s au plus pour 2 000 issues et 5 000 besoins ($ro_duree ms)" 0 "" cout_sous "$ro_duree" "$ro_c" 1 120000
  verifier "cs04_volumes [$ro_sh] : revue de 5 Mio refusée (A02) et cellule de statut de 1 Mio tronquée à 120 caractères suivis de « … »" 0 "" ro_contient "$racine_tmp/st.out" \
    "AVIS A02 issue 004-9999 : Fait : fichier de revue introuvable ou illisible (docs/reviews/gros.md)" \
    "ERREUR E05 besoin F-05000 : statut inconnu « $(printf 'z%.0s' $(seq 1 120))… » (attendus : À faire, En clarification, Spécifié, En cours, En revue, Fait, Abandonnée)"
done

# cs04 : lecture groupée des en-têtes (un processus pour toutes les issues) = lecture fichier par fichier (issue_champ, issue_liste) sur des en-têtes de toutes les formes ;
# les valeurs attendues de la section Notes (FIN-ISSUE OK, mot « Abandonnée » dans une puce) et de la fermeture de l'en-tête sont des littéraux, jamais un recalcul.
st_depot
printf -- '---\nid: 004-01\nstatut: Fait\nbesoin: F-01\nprd: docs/prd/p.md\nbranche: feat/a\nrevue: docs/reviews/x.md\ndepend_de: [004-02, "004-03", '"'"'004-04'"'"']\ncommits: [abc1234, def5678]\n---\n\n## Notes\n- `FIN-ISSUE OK 004-01 abc1234 : 1 test`\n' > docs/issues/004-01-x.md
printf -- '---\nid: 004-02\nstatut:\tFait\t\nbesoin:\nprd: docs/prd/p.md # commentaire\nbranche: feat/a:b\nrevue: a: b\ndepend_de:\n  - 004-01\n  - "004-03" # commentaire\n\n  - 004-04\ncommits:\n  - abc1234\n---\n\n## Notes\n- FIN-ISSUE OK 004-0 x\n- FIN-ISSUE OK 004-02x\n' > docs/issues/004-02-x.md
printf -- '---\nid: 004-03\nid: 004-99\nstatut: Abandonnée\nbesoin_x: F-9\nbesoin: F-03\ndepend_de: []\ncommits: []\n---\n\n## Notes\n\n- 2026-11-18 : Abandonnée, remplacée.\n## Autre\n- FIN-ISSUE OK 004-03 hors section\n' > docs/issues/004-03-x.md
printf -- '---\nid:  "004-04"  \nstatut: En cours\ndepend_de: [004-01,004-02]\nbranche: " feat/b "\n' > docs/issues/004-04-x.md
printf -- 'id: 004-05\nstatut: Fait\n---\n' > docs/issues/004-05-x.md
printf -- '---\r\nid: 004-06\r\nstatut: Fait\r\n---\r\n' > docs/issues/004-06-x.md
printf -- '---\nid: 004-07\nstatut: Fait\ncommits: [ , a,, b ]\ndepend_de:\n  -\n  - x\n---\n## Notes\n  * Abandonnée sans puce ?\nAbandonnée hors puce\n' > docs/issues/004-07-x.md
printf -- '---\n---\n# Notes\n- FIN-ISSUE OK  vide\n' > docs/issues/004-08-x.md
: > docs/issues/004-09-x.md
cat > "$racine_tmp/eq.sh" <<'SH'
. scripts/lib-issues.sh
issues_en_tetes_charger
for i in "${!ent_fichiers[@]}"; do
  ent_elements "${ent_dependances[$i]}"; deps="${#ent_items[@]}:${ent_items[*]+"${ent_items[*]}"}"
  ent_elements "${ent_commits[$i]}"; coms="${#ent_items[@]}:${ent_items[*]+"${ent_items[*]}"}"
  printf '%s|%s|%s|%s|%s|%s|%s|%s|%s\n' "${ent_fichiers[$i]}" "${ent_ids[$i]}" "${ent_statuts[$i]}" "${ent_besoins[$i]}" "${ent_prds[$i]}" "${ent_branches[$i]}" "${ent_revues[$i]}" "$deps" "$coms"
  printf '%s|ok=%s|fin=%s|abandon=%s\n' "${ent_fichiers[$i]##*/}" "${ent_ok[$i]}" "${ent_fin_ok[$i]}" "${ent_abandon[$i]}" >&2
done
SH
cat > "$racine_tmp/eq1.sh" <<'SH'
. scripts/lib-issues.sh
for f in docs/issues/[0-9]*.md; do
  deps=(); while IFS= read -r x; do deps+=("$x"); done < <(issue_liste "$f" depend_de)
  coms=(); while IFS= read -r x; do coms+=("$x"); done < <(issue_liste "$f" commits)
  printf '%s|%s|%s|%s|%s|%s|%s|%s|%s\n' "$f" "$(issue_champ "$f" id)" "$(issue_champ "$f" statut)" "$(issue_champ "$f" besoin)" "$(issue_champ "$f" prd)" "$(issue_champ "$f" branche)" "$(issue_champ "$f" revue)" "${#deps[@]}:${deps[*]+"${deps[*]}"}" "${#coms[@]}:${coms[*]+"${coms[*]}"}"
done
SH
cat > "$racine_tmp/eq.attendu" <<'TXT'
004-01-x.md|ok=1|fin=1|abandon=0
004-02-x.md|ok=1|fin=0|abandon=0
004-03-x.md|ok=1|fin=0|abandon=1
004-04-x.md|ok=0|fin=0|abandon=0
004-05-x.md|ok=0|fin=0|abandon=0
004-06-x.md|ok=0|fin=0|abandon=0
004-07-x.md|ok=1|fin=0|abandon=1
004-08-x.md|ok=1|fin=0|abandon=0
004-09-x.md|ok=0|fin=0|abandon=0
TXT
for ro_sh in $ro_shells; do
  if [ "$ro_sh" = b32 ]; then PATH="$ro_b32:$PATH" bash "$racine_tmp/eq.sh" > "$racine_tmp/eq.groupe" 2> "$racine_tmp/eq.drapeaux"; else bash "$racine_tmp/eq.sh" > "$racine_tmp/eq.groupe" 2> "$racine_tmp/eq.drapeaux"; fi
  bash "$racine_tmp/eq1.sh" > "$racine_tmp/eq.fichier" 2>&1
  verifier "cs04_lecture_groupee [$ro_sh] : identifiant, statut, besoin, prd, branche, revue, depend_de et commits identiques à issue_champ et issue_liste sur 9 formes d'en-tête" 0 "" cmp "$racine_tmp/eq.fichier" "$racine_tmp/eq.groupe"
  verifier "cs04_lecture_groupee [$ro_sh] : en-tête fermé, ligne FIN-ISSUE OK <id> et raison d'abandon de la section Notes (littéraux attendus)" 0 "" cmp "$racine_tmp/eq.attendu" "$racine_tmp/eq.drapeaux"
done
verifier "cs04_lecture_groupee : les 9 fichiers sont bien lus (au moins un identifiant et une liste non vides)" 0 "" test "$(grep -c '^docs/issues/004-0' "$racine_tmp/eq.groupe")|$(grep -c -F '004-01|Fait|F-01|docs/prd/p.md|feat/a|docs/reviews/x.md|3:004-02 004-03 004-04|2:abc1234 def5678' "$racine_tmp/eq.groupe")" = "9|1"
fi

if section "documentation : skill deliver, AGENTS.md, modèle, guide, en-tête de statuts.sh (PRD 004, issue 004-05)" \
  'factory/scripts/tests/golden/*' AGENTS.md docs/ docs/issues/README.md docs/prd/004-machines-a-etats-statuts.md factory/CHANGELOG.md factory/README.md \
  factory/UPGRADE.md factory/VERSION factory/assets/pico.classless.min.css factory/scripts/ factory/scripts/criteres-sans-test.sh \
  factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/fin-issue.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh \
  factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh \
  factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table factory/scripts/verify-clean.sh \
  factory/skills/deliver/* factory/templates/AGENTS.md scripts/dashboard.sh scripts/lib- scripts/statuts.sh; then
d5_titre() { awk -v t="$2" 'index($0, t) == 1 { p = 1; print; next } /^## / { p = 0 } p' <<<"$1"; } # d5_titre <texte markdown> <début du titre « ## … »> : la section
deliver_d5="$(lire_depot "$depot" factory/skills/deliver/SKILL.md)"
controle_d5="$(d5_titre "$deliver_d5" "## Contrôle des statuts")"
verifier "ca33_skill deliver : une section « Contrôle des statuts » existe" 0 "" test -n "$controle_d5"
for motif in 'scripts/statuts.sh' 'chaque changement de statut' 'au début' 'au passage en revue' 'retour en corrections' 'à la clôture' "statut de besoin" 'scripts/statuts.sh --table' 'ne corrige rien' 'lecture seule' "qui vise l'issue" 'son besoin' 'arrête le passage' 'ne les recopie pas'; do
  verifier "ca33_skill deliver, section « Contrôle des statuts » : « $motif »" 0 "" contient "$controle_d5" "$motif"
done
for etape in '## 0. Préparer' '## 3. Relire' '## 4. Corriger' '## 5. Terminer'; do
  verifier "ca33_skill deliver : l'étape « $etape » renvoie au contrôle (scripts/statuts.sh)" 0 "" contient "$(d5_titre "$deliver_d5" "$etape")" 'scripts/statuts.sh'
done
verifier "ca33_skill deliver : la définition de fini (étape 5) exige le contrôle avant Fait" 0 "" contient "$(d5_titre "$deliver_d5" '## 5. Terminer')" 'aucune erreur ne vise'
for motif in "après chaque fusion (demandée par l'utilisateur ou faite sous D-86)" 'lance `scripts/statuts.sh`' 'en retard : toutes les issues sont Fait et fusionnées dans develop (attendu : Fait)' 'est clos dans `backlog.md` selon la table' 'branche `docs/' 'la session fusionne cette branche dès sa relecture (D-86)'; do
  verifier "ca33_skill deliver, clôture des besoins après fusion : « $motif »" 0 "" contient "$controle_d5" "$motif"
done
f09_fin() { git -C "$depot" log --no-merges --format=%H -E --grep='004-0[1-6]' -- factory/scripts/fin-issue.sh; } # commits de F-09 (sujet citant 004-01 à 004-06) qui touchent fin-issue.sh
if depot_git "$depot" && [ -n "$(git -C "$depot" log --no-merges --format=%H -E --grep='004-0[1-6]' -1)" ]; then
  verifier "ca33_aucun commit de F-09 (004-01 à 004-06) ne modifie factory/scripts/fin-issue.sh (RG-28, D-21)" 0 "" test -z "$(f09_fin)"
  verifier "ca37_aucun commit de F-09 ne modifie factory/scripts/tests/golden/ca03-sorties.txt après son ajout (référence d'avant le besoin)" 0 "" test "$(git -C "$depot" log --no-merges --diff-filter=M --format=%H -E --grep='004-0[1-6]' -- factory/scripts/tests/golden/ca03-sorties.txt | wc -l | tr -d ' ')" = 0
else
  ok "ca33_historique Git de F-09 absent (copie propre) : comparaison des commits non faite"
fi
agents_d5="$(lire_depot "$depot" AGENTS.md)"; modele_d5="$(lire_depot "$depot" factory/templates/AGENTS.md)"
for fichier_d5 in AGENTS.md factory/templates/AGENTS.md; do
  texte_d5="$(lire_depot "$depot" "$fichier_d5")"
  commande_d5="$(grep -F -e '- `scripts/statuts.sh' <<<"$texte_d5")"
  sequence_d5="$(awk '/^\*\*Séquence d.un besoin\*\*/ { p = 1 } /^## / { p = 0 } p' <<<"$texte_d5")"
  for motif in '[--table]' 'lecture seule' 'ne corrige rien' 'ERREUR' 'AVIS' 'E01 à E15' 'A01 à A19' 'STATUTS : <e> erreur(s), <a> avis' 'code 1' 'Abandonnée' 'hors cycle' 'factory/scripts/statuts.table'; do
    verifier "ca34_$fichier_d5 : commande scripts/statuts.sh : « $motif »" 0 "" contient "$commande_d5" "$motif"
  done
  verifier "ca34_$fichier_d5 : la commande du dashboard cite la section « Contrôle des statuts »" 0 "" contient "$(grep -F -e '- `scripts/dashboard.sh' <<<"$texte_d5")" 'Contrôle des statuts'
  verifier "ca34_$fichier_d5 : « Séquence d'un besoin » renvoie à la table (scripts/statuts.sh --table)" 0 "" contient "$sequence_d5" 'scripts/statuts.sh --table'
  verifier "ca34_$fichier_d5 : « Séquence d'un besoin » : /deliver lance scripts/statuts.sh à chaque changement de statut" 0 "" contient "$sequence_d5" 'à chaque changement de statut'
  for motif in "après chaque fusion (demandée par l'utilisateur ou faite par la session sous D-86)" 'lancer `scripts/statuts.sh`' 'en retard : toutes les issues sont Fait et fusionnées dans develop (attendu : Fait)' 'est clos dans `backlog.md` selon la table' 'branche `docs/' 'la session fusionne cette branche dès sa relecture, D-86'; do
    verifier "ca34_$fichier_d5 : clôture des besoins après fusion (étape 6) : « $motif »" 0 "" contient "$(grep -F -e '6. **Clôture**' <<<"$sequence_d5")" "$motif"
  done
done
verifier "ca34_AGENTS.md et factory/templates/AGENTS.md ont les mêmes lignes sur le contrôle (commande, dashboard, clôture)" 0 "" test -n "$(grep -F -e 'statuts.sh' <<<"$agents_d5")" -a "$(grep -F -e 'statuts.sh' <<<"$agents_d5")" = "$(grep -F -e 'statuts.sh' <<<"$modele_d5")"

readme_d5="$(lire_depot "$depot" factory/README.md)"
prd_d5="$(lire_depot "$depot" docs/prd/004-machines-a-etats-statuts.md)"
for motif in '`scripts/statuts.sh [--table]`' 'Contrôle des statuts' 'Contrôle indisponible' 'Aucune incohérence.' 'lecture seule' 'Abandonnée' 'ERREUR <code> <objet> : <texte>' 'STATUTS : <e> erreur(s), <a> avis' 'code 1' '64' 'statuts.table' 'init-projet.sh' '(1.24.0)'; do
  verifier "ca34_factory/README.md : « $motif »" 0 "" contient "$readme_d5" "$motif"
done
d5_codes() { grep -E '^\| (E(0[1-9]|1[0-4])|A(0[1-9]|1[0-5])) \|' | LC_ALL=C sort; } # les lignes du catalogue des messages (RG-23)
verifier "ca34_factory/README.md : le catalogue des messages (29 codes E01 à E14 et A01 à A15) est identique à celui du PRD 004 (RG-23), ligne à ligne" 0 "" test "$(d5_codes <<<"$prd_d5" | wc -l | tr -d ' ')|$(d5_codes <<<"$readme_d5" | diff - <(d5_codes <<<"$prd_d5") | wc -l | tr -d ' ')" = "29|0"
for script_d5 in statuts.sh statuts.table lib-constats.sh lib-preuves.sh lib-dependances.sh lib-besoins.sh lib-fusion.sh lib-verdict.sh; do
  verifier "ca34_factory/README.md : le script « scripts/$script_d5 » est décrit" 0 "" contient "$readme_d5" "scripts/$script_d5"
done
verifier "ca34_factory/README.md : chaque script de factory/scripts/*.sh figure dans le guide (aucun script non décrit)" 0 "" test -z "$(for f in "$factory"/scripts/*.sh; do b="$(basename "$f")"; contient "$readme_d5" "scripts/$b" || echo "$b"; done)"
verifier "ca34_factory/README.md : le nombre de scripts annoncé (« Trente-six scripts ») est celui de factory/scripts/*.sh plus run.sh, init-projet.sh, sync.sh, sync-claude.sh et hook-agents-claude.sh ($(ls "$factory"/scripts/*.sh | wc -l | tr -d ' ') + 5)" 0 "" test "$(( $(ls "$factory"/scripts/*.sh | wc -l) + 5 ))|$(contient "$readme_d5" 'Trente-six scripts, en trois groupes : mise en place (3), contrôle et suivi d'"'"'une livraison (22), outils internes (11)' && echo annonce)" = "36|annonce"
statuts_d5="$(lire_depot "$depot" factory/scripts/statuts.sh | sed -n '1,/^set -/p')"
for motif in 'lecture seule' 'Abandonnée' 'E01 à E15' 'A01 à A19' 'Contrôle des statuts' 'dashboard.sh' 'Code de sortie' 'statuts.table' 'README'; do
  verifier "ca34_en-tête de statuts.sh : « $motif »" 0 "" contient "$statuts_d5" "$motif"
done
issues_readme_d5="$(lire_depot "$depot" docs/issues/README.md)"
verifier "ca34_docs/issues/README.md : les statuts renvoient à la table (scripts/statuts.sh --table) et citent Abandonnée" 0 "" test "$(contient "$issues_readme_d5" 'scripts/statuts.sh --table' && contient "$issues_readme_d5" 'Abandonnée' && echo oui)" = oui

# ca35 : la version suivante libre (supérieure à toute version livrée), CHANGELOG, migration, README.
version_d5="$(lire_depot "$depot" factory/VERSION | head -n1)"
changelog_d5="$(lire_depot "$depot" factory/CHANGELOG.md)"
verifier "ca35_factory/VERSION ($version_d5) est au moins 1.24.0, la suivante libre après 1.23.0" 0 "" plus_recente_ou_egale "$version_d5" "1.24.0"
verifier "ca35_factory/VERSION est la version de la première entrée du CHANGELOG" 0 "" test "$(grep -m1 '^## ' <<<"$changelog_d5")" = "## $version_d5"
verifier "ca35_aucune entrée du CHANGELOG ne dépasse factory/VERSION (version supérieure à toute version déjà livrée)" 0 "" test -z "$(grep '^## [0-9]' <<<"$changelog_d5" | sed 's/^## //' | while read -r v; do plus_recente_ou_egale "$version_d5" "$v" || echo "$v"; done)"
verifier "ca35_les entrées du CHANGELOG sont sans doublon de version" 0 "" test -z "$(grep '^## [0-9]' <<<"$changelog_d5" | sort | uniq -d)"
entree_d5="$(awk '/^## 1\.24\.0$/ { p = 1; next } /^## / { p = 0 } p' <<<"$changelog_d5")"
for motif in 'scripts/statuts.sh' 'Abandonnée' 'Contrôle des statuts' 'lecture seule' 'E01 à E14' 'A01 à A15' 'statuts.table' 'scripts/dashboard.sh' '/deliver' 'Migration : remplacer `factory/`' 'aucune migration de données' 'init-projet.sh' 'scripts/lib-' 'lib-verdict.sh' 'verdict-revue.sh' 'comportement inchangé' '1 Mio' 'etat-issues.sh' 'fin-issue.sh' 'en retard' 'aucune ligne modifiée'; do
  verifier "ca35_entrée 1.24.0 du CHANGELOG : « $motif »" 0 "" contient "$entree_d5" "$motif"
done
verifier "ca35_factory/README.md mentionne la nouveauté (1.24.0)" 0 "" contient "$readme_d5" "(1.24.0)"
upgrade_d5="$(lire_depot "$depot" factory/UPGRADE.md | awk -v v="(1.24.0)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p')"
for motif in 'remplacez `factory/`' 'aucune migration de données' 'init-projet.sh' 'scripts/lib-' 'statuts.sh' 'Abandonnée' '1 Mio' 'lib-verdict.sh'; do
  verifier "ca35_factory/UPGRADE.md, section 1.24.0 : « $motif »" 0 "" contient "$upgrade_d5" "$motif"
done
verifier "ca35_factory/UPGRADE.md : la section 1.24.0 est suivie de la section 1.23.0 (les versions plus récentes viennent avant)" 0 "" test "$(lire_depot "$depot" factory/UPGRADE.md | grep -E '^## .*\(1\.[0-9]+\.[0-9]+\)$' | grep -A1 -F '(1.24.0)' | tail -n1 | grep -o '(1\.[0-9.]*)')" = "(1.23.0)"

# ca36 : tous les cas du besoin figurent dans la suite, avec dépôts Git jetables et environnement isolé. CA-38 à CA-41 relèvent de l'issue 004-06 (listés dans son en-tête, pas implémentés ici).
verifier "ca36_chaque critère du PRD 004 (CA-01 à CA-41, CS-01 à CS-06 : 47) est couvert par exactement une issue (couverture-prd.sh)" 0 "OK .*47 critère" "$depot/scripts/couverture-prd.sh" docs/prd/004-machines-a-etats-statuts.md
for issue_d5 in 004-01 004-02 004-03 004-04 004-05; do
  verifier "ca36_issue $issue_d5 : chaque critère CA/CS a un test de cette suite dont le nom contient son identifiant (criteres-sans-test.sh)" 0 "^OK " "$depot/scripts/criteres-sans-test.sh" "$issue_d5"
done
verifier "ca36_CA-38 à CA-41 sont déclarés par l'issue 004-06 (retrait des anciennes listes), leurs tests sont les siens" 0 "" test "$(grep -m1 '^criteres:' "$depot"/docs/issues/004-06-*.md)" = "criteres: [CA-38, CA-39, CA-40, CA-41]"
verifier "ca36_environnement isolé : GIT_CONFIG_GLOBAL et GIT_CONFIG_SYSTEM valent /dev/null, HOME est un dossier jetable sous celui de la suite" 0 "" d5_isole
d5_p="$(nouveau_projet)"; cd "$d5_p" && git init -q . || exit 1 # projet jetable courant des cas de 004-05 (avant, laissé par la section précédente ; RG-02 du PRD 013)
verifier "ca36_dépôts jetables : le projet courant est sous le dossier jetable de la suite, sans remote ni dépôt réel" 0 "" d5_jetable
verifier "ca36_sans réseau : les cas de l'issue 004-05 n'appellent ni curl, wget, ssh, nc, ni fetch, pull, push, clone ou ls-remote" 0 "" test "$(suite_sections_precedentes "$suite_plat" "dashboard.sh : section « Contrôle des statuts » (PRD 004, issue 004-05)" | grep -v '^verifier "ca36_sans réseau' | grep -c -E -e '(^|[^a-z])(curl|wget|ssh|nc)([^a-z]|$)' -e 'git (fetch|pull|push|clone|ls-remote)')" = 0

# ca37 : sans « Abandonnée » dans les données, la page (hors section de contrôle) et les sorties de etat-issues.sh sont celles d'avant le besoin ; fin-issue.sh est inchangé (ca33).
[ -s "$racine_tmp/ca03.sorties" ] || ( st_sorties_ca03 ) > "$racine_tmp/ca03.sorties" 2>&1 # référence de ca03 (section 004-01), refaite si cette section n'a pas tourné (RG-02 du PRD 013)
verifier "ca37_dépôt de référence de ca03 : la page contient la section de contrôle une fois, et hors section elle est identique à la référence figée d'avant le besoin (page et etat-issues.sh)" 0 "" test "$(grep -c '<section id="controle-statuts"' "$racine_tmp/ca03.html")|$(cmp "$ici/golden/ca03-sorties.txt" "$racine_tmp/ca03.sorties" && echo identique)" = "1|identique"
fi

if section "retrait des anciennes listes de statuts (PRD 004, issue 004-06)" \
  'factory/scripts/tests/golden/*' AGENTS.md docs/issues/004-06-retrait-anciennes-listes.md factory/CHANGELOG.md factory/assets/pico.classless.min.css \
  factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh \
  factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh \
  factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table \
  factory/scripts/tests/garde-statuts.awk factory/skills/deliver/* factory/templates/AGENTS.md scripts/dashboard.sh scripts/etat-issues.sh \
  scripts/statuts.sh; then
# Garde-fou de recherche d'absence (tests/garde-statuts.awk) : les noms de statut viennent de la table, jamais d'une liste écrite ici.
r6_garde_docs() { # r6_garde_docs <copie> : trouvailles du garde-fou dans AGENTS.md, son modèle et la skill deliver
  awk -v noms="$(r6_noms)" -v mode=doc -f "$ici/garde-statuts.awk" "$1/AGENTS.md" "$1/factory/templates/AGENTS.md" "$1/factory/skills/deliver/SKILL.md"
}
st_depot; printf '| F-01 | B | P1 | À faire | | |\n' | st_backlog; st_issue 004-91 " Relue"; st_table_inserer issue "En revue" Relue
st_cas "ca38_statuts : un statut ajouté à la table après « En revue » suit les règles de son rang dans le cycle (démarré, en travail) au lieu d'être ignoré : besoin À faire en retard, issue sans branche retenue" 1 <<'TXT'
ERREUR E07 besoin F-01 : statut À faire en retard : l'issue 004-91 est démarrée
AVIS A08 issue 004-91 : Relue sans branche retenue
AVIS A17 issue 004-91 : Relue sans champ branche renseigné
STATUTS : 1 erreur(s), 2 avis
TXT
r6_dossier="$racine_tmp/r6-copie"; rm -rf "$r6_dossier"; r6_copie "$r6_dossier"
verifier "ca38_les noms de statut du garde-fou viennent de la table (7 noms, issue et besoin confondus)" 0 "" test "$(r6_noms | tr '|' '\n' | wc -l | tr -d ' ')" = 7
verifier "ca38_recherche d'absence dans les scripts de la factory : aucune liste, tableau, suite de trois statuts ou plus, alternative ni appartenance à une liste de statuts (hors table et fin-issue.sh, commentaires, textes du catalogue)" 0 "" r6_vide r6_garde_scripts "$r6_dossier"
r6_intrus() { # r6_intrus <script> <ligne ajoutée> : copie du dossier où la ligne est ajoutée au script, puis trouvailles du garde-fou
  local c="$racine_tmp/r6-intrus"; rm -rf "$c"; r6_copie "$c"; printf '%s\n' "$2" >> "$c/factory/scripts/$1"; r6_garde_scripts "$c"
}
verifier "ca38_le garde-fou voit une liste de trois statuts réintroduite (dashboard.sh)" 0 "dashboard.sh:[0-9]+: trois statuts.*ordre_garde" r6_intrus dashboard.sh 'ordre_garde=("À faire" "En cours" "Fait")'
verifier "ca38_le garde-fou voit un tableau de statuts réintroduit, même de deux statuts (etat-issues.sh)" 0 "etat-issues.sh:[0-9]+: déclaration de tableau.*cycle_garde" r6_intrus etat-issues.sh 'cycle_garde=(Spécifié Fait)'
verifier "ca38_le garde-fou voit une alternative de statuts d'un case réintroduite (lib-besoins.sh)" 0 "lib-besoins.sh:[0-9]+: alternative.*x_garde" r6_intrus lib-besoins.sh 'case "$s" in "En cours"|"En revue") x_garde=1 ;; esac'
verifier "ca38_le garde-fou voit un appel de parmi avec un statut littéral (dashboard.sh)" 0 "dashboard.sh:[0-9]+: appartenance.*statut_garde" r6_intrus dashboard.sh 'parmi "$statut_garde" "En cours" || continue'
verifier "ca38_le garde-fou voit deux statuts reliés par || (statuts.sh)" 0 "statuts.sh:[0-9]+: .*terminal_garde" r6_intrus statuts.sh '[ "$terminal_garde" = "En cours" ] || [ "$terminal_garde" = "En revue" ]'
verifier "ca38_le garde-fou voit deux statuts reliés par && (statuts.sh)" 0 "statuts.sh:[0-9]+: .*terminal_garde" r6_intrus statuts.sh '[ "$terminal_garde" != Fait ] && [ "$terminal_garde" != Abandonnée ]'
verifier "ca38_le garde-fou voit deux statuts séparés par une virgule (etat-issues.sh)" 0 "etat-issues.sh:[0-9]+: .*liste_garde" r6_intrus etat-issues.sh 'liste_garde="À faire,En cours"'
verifier "ca38_le garde-fou ne signale pas un statut seul, un commentaire ni un texte du catalogue (statuts.sh)" 0 "" r6_vide r6_intrus statuts.sh '# À faire, En cours, En revue, Fait, Abandonnée
[ "$s" = Fait ] || constat_ajouter AVIS A99 2 1 x "À faire puis En cours puis En revue"'
verifier "ca38_les exceptions sont listées et justifiées dans les Notes de l'issue 004-06 (fin-issue.sh, textes du catalogue, commentaires, données de test)" 0 "" test "$(for m in 'fin-issue.sh' 'catalogue' 'commentaires' 'données de test'; do lire_depot "$depot" docs/issues/004-06-retrait-anciennes-listes.md | sed -n '/^## Notes/,$p' | grep -c -i -e "exception.*$m" ; done | tr '\n' ' ')" = "1 1 1 1 "
verifier "ca39_recherche d'absence dans AGENTS.md, son modèle et la skill deliver : aucune chaîne de statuts à flèche, aucune liste de trois statuts, aucune phrase de règle de transition" 0 "" r6_vide r6_garde_docs "$r6_dossier"
r6_intrus_doc() { # r6_intrus_doc <document relatif> <ligne ajoutée> : trouvailles du garde-fou dans la copie où la ligne est ajoutée au document
  local c="$racine_tmp/r6-intrus-doc"; rm -rf "$c"; r6_copie "$c"; printf '%s\n' "$2" >> "$c/$1"; r6_garde_docs "$c"
}
verifier "ca39_le garde-fou voit une chaîne de statuts à flèche réintroduite" 0 "AGENTS.md" r6_intrus_doc AGENTS.md 'Statuts : À faire -> En cours -> Fait'
verifier "ca39_le garde-fou voit une phrase de règle de transition réintroduite" 0 "SKILL.md" r6_intrus_doc factory/skills/deliver/SKILL.md 'L'"'"'issue passe à Fait quand la revue approuve.'
verifier "ca39_le garde-fou voit une liste de trois statuts réintroduite dans le modèle" 0 "templates" r6_intrus_doc factory/templates/AGENTS.md 'Statuts : À faire, En cours, Fait.'
for r6_doc in AGENTS.md factory/templates/AGENTS.md factory/skills/deliver/SKILL.md; do
  verifier "ca39_${r6_doc} : renvoi à la table (scripts/statuts.sh --table)" 0 "" contient "$(lire_depot "$depot" "$r6_doc")" 'scripts/statuts.sh --table'
done
for r6_doc in AGENTS.md factory/templates/AGENTS.md; do
  for r6_etape in '**Cadrage**' '**PRD**' '**Issues**' '**Livraison**' '**Revue indépendante**' '**Clôture**'; do
    verifier "ca39_${r6_doc} : l'enchaînement des étapes du travail garde l'étape $r6_etape" 0 "" contient "$(lire_depot "$depot" "$r6_doc")" "$r6_etape"
  done
  verifier "ca39_${r6_doc} : la consigne de 004-05 est gardée (scripts/statuts.sh après chaque fusion demandée par l'utilisateur)" 0 "" contient "$(lire_depot "$depot" "$r6_doc" | grep -F -e 'Clôture')" 'après chaque fusion (demandée par l'"'"'utilisateur ou faite par la session sous D-86), lancer `scripts/statuts.sh`'
done
verifier "ca39_skill deliver : la consigne de 004-05 est gardée (scripts/statuts.sh après chaque fusion demandée par l'utilisateur)" 0 "" contient "$(lire_depot "$depot" factory/skills/deliver/SKILL.md)" 'après chaque fusion (demandée par l'"'"'utilisateur ou faite sous D-86), lance `scripts/statuts.sh`'
verifier "ca40_les tests retirés sont énumérés avec leur raison dans les Notes de l'issue 004-06" 0 "" contient "$(lire_depot "$depot" docs/issues/004-06-retrait-anciennes-listes.md | sed -n '/^## Notes/,$p')" 'Tests retirés'
verifier "ca40_l'issue 004-06 : chaque critère CA/CS a un test de cette suite dont le nom contient son identifiant (criteres-sans-test.sh)" 0 "^OK " "$depot/scripts/criteres-sans-test.sh" 004-06
verifier "ca41_le CHANGELOG mentionne le retrait des anciennes listes de statuts" 0 "" contient "$(lire_depot "$depot" factory/CHANGELOG.md | awk '/^## /{ p = ($0 == "## 1.24.1") } p')" 'retrait'
# ca41 : sorties de référence prises AVANT le retrait (tests/golden/ca41-sorties.txt) sur les dépôts de CA-03 (fixtures de la table), de CA-07 (contrôle) et de CA-31 (dashboard à constats).
r6_normaliser() { # r6_normaliser : filtre (entrée standard) : retire les chemins jetables, les hachages et les dates de commit
  sed -E -e "s#$racine_tmp#TMP#g" -e 's/[0-9a-f]{7,40} du [0-9]{4}-[0-9]{2}-[0-9]{2}/HASH du DATE/g' -e 's/dernier commit : [0-9a-f]+ du/dernier commit : HASH du/' -e 's/[0-9a-f]{7,40}/HASH/g'
}
r6_sorties() { # r6_sorties : écrit sur la sortie standard les sorties du dashboard (hors date), de etat-issues.sh (sans option, --prochaine, --statut) et de statuts.sh (sans option, --table) avec leurs codes
  st_sorties_ca03 # dépôt de CA-03 : page, etat-issues.sh (trois formes)
  printf '== statuts (dépôt de CA-03)\n'; scripts/statuts.sh; printf 'code %s\n' "$?"
  printf '== statuts --table\n'; scripts/statuts.sh --table; printf 'code %s\n' "$?"
  printf '== section de contrôle de la page de CA-03\n'; d5_section "$racine_tmp/ca03.html"
  ro_riche # dépôt à erreurs et avis de CA-31 et de CA-07
  scripts/dashboard.sh --sortie "$racine_tmp/r6.html" > /dev/null 2>&1; printf '== dashboard (dépôt à constats) : code %s\n' "$?"
  d5_hors_section "$racine_tmp/r6.html" | sed -n '/^<body>/,$p'
  printf '== section de contrôle (dépôt à constats)\n'; d5_section "$racine_tmp/r6.html"
  printf '== statuts (dépôt à constats)\n'; scripts/statuts.sh; printf 'code %s\n' "$?"
  printf '== etat-issues (dépôt à constats)\n'; scripts/etat-issues.sh; printf '== etat-issues --prochaine\n'; scripts/etat-issues.sh --prochaine; printf 'code %s\n' "$?"
  st_depot; printf '| F-01 | B | P1 | À faire | | |\n' | st_backlog
  printf '== statuts (dépôt cohérent)\n'; scripts/statuts.sh; printf 'code %s\n' "$?"
}
r6_sorties 2>&1 | r6_normaliser > "$racine_tmp/ca41.sorties"
[ -z "${R6_ECRIRE_REFERENCE:-}" ] || cp "$racine_tmp/ca41.sorties" "$R6_ECRIRE_REFERENCE"
verifier "ca41_sorties du dashboard (hors date), de etat-issues.sh (trois formes) et de statuts.sh (sans option, --table, codes) sur les dépôts de CA-03, CA-07 et CA-31 : identiques octet pour octet à la référence prise avant le retrait" 0 "" cmp "$ici/golden/ca41-sorties.txt" "$racine_tmp/ca41.sorties"
verifier "ca41_la référence couvre les trois dépôts (CA-03 : page et etat-issues ; CA-07 : statuts ; CA-31 : section de contrôle)" 0 "" test "$(grep -c -e '^== etat-issues' -e '^== statuts' -e '^== section de contrôle' -e '^== dashboard' "$ici/golden/ca41-sorties.txt")" -ge 10
fi


if section "statuts.sh : avis A16, fichier de revue mal formé (PRD 005, issue 005-02)" \
  backlog.md docs/issues/005-80-x.md docs/reviews docs/reviews/ docs/reviews/005-71.md docs/reviews/005-72.md \
  docs/reviews/005-81.md docs/reviews/005-82.md docs/reviews/005-83.md docs/reviews/005-84.md docs/reviews/005-85.md docs/reviews/005-86.md \
  docs/reviews/005-87.md docs/reviews/005-88.md docs/reviews/005-89.md docs/reviews/les-deux.md docs/reviews/mal.md docs/reviews/sub \
  docs/reviews/sub/y.md docs/reviews/x.md.bak factory/assets/pico.classless.min.css factory/scripts/dashboard.sh \
  factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh \
  factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh \
  factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table factory/scripts/verdict-revue.sh scripts/dashboard.sh \
  scripts/statuts.sh scripts/verdict-revue.sh; then
# Dépôts jetables (pr_depot : besoin « En revue », premier commit) ; les issues sont des Fait complètes (revue, FIN-ISSUE OK, commit) pour ne donner aucun autre constat.
f6_fait() { pr_issue "$1" Fait "${2:-docs/reviews/$1.md}" "[$pr_c]" "$(pr_ok "$1")"; } # f6_fait <id> [champ revue]
f6_run() { scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; f6_code=$?; }
f6_nb() { grep -a -c '^AVIS A16 ' "$racine_tmp/st.out"; } # nombre de lignes A16
f6_a16() { grep -a '^AVIS A16 ' "$racine_tmp/st.out"; }
f6_a16_de() { grep -a -c "^AVIS A16 issue $1 : " "$racine_tmp/st.out"; } # f6_a16_de <id>
f6_a16_causes() { # f6_a16_causes <id> : lignes A16 exactes attendues, sur l'entrée standard, pour l'issue <id>
  [ "$(grep -a "^AVIS A16 issue $1 : " "$racine_tmp/st.out")" = "$(cat)" ]
}
F6_PLUS="plus d'une ligne VERDICT:"; F6_PREM="la première ligne n'est pas la ligne VERDICT:"
f6_msg() { printf 'AVIS A16 issue %s : fichier de revue mal formé docs/reviews/%s.md : %s' "$1" "$1" "$2"; } # f6_msg <id> <cause>
f6_stderr_vide() { [ ! -s "$racine_tmp/st.err" ]; }

# CA-09 : fichiers conformes (1, 2, 3 itérations, deux verdicts) et fichiers corrigés à la main du dépôt : aucun A16
pr_depot
for f6_n in 1 2 3; do
  f5_consolide "docs/reviews/005-8$f6_n.md" 'APPROUVÉ' "$f6_n"; f6_fait "005-8$f6_n"
  f5_consolide "docs/reviews/005-7$f6_n.md" 'CHANGEMENTS DEMANDÉS' "$f6_n"; f6_fait "005-7$f6_n"
done
for f6_r in 001-01 003-05 004-01; do lire_depot "$depot" "docs/reviews/$f6_r.md" > "docs/reviews/$f6_r.md"; f6_fait "$f6_r"; done
f6_run
verifier "ca09_fichiers consolidés conformes (1, 2, 3 itérations, APPROUVÉ et CHANGEMENTS DEMANDÉS) et copies de 001-01, 003-05, 004-01 : aucun A16, 9 issues, sortie d'erreur vide" 0 "" test "$(f6_nb)|$(grep -a -c '^STATUTS : ' "$racine_tmp/st.out")|$(ls docs/reviews | wc -l | tr -d ' ')|$(f6_stderr_vide && echo vide)" = "0|1|9|vide"

# CA-10 : deux lignes de verdict (tête + section), puis trois
pr_depot
f5_consolide docs/reviews/005-81.md 'APPROUVÉ' 2 'VERDICT: APPROUVÉ'; f6_fait 005-81
f5_consolide docs/reviews/005-82.md 'APPROUVÉ' 2 'VERDICT: APPROUVÉ
VERDICT: CHANGEMENTS DEMANDÉS'; f6_fait 005-82
f6_run
verifier "ca10_deux lignes de verdict : exactement l'avis A16 « plus d'une ligne VERDICT: » pour l'issue, code 0 (aucune erreur)" 0 "" test "$(f6_a16_de 005-81)|$(grep -a -c -x -F "$(f6_msg 005-81 "$F6_PLUS")" "$racine_tmp/st.out")|$f6_code" = "1|1|0"
verifier "ca10_trois lignes de verdict : un seul A16 pour l'issue, de la même cause" 0 "" test "$(f6_a16_de 005-82)|$(grep -a -c -x -F "$(f6_msg 005-82 "$F6_PLUS")" "$racine_tmp/st.out")|$(f6_nb)" = "1|1|2"

# CA-11 : première ligne autre que la ligne de verdict
pr_depot
printf '# Revue 005-81\n\nVERDICT: APPROUVÉ\n' > docs/reviews/005-81.md; f6_fait 005-81
printf '\nVERDICT: APPROUVÉ\n\n# Revue\n' > docs/reviews/005-82.md; f6_fait 005-82
printf 'VERDICT: APPROUVÉ\n\n# Revue\n' > docs/reviews/005-83.md; f6_fait 005-83
printf 'VERDICT: CHANGEMENTS DEMANDÉS\n' > docs/reviews/005-84.md; f6_fait 005-84
printf 'VERDICT: nimporte quoi\n' > docs/reviews/005-85.md; f6_fait 005-85
f6_run
verifier "ca11_première ligne = titre ou ligne vide et une seule ligne de verdict plus bas : A16 « la première ligne n'est pas la ligne VERDICT: »" 0 "" test "$(f6_a16_de 005-81)|$(grep -a -c -x -F "$(f6_msg 005-81 "$F6_PREM")" "$racine_tmp/st.out")|$(grep -a -c -x -F "$(f6_msg 005-82 "$F6_PREM")" "$racine_tmp/st.out")" = "1|1|1"
verifier "ca11_première ligne seule ligne de verdict, quelle que soit sa valeur (APPROUVÉ, CHANGEMENTS DEMANDÉS, valeur invalide) : aucun A16" 0 "" test "$(f6_a16_de 005-83)|$(f6_a16_de 005-84)|$(f6_a16_de 005-85)" = "0|0|0"

# CA-12 : fichiers d'avant F-01 (sans ligne de verdict), non modifiés. Les revues 002-01 et 003-01 du dépôt portent en fait des lignes de verdict (écart avec le PRD, voir les Notes de
# l'issue) : les copies utilisées ici en sont privées, pour représenter une revue d'avant F-01 sans ligne de verdict.
pr_depot
for f6_r in 002-01 003-01; do lire_depot "$depot" "docs/reviews/$f6_r.md" | grep -a -v -i -E '^[[:blank:]]*verdict[[:blank:]]*:' > "docs/reviews/$f6_r.md"; f6_fait "$f6_r"; done
printf '# Revue\n\nAPPROUVÉ\n' > docs/reviews/005-81.md; f6_fait 005-81
printf '# Revue\n\nCHANGEMENTS DEMANDÉS\n' > docs/reviews/005-82.md; f6_fait 005-82
f6_avant="$(cksum docs/reviews/*.md)"; f6_run
verifier "ca12_revues d'avant F-01 (copies de 002-01 et 003-01 privées de leurs lignes de verdict, et deux fichiers sans ligne de verdict) : aucun A16, fichiers inchangés, 4 issues" 0 "" test "$(f6_nb)|$([ "$f6_avant" = "$(cksum docs/reviews/*.md)" ] && echo inchanges)|$(ls docs/reviews | wc -l | tr -d ' ')" = "0|inchanges|4"

# CA-13 : périmètre (statut local Fait ou En revue), un avis par issue, cause (a) avant (b)
pr_depot
printf 'VERDICT: APPROUVÉ\n\n# R\nVERDICT: APPROUVÉ\n' > docs/reviews/mal.md
git branch feat/x
pr_issue 005-81 Fait docs/reviews/mal.md "[$pr_c]" "$(pr_ok 005-81)"
pr_issue 005-82 "En revue" docs/reviews/mal.md "[$pr_c]" "" "" feat/x
pr_issue 005-83 "En cours" docs/reviews/mal.md "[$pr_c]" "" "" feat/x
pr_issue 005-84 "À faire" docs/reviews/mal.md "[$pr_c]" ""
pr_issue 005-85 Abandonnée docs/reviews/mal.md "[$pr_c]" "- 2026-11-19 : Abandonnée : raison."
f6_run
verifier "ca13_périmètre : un A16 pour l'issue Fait et un pour l'issue En revue qui désignent le même fichier mal formé, aucun pour En cours, À faire, Abandonnée" 0 "" test "$(f6_nb)|$(f6_a16_de 005-81)|$(f6_a16_de 005-82)|$(f6_a16_de 005-83)|$(f6_a16_de 005-84)|$(f6_a16_de 005-85)" = "2|1|1|0|0|0"
pr_depot
printf 'titre\nVERDICT: APPROUVÉ\nVERDICT: APPROUVÉ\n' > docs/reviews/les-deux.md; f6_fait 005-81 docs/reviews/les-deux.md
f6_run
verifier "ca13_fichier à la fois à deux lignes de verdict et à première ligne autre : un seul A16 de cause « plus d'une ligne VERDICT: »" 0 "" test "$(f6_nb)|$(f6_a16_de 005-81)|$(grep -a -c -x -F "AVIS A16 issue 005-81 : fichier de revue mal formé docs/reviews/les-deux.md : $F6_PLUS" "$racine_tmp/st.out")" = "1|1|1"
f6_fait 005-82 docs/reviews/les-deux.md
verifier "ca13_deux issues qui désignent le même fichier mal formé : un A16 par issue" 0 "" test "$(f6_run; f6_nb)|$(f6_a16_de 005-81)|$(f6_a16_de 005-82)" = "2|1|1"

# CA-14 : indépendance d'A03
pr_depot
f5_consolide docs/reviews/005-81.md 'APPROUVÉ' 2 'VERDICT: APPROUVÉ
Fin du fichier'; f6_fait 005-81
f5_consolide docs/reviews/005-82.md 'CHANGEMENTS DEMANDÉS' 2 'APPROUVÉ'; f6_fait 005-82
printf 'VERDICT: APPROUVÉ\n\n# R\n\nAPPROUVÉ\n' > docs/reviews/005-83.md; f6_fait 005-83
f6_run
verifier "ca14_tête APPROUVÉ puis seconde ligne de verdict : A16 et A03 (texte d'A03 inchangé)" 0 "" test "$(f6_a16_de 005-81)|$(grep -a -c -x -F "AVIS A03 issue 005-81 : Fait : la dernière ligne de docs/reviews/005-81.md n'est pas APPROUVÉ" "$racine_tmp/st.out")" = "1|1"
verifier "ca14_fichier conforme CHANGEMENTS DEMANDÉS en tête : A03 seul, sans A16 (dernière ligne autre qu'APPROUVÉ)" 0 "" test "$(f6_a16_de 005-82)|$(grep -a -c "^AVIS A03 issue 005-82 " "$racine_tmp/st.out")" = "0|1"
verifier "ca14_fichier conforme et approuvé : ni A16 ni A03" 0 "" test "$(f6_a16_de 005-83)|$(grep -a -c "^AVIS A03 issue 005-83 " "$racine_tmp/st.out")" = "0|0"

# CA-15 : forme de la ligne, classement, récapitulatif, dashboard
pr_depot
pr_issue 005-70 Fini "" "[$pr_c]" "$(pr_ok 005-70)"
f5_consolide docs/reviews/005-71.md 'APPROUVÉ' 2 'VERDICT: APPROUVÉ
Fin du fichier'; f6_fait 005-71
printf 'titre\nVERDICT: APPROUVÉ\n\nAPPROUVÉ\n' > docs/reviews/005-72.md; f6_fait 005-72
st_cas "ca15_classement : l'erreur d'abord, puis par issue A03 avant A16, récapitulatif qui compte l'avis, code 1 (erreur par ailleurs)" 1 <<TXT
ERREUR E10 issue 005-70 : statut inconnu « Fini » (attendus : $ATTENDUS_I)
AVIS A03 issue 005-71 : Fait : la dernière ligne de docs/reviews/005-71.md n'est pas APPROUVÉ
$(f6_msg 005-71 "$F6_PLUS")
$(f6_msg 005-72 "$F6_PREM")
STATUTS : 1 erreur(s), 3 avis
TXT
scripts/dashboard.sh --sortie "$racine_tmp/f6.html" > /dev/null 2>&1
verifier "ca15_dashboard : la section « Contrôle des statuts » contient le texte exact de l'avis, échappé en HTML (apostrophe en &#39;)" 0 "" grep -a -F -q "AVIS A16 issue 005-71 : fichier de revue mal formé docs/reviews/005-71.md : plus d&#39;une ligne VERDICT:" "$racine_tmp/f6.html"

# CA-16 : lecture seule, coût Git, fichiers refusés (A02, jamais A16)
f6_compte() { pr_shim_git; PATH="$racine_tmp/shim:$PATH" scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; wc -l < "$racine_tmp/git.args" | tr -d ' '; }
pr_depot
for f6_n in 1 2 3 4 5 6; do f5_consolide "docs/reviews/005-8$f6_n.md" 'APPROUVÉ' 2; f6_fait "005-8$f6_n"; done
f6_propre="$(f6_compte)"; f6_nb_propre="$(f6_nb)"
for f6_n in 1 2 3; do printf 'VERDICT: APPROUVÉ\n\nVERDICT: APPROUVÉ\n' > "docs/reviews/005-8$f6_n.md"; done
for f6_n in 4 5; do printf 'titre\nVERDICT: APPROUVÉ\n' > "docs/reviews/005-8$f6_n.md"; done
f6_trace() { find backlog.md docs -type f -exec cksum {} + | LC_ALL=C sort; git status --porcelain; git for-each-ref; git ls-files -s | cksum; }
f6_avant="$(f6_trace)"; f6_mal="$(f6_compte)"; f6_nb_mal="$(f6_nb)"
verifier "ca16_coût : cinq fichiers mal formés = le même nombre d'appels Git que des fichiers conformes ($f6_propre et $f6_mal), $f6_nb_mal A16 contre $f6_nb_propre" 0 "" test "$f6_propre|$f6_nb_propre" = "$f6_mal|0" -a "$f6_nb_mal" = 5
verifier "ca16_lecture seule : revues, backlog.md, issues, index, refs et arbre identiques après le contrôle" 0 "" test "$f6_avant" = "$(f6_trace)"
pr_depot
{ printf 'VERDICT: APPROUVÉ\nVERDICT: APPROUVÉ\n'; head -c 1048577 /dev/zero | tr '\0' 'x'; printf '\n'; } > docs/reviews/005-81.md; f6_fait 005-81
printf 'VERDICT: APPROUVÉ\nVERDICT: APPROUVÉ\n' > "$racine_tmp/f6-cible.md"; ln -s "$racine_tmp/f6-cible.md" docs/reviews/005-82.md; f6_fait 005-82
printf 'VERDICT: APPROUVÉ\nVERDICT: APPROUVÉ\n' > docs/reviews/x.md.bak; f6_fait 005-83 docs/reviews/x.md.bak
mkdir -p docs/reviews/sub; printf 'VERDICT: APPROUVÉ\nVERDICT: APPROUVÉ\n' > docs/reviews/sub/y.md; f6_fait 005-84 docs/reviews/sub/y.md
f6_fait 005-85 ../x.md
f6_run
verifier "ca16_fichier de plus de 1 Mio, lien symbolique, chemin hors de la forme docs/reviews/<nom>.md, à deux lignes de verdict : A02 et jamais A16" 0 "" test "$(f6_nb)|$(grep -a -c '^AVIS A02 issue 005-8[1-5] ' "$racine_tmp/st.out")" = "0|5"

# CS-01 : A16 est émis exactement quand verdict-revue.sh rend INCONNU pour cause de doublon, sur chaque forme de la deuxième ligne
pr_depot
f6_formes=(
  '  verdict : APPROUVÉ|1' 'Verdict: x|1' 'VERDICT:|1' $'\tVERDICT: APPROUVÉ|1' $'VERDICT: APPROUVÉ\r|1' $'```\nVERDICT: APPROUVÉ\n```|1' $'- liste\n    VERDICT: APPROUVÉ|1'
  '> VERDICT: APPROUVÉ|0' '- VERDICT: APPROUVÉ|0' "Verdict de l'itération : APPROUVÉ|0" 'VERDICT APPROUVÉ|0' $'\xc2\xa0VERDICT: APPROUVÉ|0'
)
f6_k=0
for f6_f in "${f6_formes[@]}"; do
  f6_k=$((f6_k + 1)); f6_id="005-$(printf '%02d' "$f6_k")"
  { printf 'VERDICT: APPROUVÉ\n\n# Revue\n'; printf '%s\n' "${f6_f%|*}"; } > "docs/reviews/$f6_id.md"; f6_fait "$f6_id"
done
f6_run
f6_ecarts=""; f6_k=0
for f6_f in "${f6_formes[@]}"; do
  f6_k=$((f6_k + 1)); f6_id="005-$(printf '%02d' "$f6_k")"
  scripts/verdict-revue.sh "docs/reviews/$f6_id.md" > /dev/null 2> "$racine_tmp/v.err"; f6_script=0
  grep -a -q 'en double' "$racine_tmp/v.err" && f6_script=1
  [ "$f6_script" = "${f6_f##*|}" ] && [ "$(f6_a16_de "$f6_id")" = "$f6_script" ] || f6_ecarts="$f6_ecarts $f6_id(script=$f6_script,attendu=${f6_f##*|},a16=$(f6_a16_de "$f6_id"))"
done
verifier "cs01_12 formes de la deuxième ligne de verdict : A16 exactement quand verdict-revue.sh rend INCONNU pour doublon (7 comptées, 5 non comptées), jamais de divergence" 0 "" test -z "$f6_ecarts" -a "$(f6_nb)" = 7

# CS-02 : valeurs hostiles (id, contenu de la revue) : une ligne par constat, rien du contenu dans la sortie, rien d'exécuté
pr_depot
f6_hostile="$(printf 'ERREUR E01 backlog : forgé\n$(touch${IFS}marque)\n`touch marque`\n; rm -rf x\n\033[31mrouge\033[0m\nVERDICT: APPROUVÉ\n')"
{ printf 'VERDICT: APPROUVÉ\n%s\n' "$f6_hostile"; } > docs/reviews/005-81.md
f6_long="$(printf 'y%.0s' $(seq 1 130))"
for f6_h in "a"$'\r'"b" "a"$'\033'"[31mb" "<img src=x onerror=alert(1)>" "$f6_long"; do
  f6_k=$((${f6_k:-0} + 1)); f6_hid="005-9$f6_k$f6_h"
  pr_issue "$f6_hid" Fait "docs/reviews/005-81.md" "[$pr_c]" "$(pr_ok x)"
  mv "docs/issues/$f6_hid-x.md" "docs/issues/005-9$f6_k-x.md"
done
printf -- '---\nid: 005-8\0nul\ntitre: T\nbesoin: F-01\nstatut: Fait\ndepend_de: []\ncriteres: [CA-01]\nbranche:\ncommits: [%s]\nrevue: docs/reviews/005-81.md\n---\n\n## Notes\n- `FIN-ISSUE OK 005-8 abc1234 : 1 test`\n' "$pr_c" > docs/issues/005-80-x.md
f6_run
scripts/dashboard.sh --sortie "$racine_tmp/f6.html" > /dev/null 2>&1
f6_cs02() {
  [ "$(f6_nb)" -ge 4 ] || { echo "moins de 4 A16 : $(f6_nb)"; return 1; }
  [ "$(grep -a -c -v -E '^(ERREUR|AVIS) [AE][0-9]{2} (issue|fichier|besoin|backlog) .* : .|^STATUTS : ' "$racine_tmp/st.out")" -eq 0 ] || { echo "ligne hors forme"; return 1; }
  [ "$(LC_ALL=C grep -a -c "$(printf '[\001-\037\177]')" "$racine_tmp/st.out")" -eq 0 ] || { echo "caractère de contrôle"; return 1; }
  [ "$(grep -a -c -E 'forgé|touch|rm -rf|rouge' "$racine_tmp/st.out" "$racine_tmp/f6.html" | grep -v ':0$' | wc -l | tr -d ' ')" -eq 0 ] || { echo "contenu de la revue recopié"; return 1; }
  [ "$(grep -a -c '^ERREUR E01 ' "$racine_tmp/st.out")" -eq 0 ] || { echo "E01 contrefait"; return 1; }
  ro_sans_marque || { echo "marque"; return 1; }
  grep -a -q "y\{100,\}…" "$racine_tmp/st.out" && ! grep -a -q "y\{121,\}" "$racine_tmp/st.out" || { echo "valeur longue non tronquée"; return 1; }
  [ "$(grep -a -c '<img' "$racine_tmp/f6.html")" -eq 0 ] && grep -a -q '&lt;img' "$racine_tmp/f6.html" || { echo "balise non échappée"; return 1; }
}
verifier "cs02_valeurs_hostiles : id avec CR, ESC, NUL, balise HTML ou 130 caractères et revue pleine de \$(…), backticks, « ; rm », faux E01 et ESC : une ligne par constat, aucun contrôle, contenu absent, rien exécuté, valeur tronquée, page échappée" 0 "" f6_cs02

# CS-03 : volumes : 1 Mio exactement (100 000 lignes de verdict), 1 Mio + 1 octet, une ligne de plusieurs Mio
pr_depot
f6_gros() { # f6_gros <fichier> <taille> <lignes de verdict>
  { awk -v n="$3" 'BEGIN { for (i = 0; i < n; i++) print "VERDICT:" }'; head -c $(($2 - $3 * 9)) /dev/zero | tr '\0' 'x'; } > "$1"
}
f6_gros docs/reviews/005-81.md 1048576 100000; f6_fait 005-81
{ head -c 1048577 /dev/zero | tr '\0' 'x'; } > docs/reviews/005-82.md; f6_fait 005-82
{ head -c 4194304 /dev/zero | tr '\0' 'x'; } > docs/reviews/005-83.md; f6_fait 005-83
chrono borne_groupe 180 scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; f6_code=$chrono_code; f6_duree=$chrono_ms
echo "  mesure C-05 : fichiers de revue de 1 Mio (100 000 lignes de verdict), 1 Mio + 1 octet et 4 Mio : statuts.sh $f6_duree ms (borne 10 s)"
verifier "cs03_volumes (ca10_c05) : 10 s au plus ($f6_duree ms)" 0 "" cout_sous "$f6_duree" "$f6_code" 0 10000
verifier "cs03_volumes : 1 Mio exactement = A16 « plus d'une ligne VERDICT: », 1 Mio + 1 octet et ligne de 4 Mio = A02, rien sur la sortie d'erreur" 0 "" test "$(wc -c < docs/reviews/005-81.md | tr -d ' ')|$(f6_a16_de 005-81)|$(f6_nb)|$(grep -a -c '^AVIS A02 issue 005-8[23] ' "$racine_tmp/st.out")|$(f6_stderr_vide && echo vide)" = "1048576|1|1|2|vide"

# CS-04 : fins de ligne, espaces de bord, BOM, NUL, fichier vide
pr_depot
printf 'VERDICT: APPROUVÉ\r\n\r\n# Revue\r\nVERDICT: APPROUVÉ\r\n' > docs/reviews/005-81.md; f6_fait 005-81
printf '  \t VERDICT: APPROUVÉ\n\n# Revue\n \tVerdict : x\n' > docs/reviews/005-82.md; f6_fait 005-82
printf '\xef\xbb\xbfVERDICT: APPROUVÉ\n\n# Revue\n' > docs/reviews/005-83.md; f6_fait 005-83
printf 'VERDICT: APPR\0OUVÉ\n\n# Revue\n' > docs/reviews/005-84.md; f6_fait 005-84
: > docs/reviews/005-85.md; f6_fait 005-85
printf '\xef\xbb\xbfVERDICT: APPROUVÉ\nVERDICT: APPROUVÉ\n' > docs/reviews/005-86.md; f6_fait 005-86
printf '  VERDICT: APPROUVÉ\n\n# Revue\n' > docs/reviews/005-87.md; f6_fait 005-87
f6_run
verifier "cs04_octets : CRLF et espaces ou tabulations de bord lus comme lignes de verdict (A16 pour les deux fichiers à deux lignes)" 0 "" test "$(f6_a16_de 005-81)|$(f6_a16_de 005-82)|$(f6_a16_de 005-87)" = "1|1|0"
verifier "cs04_octets : BOM seul (ligne masquée), octet NUL, fichier vide : aucun A16 ; A03 comme avant ; BOM puis seconde ligne de verdict = A16 (première ligne autre) ; rien sur la sortie d'erreur" 0 "" test "$(f6_a16_de 005-83)|$(f6_a16_de 005-84)|$(f6_a16_de 005-85)|$(f6_a16_de 005-86)|$(grep -a -c '^AVIS A03 issue 005-8[345] ' "$racine_tmp/st.out")|$(f6_stderr_vide && echo vide)" = "0|0|0|1|3|vide"

# CS-05 : champs revue hostiles et lien symbolique : A02, aucune lecture hors dépôt
pr_depot
printf 'SECRET-HORS-DEPOT\nVERDICT: APPROUVÉ\nVERDICT: APPROUVÉ\n' > "$racine_tmp/f6-secret.md"
ln -s "$racine_tmp/f6-secret.md" docs/reviews/005-84.md
f6_fait 005-81 'docs/reviews/../../etc/hostname'; f6_fait 005-82 '/etc/hostname'; f6_fait 005-83 'docs/reviews/x/../y.md'; f6_fait 005-84
f6_run
verifier "cs05_chemins : ../.. , chemin absolu, x/../y.md et lien symbolique vers un fichier hors dépôt : A02 pour chacun, aucun A16, le contenu visé n'apparaît nulle part" 0 "" test "$(grep -a -c '^AVIS A02 issue 005-8[1-4] ' "$racine_tmp/st.out")|$(f6_nb)|$(grep -a -c -e SECRET-HORS-DEPOT "$racine_tmp/st.out" "$racine_tmp/st.err" | grep -v ':0$' | wc -l | tr -d ' ')" = "4|0|0"

# Issue En revue : le décompte se fait par grep (verdict_forme), pas par le passage awk de l'issue Fait ; chaque cause, CRLF, NUL, BOM et la borne de 1 Mio y sont vérifiés
pr_depot
git branch feat/x
f6_revue() { pr_issue "$1" "En revue" "docs/reviews/$1.md" "[$pr_c]" "" "" feat/x; } # f6_revue <id> : issue En revue (branche existante) qui désigne docs/reviews/<id>.md
printf 'VERDICT: APPROUVÉ\n\n# R\nVERDICT: APPROUVÉ\n' > docs/reviews/005-81.md; f6_revue 005-81
printf '# Revue\n\nVERDICT: APPROUVÉ\n' > docs/reviews/005-82.md; f6_revue 005-82
printf 'VERDICT: APPROUVÉ\n\n# Revue\n' > docs/reviews/005-83.md; f6_revue 005-83
printf 'VERDICT: APPROUVÉ\r\n\r\nVERDICT: APPROUVÉ\r\n' > docs/reviews/005-84.md; f6_revue 005-84
printf 'VERDICT: APPR\0OUVÉ\n\n# Revue\n' > docs/reviews/005-85.md; f6_revue 005-85
printf '\xef\xbb\xbfVERDICT: APPROUVÉ\nVERDICT: APPROUVÉ\n' > docs/reviews/005-86.md; f6_revue 005-86
: > docs/reviews/005-87.md; f6_revue 005-87
printf 'sans verdict\n' > docs/reviews/005-88.md; f6_revue 005-88
{ printf 'VERDICT: APPROUVÉ\nVERDICT: APPROUVÉ\n'; head -c 1048577 /dev/zero | tr '\0' 'x'; printf '\n'; } > docs/reviews/005-89.md; f6_revue 005-89
f6_run
verifier "ca13_En revue, cause « plus d'une ligne VERDICT: » (lecture par grep) : message exact pour deux lignes et pour CRLF" 0 "" test "$(grep -a -c -x -F "$(f6_msg 005-81 "$F6_PLUS")" "$racine_tmp/st.out")|$(grep -a -c -x -F "$(f6_msg 005-84 "$F6_PLUS")" "$racine_tmp/st.out")" = "1|1"
verifier "ca11_En revue, cause « la première ligne n'est pas la ligne VERDICT: » (lecture par grep) : message exact, y compris BOM (ligne masquée) puis une ligne de verdict" 0 "" test "$(grep -a -c -x -F "$(f6_msg 005-82 "$F6_PREM")" "$racine_tmp/st.out")|$(grep -a -c -x -F "$(f6_msg 005-86 "$F6_PREM")" "$racine_tmp/st.out")" = "1|1"
verifier "cs04_En revue : conforme, NUL, vide, sans ligne de verdict : aucun A16 ; fichier de plus de 1 Mio : A07 et jamais A16 ; au total 4 A16, rien sur la sortie d'erreur" 0 "" test "$(f6_a16_de 005-83)|$(f6_a16_de 005-85)|$(f6_a16_de 005-87)|$(f6_a16_de 005-88)|$(f6_a16_de 005-89)|$(grep -a -c '^AVIS A07 issue 005-89 ' "$racine_tmp/st.out")|$(f6_nb)|$(f6_stderr_vide && echo vide)" = "0|0|0|0|0|1|4|vide"
fi


if section "statuts.sh : avis A17, issue démarrée sans champ branche renseigné (PRD 007, issue 007-02)" factory/scripts/config-factory.sh \
  'factory/scripts/tests/golden/*' docs/issues/ docs/issues/004-91-x.md docs/issues/007-76-x.md docs/issues/007-77-x.md docs/issues/007-78-x.md \
  docs/issues/007-84-x.md docs/issues/007-85-x.md docs/issues/008-01-gros.md docs/issues/009-01-lien.md docs/reviews/revue.md \
  factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/lib-besoins.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table \
  factory/scripts/tests/reprise-branches.sh scripts/dashboard.sh scripts/etat-issues.sh scripts/statuts.sh; then
a17_depot() { garde_ecriture a17_depot || return $?; pr_depot; pr_besoin "En cours"; printf 'APPROUVÉ\n' > docs/reviews/revue.md; } # dépôt jetable, besoin F-01 En cours
a17_run() { scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; a17_code=$?; }
a17_nb() { grep -a -c "^AVIS A17 issue $1 : " "$racine_tmp/st.out"; } # a17_nb <id> : nombre de lignes A17 de l'issue
a17_exact() { grep -a -c -x -F "AVIS A17 issue $1 : $2 sans champ branche renseigné" "$racine_tmp/st.out"; } # a17_exact <id> <statut> : la ligne exacte du catalogue
a17_total() { grep -a -c '^AVIS A17 ' "$racine_tmp/st.out"; }

# ca06 : issue En cours ou En revue au champ vide = A17, code 0
a17_depot
a17_issue 007-71 "En cours" "branche:"; git branch feat/007-71-x
a17_issue 007-72 "En revue" "branche:"; git branch feat/007-72-x
a17_run
verifier "ca06_a17 : En cours et En revue au champ vide (branche déduite) : la ligne exacte « AVIS A17 issue <id> : <statut> sans champ branche renseigné », code 0, aucun A08" 0 "" test "$(a17_exact 007-71 'En cours')|$(a17_exact 007-72 'En revue')|$(a17_total)|$a17_code|$(grep -a -c '^AVIS A08 ' "$racine_tmp/st.out")" = "1|1|2|0|0"

# ca07 : statut effectif lu sur la branche retenue
a17_depot
a17_issue 007-73 "À faire" "branche:"; sur_branche feat/007-73-x 007-73 "En cours" ""
a17_run
verifier "ca07_a17 : fichier local À faire, fichier En cours sur la branche déduite, champ local vide : A17 avec le statut effectif « En cours »" 0 "" test "$(a17_exact 007-73 'En cours')|$(a17_total)" = "1|1"

# ca08 : formes du champ vide, champs renseignés, corps qui porte « branche: »
a17_depot
git branch feat/x
a17_issue 007-81 "En cours" ""
a17_issue 007-82 "En cours" "branche:"
a17_issue 007-83 "En cours" "branche:    "
a17_issue 007-84 "En cours" $'branche:\t'
a17_issue 007-85 "En cours" 'branche: ""'
a17_issue 007-86 "En cours" "branche: ''"
a17_issue 007-87 "En cours" $'branche:\r'
a17_issue 007-88 "En cours" "branche:" "- branche: feat/x"
a17_issue 007-91 "En cours" "branche: feat/x"
a17_issue 007-92 "En cours" "branche: feat/absente"
a17_issue 007-93 "En cours" "branche: null"
a17_issue 007-94 "En cours" "branche: []"
a17_issue 007-95 "En cours" "branche: x y"
a17_run
verifier "ca08_a17 : champ absent, vide, espaces, tabulation, guillemets doubles ou simples vides, retour chariot, ou corps qui porte « branche: feat/x » = un A17 chacune" 0 "" test "$(for a17_i in 81 82 83 84 85 86 87 88; do a17_nb "007-$a17_i"; done | paste -sd+ -)" = "1+1+1+1+1+1+1+1"
verifier "ca08_a17 : champ renseigné (feat/x, branche absente, null, [], « x y ») = aucun A17 ; au total 8 A17" 0 "" test "$(for a17_i in 91 92 93 94 95; do a17_nb "007-$a17_i"; done | paste -sd+ -)|$(a17_total)" = "0+0+0+0+0|8"

# ca09 : issues non démarrées
a17_depot
a17_issue 007-71 "À faire" "branche:"; a17_issue 007-72 "Abandonnée" "branche:" "- 2026-11-24 : Abandonnée : raison."
a17_run
verifier "ca09_a17 : À faire et Abandonnée au champ vide = aucun A17" 0 "" test "$(a17_total)" = 0

# ca10 : seuil lu dans la table des statuts
a17_depot; st_table_inserer issue "En revue" Relue
a17_issue 007-71 "Relue" "branche:"
a17_run
verifier "ca10_a17 : statut ajouté à la table entre En cours et Fait, champ vide : A17 avec ce statut, aucun script modifié" 0 "" test "$(a17_exact 007-71 Relue)|$(a17_total)" = "1|1"
a17_depot; st_table_inserer issue "À faire" Brouillon
a17_issue 007-71 "Brouillon" "branche:"
a17_run
verifier "ca10_a17 : statut ajouté avant En cours = aucun A17" 0 "" test "$(a17_total)" = 0
a17_depot; st_table_inserer issue "Fait" Archivée
a17_issue 007-71 "Archivée" "branche:"
a17_run
verifier "ca10_a17 : statut ajouté après Fait = aucun A17" 0 "" test "$(a17_total)" = 0
a17_garde() { rm -rf "$racine_tmp/ca10-copie-a17"; r6_copie "$racine_tmp/ca10-copie-a17"; r6_garde_scripts "$racine_tmp/ca10-copie-a17"; }
verifier "ca10_a17 : le garde-fou de statuts (CA-38 du PRD 004) ne trouve aucun nom de statut littéral ajouté dans les scripts (version commitée)" 0 "" r6_vide a17_garde

# ca11 : indépendance d'A08
a17_depot
a17_issue 007-71 "En cours" "branche:"
a17_issue 007-72 "En cours" "branche:"; git branch feat/007-72-x
a17_issue 007-73 "En cours" "branche: feat/absente"
a17_run
verifier "ca11_a17 : champ vide sans branche = A08 et A17 ; champ vide et branche déduite = A17 seul ; champ rempli désignant une branche absente = A08 seul" 0 "" test "$(grep -a -c '^AVIS A08 issue 007-71 : En cours sans branche retenue$' "$racine_tmp/st.out")|$(a17_nb 007-71)|$(grep -a -c '^AVIS A08 issue 007-72 ' "$racine_tmp/st.out")|$(a17_nb 007-72)|$(grep -a -c '^AVIS A08 issue 007-73 : En cours sans branche retenue$' "$racine_tmp/st.out")|$(a17_nb 007-73)" = "1|1|0|1|1|0"

# ca12 : classement, récapitulatif, dashboard
a17_depot
a17_issue 007-70 "Bof" "branche:"
a17_issue 007-71 "En cours" "branche:"
a17_issue "007-7&2" "En cours" "branche:"
a17_run
verifier "ca12_a17 : erreurs d'abord, puis pour une même issue A08 avant A17 ; récapitulatif « 1 erreur(s), 4 avis » ; code 1 (l'erreur, non l'avis)" 0 "" test "$(grep -a -e '^ERREUR' -e '^AVIS A08 issue 007-71 ' -e '^AVIS A17 issue 007-71 ' "$racine_tmp/st.out" | cut -c1-24 | paste -sd'|' -)|$(tail -1 "$racine_tmp/st.out")|$a17_code" = "ERREUR E10 issue 007-70 |AVIS A08 issue 007-71 : |AVIS A17 issue 007-71 : |STATUTS : 1 erreur(s), 4 avis|1"
scripts/dashboard.sh --sortie "$racine_tmp/a17.html" > /dev/null 2>&1
verifier "ca12_a17 : la section « Contrôle des statuts » du dashboard contient le texte exact de l'avis, échappé en HTML (007-7&amp;2)" 0 "" grep -a -F -q 'AVIS A17 issue 007-7&amp;2 : En cours sans champ branche renseigné' "$racine_tmp/a17.html"

# ca14 : coût Git inchangé, lecture seule
a17_compte() { # a17_compte <n> <champ> : n issues En cours à ce champ ; écrit le nombre d'appels Git de statuts.sh
  a17_depot; local k; for k in $(seq 1 "$1"); do a17_issue "$(printf '007-%02d' "$k")" "En cours" "branche:$2"; done
  pr_shim_git; PATH="$racine_tmp/shim:$PATH" scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"
  wc -l < "$racine_tmp/git.args" | tr -d ' '
}
# Référence mesurée AVANT l'avis (statuts.sh sans A17, issues En cours au champ vide, aucune branche) : 1 appel Git, quel que soit le nombre d'issues.
# La comparaison avec des champs remplis n'est pas à iso-situation (une branche déclarée se résout par issue : coût existant, étranger à A17).
a17_c3="$(a17_compte 3 "")"; a17_c12="$(a17_compte 12 "")"; a17_c50="$(a17_compte 50 "")"; a17_nb50="$(a17_total)"
verifier "ca14_a17 : nombre d'appels Git des champs vides inchangé par l'avis (1 avant l'avis ; $a17_c3, $a17_c12 et $a17_c50 pour 3, 12 et 50 issues) ; 50 A17 pour 50 champs vides" 0 "" test "$a17_c3|$a17_c12|$a17_c50|$a17_nb50" = "1|1|1|50"
a17_depot; a17_issue 007-71 "En cours" "branche:"; a17_issue 007-72 "En revue" ""; gd_ add -A; gd_ commit -qm fixtures
a17_instantane() { find . -path ./.git -prune -o -type f -exec cksum {} + | LC_ALL=C sort; }
a17_avant="$(a17_instantane)"; a17_run; a17_apres="$(a17_instantane)"
verifier "ca14_a17 : aucun fichier créé ni modifié (backlog, issues, revues : sommes identiques avant et après), arbre Git propre" 0 "" test "$a17_avant|$(git status --porcelain | wc -l | tr -d ' ')" = "$a17_apres|0"

# cs01 : valeurs hostiles du champ et de l'identifiant
a17_depot
a17_hostile() { # a17_hostile <id> <valeur du champ branche> : issue En cours
  a17_issue "$1" "En cours" "branche: $2"
}
a17_hostile 007-71 '$(touch${IFS}marque)'; a17_hostile 007-72 '`touch marque`'; a17_hostile 007-73 ';touch${IFS}marque'; a17_hostile 007-74 '--help'; a17_hostile 007-75 '*'
a17_hostile 007-76 '[a-z]'; a17_hostile 007-77 'ERREUR E01 backlog : x'; a17_hostile 007-78 $'\033[31m'; a17_hostile 007-79 '<img src=y onerror=alert(2)>'
a17_issue "007-81$(printf '\rERREUR E13 forgé')" "En cours" "branche:"; a17_issue "007-82$(printf '\033[31m')" "En cours" "branche:"
a17_issue '007-83<img src=x onerror=alert(1)>' "En cours" "branche:"; a17_issue 007-84 "En cours" "branche:"; sed "s/^id: 007-84\$/id: 007-84$(printf 'a%.0s' $(seq 1 300))/" docs/issues/007-84-x.md > "$racine_tmp/id-long.md" && cp "$racine_tmp/id-long.md" docs/issues/007-84-x.md
printf -- '---\nid: 007-85\ntitre: T\nbesoin: F-01\nstatut: En cours\nbranche: %s\n---\n' "$(head -c 1048576 /dev/zero | tr '\0' 'b')" > docs/issues/007-85-x.md
a17_run; scripts/dashboard.sh --sortie "$racine_tmp/a17.html" > /dev/null 2>&1
verifier "cs01_a17 : le fichier « marque » n'existe pas ; aucune valeur de champ n'apparaît dans la sortie ; un champ de 1 Mio donne E14 sans A17" 0 "" test "$([ -e marque ] && echo existe)|$(grep -a -c -e 'touch' -e 'src=y' -e 'alert(2)' -e '--help' -e 'ERREUR E01 backlog : x' "$racine_tmp/st.out")|$(grep -a -c '^ERREUR E14 fichier docs/issues/007-85-x.md' "$racine_tmp/st.out")|$(a17_nb 007-85)" = "|0|1|0"
verifier "cs01_a17 : valeurs d'identifiant hostiles : chaque ligne de la sortie commence par ERREUR, AVIS ou STATUTS, sans caractère de contrôle, aucune ligne forgée (E13), 4 A17 pour les 4 issues à champ vide" 0 "" test "$(grep -a -c -v -e '^ERREUR ' -e '^AVIS ' -e '^STATUTS : ' "$racine_tmp/st.out")|$(LC_ALL=C grep -a -c '[[:cntrl:]]' "$racine_tmp/st.out")|$(grep -a -c '^ERREUR E13' "$racine_tmp/st.out")|$(a17_total)" = "0|0|0|4"
verifier "cs01_a17 : l'identifiant de plus de 120 caractères est tronqué avec « … » et la page n'a aucune balise issue d'une valeur" 0 "" test "$(grep -a -c -E '^AVIS A17 issue 007-84a*… : ' "$racine_tmp/st.out")|$(grep -a -c '<img src=x' "$racine_tmp/a17.html")" = "1|0"

# cs02 : en-tête seul, concordance avec etat-issues.sh
a17_depot
a17_issue 007-71 "En cours" "" "branche: feat/x"
a17_issue 007-72 "En cours" $'branche:\nbranche: feat/x'
a17_issue 007-73 "En cours" $'branche: feat/x\nbranche:'
a17_issue 007-74 "En cours" "  branche: feat/x"
a17_issue 007-75 "En cours" "branche: feat/x"
printf '\xef\xbb\xbf---\nid: 007-76\nstatut: En cours\nbranche:\n---\n' > docs/issues/007-76-x.md
printf -- '---\nid: 007-77\nstatut: En cours\nbranche:\n---\n\000\000\n' > docs/issues/007-77-x.md
printf -- '---\r\nid: 007-78\r\nstatut: En cours\r\nbranche:\r\n---\r\n' > docs/issues/007-78-x.md
for a17_i in 71 72 73 74 75 76 77 78; do git branch "feat/007-$a17_i-x"; done
a17_run
verifier "cs02_a17 : corps seul, deux lignes branche: (vide puis remplie : A17 ; remplie puis vide : aucun), champ indenté (absent : A17), champ rempli : A17 pour le corps seul" 0 "" test "$(for a17_i in 71 72 73 74 75; do a17_nb "007-$a17_i"; done | paste -sd+ -)" = "1+1+0+1+0"
verifier "cs02_a17 : BOM, octets NUL ou CRLF dans l'en-tête : aucune erreur de shell, aucun A17 pour le fichier illisible, aucun message d'erreur sur la sortie d'erreur" 0 "" test "$(a17_nb 007-76)|$(wc -c < "$racine_tmp/st.err" | tr -d ' ')" = "0|0"
a17_etat="$(scripts/etat-issues.sh 2>&1)"
a17_deduites="$(printf '%s\n' "$a17_etat" | grep -a -F '(déduite)' | grep -a -o -E '^\| 007-7[0-9]' | cut -c3- | paste -sd, -)"
a17_avis="$(grep -a -o -E '^AVIS A17 issue 007-7[0-9]' "$racine_tmp/st.out" | cut -c16- | paste -sd, -)"
verifier "cs02_a17 : les lectures concordent : etat-issues.sh marque « (déduite) » exactement les issues qui reçoivent A17 (007-71, 007-72, 007-74, 007-77 dont le corps porte des octets NUL)" 0 "" test "$a17_deduites|$a17_avis" = "007-71,007-72,007-74,007-77|007-71,007-72,007-74,007-77"

# cs03 : volume et fichiers refusés
a17_depot
a17_k=0; while [ "$a17_k" -lt 2000 ]; do a17_k=$((a17_k + 1)); printf -- '---\nid: 007-%04d\nstatut: En cours\nbranche:\n---\n' "$a17_k" > "docs/issues/007-$(printf '%04d' "$a17_k")-x.md"; done
head -c 1100000 /dev/zero | tr '\0' 'x' > docs/issues/008-01-gros.md
printf -- '---\nid: 009-01\nstatut: En cours\nbranche:\n---\nSECRETLIEN\n' > "$racine_tmp/cible-a17.md"; ln -s "$racine_tmp/cible-a17.md" docs/issues/009-01-lien.md
chrono borne_groupe 180 scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; a17_code=$chrono_code; a17_duree=$chrono_ms
echo "  mesure C-08 : 2 000 issues En cours au champ vide : statuts.sh $a17_duree ms (borne 40 s)"
verifier "cs03_a17 (ca10_c08) : 40 s au plus pour 2 000 issues ($a17_duree ms ; code 1 : les deux E14)" 0 "" cout_sous "$a17_duree" "$a17_code" 1 40000
verifier "cs03_a17 : 2000 issues En cours au champ vide : 2000 A17, le fichier de plus de 1 Mio et le lien symbolique donnent E14 sans A17, contenu du lien absent" 0 "" test "$(a17_total)|$(grep -a -c '^ERREUR E14 ' "$racine_tmp/st.out")|$(grep -a -c SECRETLIEN "$racine_tmp/st.out")" = "2000|2|0"

# ca13 : sorties de référence inchangées hors lignes A17 ; champ renseigné = sorties d'avant l'avis (littéraux de l'état d'avant, reproduits des cas ca16, ca31 et ca38)
a13_egal() { scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; [ "$(cat "$racine_tmp/st.out")" = "$1" ] && [ ! -s "$racine_tmp/st.err" ]; } # a13_egal <sortie attendue> : sortie exacte de statuts.sh
pr_depot; pr_besoin "En cours"; printf 'APPROUVÉ\n' > docs/reviews/revue.md
pr_enc 004-71 "En cours" feat/absente; pr_enc 004-72 "En revue" feat/absente; pr_enc 004-74 "En cours" feat/absente; pr_enc 004-76 "En cours" feat/absente
verifier "ca13_a17 : dépôt de ca16_branche, champ renseigné : aucun A17, sortie identique à celle d'avant l'avis (A08 seuls)" 0 "" a13_egal "AVIS A08 issue 004-71 : En cours sans branche retenue
AVIS A08 issue 004-72 : En revue sans branche retenue
AVIS A08 issue 004-74 : En cours sans branche retenue
AVIS A08 issue 004-76 : En cours sans branche retenue
STATUTS : 0 erreur(s), 4 avis"
st_depot; printf '| F-01 | B | P1 | À faire | | |\n' | st_backlog; st_issue 004-91 " Relue"; st_table_inserer issue "En revue" Relue
printf -- '---\nid: 004-91\ntitre: T\nbesoin: F-01\nstatut: Relue\nbranche: feat/absente\ndepend_de: []\n---\n' > docs/issues/004-91-x.md
verifier "ca13_a17 : dépôt de ca38_statuts, champ renseigné : aucun A17, sortie identique à celle d'avant l'avis" 0 "" a13_egal "ERREUR E07 besoin F-01 : statut À faire en retard : l'issue 004-91 est démarrée
AVIS A08 issue 004-91 : Relue sans branche retenue
STATUTS : 1 erreur(s), 1 avis"
pr_depot; pr_besoin "En revue"; printf 'APPROUVÉ\n' > docs/reviews/revue.md
pr_enc 004-73 "En revue" feat/absente
scripts/dashboard.sh --sortie "$racine_tmp/a13.html" > /dev/null 2>&1
verifier "ca13_a17 : dépôt de ca31_dashboard, champ renseigné : la section « Contrôle des statuts » du dashboard porte l'avis A08 et aucun A17" 0 "" test "$(grep -a -c 'AVIS A08 issue 004-73 : En revue sans branche retenue' "$racine_tmp/a13.html")|$(grep -a -c 'A17' "$racine_tmp/a13.html")" = "1|0"
a13_golden() { # a13_golden : le golden ca41 n'a changé, depuis sa version d'avant l'avis (commit a0d1ead), que par des lignes A17 ajoutées et des récapitulatifs
  local ancien="a0d1ead:factory/scripts/tests/golden/ca41-sorties.txt"
  depot_git "$depot" && git -C "$depot" cat-file -e "$ancien" 2>/dev/null || { echo "historique indisponible : non vérifiable hors dépôt Git"; return 0; }
  git -C "$depot" show "$ancien" > "$racine_tmp/a13.ancien"
  { diff "$racine_tmp/a13.ancien" "$ici/golden/ca41-sorties.txt" || true; } | awk '
    /^< / { if ($0 !~ /^< STATUTS : /) mauvais++; next }
    /^> / { if ($0 ~ /^> AVIS A17 issue /) a17++; else if ($0 !~ /^> STATUTS : /) mauvais++; next }
    END { exit (mauvais > 0 || a17 == 0) }'
}
verifier "ca13_a17 : la référence ca41-sorties.txt ne diffère de celle d'avant l'avis que par des lignes A17 et des récapitulatifs" 0 "" a13_golden
fi

if section "statuts.sh : colonne « Dépend de » et erreur E15 (PRD 011, issue 011-01)" \
  backlog.md factory/scripts/lib-besoins.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table \
  scripts/statuts.sh; then
dp_ligne() { # dp_ligne <id> <cellule « Dépend de »> [statut] : une ligne du tableau à sept colonnes
  printf '| %s | B | P1 | %s | | %s | |\n' "$1" "${3:-À faire}" "$2"
}
dp_inconnu() { printf 'ERREUR E15 besoin %s : dépend de « %s », besoin inconnu du backlog\n' "$1" "$2"; } # une ligne attendue de dépendance inconnue

# ca01 : la colonne est lue par son nom, à toute position ; absente, rien n'est lu
st_depot
{ dp_ligne F-01 ''; dp_ligne F-02 '-'; dp_ligne F-03 'F-01'; dp_ligne F-04 'F-99'; } | dp_backlog
{ dp_inconnu F-04 F-99; echo "STATUTS : 1 erreur(s), 0 avis"; } | dp_attendu
verifier "ca01_colonne_en_sixieme_position : cellules vide et « - » sans constat, F-01 valide, F-99 inconnu = E15, code 1" 0 "" dp_cas 1
printf '%s\n' '| F-01 | B | | P1 | À faire | | |' '| F-02 | B | - | P1 | À faire | | |' '| F-03 | B | F-01 | P1 | À faire | | |' '| F-04 | B | F-99 | P1 | À faire | | |' \
  | dp_backlog '| ID | Besoin | Dépend de | Priorité | Statut | PRD | Décisions |'
verifier "ca01_colonne_en_troisieme_position : même résultat qu'en sixième position" 0 "" dp_cas 1
printf '%s\n' '| F-01 | B | P1 | À faire | | F-99 |' '| F-02 | B | P1 | À faire | | F-01, F-98 |' | dp_backlog '| ID | Besoin | Priorité | Statut | PRD | Décisions |'
echo "STATUTS : 0 erreur(s), 0 avis" | dp_attendu
verifier "ca01_colonne_absente : aucune dépendance lue (F-99 en Décisions ignoré), sortie identique à celle d'avant, code 0" 0 "" dp_cas 0
printf '%s\n' '| F-01 | B | P1 | À faire | | | F-99 |' | dp_backlog '| ID | Besoin | Priorité | Statut | PRD | Dépend de | Dépend de |'
echo "STATUTS : 0 erreur(s), 0 avis" | dp_attendu
verifier "ca01_nom_repete : la première colonne « Dépend de » est lue (vide), pas la seconde" 0 "" dp_cas 0

# ca02 : forme de la cellule, comparaison exacte
st_depot
{ dp_ligne F-01 '-'; dp_ligne F-02 'F-01, F-08'; dp_ligne F-03 'F-01,,F-08'; dp_ligne F-04 'F-01,'; dp_ligne F-05 'F-01, F-01'; dp_ligne F-06 'F-99, F-99'
  dp_ligne F-07 'F-98, F-97, F-98'; dp_ligne F-10 '-'; dp_ligne F-11 'F-1'; dp_ligne F-12 'f-01'; } | dp_backlog
{ dp_inconnu F-02 F-08; dp_inconnu F-03 F-08; dp_inconnu F-06 F-99; dp_inconnu F-07 F-98; dp_inconnu F-07 F-97; dp_inconnu F-11 F-1; dp_inconnu F-12 f-01
  echo "STATUTS : 7 erreur(s), 0 avis"; } | dp_attendu
verifier "ca02_forme_de_la_cellule : espaces de bord, éléments vides et répétés ignorés (un seul E15 par identifiant, ordre de la cellule), F-1 n'est pas F-10, f-01 n'est pas F-01" 0 "" dp_cas 1

# ca03 : dépendance inconnue ; un message par identifiant, jamais interprété
st_depot
{ dp_ligne F-01 '-'; dp_ligne F-02 'F-99'; dp_ligne F-03 'F-01 F-08'; dp_ligne F-04 'F-01;F-08'; dp_ligne F-05 '-, F-01'; dp_ligne F-06 '$(touch marque)'; dp_ligne F-07 '*'
  dp_ligne F-08 'F-97, F-01, F-96'; } | dp_backlog
{ dp_inconnu F-02 F-99; dp_inconnu F-03 'F-01 F-08'; dp_inconnu F-04 'F-01;F-08'; dp_inconnu F-05 '-'; dp_inconnu F-06 '$(touch marque)'; dp_inconnu F-07 '*'
  dp_inconnu F-08 F-97; dp_inconnu F-08 F-96; echo "STATUTS : 8 erreur(s), 0 avis"; } | dp_attendu
verifier "ca03_dependance_inconnue : un E15 par identifiant inconnu dans l'ordre de la cellule, le voisin valide F-01 n'est pas signalé, code 1" 0 "" dp_cas 1
verifier "ca03_dependance_inconnue : la valeur « \$(touch marque) » n'a rien créé" 0 "" test ! -e marque

# ca05 : une ligne douteuse (E03, E04, E05) n'est pas jugée ; elle existe pourtant comme cible
st_depot
{ dp_ligne F-01 '-'; dp_ligne F-02 'F-03, F-04, F-05'; printf '| F-03 | B | P1 | À faire | | F-99 |\n'; dp_ligne F-04 'F-99'; dp_ligne F-04 'F-99'; dp_ligne F-05 'F-99' Zut
  dp_ligne F-07 'F-08'; dp_ligne F-08 'F-07' Zut; } | dp_backlog
cat > "$racine_tmp/dp.attendu" <<TXT
ERREUR E03 besoin F-03 : ligne illisible (nombre de colonnes différent de l'en-tête)
ERREUR E04 besoin F-04 : identifiant en double dans le backlog
ERREUR E05 besoin F-05 : statut inconnu « Zut » (attendus : $ATTENDUS_B)
ERREUR E05 besoin F-08 : statut inconnu « Zut » (attendus : $ATTENDUS_B)
STATUTS : 4 erreur(s), 0 avis
TXT
verifier "ca05_sources : lignes en E03, E04 et E05 à cellule F-99 ou en cycle : seul leur code propre est émis, aucun E15" 0 "" dp_cas 1
verifier "ca03_cible_existante : une dépendance vers une ligne en E03, E04 ou E05 n'est pas inconnue (aucun E15)" 0 "" test -z "$(grep E15 "$racine_tmp/dp.out")"

# ca04 : cycles
st_depot
{ dp_ligne F-01 'F-02'; dp_ligne F-02 'F-03'; dp_ligne F-03 'F-01'; dp_ligne F-04 'F-04'; dp_ligne F-05 'F-06'; dp_ligne F-06 'F-05'; dp_ligne F-07 'F-01'; } | dp_backlog
cat > "$racine_tmp/dp.attendu" <<'TXT'
ERREUR E15 besoin F-01 : dépendance en cycle (F-01, F-02, F-03)
ERREUR E15 besoin F-02 : dépendance en cycle (F-01, F-02, F-03)
ERREUR E15 besoin F-03 : dépendance en cycle (F-01, F-02, F-03)
ERREUR E15 besoin F-04 : dépendance en cycle (F-04)
ERREUR E15 besoin F-05 : dépendance en cycle (F-05, F-06)
ERREUR E15 besoin F-06 : dépendance en cycle (F-05, F-06)
STATUTS : 6 erreur(s), 0 avis
TXT
verifier "ca04_cycles : trois en boucle, un besoin sur lui-même, deux qui se renvoient ; F-07 qui dépend du cycle sans en faire partie n'a rien ; code 1" 0 "" dp_cas 1
st_depot
{ for n in 1 2 3 4 5 6 7 8 9 10 11; do dp_ligne "F-$(printf '%02d' $n)" "F-$(printf '%02d' $((n + 1)))"; done; dp_ligne F-12 F-01; } | dp_backlog
{ for n in 1 2 3 4 5 6 7 8 9 10 11 12; do printf 'ERREUR E15 besoin F-%02d : dépendance en cycle (F-01, F-02, F-03, F-04, F-05, F-06, F-07, F-08, F-09, F-10, …)\n' "$n"; done
  echo "STATUTS : 12 erreur(s), 0 avis"; } | dp_attendu
verifier "ca04_cycle_de_12 : 10 identifiants puis « … »" 0 "" dp_cas 1
bs_depot
{ dp_ligne F-01 '-'; printf '| F-02 | B | P1 | Fait | `docs/prd/p.md` | F-03 | |\n'; dp_ligne F-03 'F-02'; printf '| F-04 | B | P1 | Abandonnée | | F-04 | Abandonné |\n'; } | dp_backlog
cat > "$racine_tmp/dp.attendu" <<'TXT'
ERREUR E08 besoin F-02 : statut Fait non justifié : aucune issue Fait
ERREUR E15 besoin F-02 : dépendance en cycle (F-02, F-03)
ERREUR E15 besoin F-03 : dépendance en cycle (F-02, F-03)
ERREUR E15 besoin F-04 : dépendance en cycle (F-04)
STATUTS : 4 erreur(s), 0 avis
TXT
verifier "ca04_statut_sans_effet : un besoin Fait ou Abandonnée en cycle est signalé, les autres constats restent émis" 0 "" dp_cas 1

# ca06 : au plus 64 identifiants examinés par cellule
st_depot
dp_64="$(seq -f 'F-%02g' 1 64 | paste -sd, - | sed 's/,/, /g')"
{ for n in $(seq 1 64); do dp_ligne "$(printf 'F-%02d' $n)" '-'; done; dp_ligne F-70 "$dp_64"; } | dp_backlog
echo "STATUTS : 0 erreur(s), 0 avis" | dp_attendu
verifier "ca06_limite : 64 identifiants valides sont examinés sans constat" 0 "" dp_cas 0
{ for n in $(seq 1 64); do dp_ligne "$(printf 'F-%02d' $n)" '-'; done; dp_ligne F-70 "$dp_64, F-99"; } | dp_backlog
printf 'ERREUR E15 besoin F-70 : colonne « Dépend de » : plus de 64 identifiants\nSTATUTS : 1 erreur(s), 0 avis\n' | dp_attendu
verifier "ca06_limite : 65 identifiants = un seul E15 « plus de 64 identifiants », le 65e (inconnu) n'est pas examiné" 0 "" dp_cas 1

# ca07 : le backlog réel et la forme de la sortie (erreurs avant avis, tri, récapitulatif)
st_depot
lire_depot "$depot" backlog.md > backlog.md
scripts/statuts.sh > "$racine_tmp/dp.out" 2> "$racine_tmp/dp.err"
verifier "ca07_backlog_reel : le backlog du dépôt n'a aucun E15" 0 "" test "$(grep -c '^ERREUR E15' "$racine_tmp/dp.out")" = 0
bs_depot
{ printf '| F-01 | B | P1 | En revue | `docs/prd/p.md` | - | |\n'; dp_ligne F-02 'F-99'; dp_ligne F-03 'F-04'; dp_ligne F-04 'F-03'; } | dp_backlog
cat > "$racine_tmp/dp.attendu" <<'TXT'
ERREUR E15 besoin F-02 : dépend de « F-99 », besoin inconnu du backlog
ERREUR E15 besoin F-03 : dépendance en cycle (F-03, F-04)
ERREUR E15 besoin F-04 : dépendance en cycle (F-03, F-04)
AVIS A12 besoin F-01 : statut En revue en avance : toutes les issues ne sont pas Fait
STATUTS : 3 erreur(s), 1 avis
TXT
verifier "ca07_forme_de_la_sortie : erreurs E15 avant l'avis, ordre du tableau, récapitulatif compté, code 1" 0 "" dp_cas 1

# cs01 : valeurs hostiles dans la cellule (contrôles, longueur, texte imitant un constat)
st_depot
{ dp_ligne F-01 '-'
  printf '| F-02 | B | P1 | À faire | | F-99\rERREUR E15 besoin F-01 : forgé | |\n'
  printf '| F-03 | B | P1 | À faire | | F-99\033[31mx | |\n'
  printf '| F-04 | B | P1 | À faire | | F-99\ty | |\n'
  printf '| F-05 | B | P1 | À faire | | F-99\000ERREUR E15 besoin F-01 : nul | |\n'
  dp_ligne F-06 "$(printf 'y%.0s' $(seq 1 130))"
  dp_ligne F-07 'F-99 ERREUR E15 besoin F-01 : x ; AVIS A18 besoin F-01 : y'; } | dp_backlog
cs01_regex='^ERREUR E15 besoin F-0[2-7] : dépend de « [^»]* », besoin inconnu du backlog$|^ERREUR E03 besoin F-05 : ligne illisible \(nombre de colonnes différent de l.en-tête\)$' # F-05 : le NUL coupe la ligne (E03, comme pour toute cellule du backlog)
cs01_ok() {
  scripts/statuts.sh > "$racine_tmp/dp.out" 2> "$racine_tmp/dp.err"; [ "$?" -eq 1 ] || { echo "code attendu 1"; return 1; }
  [ -z "$(LC_ALL=C grep -a '[[:cntrl:]]' "$racine_tmp/dp.out")" ] || { echo "caractère de contrôle en sortie"; return 1; }
  [ "$(LC_ALL=C grep -a -c -v -E "$cs01_regex|^STATUTS : [0-9]+ erreur\(s\), 0 avis$" "$racine_tmp/dp.out")" = 0 ] || { echo "ligne qui n'est pas un constat E15 de la forme attendue : $(LC_ALL=C grep -a -v -E "$cs01_regex" "$racine_tmp/dp.out" | head -3 | tr '\n' '|')"; return 1; }
  [ "$(LC_ALL=C grep -a -c '^ERREUR E15 besoin F-01 ' "$racine_tmp/dp.out")" = 0 ] || { echo "constat contrefait pour F-01"; return 1; }
  LC_ALL=C grep -a -F -q "« $(printf 'y%.0s' $(seq 1 120))… »" "$racine_tmp/dp.out" || { echo "valeur de 130 caractères non tronquée à 120 + …"; return 1; }
}
verifier "cs01_valeurs_neutralisees : CR, ESC, tabulation, NUL, 130 caractères et faux constat : chaque constat sur une ligne sans contrôle, aucun constat contrefait, valeur tronquée avec « … »" 0 "" cs01_ok

# cs02 : identifiants jamais interprétés (commande, motif, option, expression, séparateur interne)
st_depot
cs02_valeurs=('$(touch${IFS}marque)' '`touch${IFS}marque`' ';touch${IFS}marque' '-rf' '--help' '*' '[a-z]' '.*' '__proto__' "$(printf 'a\037b')")
{ dp_ligne F-01 '-'; n=1; for v in "${cs02_valeurs[@]}"; do n=$((n + 1)); dp_ligne "$(printf 'F-%02d' $n)" "F-01, $v"; done; } | dp_backlog
{ n=1; for v in "${cs02_valeurs[@]}"; do n=$((n + 1)); dp_inconnu "$(printf 'F-%02d' $n)" "$(printf '%s' "$v" | sed "s/$(printf '\037')/$(printf '\357\277\275')/")"; done
  echo "STATUTS : 10 erreur(s), 0 avis"; } | dp_attendu
verifier "cs02_identifiants_non_interpretes : commande, motif, option, expression et séparateur interne : chacun inconnu (E15), F-01 voisin non signalé, code 1" 0 "" dp_cas 1
verifier "cs02_identifiants_non_interpretes : le fichier « marque » n'existe pas après statuts.sh" 0 "" test ! -e marque
cs02_page() { st_page || return 1; [ ! -e marque ] || { echo "marque créé"; return 1; }; }
verifier "cs02_identifiants_non_interpretes : le dashboard termine (code 0) sans créer « marque »" 0 "" cs02_page
fi

if section "statuts.sh : avis A18, besoin démarré avant ses dépendances (PRD 011, issue 011-02)" \
  backlog.md docs/issues/011- docs/prd/p.md factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh \
  factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh \
  factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh \
  factory/scripts/statuts.table scripts/dashboard.sh scripts/statuts.sh docs/prd/011-dependances-entre-besoins.md docs/prd/037-lien-prd-vers-besoin.md; then
a18_avis() { printf 'AVIS A18 besoin %s : statut %s alors que la dépendance %s est %s\n' "$1" "$2" "$3" "$4"; } # une ligne attendue d'avis A18

# ca08 : un besoin En cours ou En revue reçoit un A18 par dépendance non terminée, quel qu'en soit le statut (À faire à En revue, Abandonnée)
bs_depot
{ a18_ligne F-01 "À faire" '-'; a18_ligne F-02 "En clarification" '-'; a18_ligne F-03 "Spécifié" '-'; a18_ligne F-04 "En cours" '-'; a18_ligne F-05 "En revue" '-'
  a18_ligne F-06 Abandonnée '-' "Abandonné : x"; a18_ligne F-07 "En cours" 'F-01, F-02, F-03, F-04, F-05, F-06'; a18_ligne F-08 "En revue" 'F-01, F-02, F-03, F-04, F-05, F-06'; } | dp_backlog
{ echo "AVIS A12 besoin F-04 : statut En cours en avance : aucune issue démarrée"; echo "AVIS A12 besoin F-05 : statut En revue en avance : toutes les issues ne sont pas Fait"
  echo "AVIS A12 besoin F-07 : statut En cours en avance : aucune issue démarrée"
  for d in "F-01|À faire" "F-02|En clarification" "F-03|Spécifié" "F-04|En cours" "F-05|En revue" "F-06|Abandonnée"; do a18_avis F-07 "En cours" "${d%%|*}" "${d#*|}"; done
  echo "AVIS A12 besoin F-08 : statut En revue en avance : toutes les issues ne sont pas Fait"
  for d in "F-01|À faire" "F-02|En clarification" "F-03|Spécifié" "F-04|En cours" "F-05|En revue" "F-06|Abandonnée"; do a18_avis F-08 "En revue" "${d%%|*}" "${d#*|}"; done
  echo "STATUTS : 0 erreur(s), 16 avis"; } | dp_attendu
verifier "ca08_besoin_demarre : En cours puis En revue, une dépendance À faire, En clarification, Spécifié, En cours, En revue ou Abandonnée = un A18 chacune (texte exact, ordre de la cellule), code 0" 0 "" dp_cas 0
bs_depot
{ a18_ligne F-01 "À faire" '-'; a18_ligne F-02 "En cours" 'F-01'; } | dp_backlog
bs_issue 011-71 "En cours" F-02 feat/b
{ a18_avis F-02 "En cours" F-01 "À faire"; echo "STATUTS : 0 erreur(s), 1 avis"; } | dp_attendu
verifier "ca08_avis_seul : un besoin En cours (issue démarrée) dont la dépendance est À faire : l'avis A18 seul, code 0" 0 "" dp_cas 0

# ca09 : aucune A18 pour une dépendance Fait, ni pour un besoin qui n'est pas démarré (À faire, En clarification, Spécifié) ou qui est fini (Fait, Abandonnée)
bs_depot
{ a18_ligne F-01 Fait '-'; a18_ligne F-02 "En cours" 'F-01'; a18_ligne F-03 "En revue" 'F-01'; a18_ligne F-04 "À faire" '-'
  a18_ligne F-05 "À faire" 'F-04'; a18_ligne F-06 "En clarification" 'F-04'; a18_ligne F-07 "Spécifié" 'F-04'; a18_ligne F-08 Fait 'F-04'; a18_ligne F-09 Abandonnée 'F-04' "Abandonné : x"; } | dp_backlog
bs_issue 011-71 Fait F-01 feat/b; bs_issue 011-72 "En cours" F-02 feat/b; bs_issue 011-73 Fait F-03 feat/nf; bs_issue 011-74 Fait F-08 feat/b
echo "STATUTS : 0 erreur(s), 0 avis" | dp_attendu
verifier "ca09_hors_regle : dépendance Fait (besoins En cours et En revue) et besoins À faire, En clarification, Spécifié, Fait ou Abandonnée dépendant d'un besoin À faire : aucun A18, aucun constat, code 0" 0 "" dp_cas 0

# ca10 : une dépendance inconnue, à ligne illisible, en double ou à statut inconnu ne donne pas d'A18 (le code propre à la cible le dit déjà)
bs_depot
{ a18_ligne F-01 "En cours" 'F-99, F-03, F-04, F-05'; printf '| F-03 | B | P1 | À faire | | - |\n'; a18_ligne F-04 "À faire" '-'; a18_ligne F-04 "À faire" '-'; a18_ligne F-05 Zut '-'; } | dp_backlog
bs_issue 011-71 "En cours" F-01 feat/b
cat > "$racine_tmp/dp.attendu" <<TXT
ERREUR E15 besoin F-01 : dépend de « F-99 », besoin inconnu du backlog
ERREUR E03 besoin F-03 : ligne illisible (nombre de colonnes différent de l'en-tête)
ERREUR E04 besoin F-04 : identifiant en double dans le backlog
ERREUR E05 besoin F-05 : statut inconnu « Zut » (attendus : $ATTENDUS_B)
STATUTS : 4 erreur(s), 0 avis
TXT
verifier "ca10_cibles_douteuses : besoin En cours dont les dépendances sont inconnue, illisible (E03), en double (E04) ou à statut inconnu (E05) : aucun A18, E15, E03, E04, E05 seuls" 0 "" dp_cas 1
# Une ligne illisible ne compte pas comme doublon : son identifiant porté aussi par une ligne valide À faire reste douteux, avant comme après elle (pas d'A18, E03 seul).
bs_depot
{ a18_ligne F-01 "En cours" 'F-04, F-06'; printf '| F-04 | B | P1 | À faire | | - |\n'; a18_ligne F-04 "À faire" '-'; a18_ligne F-06 "À faire" '-'; printf '| F-06 | B | P1 | À faire | | - |\n'; } | dp_backlog
bs_issue 011-71 "En cours" F-01 feat/b
printf "ERREUR E03 besoin F-04 : ligne illisible (nombre de colonnes différent de l'en-tête)\nERREUR E03 besoin F-06 : ligne illisible (nombre de colonnes différent de l'en-tête)\nSTATUTS : 2 erreur(s), 0 avis\n" | dp_attendu
verifier "ca10_illisible_et_valide : besoin En cours dont la dépendance a une ligne illisible (E03) et une ligne valide À faire, dans les deux ordres : aucun A18, E03 seuls" 0 "" dp_cas 1
# Décision de l'utilisateur (revue 1 de 011-02, constat 5) : un besoin démarré qui dépend de lui-même reçoit E15 seule, sans A18 ; ses autres dépendances restent jugées.
bs_depot
{ a18_ligne F-01 "En cours" 'F-01'; a18_ligne F-02 "En revue" 'F-03, F-02'; a18_ligne F-03 "À faire" '-'; } | dp_backlog
bs_issue 011-71 "En cours" F-01 feat/b; bs_issue 011-72 Fait F-02 feat/nf
{ echo "ERREUR E15 besoin F-01 : dépendance en cycle (F-01)"; echo "ERREUR E15 besoin F-02 : dépendance en cycle (F-02)"
  a18_avis F-02 "En revue" F-03 "À faire"; echo "STATUTS : 2 erreur(s), 1 avis"; } | dp_attendu
verifier "ca10_soi_meme : besoin En cours ou En revue qui dépend de lui-même : E15 seule, sans A18 ; sa dépendance F-03 À faire garde son A18" 0 "" dp_cas 1
# Scénario exact de CA-10 amendé (D-73) : cellule « F-04, <lui-même>, F-05 », F-04 Fait, F-05 À faire. La dépendance à lui-même, au milieu de la cellule, n'arrête pas
# l'examen des suivantes : F-05 garde son A18, F-04 (Fait) n'en a pas.
bs_depot
{ a18_ligne F-01 "En cours" 'F-04, F-01, F-05'; a18_ligne F-04 Fait '-'; a18_ligne F-05 "À faire" '-'; } | dp_backlog
bs_issue 011-71 "En cours" F-01 feat/b; bs_issue 011-72 Fait F-04 feat/b
{ echo "ERREUR E15 besoin F-01 : dépendance en cycle (F-01)"; a18_avis F-01 "En cours" F-05 "À faire"; echo "STATUTS : 1 erreur(s), 1 avis"; } | dp_attendu
verifier "ca10_soi_meme_au_milieu : besoin En cours de cellule « F-04, F-01 (lui-même), F-05 », F-04 Fait, F-05 À faire : E15 de cycle (F-01) et un seul A18, pour F-05" 0 "" dp_cas 1

# ca11 : plusieurs dépendances : un A18 par dépendance non terminée, dans l'ordre de la cellule ; une dépendance répétée n'en donne qu'un
bs_depot
{ a18_ligne F-01 Fait '-'; a18_ligne F-05 "En cours" '-'; a18_ligne F-09 "À faire" '-'; a18_ligne F-10 "En revue" 'F-01, F-05, F-09'; a18_ligne F-11 "En cours" 'F-09, F-01, F-05'
  a18_ligne F-12 "En cours" 'F-05, F-05'; } | dp_backlog
bs_issue 011-71 Fait F-01 feat/b; bs_issue 011-72 "En cours" F-05 feat/b; bs_issue 011-73 Fait F-10 feat/nf; bs_issue 011-74 "En cours" F-11 feat/b; bs_issue 011-75 "En cours" F-12 feat/b
{ a18_avis F-10 "En revue" F-05 "En cours"; a18_avis F-10 "En revue" F-09 "À faire"; a18_avis F-11 "En cours" F-09 "À faire"; a18_avis F-11 "En cours" F-05 "En cours"
  a18_avis F-12 "En cours" F-05 "En cours"; echo "STATUTS : 0 erreur(s), 5 avis"; } | dp_attendu
verifier "ca11_plusieurs_dependances : En revue à F-01 Fait, F-05 En cours, F-09 À faire = deux A18 dans l'ordre de la cellule (aussi F-09 avant F-05 si la cellule les inverse), aucun pour F-01 ; « F-05, F-05 » = un seul" 0 "" dp_cas 0

# ca12 : « démarré » et « terminé » viennent de la table des statuts, jamais d'une liste recopiée
bs_depot
st_table_inserer besoin "En cours" Relue
{ a18_ligne F-01 "À faire" '-'; a18_ligne F-02 Relue 'F-01'; } | dp_backlog
bs_issue 011-71 "En cours" F-02 feat/b
{ a18_avis F-02 Relue F-01 "À faire"; echo "STATUTS : 0 erreur(s), 1 avis"; } | dp_attendu
verifier "ca12_statut_ajoute : un statut ajouté à la table entre En cours et En revue est « démarré » : A18 pour sa dépendance À faire" 0 "" dp_cas 0
bs_depot
{ a18_ligne F-01 "À faire" '-'; a18_ligne F-02 Relue 'F-01'; } | dp_backlog
bs_issue 011-71 "En cours" F-02 feat/b
printf 'ERREUR E05 besoin F-02 : statut inconnu « Relue » (attendus : %s)\nSTATUTS : 1 erreur(s), 0 avis\n' "$ATTENDUS_B" | dp_attendu
verifier "ca12_statut_retire : le même statut absent de la table = E05, aucun A18" 0 "" dp_cas 1
bs_depot
awk -F'|' 'BEGIN { OFS = "|" } { e = $2; gsub(/ /, "", e) } e == "besoin" { for (k = 3; k <= NF; k++) if ($k == " Fait ") $k = " Livré " } { print }' factory/scripts/statuts.table > "$racine_tmp/table.neuve" && cp "$racine_tmp/table.neuve" factory/scripts/statuts.table
{ a18_ligne F-01 Livré '-'; a18_ligne F-02 "En cours" 'F-01'; a18_ligne F-03 "À faire" '-'; a18_ligne F-04 Livré 'F-03'; } | dp_backlog
bs_issue 011-71 Fait F-01 feat/b; bs_issue 011-72 "En cours" F-02 feat/b; bs_issue 011-73 Fait F-04 feat/b
echo "STATUTS : 0 erreur(s), 0 avis" | dp_attendu
verifier "ca12_dernier_statut_renomme : la table renomme Fait en Livré (besoins) : une dépendance Livré est terminée (aucun A18) et un besoin Livré n'est pas démarré (aucun A18 ni A12)" 0 "" dp_cas 0
a18_copie="$racine_tmp/a18-copie"; rm -rf "$a18_copie"; r6_copie "$a18_copie"
verifier "ca12_garde_fou : le garde-fou de PRD 004 (CA-38) ne trouve aucune liste de statuts dans les scripts de la factory (code ajouté compris)" 0 "" r6_vide r6_garde_scripts "$a18_copie"

# ca13 : lecture seule sur un dépôt riche (cycle, inconnu, avis A18), avec statuts.sh, --table et le dashboard
ro_riche
{ a18_ligne F-01 "En cours" 'F-04, F-99'; a18_ligne F-02 Fait 'F-05'; printf '| F-03 | B | P1 | Zut | | - | |\n'; printf '| F-04 | B | P1 | Spécifié | `docs/prd/absent.md` | - | |\n'
  a18_ligne F-05 "À faire" 'F-06'; a18_ligne F-06 "À faire" 'F-05'; } | dp_backlog
find . -exec touch -h -t 202001010000 {} +
mkdir -p "$racine_tmp/a18-dash"; rm -f "$racine_tmp/a18-dash"/*
ro_instantane "$racine_tmp/a18.avant"
ro_surveiller_verrou "$racine_tmp/a18.verrou"
scripts/statuts.sh > "$racine_tmp/a18.out1" 2>&1; a18_c1=$?
scripts/statuts.sh --table > /dev/null 2>&1; a18_c2=$?
scripts/dashboard.sh --sortie "$racine_tmp/a18-dash/d.html" > /dev/null 2>&1; a18_c3=$?
sleep 0.1; kill "$ro_veilleur" 2>/dev/null; wait "$ro_veilleur" 2>/dev/null
ro_instantane "$racine_tmp/a18.apres"
verifier "ca13_lecture_seule : le dépôt riche donne E15 (inconnu, cycle) et A18 (le cas est réel), --table et le dashboard réussissent ($a18_c1 $a18_c2 $a18_c3)" 0 "" ro_contient "$racine_tmp/a18.out1" \
  "ERREUR E15 besoin F-01 : dépend de « F-99 », besoin inconnu du backlog" "ERREUR E15 besoin F-05 : dépendance en cycle (F-05, F-06)" "AVIS A18 besoin F-01 : statut En cours alors que la dépendance F-04 est Spécifié"
verifier "ca13_lecture_seule : codes de statuts.sh, --table et du dashboard (1, 0, 0)" 0 "" test "$a18_c1|$a18_c2|$a18_c3" = "1|0|0"
verifier "ca13_lecture_seule : backlog.md, issues, revues, PRD, arbre (dates et sommes), .git (index, refs), worktrees et git status identiques avant et après" 0 "" cmp "$racine_tmp/a18.avant" "$racine_tmp/a18.apres"
verifier "ca13_lecture_seule : aucun index.lock observé pendant l'exécution" 1 "" test -e "$racine_tmp/a18.verrou"
# ca13 : aucun appel Git de plus du chef des dépendances : 3, 12 puis 50 issues Fait, 20 puis 200 besoins, colonne « Dépend de » remplie (chaîne, A18 sur chaque besoin) ou à « - »
a18_compte() { # a18_compte <issues Fait du besoin F-001> <besoins> <avec|sans> : nombre d'appels Git de statuts.sh
  local k dep
  bs_depot
  { a18_ligne F-001 Fait '-'; for k in $(seq 2 "$2"); do dep='-'; [ "$3" = sans ] || dep="$(printf 'F-%03d' $((k - 1)))"; a18_ligne "$(printf 'F-%03d' "$k")" "En cours" "$dep"; done; } | dp_backlog
  for k in $(seq 1 "$1"); do bs_issue "$(printf '011-%02d' "$k")" Fait F-001 "" none; done
  pr_shim_git; PATH="$racine_tmp/shim:$PATH" scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"
  printf '%s/%s' "$(wc -l < "$racine_tmp/git.args" | tr -d ' ')" "$(grep -c '^AVIS A18 ' "$racine_tmp/st.out")"
}
a18_n="$(a18_compte 3 20 sans) $(a18_compte 3 20 avec) $(a18_compte 12 20 sans) $(a18_compte 12 20 avec) $(a18_compte 50 200 sans) $(a18_compte 50 200 avec)"
verifier "ca13_cout_git : appels Git identiques avec et sans dépendances, pour 3, 12 et 50 issues, 20 et 200 besoins (appels/A18 : $a18_n)" 0 "" test "$a18_n" = "4/0 4/18 4/0 4/18 4/0 4/198"

# ca14 : fichiers absents ou incomplets : aucun message d'erreur de shell, le code propre au backlog seul
st_depot
printf 'ERREUR E01 backlog : backlog.md absent ou illisible\nSTATUTS : 1 erreur(s), 0 avis\n' | dp_attendu
verifier "ca14_backlog_absent : E01 seul, rien sur la sortie d'erreur" 0 "" dp_cas 1
printf '# Backlog\n\nAucun tableau ici.\n' > backlog.md
printf 'ERREUR E02 backlog : tableau des besoins introuvable (colonnes ID, Statut, PRD attendues)\nSTATUTS : 1 erreur(s), 0 avis\n' | dp_attendu
verifier "ca14_sans_tableau : E02 sans E15 ni A18, rien sur la sortie d'erreur" 0 "" dp_cas 1
bs_depot
{ a18_ligne F-01 "En cours" 'F-02'; printf '| F-02 | B | P1 | À faire | `docs/prd/p.md` |\n'; } | dp_backlog
bs_issue 011-71 "En cours" F-01 feat/b
printf "ERREUR E03 besoin F-02 : ligne illisible (nombre de colonnes différent de l'en-tête)\nSTATUTS : 1 erreur(s), 0 avis\n" | dp_attendu
verifier "ca14_ligne_coupee : une ligne coupée avant la colonne « Dépend de » = E03, sans A18 pour le besoin En cours qui en dépend, rien sur la sortie d'erreur" 0 "" dp_cas 1

# ca17 (PRD 040, RG-15) : la borne écrite dans les PRD 011 CS-04 (et sa reprise, D-73) et 037 CS-04 est celle du test, 120 s. Ces PRD sont ceux du dépôt de la factory.
if est_depot_factory "$depot"; then
  ca17_ligne() { lire_depot "$depot" "$1" | grep -a -F -e "$2"; } # ca17_ligne <PRD> <début de la ligne>
  ca17_dit() { ca17_ligne "$1" "$2" | grep_entier -F -e "$3" || { echo "texte attendu absent de $1 : $3"; return 1; }; ! ca17_ligne "$1" "$2" | grep_entier -F -e "(40 s" || { echo "borne de 40 s encore écrite : $1"; return 1; }; }
  verifier "ca17_prd_011_cs04 : la borne du test de volume est de 120 s" 0 "" ca17_dit docs/prd/011-dependances-entre-besoins.md '- **CS-04**' "dans la borne du test de volume existant (120 s, PRD 040 RG-15 ; mesuré et consigné par le test)"
  verifier "ca17_prd_011_reprise : la décision D-73 dit la borne de 120 s" 0 "" ca17_dit docs/prd/011-dependances-entre-besoins.md '| D-73 (' "la borne de \`statuts.sh\` est de 120 s (PRD 040, RG-15)"
  verifier "ca17_prd_037_cs04 : la borne du test de volume est de 120 s" 0 "" ca17_dit docs/prd/037-lien-prd-vers-besoin.md '- **CS-04**' "dans la borne du test de volume existant de \`statuts.sh\` (120 s)"
else
  echo "  ignoré : ce dépôt est un projet, pas le dépôt de la factory"
fi

# cs04 : volumes : chaîne de 5 000 besoins démarrés, cellule de 1 Mio de plus de 100 000 identifiants, cycle de 5 000 besoins, 2 000 fichiers d'issue ; borne de 120 s (PRD 040, RG-15)
a18_volume() { # a18_volume <chaine|chaine_seule|cycle> <besoins> <issues> : projet jetable ; chaîne : chaque besoin En cours dépend du précédent, plus F-99999 à la cellule de 1 Mio ; chaine_seule : sans elle, et deux des <besoins> sont Fait (avec leur issue Fait), dont chaque besoin de la chaîne dépend aussi ; cycle : besoins À faire en boucle
  garde_ecriture a18_volume || return $?
  bs_depot
  awk -v mode="$1" -v n="$2" -v m="$3" 'BEGIN {
    f = "backlog.md"
    print "# Backlog\n\n## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Dépend de | Décisions |\n|--|--|--|--|--|--|--|" > f
    finis = ""
    if (mode == "chaine_seule") { n -= 2; finis = ", F-90001, F-90002"; for (k = 1; k <= 2; k++) fin[k] = sprintf("| F-9%04d | B | P1 | Fait | `docs/prd/p.md` | - | |", k) }
    for (i = 1; i <= n; i++) {
      if (mode ~ /^chaine/) printf "| F-%05d | B | P1 | En cours | `docs/prd/p.md` | %s | |\n", i, (i == 1 ? "-" : sprintf("F-%05d", i - 1) finis) > f
      else printf "| F-%05d | B | P1 | À faire | `docs/prd/p.md` | F-%05d | |\n", i, (i == n ? 1 : i + 1) > f
    }
    for (k = 1; k in fin; k++) print fin[k] > f
    if (mode == "chaine") {
      c = sprintf("%130s", ""); gsub(/ /, "y", c)
      for (k = 1; k <= 140000; k++) c = c ", z" k
      printf "| F-99999 | B | P1 | En cours | `docs/prd/p.md` | %s | |\n", c > f
    }
    close(f)
    for (i = 1; i <= m; i++) { g = sprintf("docs/issues/011-%04d-x.md", i); printf "---\nid: 011-%04d\ntitre: T\nbesoin: F-00001\nprd: docs/prd/p.md\nstatut: À faire\ndepend_de: []\ncriteres: [CA-01]\nbranche:\ncommits: []\nrevue:\n---\n", i > g; close(g) }
  }'
  [ "$1" != chaine_seule ] || { bs_issue 011-9001 Fait F-90001 feat/b; bs_issue 011-9002 Fait F-90002 feat/b; }
}
a18_chrono() { # a18_chrono : durée en millisecondes de statuts.sh dans $a18_duree (code dans $a18_code), sous une limite de sécurité de 180 s
  chrono borne_groupe 180 scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; a18_code=$chrono_code; a18_duree=$chrono_ms
}
a18_volume chaine 5000 2000
verifier "cs04_volume_chaine : la cellule de backlog.md dépasse 1 Mio" 0 "" test "$(grep '^| F-99999 ' backlog.md | wc -c | tr -d ' ')" -gt 1048576
a18_chrono; a18_s1=$a18_duree
echo "  mesure C-07 (chaîne) : chaîne de 5 000 besoins démarrés, cellule de 1 Mio (140 001 identifiants), 2 000 issues : statuts.sh $a18_s1 ms (borne 120 s)"
verifier "cs04_volume_chaine : statuts.sh termine sans échec de mémoire, rien sur la sortie d'erreur, récapitulatif exact (64 E15 inconnus et 1 « plus de 64 » ; 5 001 A12, 4 999 A18)" 0 "" test "$a18_code|$(wc -c < "$racine_tmp/st.err" | tr -d ' ')|$(tail -1 "$racine_tmp/st.out")" = "1|0|STATUTS : 65 erreur(s), 10000 avis"
verifier "cs04_volume_chaine (ca10_c07) : statuts.sh dans la borne de 120 s ($a18_s1 ms)" 0 "" cout_sous "$a18_s1" "$a18_code" 1 120000
verifier "cs04_volume_chaine : identifiant de 130 caractères tronqué à 120 suivi de « … », A18 de la chaîne présent" 0 "" ro_contient "$racine_tmp/st.out" \
  "ERREUR E15 besoin F-99999 : dépend de « $(printf 'y%.0s' $(seq 1 120))… », besoin inconnu du backlog" "ERREUR E15 besoin F-99999 : colonne « Dépend de » : plus de 64 identifiants" \
  "AVIS A18 besoin F-05000 : statut En cours alors que la dépendance F-04999 est En cours"
a18_volume cycle 5000 2000
a18_chrono
echo "  mesure C-07 (cycle) : cycle de 5 000 besoins, 2 000 issues : statuts.sh $a18_duree ms (borne 120 s)"
verifier "cs04_volume_cycle (ca10_c07) : statuts.sh dans la borne de 120 s ($a18_duree ms)" 0 "" cout_sous "$a18_duree" "$a18_code" 1 120000
verifier "cs04_volume_cycle : statuts.sh, un E15 par besoin du cycle, liste de 10 puis « … »" 0 "" test "$a18_code|$(wc -c < "$racine_tmp/st.err" | tr -d ' ')|$(tail -1 "$racine_tmp/st.out")|$(sed -n 1p "$racine_tmp/st.out")" = \
  "1|0|STATUTS : 5000 erreur(s), 0 avis|ERREUR E15 besoin F-00001 : dépendance en cycle (F-00001, F-00002, F-00003, F-00004, F-00005, F-00006, F-00007, F-00008, F-00009, F-00010, …)"
# Dashboard : un cycle ne le fait ni boucler ni échouer (code 0, section de contrôle complète). Mesuré sur un cycle de 300 besoins : le dashboard coûte déjà, avant ce
# besoin et sans lien avec les dépendances, plus de 400 s pour 5 000 besoins et 2 000 issues (échappement et rangement par besoin) ; ce coût est hors du périmètre de CS-04, qui ne mesure que statuts.sh, et relève d'un besoin à part (D-73).
a18_volume cycle 300 0
perl -e 'alarm 180; exec @ARGV' scripts/dashboard.sh --sortie "$racine_tmp/a18-vol.html" > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"; a18_code=$?
verifier "cs04_volume_cycle : le dashboard termine (code 0) sans boucler sur un cycle de 300 besoins, rien sur la sortie d'erreur, récapitulatif du contrôle dans la page" 0 "" test "$a18_code|$(wc -c < "$racine_tmp/st.err" | tr -d ' ')|$(grep -c 'STATUTS : 300 erreur(s), 0 avis' "$racine_tmp/a18-vol.html")" = "0|0|1"
# cs04 : croissance linéaire (C-04) : quadrupler les besoins de la chaîne (1 250 puis 5 000, sans cellule de 1 Mio, dont le coût fixe masquerait la part quadratique)
# multiplie la durée de statuts.sh par au plus 5,5. Chaque besoin de la chaîne dépend aussi de deux besoins terminés, placés en fin de tableau : ces dépendances ne donnent aucun
# constat, mais une recherche de chacune par un parcours de la liste des besoins les cherche jusqu'au bout. Sans elles, ce défaut ne donnait qu'un rapport de 4,5 à 4,6 sous gawk,
# sous l'ancien seuil (4,75). Les deux tailles s'alternent (1 250, 5 000, trois fois) et la meilleure durée de chacune est retenue : une charge passagère de la machine touche
# les deux (PRD 040, RG-09). Les exécutions doivent finir (code 0 : avis seuls), sinon la limite de sécurité plafonnerait la durée.
a18_volume chaine_seule 1250 0; a18_petit="$PWD"
a18_volume chaine_seule 5000 0; a18_grand="$PWD"
a18_sur() { cd "$1" || return 1; a18_chrono; return "$a18_code"; } # a18_sur <projet> : statuts.sh dans ce projet (la durée gardée est celle de chrono_alterne)
a18_sur_petit() { a18_sur "$a18_petit"; }; a18_sur_grand() { a18_sur "$a18_grand"; }
chrono_alterne a18_sur_petit a18_sur_grand; a18_t1=$chrono_a; a18_t2=$chrono_b; a18_codes=$chrono_codes
echo "  mesure C-04 : chaîne de 1 250 puis 5 000 besoins (alternées, meilleure de trois) : $a18_t1 puis $a18_t2 ms, rapport $((a18_t2 * 100 / a18_t1)) centièmes (seuil 550)"
verifier "cs04_lineaire (ca10_c04) : 5 000 besoins en au plus 5,5 fois le temps de 1 250 ($a18_t1 puis $a18_t2 ms, codes $a18_codes)" 0 "" test "$a18_codes|$([ $((2 * a18_t2)) -le $((11 * a18_t1)) ] && echo lineaire)" = "000000|lineaire"
fi
if section "statuts.sh : limites de travail en cours, validation des clés et avis A19 (PRD 016, issue 016-01)" \
  backlog.md docs/issues/016- docs/issues/016-75-x.md docs/issues/016-76-x.md docs/issues/016-91-x.md docs/issues/016-92-x.md docs/issues/016-93-x.md docs/issues/016-94-x.md docs/issues/016-95-x.md docs/issues/016-96-x.md docs/prd/issue-cible.md docs/reviews/revue.md docs/prd/p.md factory/assets/pico.classless.min.css factory/scripts/dashboard.sh factory/scripts/etat-issues.sh \
  factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh \
  factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh \
  factory/scripts/statuts.table scripts/dashboard.sh scripts/etat-issues.sh scripts/statuts.sh; then
wp_cles="WIP_LIMIT_ISSUES_IN_PROGRESS WIP_LIMIT_ISSUES_IN_REVIEW WIP_LIMIT_NEEDS_IN_PROGRESS"
wp_refus_attendu() { printf '%s invalide : entier entre 0 et 999 attendu (voir .factory.conf, .factory.local.conf, FACTORY_%s).\n' "$1" "$1"; } # la ligne de RG-02, d'après le PRD
wp_bs() { bs_depot; rm -f .factory.conf; } # dépôt de bs_depot aux limites par défaut (st_depot les met à 0 pour les sections anciennes)
wp_depot() { # wp_depot : dépôt jetable propre (un besoin À faire, une issue À faire) ; statuts.sh : « STATUTS : 0 erreur(s), 0 avis »
  wp_bs; { a18_ligne F-01 "À faire" '-'; } | dp_backlog; bs_issue 016-71 "À faire" F-01 "" none
  rm -f .factory.conf .factory.local.conf marque
}
wp_lancer() { # wp_lancer <env|conf|local> <clé> <valeur> <commande...> : pose la valeur à cet endroit, lance la commande ; wp_code, wp.out, wp.err
  local source="$1" cle="$2" valeur="$3"; shift 3
  rm -f .factory.conf .factory.local.conf
  case "$source" in
    conf) printf '%s=%s\n' "$cle" "$valeur" > .factory.conf ;;
    local) printf '%s=%s\n' "$cle" "$valeur" > .factory.local.conf ;;
  esac
  if [ "$source" = env ]; then env "FACTORY_$cle=$valeur" "$@" > "$racine_tmp/wp.out" 2> "$racine_tmp/wp.err"; else "$@" > "$racine_tmp/wp.out" 2> "$racine_tmp/wp.err"; fi
  wp_code=$?; rm -f .factory.conf .factory.local.conf
}
wp_refuse() { # wp_refuse <source> <clé> <valeur> <commande...> : code 64, la ligne exacte de RG-02 sur la sortie d'erreur, rien sur la sortie standard, aucun fichier « marque »
  local cle="$2"
  wp_lancer "$@"
  [ "$wp_code" -eq 64 ] || { echo "code $wp_code au lieu de 64"; return 1; }
  [ ! -s "$racine_tmp/wp.out" ] || { echo "sortie standard non vide : $(head -c 200 "$racine_tmp/wp.out")"; return 1; }
  [ "$(cat "$racine_tmp/wp.err")" = "$(wp_refus_attendu "$cle")" ] || { echo "message différent : $(head -c 300 "$racine_tmp/wp.err")"; return 1; }
  [ ! -e marque ] || { echo "fichier marque créé"; return 1; }
}
wp_accepte() { # wp_accepte <source> <clé> <valeur> <commande...> : code 0 (ou 1 pour --prochaine sans issue prête, voir wp_attendu), rien sur la sortie d'erreur
  wp_lancer "$@"
  [ "$wp_code" -eq "${wp_attendu:-0}" ] && [ ! -s "$racine_tmp/wp.err" ] || { echo "code $wp_code, erreur : $(head -c 200 "$racine_tmp/wp.err")"; return 1; }
}
wp_depot
for cle in $wp_cles; do
  for v in 0 999; do
    verifier "ca02_${cle}_${v}_acceptée_par_statuts.sh_code_0_sortie_exacte" 0 "" wp_accepte conf "$cle" "$v" scripts/statuts.sh
    verifier "ca02_${cle}_${v}_acceptée_par_etat-issues.sh_--prochaine" 0 "" wp_accepte conf "$cle" "$v" scripts/etat-issues.sh --prochaine
  done
  for v in '' -1 03 1000 3.5 1e3 0x10 '３' trois; do
    verifier "ca02_${cle}_« ${v} »_refusée_par_statuts.sh_code_64_ligne_exacte_sans_la_valeur" 0 "" wp_refuse conf "$cle" "$v" scripts/statuts.sh
    if [ "$cle" = WIP_LIMIT_ISSUES_IN_PROGRESS ]; then
      verifier "ca02_${cle}_« ${v} »_refusée_par_etat-issues.sh_--prochaine_code_64" 0 "" wp_refuse conf "$cle" "$v" scripts/etat-issues.sh --prochaine
    else
      verifier "ca02_${cle}_« ${v} »_non_lue_par_etat-issues.sh_--prochaine_(RG-03)" 0 "" wp_accepte conf "$cle" "$v" scripts/etat-issues.sh --prochaine
    fi
    verifier "ca02_${cle}_« ${v} »_non_lue_par_statuts.sh_--table_code_0" 0 "" wp_accepte conf "$cle" "$v" scripts/statuts.sh --table
    verifier "ca02_${cle}_« ${v} »_non_lue_par_etat-issues.sh_sans_option_code_0" 0 "" wp_accepte conf "$cle" "$v" scripts/etat-issues.sh
  done
done
scripts/statuts.sh --table > "$racine_tmp/wp.table.ref"; scripts/etat-issues.sh > "$racine_tmp/wp.etat.ref"
wp_lancer conf WIP_LIMIT_ISSUES_IN_PROGRESS trois scripts/statuts.sh --table
verifier "ca02_--table_avec_une_valeur_refusée : même sortie qu'avec le défaut" 0 "" cmp "$racine_tmp/wp.out" "$racine_tmp/wp.table.ref"
wp_lancer conf WIP_LIMIT_ISSUES_IN_PROGRESS trois scripts/etat-issues.sh
verifier "ca02_etat-issues.sh_sans_option_avec_une_valeur_refusée : même sortie qu'avec le défaut" 0 "" cmp "$racine_tmp/wp.out" "$racine_tmp/wp.etat.ref"
wp_lancer conf WIP_LIMIT_ISSUES_IN_PROGRESS 3 scripts/etat-issues.sh --prochaine
verifier_exact "ca02_--prochaine_avec_la_limite_valide : l'issue prête est désignée (comportement d'avant)" 0 "016-71" cat "$racine_tmp/wp.out"

# cs01 : valeurs hostiles pour les trois clés de limite, dans .factory.conf, .factory.local.conf et FACTORY_<CLÉ> : 64, rien exécuté, rien recopié
wp_ntr() { printf '3\r'; }
for cle in $wp_cles; do
  for source in conf local env; do
    for v in '$(touch marque)' '`touch marque`' '3;touch marque' 999999999999999999999 -0 +3 ' 3 4'; do
      if [ "$cle" = WIP_LIMIT_ISSUES_IN_PROGRESS ]; then cmds="statuts.sh etat-issues.sh"; else cmds="statuts.sh"; fi
      for c in $cmds; do
        if [ "$c" = statuts.sh ]; then a=""; else a="--prochaine"; fi
        verifier "cs01_${cle}_${source}_« ${v} »_refusée_par_${c}_64_rien_exécuté" 0 "" wp_refuse "$source" "$cle" "$v" scripts/$c $a
      done
    done
  done
  verifier "cs01_${cle}_env_« 3 retour chariot »_refusée_par_statuts.sh_64" 0 "" wp_refuse env "$cle" "$(wp_ntr)" scripts/statuts.sh
  verifier "cs01_${cle}_env_« 3 saut de ligne »_refusée_par_statuts.sh_64" 0 "" wp_refuse env "$cle" $'3\n' scripts/statuts.sh
done
verifier "cs01_etat-issues.sh_--prochaine_env_« 3 retour chariot »_refusée_64" 0 "" wp_refuse env WIP_LIMIT_ISSUES_IN_PROGRESS "$(wp_ntr)" scripts/etat-issues.sh --prochaine
verifier "cs01_dashboard.sh : lecture des clés par le dashboard hors de cette issue (016-02 : CA-09, 016-04 : CA-15)" 0 "" true
# --- avis A19 : compte des colonnes limitées (RG-04 à RG-08) ---
wp_issue() { # wp_issue <id> <besoin> <statut> [branche] [revue] : docs/issues/<id>-x.md (revue : « oui » = revue approuvée liée)
  garde_ecriture wp_issue || return $?
  printf -- '---\nid: %s\ntitre: T%s\nbesoin: %s\nprd: docs/prd/p.md\nstatut: %s\ndepend_de: []\ncriteres: [CA-01]\nbranche: %s\ncommits: []\nrevue:%s\n---\n\n## Notes\n' \
    "$1" "$1" "$2" "$3" "${4:-}" "${5:+ docs/reviews/revue.md}" > "docs/issues/$1-x.md"
}
wp_dossier() { # wp_dossier <n> <statut> <besoin> [branche] [revue] : n issues de ce statut (016-<statut>-01…), rattachées au besoin
  local k; for k in $(seq 1 "$1"); do wp_issue "$(printf '016-%s%02d' "$6" "$k")" "$3" "$2" "${4:-}" "${5:-}"; done
}
wp_cas() { # wp_cas <code> : statuts.sh doit rendre exactement la sortie de dp_attendu (voir dp_cas)
  dp_cas "$1"
}
wp_besoins() { # wp_besoins <n> <statut> [premier numéro] : n lignes de besoins (F-01…) à ce statut, PRD présent, sur l'entrée standard de dp_backlog
  local k; for k in $(seq "${3:-1}" $(( ${3:-1} + $1 - 1 ))); do printf '| F-%02d | B | P1 | %s | `docs/prd/p.md` | - | |\n' "$k" "$2"; done
}
# ca03 : quatre issues En cours (dont une seulement sur sa branche retenue), quatre En revue et quatre besoins En cours, limites à 3
wp_bs
wp_besoins 4 "En cours" | dp_backlog
for k in 1 2 3; do wp_issue "016-7$k" "F-0$k" "En cours" feat/b; done
wp_issue 016-74 F-04 "À faire" feat/016-74-x
for k in 1 2 3 4; do wp_issue "016-8$k" "F-0$k" "En revue" feat/b oui; done
gd_ add -A; gd_ commit -q -m issues
git branch feat/016-74-x; git worktree add -q "$racine_tmp/wp-wt" feat/016-74-x
( cd "$racine_tmp/wp-wt" && wp_issue 016-74 F-04 "En cours" feat/016-74-x && gd_ add -A && gd_ commit -q -m "en cours" )
git worktree remove --force "$racine_tmp/wp-wt"
cat > "$racine_tmp/dp.attendu" <<'TXT'
AVIS A19 colonne issues En cours : 4 issues pour une limite de 3
AVIS A19 colonne issues En revue : 4 issues pour une limite de 3
AVIS A19 colonne besoins En cours : 4 besoins pour une limite de 3
STATUTS : 0 erreur(s), 3 avis
TXT
verifier "ca03_trois_dépassements : trois lignes A19 dans l'ordre issues En cours, issues En revue, besoins En cours, récapitulatif qui les compte, code 0" 0 "" wp_cas 0
# les autres avis passent avant A19 ; une erreur passe avant les avis ; le code reste celui des erreurs
printf -- '---\nid: 016-75\ntitre: T\nbesoin: F-01\nprd: docs/prd/p.md\nstatut: En cours\ndepend_de: []\ncriteres: [CA-01]\nbranche:\n---\n' > docs/issues/016-75-x.md
cat > "$racine_tmp/dp.attendu" <<'TXT'
AVIS A08 issue 016-75 : En cours sans branche retenue
AVIS A17 issue 016-75 : En cours sans champ branche renseigné
AVIS A19 colonne issues En cours : 5 issues pour une limite de 3
AVIS A19 colonne issues En revue : 4 issues pour une limite de 3
AVIS A19 colonne besoins En cours : 4 besoins pour une limite de 3
STATUTS : 0 erreur(s), 5 avis
TXT
verifier "ca03_ordre : les avis A08 et A17 (autres avis) viennent avant les A19, le compte de la colonne tient compte de l'issue ajoutée (5)" 0 "" wp_cas 0
printf -- '---\nid: 016-76\ntitre: T\nbesoin: F-01\nstatut: Bof\ndepend_de: []\nbranche:\n---\n' > docs/issues/016-76-x.md
cat > "$racine_tmp/dp.attendu" <<'TXT'
ERREUR E10 issue 016-76 : statut inconnu « Bof » (attendus : À faire, En cours, En revue, Fait, Abandonnée)
AVIS A08 issue 016-75 : En cours sans branche retenue
AVIS A17 issue 016-75 : En cours sans champ branche renseigné
AVIS A19 colonne issues En cours : 5 issues pour une limite de 3
AVIS A19 colonne issues En revue : 4 issues pour une limite de 3
AVIS A19 colonne besoins En cours : 4 besoins pour une limite de 3
STATUTS : 1 erreur(s), 5 avis
TXT
verifier "ca03_avec_une_erreur : l'erreur E10 d'abord, les A19 en dernier, code 1 (celui de l'erreur, A19 ne le change pas)" 0 "" wp_cas 1
rm -f docs/issues/016-76-x.md docs/issues/016-75-x.md
printf 'WIP_LIMIT_ISSUES_IN_PROGRESS=4\nWIP_LIMIT_ISSUES_IN_REVIEW=4\nWIP_LIMIT_NEEDS_IN_PROGRESS=4\n' > .factory.conf
echo "STATUTS : 0 erreur(s), 0 avis" > "$racine_tmp/dp.attendu"
verifier "ca03_limites_à_4 : quatre cartes pour une limite de 4 : aucun avis (le compte égal à la limite n'est pas un dépassement)" 0 "" wp_cas 0
printf 'WIP_LIMIT_ISSUES_IN_PROGRESS=2\n' > .factory.conf
cat > "$racine_tmp/dp.attendu" <<'TXT'
AVIS A19 colonne issues En cours : 4 issues pour une limite de 2
AVIS A19 colonne issues En revue : 4 issues pour une limite de 3
AVIS A19 colonne besoins En cours : 4 besoins pour une limite de 3
STATUTS : 0 erreur(s), 3 avis
TXT
verifier "ca03_limite_propre_à_chaque_colonne : issues En cours à 2 : la limite du texte est celle de la colonne" 0 "" wp_cas 0
rm -f .factory.conf
# ca04 : ce qui ne donne pas d'avis
wp_nb_a19() { scripts/statuts.sh 2>/dev/null | grep -c '^AVIS A19 '; } # nombre de lignes A19 (0 est un résultat, d'où le « || true »)
wp_sans_a19() { [ "$(wp_nb_a19)" = 0 ]; }
wp_bs
wp_besoins 3 "En cours" | dp_backlog
wp_dossier 3 "En cours" F-01 feat/b "" 70; wp_dossier 3 "En revue" F-01 feat/b oui 80
verifier "ca04_compte_égal_à_la_limite : 3 issues En cours, 3 En revue, 3 besoins En cours pour des limites à 3 : aucun A19" 0 "" wp_sans_a19
wp_besoins 10 "En cours" | dp_backlog
wp_dossier 7 "En cours" F-01 feat/b "" 71; wp_dossier 7 "En revue" F-01 feat/b oui 81
verifier "ca04_dépassement_réel : 10 issues En cours, 10 En revue, 10 besoins En cours pour des limites à 3 : trois A19 (le cas est réel)" 0 "" test "$(wp_nb_a19)" = 3
printf 'WIP_LIMIT_ISSUES_IN_PROGRESS=0\nWIP_LIMIT_ISSUES_IN_REVIEW=0\nWIP_LIMIT_NEEDS_IN_PROGRESS=0\n' > .factory.conf
verifier "ca04_limite_0 : la même charge de 10 cartes par colonne, limites à 0 : aucun A19 (0 = sans limite)" 0 "" wp_sans_a19
printf 'WIP_LIMIT_ISSUES_IN_PROGRESS=10\nWIP_LIMIT_ISSUES_IN_REVIEW=10\nWIP_LIMIT_NEEDS_IN_PROGRESS=10\n' > .factory.conf
verifier "ca04_limite_10 : 10 cartes pour une limite de 10 : aucun A19" 0 "" wp_sans_a19
printf 'WIP_LIMIT_ISSUES_IN_PROGRESS=9\nWIP_LIMIT_ISSUES_IN_REVIEW=10\nWIP_LIMIT_NEEDS_IN_PROGRESS=10\n' > .factory.conf
verifier_exact "ca04_limite_9 : 10 issues En cours pour une limite de 9 : un seul A19, le compte et la limite du texte" 0 "AVIS A19 colonne issues En cours : 10 issues pour une limite de 9" sh -c 'scripts/statuts.sh | grep "^AVIS A19 "'
rm -f .factory.conf
# colonnes non limitées : 10 issues À faire, 10 besoins Spécifié, 10 issues Fait, 10 Abandonnée (issues et besoins)
wp_bs
{ wp_besoins 10 "Spécifié"; wp_besoins 10 "Fait" 11; wp_besoins 10 "À faire" 21; for k in $(seq 31 40); do printf '| F-%02d | B | P1 | Abandonnée | | - | Abandonné : x |\n' "$k"; done; } | dp_backlog
wp_dossier 10 "À faire" F-01 "" "" 70; wp_dossier 10 "Abandonnée" F-01 "" "" 90
verifier "ca04_colonnes_non_limitées : 10 issues À faire, 10 issues Abandonnée, 10 besoins Spécifié, À faire, Fait et Abandonnée : aucun A19 (jamais de clé pour elles)" 0 "" wp_sans_a19
# cartes en erreur : ne comptent pas (issues E11, E14 ; besoins E03, E04)
wp_bs
{ wp_besoins 3 "En cours"; printf '| F-04 | B | P1 | En cours | `docs/prd/p.md` |\n'; printf '| F-05 | B | P1 | En cours | `docs/prd/p.md` | - | |\n| F-05 | B | P1 | En cours | `docs/prd/p.md` | - | |\n'; } | dp_backlog
wp_dossier 3 "En cours" F-01 feat/b "" 70; wp_dossier 3 "En revue" F-01 feat/b oui 80
wp_issue 016-91 F-01 "En cours" feat/b; cp docs/issues/016-91-x.md docs/issues/016-92-x.md  # deux fichiers, même identifiant : E11, aucun des deux ne compte
printf -- '---\nid: 016-93\ntitre: T\nbesoin: F-01\nstatut: En cours\ndepend_de: []\nbranche: feat/b\n---\n' > docs/prd/issue-cible.md; ln -s ../prd/issue-cible.md docs/issues/016-94-x.md # lien symbolique vers une issue En cours : E14, ne compte pas
wp_issue 016-95 F-01 "En revue" feat/b oui; cp docs/issues/016-95-x.md docs/issues/016-96-x.md
verifier "ca04_cartes_en_erreur : issues en double (E11) ou lien symbolique (E14), besoins à ligne illisible (E03) ou en double (E04) au statut limité : non comptées, aucun A19" 0 "" wp_sans_a19
verifier "ca04_cartes_en_erreur : le dépôt contient bien les erreurs E03, E04, E11 et E14 (le cas est réel)" 0 "" test "$(scripts/statuts.sh | grep -c -e '^ERREUR E03 ' -e '^ERREUR E04 ' -e '^ERREUR E11 ' -e '^ERREUR E14 ')" -ge 4

# ca05 : un statut renommé dans la table : la clé est sans effet, sans erreur ; le garde-fou des listes de statuts reste vert
wp_bs
awk -F'|' 'BEGIN { OFS = "|" } { e = $2; gsub(/ /, "", e) } e == "issue" { for (k = 3; k <= NF; k++) if ($k == " En revue ") $k = " Relue " } { print }' factory/scripts/statuts.table > "$racine_tmp/table.neuve" && cp "$racine_tmp/table.neuve" factory/scripts/statuts.table
wp_besoins 1 "En cours" | dp_backlog
wp_dossier 1 "En cours" F-01 feat/b "" 70; wp_dossier 4 "Relue" F-01 feat/b oui 80
echo "STATUTS : 0 erreur(s), 0 avis" > "$racine_tmp/dp.attendu"
verifier "ca05_statut_renommé : quatre issues Relue (En revue renommé dans la table), limite des issues En revue à 3 : aucun A19, aucune erreur, code 0" 0 "" wp_cas 0
a19_copie="$racine_tmp/a19-copie"; rm -rf "$a19_copie"; r6_copie "$a19_copie"
verifier "ca05_garde_fou : le garde-fou de PRD 004 (CA-38) ne trouve aucune liste de statuts dans les scripts de la factory (code ajouté compris)" 0 "" r6_vide r6_garde_scripts "$a19_copie"
# ca06 : aucun appel Git de plus. Dépôts de 3, 12 puis 50 issues En cours à branche déclarée, avec (limite 1) et sans (limite 999) dépassement.
# Les nombres attendus (9, 36, 150) sont ceux de statuts.sh avant ce besoin (1.27.0), relevés avec le même git de comptage sur ce même dépôt.
wp_appels() { # wp_appels <n> <limite des issues En cours> : nombre d'appels Git d'un statuts.sh, et nombre de lignes A19
  garde_git wp_appels || return $?
  wp_bs; wp_besoins 1 "En cours" | dp_backlog; wp_dossier "$1" "En cours" F-01 feat/b "" 70; gd_ add -A; gd_ commit -q -m issues
  pr_shim_git; PATH="$racine_tmp/shim:$PATH" env "FACTORY_WIP_LIMIT_ISSUES_IN_PROGRESS=$2" scripts/statuts.sh > "$racine_tmp/st.out" 2> "$racine_tmp/st.err"
  printf '%s/%s' "$(wc -l < "$racine_tmp/git.args" | tr -d ' ')" "$(grep -c '^AVIS A19 ' "$racine_tmp/st.out")"
}
wp_n="$(wp_appels 3 999) $(wp_appels 3 1) $(wp_appels 12 999) $(wp_appels 12 1) $(wp_appels 50 999) $(wp_appels 50 1)"
verifier "ca06_coût_git : 3, 12 et 50 issues, sans puis avec dépassement : appels Git identiques à ceux d'avant ce besoin (appels/A19 : $wp_n)" 0 "" test "$wp_n" = "9/0 9/1 36/0 36/1 150/0 150/1"
# lecture seule : dépôt riche (erreurs, avis, branches, worktree, fichier modifié, fichier non suivi) avec un dépassement réel
ro_riche
wp_issue 004-79 F-01 "En cours" feat/b; wp_issue 004-80 F-01 "En cours" feat/b
find . -exec touch -h -t 202001010000 {} +
ro_instantane "$racine_tmp/wp.avant"
ro_surveiller_verrou "$racine_tmp/wp.verrou"
env FACTORY_WIP_LIMIT_ISSUES_IN_PROGRESS=1 scripts/statuts.sh > "$racine_tmp/wp.rich" 2>&1; wp_c=$?
sleep 0.1; kill "$ro_veilleur" 2>/dev/null; wait "$ro_veilleur" 2>/dev/null
ro_instantane "$racine_tmp/wp.apres"
verifier "ca06_lecture_seule : le dépôt riche donne un A19 (le dépassement est réel) et des erreurs (code $wp_c)" 0 "" test "$wp_c|$(grep -c '^AVIS A19 colonne issues En cours : 3 issues pour une limite de 1$' "$racine_tmp/wp.rich")" = "1|1"
verifier "ca06_lecture_seule : backlog.md, docs, arbre (dates et sommes), .git (index, refs), worktrees et git status identiques avant et après" 0 "" cmp "$racine_tmp/wp.avant" "$racine_tmp/wp.apres"
verifier "ca06_lecture_seule : aucun index.lock observé pendant l'exécution" 1 "" test -e "$racine_tmp/wp.verrou"
pr_shim_git; PATH="$racine_tmp/shim:$PATH" env FACTORY_WIP_LIMIT_ISSUES_IN_PROGRESS=1 scripts/statuts.sh > /dev/null 2>&1
wp_inconnues="$(awk '{ print $1 }' "$racine_tmp/git.args" | LC_ALL=C sort -u | grep -v -x -e for-each-ref -e cat-file -e rev-parse -e check-ref-format -e show -e log | tr '\n' ' ')"
verifier "ca06_lecture_seule : avec un dépassement, statuts.sh n'emploie que for-each-ref, cat-file, rev-parse, check-ref-format, show et log (hors liste : « ${wp_inconnues:-aucune} »)" 0 "" test -z "$wp_inconnues"
fi
if section "statuts.sh : lecture de la liste de besoins d'une issue et ses erreurs E12 (PRD 023, issue 023-01)" \
  backlog.md docs/issues/ docs/issues/023-7 docs/prd docs/prd/p.md docs/reviews docs/reviews/revue.md marque factory/scripts/dashboard.sh factory/scripts/etat-issues.sh \
  factory/scripts/lib-besoins.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh \
  factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table scripts/dashboard.sh scripts/etat-issues.sh scripts/statuts.sh; then
# li_depot [statut de F-28] : dépôt jetable (bs_depot) dont le backlog a F-28 (PRD présent, statut au choix, « À faire » par défaut) et F-29 (À faire) ; les issues se créent avec bs_issue ou li_issue
li_depot() { bs_depot; printf '%s\n' "| F-28 | B | P1 | ${1:-À faire} | \`docs/prd/p.md\` | |" '| F-29 | B | P1 | À faire | | |' | st_backlog; }
li_issue() { bs_issue "$1" "À faire" "$2" "" none; } # li_issue <id> <valeur brute du champ besoin> : issue À faire, sans PRD ni branche (aucun constat propre)
li_sortie() { scripts/statuts.sh > "$racine_tmp/li.out" 2> "$racine_tmp/li.err"; echo "$?" > "$racine_tmp/li.code"; }

# ca01 : une liste de besoins connus n'est pas une erreur E12
li_depot; li_issue 023-71 '[F-28, F-29]'
st_cas "ca01_liste : « [F-28, F-29] » avec F-28 et F-29 au backlog : aucun E12 (aucun constat)" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT

# ca08 : un identifiant inconnu est signalé seul, les autres comptent
li_depot "Spécifié"; bs_issue 023-71 "En cours" '[F-28, F-99]' feat/b
st_cas "ca08_liste : « [F-28, F-99] » : exactement un E12 pour F-99 ; l'issue compte pour F-28 (E07 de F-28 : issue démarrée)" 1 <<'TXT'
ERREUR E07 besoin F-28 : statut Spécifié en retard : l'issue 023-71 est démarrée
ERREUR E12 issue 023-71 : besoin « F-99 » inconnu du backlog
STATUTS : 2 erreur(s), 0 avis
TXT
bs_issue 023-71 "En cours" 'F-28' feat/b; li_sortie; cp "$racine_tmp/li.out" "$racine_tmp/li.scalaire"
bs_issue 023-71 "En cours" '[F-28, F-99]' feat/b; li_sortie
verifier "ca08_liste : les constats de F-28 (E07) sont ceux de « besoin: F-28 »" 0 "" test "$(grep '^ERREUR E07' "$racine_tmp/li.out")" = "$(grep '^ERREUR E07' "$racine_tmp/li.scalaire")" -a -n "$(grep '^ERREUR E07' "$racine_tmp/li.out")"

# ca09 : plusieurs identifiants inconnus : une ligne E12 chacun, dans l'ordre de la liste
li_depot; li_issue 023-71 '[F-99, F-28, F-98]'
st_cas "ca09_liste : « [F-99, F-28, F-98] » : deux E12, dans l'ordre de la liste (F-99 puis F-98)" 1 <<'TXT'
ERREUR E12 issue 023-71 : besoin « F-99 » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « F-98 » inconnu du backlog
STATUTS : 2 erreur(s), 0 avis
TXT

# ca10 : liste sans identifiant
li_depot; li_issue 023-71 '[]'; li_issue 023-72 '[ , ]'; li_issue 023-73 '[ ]'
st_cas "ca10_liste : « [] », « [ , ] » et « [ ] » : un seul E12 « liste de besoins vide » par issue, aucun autre E12" 1 <<'TXT'
ERREUR E12 issue 023-71 : liste de besoins vide
ERREUR E12 issue 023-72 : liste de besoins vide
ERREUR E12 issue 023-73 : liste de besoins vide
STATUTS : 3 erreur(s), 0 avis
TXT

# ca11 : 64 identifiants distincts au plus
li_depot; { printf '%s\n' '| F-28 | B | P1 | À faire | | |'; for li_n in $(seq 101 165); do printf '| F-%s | B | P1 | À faire | | |\n' "$li_n"; done; } | st_backlog
li_liste() { local li_i li_r="" li_s=""; for li_i in $(seq 101 $((100 + $1))); do li_r="$li_r$li_s F-$li_i"; li_s=","; done; printf '[%s]' "$li_r"; }
li_issue 023-71 "$(li_liste 65)"; li_issue 023-72 "$(li_liste 64)"
st_cas "ca11_liste : 65 identifiants distincts connus = E12 « liste de besoins : plus de 64 identifiants » ; 64 identifiants = aucun E12" 1 <<'TXT'
ERREUR E12 issue 023-71 : liste de besoins : plus de 64 identifiants
STATUTS : 1 erreur(s), 0 avis
TXT
li_depot; { printf '%s\n' '| F-28 | B | P1 | À faire | | |'; for li_n in $(seq 101 165); do printf '| F-%s | B | P1 | À faire | | |\n' "$li_n"; done; } | st_backlog
li_issue 023-71 "[$(li_liste 64 | tr -d '[]'), F-101, F-102, F-103]"
st_cas "ca11_liste : les doublons ne comptent pas (64 distincts + 3 répétés = aucun E12)" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT
li_depot; { printf '%s\n' '| F-28 | B | P1 | À faire | | |'; for li_n in $(seq 101 165); do printf '| F-%s | B | P1 | À faire | | |\n' "$li_n"; done; } | st_backlog
li_issue 023-71 "[F-999, $(li_liste 65 | tr -d '[]')]"
st_cas "ca11_liste : au-delà de 64, les 64 premiers sont retenus (F-999 inconnu en tête : E12 de taille et E12 de F-999 ; F-165, hors des 64 retenus, n'est pas rapproché)" 1 <<'TXT'
ERREUR E12 issue 023-71 : liste de besoins : plus de 64 identifiants
ERREUR E12 issue 023-71 : besoin « F-999 » inconnu du backlog
STATUTS : 2 erreur(s), 0 avis
TXT

# ca12 : doublons, éléments vides et guillemets de bord
li_depot; li_issue 023-71 '[F-28, F-99, F-99, , F-98, F-28]'
st_cas "ca12_liste : doublons et élément vide ignorés sans message : sortie de « [F-28, F-99, F-98] »" 1 <<'TXT'
ERREUR E12 issue 023-71 : besoin « F-99 » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « F-98 » inconnu du backlog
STATUTS : 2 erreur(s), 0 avis
TXT
li_issue 023-71 "['F-28', \"F-29\"]"
st_cas "ca12_liste : « ['F-28', \"F-29\"] » : guillemets de bord retirés, aucun E12" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT
li_issue 023-71 "[ 'F-99' , \"F-98\" ]"
st_cas "ca12_liste : espaces et guillemets de bord retirés de chaque élément inconnu (la valeur citée est l'identifiant seul)" 1 <<'TXT'
ERREUR E12 issue 023-71 : besoin « F-99 » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « F-98 » inconnu du backlog
STATUTS : 2 erreur(s), 0 avis
TXT

# ca13 : liste d'un élément = scalaire, octet pour octet (stdout, stderr, code)
li_depot "Spécifié"; bs_issue 023-71 "En cours" 'F-28' feat/b; li_sortie
cp "$racine_tmp/li.out" "$racine_tmp/li.s.out"; cp "$racine_tmp/li.err" "$racine_tmp/li.s.err"; cp "$racine_tmp/li.code" "$racine_tmp/li.s.code"
bs_issue 023-71 "En cours" '[F-28]' feat/b; li_sortie
verifier "ca13_liste : « [F-28] » et « F-28 » sur le même dépôt : stdout, stderr et code identiques (E07 non vide)" 0 "" test "$(cat "$racine_tmp/li.out" "$racine_tmp/li.err" "$racine_tmp/li.code" | cksum)" = "$(cat "$racine_tmp/li.s.out" "$racine_tmp/li.s.err" "$racine_tmp/li.s.code" | cksum)" -a -s "$racine_tmp/li.s.out" -a "$(grep -c '^ERREUR E07 besoin F-28' "$racine_tmp/li.out")" = 1

# ca14 : valeur sans crochets (ou crochet non fermé) : scalaire lu comme avant
li_depot; li_issue 023-71 '[F-28, F-29'; li_issue 023-72 'F-28, F-29'; li_issue 023-73 ''; li_issue 023-74 'F-28]'
st_cas "ca14_scalaire : « [F-28, F-29 », « F-28, F-29 », vide et « F-28] » restent des scalaires inconnus (texte et espaces d'avant)" 1 <<'TXT'
ERREUR E12 issue 023-71 : besoin « [F-28, F-29 » inconnu du backlog
ERREUR E12 issue 023-72 : besoin « F-28, F-29 » inconnu du backlog
ERREUR E12 issue 023-73 : besoin «  » inconnu du backlog
ERREUR E12 issue 023-74 : besoin « F-28] » inconnu du backlog
STATUTS : 4 erreur(s), 0 avis
TXT

# cs01 : éléments hostiles lus comme du texte
li_depot
li_hostiles=('$(touch${IFS}marque)' '`touch${IFS}marque`' '*' '.*' 'F-28;touch${IFS}marque' '--help' 'F-*')
li_issue 023-71 "[F-28, $(printf '%s, ' "${li_hostiles[@]}")F-29]"
st_cas "cs01_liste : éléments « \$(…) », « \`…\` », « * », « .* », « F-28;… », « --help » et « F-* » : un E12 chacun (valeur littérale), F-28 et F-29 reconnus" 1 <<'TXT'
ERREUR E12 issue 023-71 : besoin « $(touch${IFS}marque) » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « `touch${IFS}marque` » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « * » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « .* » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « F-28;touch${IFS}marque » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « --help » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « F-* » inconnu du backlog
STATUTS : 7 erreur(s), 0 avis
TXT
scripts/dashboard.sh --sortie "$racine_tmp/li.html" > /dev/null 2>&1
verifier "cs01_liste : ni le contrôle ni le dashboard n'ont lancé de commande (fichier « marque » absent, un seul « F-28 » reconnu : « F-* » ne désigne pas F-28)" 0 "" test ! -e marque

# cs02 : contrôles, séparateurs internes et très longue valeur neutralisés
li_depot
li_long="$(printf 'y%.0s' $(seq 1 10000))"
li_issue 023-71 "[F-28, a"$'\r'"ERREUR E99 forgé"$'\033'"[31m, b"$'\036'"c"$'\037'"d, $li_long]"
li_sortie
verifier "cs02_liste : code 1, sortie d'erreur vide, trois E12 et le récapitulatif (aucune ligne forgée), aucun caractère de contrôle" 0 "" test "$(cat "$racine_tmp/li.code")|$(wc -c < "$racine_tmp/li.err" | tr -d ' ')|$(wc -l < "$racine_tmp/li.out" | tr -d ' ')|$(LC_ALL=C grep -a -c "$(printf '[\001-\037\177]')" "$racine_tmp/li.out")" = "1|0|4|0"
verifier_exact "cs02_liste : valeurs neutralisées (CR = espace, ESC et séparateurs retirés) et valeur de 10 000 caractères tronquée à 120 caractères suivis de « … »" 0 "ERREUR E12 issue 023-71 : besoin « a ERREUR E99 forgé[31m » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « bcd » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « $(printf 'y%.0s' $(seq 1 120))… » inconnu du backlog
STATUTS : 3 erreur(s), 0 avis" cat "$racine_tmp/li.out"

# cs05 : comparaison littérale, jamais par préfixe ni sous-chaîne
li_depot
li_issue 023-71 '[F-2, F-28, F-280, f-28, F-2 8, -F-28]'
st_cas "cs05_liste : seul l'identifiant égal octet pour octet à une ligne du backlog est reconnu (F-2, F-280, f-28, « F-2 8 » et « -F-28 » inconnus ; F-28 reconnu)" 1 <<'TXT'
ERREUR E12 issue 023-71 : besoin « F-2 » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « F-280 » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « f-28 » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « F-2 8 » inconnu du backlog
ERREUR E12 issue 023-71 : besoin « -F-28 » inconnu du backlog
STATUTS : 5 erreur(s), 0 avis
TXT
fi
if section "statuts.sh : une issue qui liste un besoin compte pour lui dans tous les contrôles (PRD 023, issue 023-02)" \
  backlog.md docs/issues/ docs/issues/001-01-x.md docs/issues/001-02-x.md docs/issues/023-82-x.md 'docs/issues/023-*' docs/prd docs/prd/p.md docs/prd/q.md docs/reviews docs/reviews/revue.md docs/prd/001-m.md factory/scripts/lib-besoins.sh factory/scripts/statuts.sh factory/scripts/dashboard.sh factory/scripts/consigner.sh \
  factory/scripts/etat-issues.sh factory/scripts/couverture-prd.sh factory/scripts/fin-issue.sh factory/scripts/tests/golden/ca25-sorties.txt scripts/statuts.sh scripts/dashboard.sh scripts/etat-issues.sh scripts/consigner.sh scripts/couverture-prd.sh scripts/fin-issue.sh; then
# ms_depot <statut de F-28> <statut de F-29> [PRD de F-29] : dépôt jetable (bs_depot) dont le backlog a F-28 (p.md) et F-29 (p.md par défaut) aux statuts donnés ; feat/b est fusionnée dans develop, feat/nf ne l'est pas
ms_depot() {
  bs_depot
  printf '%s\n' "| F-28 | B | P1 | $1 | \`docs/prd/p.md\` | $([ "$1" = Abandonnée ] && echo Abandonné) |" "| F-29 | B | P1 | $2 | \`${3:-docs/prd/p.md}\` | $([ "$2" = Abandonnée ] && echo Abandonné) |" | st_backlog
}

# ca02 : F-29, secondaire, est justifié par l'issue Fait fusionnée qui le liste
ms_depot Fait Fait; bs_issue 023-81 Fait '[F-28, F-29]' feat/b
st_cas "ca02_secondaire : F-28 et F-29 à Fait, une issue Fait fusionnée [F-28, F-29] : aucun E08 ni E07 pour F-29 (aucun constat)" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT

# ca03 : F-29 Fait, seule issue qui le liste À faire
ms_depot "À faire" Fait; bs_issue 023-81 "À faire" '[F-28, F-29]' "" none
st_cas "ca03_secondaire : F-29 à Fait et une seule issue [F-28, F-29] À faire : E08 « aucune issue Fait » pour F-29" 1 <<'TXT'
ERREUR E08 besoin F-29 : statut Fait non justifié : aucune issue Fait
STATUTS : 1 erreur(s), 0 avis
TXT

# ca04 : F-29 Spécifié, issue En cours qui le liste (branche retenue) : en retard comme F-28
ms_depot Spécifié Spécifié; bs_issue 023-81 "En cours" '[F-28, F-29]' feat/b
st_cas "ca04_secondaire : issue [F-28, F-29] En cours (branche feat/b) : E07 « l'issue 023-81 est démarrée » pour F-28 et pour F-29" 1 <<'TXT'
ERREUR E07 besoin F-28 : statut Spécifié en retard : l'issue 023-81 est démarrée
ERREUR E07 besoin F-29 : statut Spécifié en retard : l'issue 023-81 est démarrée
STATUTS : 2 erreur(s), 0 avis
TXT

# ca05 : F-29 En cours, deux issues qui le listent
ms_depot Fait "En cours"; bs_issue 023-81 Fait '[F-28, F-29]' feat/b; bs_issue 023-82 "En cours" 'F-29' feat/b
st_cas "ca05_secondaire : F-29 En cours, une issue Fait fusionnée et une En cours : aucun E07 ni E08 pour F-29" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT
bs_issue 023-82 Fait 'F-29' feat/b
st_cas "ca05_secondaire : l'autre issue passée Fait fusionnée : E07 « toutes les issues sont Fait et fusionnées dans develop (attendu : Fait) »" 1 <<'TXT'
ERREUR E07 besoin F-29 : statut En cours en retard : toutes les issues sont Fait et fusionnées dans develop (attendu : Fait)
STATUTS : 1 erreur(s), 0 avis
TXT
bs_issue 023-82 Fait 'F-29' feat/nf
st_cas "ca05_secondaire : l'autre issue Fait non fusionnée : E07 « toutes les issues sont Fait (attendu : En revue) »" 1 <<'TXT'
ERREUR E07 besoin F-29 : statut En cours en retard : toutes les issues sont Fait (attendu : En revue)
STATUTS : 1 erreur(s), 0 avis
TXT

# ca06 : issue listée Fait, branche non fusionnée
ms_depot "En revue" Fait; bs_issue 023-81 Fait '[F-28, F-29]' feat/nf
st_cas "ca06_secondaire : F-29 à Fait, issue listée Fait dont la branche n'est pas fusionnée : E08 « la branche de l'issue 023-81 n'est pas fusionnée dans develop »" 1 <<'TXT'
ERREUR E08 besoin F-29 : statut Fait non justifié : la branche de l'issue 023-81 n'est pas fusionnée dans develop
STATUTS : 1 erreur(s), 0 avis
TXT

# ca07 : F-29 En revue, une issue listée En cours
ms_depot "À faire" "En revue"; bs_issue 023-81 Fait 'F-29' feat/b; bs_issue 023-82 "En cours" '[F-28, F-29]' feat/b
st_cas "ca07_secondaire : F-29 En revue, une issue listée Fait et une En cours : A12 « toutes les issues ne sont pas Fait » (et E07 de F-28, démarrée)" 1 <<'TXT'
ERREUR E07 besoin F-28 : statut À faire en retard : l'issue 023-82 est démarrée
AVIS A12 besoin F-29 : statut En revue en avance : toutes les issues ne sont pas Fait
STATUTS : 1 erreur(s), 1 avis
TXT

# ca15 : un avis A15 par besoin listé Abandonné
ms_depot "En cours" Abandonnée; bs_issue 023-81 "En cours" '[F-28, F-29]' feat/b
st_cas "ca15_secondaire : F-29 Abandonnée (raison) et issue [F-28, F-29] En cours : A15 pour F-29, aucun pour F-28" 0 <<'TXT'
AVIS A15 besoin F-29 : Abandonnée alors que l'issue 023-81 est En cours
STATUTS : 0 erreur(s), 1 avis
TXT

# ca16 : une issue Abandonnée n'est comptée pour aucun de ses besoins
ms_depot "À faire" Fait; bs_issue 023-81 "À faire" '[F-28, F-29]' "" none; bs_issue 023-82 Abandonnée '[F-28, F-29]' "" none "- 2026-12-08 : Abandonnée (raison)."
ms_sans="$(scripts/statuts.sh 2>&1)"
rm docs/issues/023-82-x.md
verifier "ca16_secondaire : l'issue [F-28, F-29] Abandonnée ne change aucun constat (E08 « aucune issue Fait » identique avec et sans elle)" 0 "" test "$ms_sans" = "$(scripts/statuts.sh 2>&1)" -a "$(grep -c '^ERREUR E08 besoin F-29 : statut Fait non justifié : aucune issue Fait$' <<< "$ms_sans")" = 1

# ca17 : A14 compare le PRD au seul besoin principal
ms_depot "À faire" "À faire" docs/prd/q.md; bs_issue 023-81 "À faire" '[F-28, F-29]' "" docs/prd/p.md
st_cas "ca17_secondaire : PRD de l'issue listé pour F-28 (principal), pas pour F-29 : aucun A14" 0 <<'TXT'
STATUTS : 0 erreur(s), 0 avis
TXT
bs_issue 023-81 "À faire" '[F-28, F-29]' "" docs/prd/q.md
st_cas "ca17_secondaire : PRD de l'issue absent de la colonne PRD du principal F-28 : A14 une seule fois, nommant F-28 (F-29 le liste mais n'est pas le principal)" 0 <<'TXT'
AVIS A14 issue 023-81 : PRD docs/prd/q.md non listé dans le backlog pour le besoin F-28
STATUTS : 0 erreur(s), 1 avis
TXT

# ca25 : sur un dépôt dont toutes les issues ont un besoin scalaire (ou une valeur sans crochets), les sorties sont celles d'avant le besoin, octet pour octet (référence figée :
# tests/golden/ca25-sorties.txt, produite par la version précédente, 7bda7ef). ms_sorties_ca25 : dépôt déterministe ; écrit sur la sortie standard statuts.sh (stdout, stderr, code), le corps
# du dashboard (sans date, hash de commit, âge et débit hebdomadaire remplacés (ils dépendent de la date du jour)), etat-issues.sh et les consignations demarrer, en-revue et besoin en-cours.
ms_sorties_ca25() {
  garde_ecriture ms_sorties_ca25 || return $?
  export GIT_AUTHOR_DATE="2026-11-18T10:00:00+0000" GIT_COMMITTER_DATE="2026-11-18T10:00:00+0000"
  bs_depot
  gd_ config user.name t; gd_ config user.email t@t; gd_ config commit.gpgsign false
  printf '%s\n' '| F-01 | Premier | P1 | Spécifié | `docs/prd/p.md` | |' '| F-02 | Second | P2 | Spécifié | `docs/prd/p.md` | |' '| F-03 | Troisième | P2 | En cours | `docs/prd/p.md` | |' \
    '| F-04 | Quatrième | P3 | En revue | `docs/prd/p.md` | |' '| F-05 | Cinquième | P1 | Fait | `docs/prd/p.md` | |' '| F-06 | Sixième | P1 | Fait | `docs/prd/q.md` | |' \
    '| F-07 | Septième | P3 | Abandonnée | | Abandonné par l utilisateur |' '| F-08 | Huitième | P3 | En cours | | |' | st_backlog
  bs_issue 023-01 "À faire" F-01 "" none
  bs_issue 023-02 "En cours" F-02 feat/b docs/prd/q.md
  bs_issue 023-03 "En cours" F-03 feat/b
  bs_issue 023-04 "En revue" F-04 feat/b
  bs_issue 023-05 Fait F-05 feat/b
  bs_issue 023-06 Fait F-06 feat/nf
  bs_issue 023-07 "En cours" F-07 feat/b
  bs_issue 023-08 "À faire" "" "" none
  bs_issue 023-09 "À faire" "F-99" "" none
  bs_issue 023-10 "À faire" "F-01, F-03" "" none
  bs_issue 023-11 "À faire" "[a-z" "" none
  bs_issue 023-12 "En cours" '"F-03"' feat/b
  bs_issue 023-13 Abandonnée F-01 "" none "- 2026-12-08 : Abandonnée (raison)."
  gd_ add -A; gd_ commit -qm fixtures
  printf '== statuts\n'; scripts/statuts.sh 2>&1; printf 'code %s\n' "$?"
  scripts/dashboard.sh --sortie "$racine_tmp/ca25.html" >/dev/null 2>&1
  printf '== dashboard\n'; sed -n '/^<body>/,$p' "$racine_tmp/ca25.html" | grep -v '^<p>Généré le ' | sed -E 's/dernier commit : [0-9a-f]+ du/dernier commit : HASH du/; s/âge : [0-9]+ j/âge : N j/; s/(d.abord\)) : .* \(total [0-9]+\)/\1 : DEBIT/'
  printf '== etat-issues\n'; scripts/etat-issues.sh
  gd_ checkout -q -b feat/023-01-x
  printf '== consigner\n'; scripts/consigner.sh demarrer 023-01 feat/023-01-x 2>&1 | sed -E 's/\([0-9a-f]{7,}\)/(SHA)/'
  scripts/consigner.sh en-revue 023-01 2>&1 | sed -E 's/\([0-9a-f]{7,}\)/(SHA)/'
  scripts/consigner.sh besoin F-02 en-cours 2>&1 | sed -E 's/\([0-9a-f]{7,}\)/(SHA)/'
  git log --format=%s develop..HEAD; git show --stat --format= HEAD
  unset GIT_AUTHOR_DATE GIT_COMMITTER_DATE
}
ms_sorties_ca25 > "$racine_tmp/ca25.sorties" 2> "$racine_tmp/ca25.erreurs"
verifier "ca25_non_regression : statuts.sh (stdout, stderr, code), page du dashboard (hors date), etat-issues.sh et consigner.sh sur un dépôt à besoins scalaires : identiques octet pour octet à la version précédente (golden/ca25-sorties.txt)" 0 "" cmp "$ici/golden/ca25-sorties.txt" "$racine_tmp/ca25.sorties"

# ca26 : etat-issues.sh, fin-issue.sh et couverture-prd.sh ne lisent pas le champ besoin : une issue à liste de besoins donne la sortie de la même issue à besoin scalaire (principal seul)
ms_trois() { # ms_trois : sorties (hash de commit masqué) de etat-issues.sh, couverture-prd.sh et fin-issue.sh dans le projet courant
  scripts/etat-issues.sh 2>&1; printf 'code %s\n' "$?"
  scripts/couverture-prd.sh docs/prd/001-m.md 2>&1; printf 'code %s\n' "$?"
  FACTORY_REUSE_SUITE_RESULT=no scripts/fin-issue.sh 001-01 2>&1 | sed -E 's/[0-9a-f]{7,40}/SHA/g'; printf 'code %s\n' "${PIPESTATUS[0]}"
}
ms_p="$(nouveau_projet)"; cd "$ms_p" || exit 1
git init -q .; printf 'args.txt\n' > .gitignore; mkdir -p docs/prd; printf -- '- **CA-10** x\n- **CA-11** y\n' > docs/prd/001-m.md
issue_id "$ms_p" 001-01 "En cours" docs/prd/001-m.md "[CA-10]" "[]"; issue_id "$ms_p" 001-02 "En cours" docs/prd/001-m.md "[CA-11]" "[]"
sed -i.bak 's/^statut:/besoin: F-28\nstatut:/' docs/issues/001-01-x.md docs/issues/001-02-x.md; rm docs/issues/*.bak
fin_projet "echo '[INFO] Tests run: 7, Failures: 0, Errors: 0, Skipped: 0'"
ms_trois > "$racine_tmp/ms.scalaire"
sed -i.bak 's/^besoin: F-28$/besoin: [F-28, F-29, F-30]/' docs/issues/001-01-x.md docs/issues/001-02-x.md; rm docs/issues/*.bak; commit_tout
ms_trois > "$racine_tmp/ms.liste"
verifier "ca26_scripts_inchanges : etat-issues.sh, couverture-prd.sh et fin-issue.sh : sortie et code identiques avec « besoin: [F-28, F-29, F-30] » et « besoin: F-28 » (fin-issue.sh : FIN-ISSUE OK présent)" 0 "" test -s "$racine_tmp/ms.scalaire" -a "$(grep -c '^FIN-ISSUE OK 001-01 SHA' "$racine_tmp/ms.scalaire")" = 1 -a "$(cat "$racine_tmp/ms.scalaire" | cksum)" = "$(cat "$racine_tmp/ms.liste" | cksum)"

# cs04 : coût. 300 issues dont chacune liste 64 besoins d'un backlog de 200 besoins, contre 300 issues à besoin scalaire sur le même backlog : même ordre de durée, aucun appel Git de plus.
# ms_volume <largeur> : dépôt jetable, 200 besoins (un tiers Fait, le reste En cours), 300 issues (un tiers Fait fusionnées, un tiers En cours, un tiers À faire) listant <largeur> besoins distincts
ms_volume() {
  garde_ecriture ms_volume || return $?
  bs_depot
  awk -v w="$1" -v c="$bs_c" 'BEGIN {
    f = "backlog.md"; print "# Backlog\n\n## Besoins fonctionnels\n\n| ID | Besoin | Priorité | Statut | PRD | Décisions |\n|----|--------|----------|--------|-----|-----------|" > f
    for (b = 1; b <= 200; b++) printf "| F-%03d | B | P1 | %s | `docs/prd/p.md` | |\n", b, (b % 3 == 0 ? "Fait" : "En cours") > f
    close(f)
    for (i = 1; i <= 300; i++) {
      s = (i % 3 == 0 ? "Fait" : (i % 3 == 1 ? "En cours" : "À faire"))
      if (w == 1) liste = sprintf("F-%03d", (i % 200) + 1)
      else { liste = "["; for (k = 0; k < w; k++) liste = liste (k ? ", " : "") sprintf("F-%03d", ((i + k) % 200) + 1); liste = liste "]" }
      g = sprintf("docs/issues/023-%04d-x.md", i)
      printf "---\nid: 023-%04d\ntitre: T\nbesoin: %s\nprd: docs/prd/p.md\nstatut: %s\ndepend_de: []\ncriteres: [CA-01]\nbranche: %s\ncommits: [%s]\nrevue:%s\n---\n\n## Objectif\nx\n\n## Notes\n%s\n", \
        i, liste, s, (s == "À faire" ? "" : "feat/b"), (s == "Fait" ? c : ""), (s == "Fait" ? " docs/reviews/revue.md" : ""), (s == "Fait" ? sprintf("- `FIN-ISSUE OK 023-%04d abc1234 : 1 test`", i) : "") > g
      close(g)
    }
  }'
}
# Les deux projets sont préparés une fois, puis mesurés en alternance (PRD 040, RG-09) : scalaire, liste, trois fois ; la meilleure durée de chacun.
ms_volume 1; ms_dir1="$PWD"
ms_volume 64; ms_dir64="$PWD"
pr_shim_git
ms_lancer() { # ms_lancer <projet> : statuts.sh avec le git de comptage, sous une limite de sécurité de 300 s ; appels Git dans $ms_git, récapitulatif dans $ms_recap
  cd "$1" || return 1; : > "$racine_tmp/git.args"
  PATH="$racine_tmp/shim:$PATH" borne_groupe 300 scripts/statuts.sh > "$racine_tmp/ms.out" 2> "$racine_tmp/ms.err"
  local c=$?
  ms_git="$(wc -l < "$racine_tmp/git.args" | tr -d ' ')"; ms_recap="$(tail -1 "$racine_tmp/ms.out")"
  [ ! -s "$racine_tmp/ms.err" ] || ms_erreurs=oui
  return "$c"
}
ms_scalaire() { ms_lancer "$ms_dir1"; local c=$?; ms_g1=$ms_git; return "$c"; }
ms_liste() { ms_lancer "$ms_dir64"; local c=$?; ms_g64=$ms_git; ms_r64=$ms_recap; return "$c"; }
ms_erreurs=""
chrono_alterne ms_scalaire ms_liste; ms_d1=$chrono_a; ms_d64=$chrono_b; ms_codes=$chrono_codes
echo "  mesure C-03 : 300 issues, 200 besoins : scalaire $ms_d1 ms ($ms_g1 appels Git), listes de 64 besoins $ms_d64 ms ($ms_g64 appels Git), rapport $((ms_d64 * 100 / ms_d1)) centièmes (seuil 300)"
verifier "cs04_liste (ca10_c03) : 300 issues de 64 besoins : $ms_d64 ms, au plus 3 fois les $ms_d1 ms des issues scalaires, sans erreur de sortie, récapitulatif présent (codes $ms_codes)" 0 "" test "$ms_d64" -le $((3 * ms_d1)) -a "$ms_codes" = 111111 -a -z "$ms_erreurs" -a "${ms_r64#STATUTS : }" != "$ms_r64"
verifier "cs04_liste : aucun appel Git de plus pour les listes de 64 besoins ($ms_g64) que pour les issues scalaires ($ms_g1)" 0 "" test "$ms_g64" -le "$ms_g1" -a "$ms_g1" -gt 0
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
