#!/usr/bin/env bash
# Bibliothèque partagée (à sourcer, pas à exécuter) : besoins de backlog.md pour scripts/statuts.sh (PRD 004, RG-04, RG-06, RG-08 et RG-14 à RG-19).
# Compatible bash 3.2 (macOS). Suppose lib-issues.sh (table des statuts) et lib-constats.sh (constat_neutraliser, constat_ajouter) déjà sourcées.
# Tout ce qui est lu (cellules du backlog) est une donnée non fiable : jamais évaluée, jamais utilisée comme motif ou comme option, neutralisée avant d'entrer dans un message.

# Besoins lus dans backlog.md (tableaux parallèles remplis par controle_besoins, un élément par ligne du tableau, dans l'ordre ; rang = indice + 1) :
#   bes_types      R (ligne lisible) ou L (nombre de colonnes différent de l'en-tête)
#   bes_ids, bes_statuts, bes_prds (cellule PRD), bes_decisions, bes_chemins (chemins docs/prd/<nom>.md de la cellule PRD, séparés par une espace)
#   bes_etats      controlee (identifiant unique, statut connu : seules ces lignes reçoivent les autres constats) ou ignoree
#   bes_dep_trop, bes_deps   colonne « Dépend de » : 1 si la cellule a plus de 64 identifiants (0 sinon) ; les 64 premiers identifiants distincts, séparés par DEP_SEP (PRD 011, RG-02 et RG-06)
bes_table=0; bes_types=(); bes_ids=(); bes_statuts=(); bes_prds=(); bes_decisions=(); bes_chemins=(); bes_etats=(); bes_dep_trop=(); bes_deps=()
DEP_SEP=$'\036'

# BESOINS_AWK_DEPENDANCES : fonction awk partagée par besoins_lire et le dashboard (une seule lecture de la cellule « Dépend de », PRD 011, RG-02 et RG-06).
# dependances(<cellule>) met dans dliste les identifiants de la cellule (vide ou « - » = aucun ; séparateur « , » ; espaces de bord retirés ; éléments vides et répétés
# ignorés ; ordre conservé), 64 au plus, séparés par 0x1E (DEP_SEP) ; dtrop = 1 s'il y en a plus de 64 ; ndep = leur nombre. La cellule ne doit contenir ni 0x1E ni 0x1F
# (l'appelant les remplace). Les identifiants ne sont que des clés de texte : jamais des motifs.
BESOINS_AWK_DEPENDANCES='
    function dependances(cellule,   t, parts, m, k, e, vus) {
      dtrop = 0; dliste = ""; ndep = 0; t = cellule; gsub(/^[[:space:]]+|[[:space:]]+$/, "", t)
      if (t == "" || t == "-") return
      m = split(t, parts, ","); split("", vus)
      for (k = 1; k <= m; k++) {
        e = parts[k]; gsub(/^[[:space:]]+|[[:space:]]+$/, "", e); if (e == "" || (e in vus)) continue
        if (ndep == 64) { dtrop = 1; return }
        vus[e] = 1; ndep++; dliste = dliste (ndep > 1 ? "\036" : "") e
      }
    }'

# BESOINS_AWK_CELLULES : fonctions awk partagées par besoins_lire, besoins_ids_connus et decisions_lire (une seule lecture des cellules d'une ligne de tableau).
# cellules(<ligne>) met dans nc le nombre de cellules et dans c[1..nc] les cellules sans espaces de bord, « \| » lu comme une barre littérale ; trim(<texte>) retire les espaces de bord.
BESOINS_AWK_CELLULES='
    function trim(x) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", x); return x }
    function cellules(ligne,   k) {
      gsub(/[\036\037]/, "\357\277\275", ligne) # 0x1F sépare les enregistrements et 0x1E les dépendances : une cellule qui en contient ne peut pas passer pour valide (U+FFFD à la place)
      gsub(/\\\|/, "\001", ligne)
      sub(/^[[:space:]]*\|/, "", ligne); sub(/\|[[:space:]]*$/, "", ligne)
      nc = split(ligne, c, "|")
      for (k = 1; k <= nc; k++) { c[k] = trim(c[k]); gsub(/\001/, "|", c[k]) }
    }'

# besoins_lire : lit le premier tableau de backlog.md dont l'en-tête a les colonnes ID, Statut et PRD (RG-04), colonnes repérées par leur nom, cellules sans espaces de bord,
# « \| » = barre littérale. Une ligne par enregistrement, champs séparés par CONSTAT_SEP :
#   N                                                       aucun tableau reconnu
#   H <colonnes> <ligne d'en-tête> <col ID> <col Statut> <col PRD> <col Décisions>
#                                                           une fois, avant les lignes : nombre de colonnes, numéro (dans le fichier) de la ligne d'en-tête, rang (à partir de 1) de chaque colonne
#                                                           repérée par son nom (0 si « Décisions » manque) ; sert aux écritures de consigner.sh (jamais d'autre lecteur du backlog)
#   L <id>                                                  ligne dont le nombre de colonnes diffère de l'en-tête ; suivi de 7 champs vides puis du numéro de ligne
#   R <id> <statut> <doublon> <PRD> <Décisions> <chemins> <trop> <dépendances> <ligne>
#                                                           ligne lisible ; doublon = 1 sur la première ligne d'un identifiant qui revient, 2 sur les suivantes ;
#                                                           chemins = les chemins docs/prd/<nom>.md de la cellule PRD (64 au plus), séparés par une espace ;
#                                                           dépendances = les identifiants de la colonne « Dépend de » (repérée par son nom, la première si le nom revient ; vide ou « - » = aucun ;
#                                                           séparateur « , », éléments vides et répétés ignorés, ordre conservé), 64 au plus, séparés par DEP_SEP ; trop = 1 s'il y en a plus de 64 ;
#                                                           ligne = numéro de la ligne dans le fichier
# Une ligne sans identifiant n'est pas un besoin (comme dans le dashboard). Les valeurs ne sont qu'imprimées : jamais évaluées ni utilisées comme motif.
# Un chemin de PRD est une suite maximale de caractères [A-Za-z0-9._/-] de la forme docs/prd/<nom>.md : ni précédée ni suivie d'un caractère de chemin (comme RG-11).
besoins_lire() {
  LC_ALL=C awk -v OFS="$CONSTAT_SEP" "$BESOINS_AWK_DEPENDANCES$BESOINS_AWK_CELLULES"'
    function chemins(cellule,   mots, nm, k, liste, nl) {
      nm = split(cellule, mots, "[^A-Za-z0-9._/-]+"); liste = ""; nl = 0
      for (k = 1; k <= nm && nl < 64; k++)
        if (mots[k] ~ /^docs\/prd\/[A-Za-z0-9._-]+\.md$/) { liste = liste (nl ? " " : "") mots[k]; nl++ }
      return liste
    }
    BEGIN { NUL = sprintf("%c", 0) } # vide sous awk BWK (qui coupe déjà la ligne au NUL), un octet sous gawk et mawk
    length(NUL) == 1 && (p = index($0, NUL)) > 0 { $0 = substr($0, 1, p - 1) } # un NUL coupe la ligne, quel que soit l awk (cs01)
    etat == 1 && $0 !~ /^[[:space:]]*\|/ { exit }
    $0 ~ /^[[:space:]]*\|/ {
      cellules($0)
      if (etat == 0) {
        ii = 0; is = 0; ip = 0; id_ = 0; idd = 0
        for (k = 1; k <= nc; k++) { if (c[k] == "ID") ii = k; if (c[k] == "Statut") is = k; if (c[k] == "PRD") ip = k; if (c[k] == "Décisions") id_ = k; if (c[k] == "Dépend de" && !idd) idd = k }
        if (ii && is && ip) { etat = 1; ncol = nc; hl = NR }
        next
      }
      sep = 1; for (k = 1; k <= nc; k++) if (c[k] !~ /^:?-+:?$/) sep = 0
      if (sep) next
      id = (ii <= nc ? c[ii] : ""); if (id == "") next
      n++; rline[n] = NR; rtype[n] = (nc == ncol ? "R" : "L"); rid[n] = id; rst[n] = (is <= nc ? c[is] : "")
      rprd[n] = (ip <= nc ? c[ip] : ""); rdec[n] = (id_ && id_ <= nc ? c[id_] : ""); rchem[n] = chemins(rprd[n])
      dependances(idd && idd <= nc ? c[idd] : ""); rtrop[n] = dtrop; rdep[n] = dliste
      if (nc == ncol) fois[id]++
    }
    END {
      if (etat == 0) { print "N"; exit }
      print "H", ncol, hl, ii, is, ip, id_
      for (k = 1; k <= n; k++) {
        if (rtype[k] == "L") { print "L", rid[k], "", "", "", "", "", "", "", rline[k]; continue }
        dup = (fois[rid[k]] > 1) ? ((rid[k] in vu) ? 2 : 1) : 0; vu[rid[k]] = 1
        print "R", rid[k], rst[k], dup, rprd[k], rdec[k], rchem[k], rtrop[k], rdep[k], rline[k]
      }
    }
  ' backlog.md
}

# besoins_ids_connus : les identifiants (un par ligne) de la colonne ID de chaque tableau de backlog.md dont l'en-tête a les colonnes ID et Statut (besoins fonctionnels et non
# fonctionnels), lignes de séparation exclues. Lecture seule ; les valeurs ne sont qu'imprimées (consigner.sh decision).
besoins_ids_connus() {
  LC_ALL=C awk "$BESOINS_AWK_CELLULES"'
    $0 !~ /^[[:space:]]*\|/ { etat = 0; next }
    {
      cellules($0)
      if (etat == 0) { ii = 0; is = 0; for (k = 1; k <= nc; k++) { if (c[k] == "ID") ii = k; if (c[k] == "Statut") is = k } etat = (ii && is) ? 1 : 2; next }
      if (etat != 1) next
      sep = 1; for (k = 1; k <= nc; k++) if (c[k] !~ /^:?-+:?$/) sep = 0
      if (!sep && ii <= nc && c[ii] != "") print c[ii]
    }' backlog.md
}

# decisions_lire : le premier tableau de backlog.md dont l'en-tête a les colonnes ID, Date, Décision et Besoin (repérées par leur nom) et que suit une ligne de séparation (D-88).
# Une seule ligne sur la sortie, champs séparés par CONSTAT_SEP :
#   N                                                       aucun tel tableau
#   T <colonnes> <col ID> <col Date> <col Décision> <col Besoin> <plus grand numéro> <ligne>
#                                                           nombre de colonnes de l'en-tête et rang de chaque colonne ; plus grand numéro D-<n> de la colonne ID (0 s'il n'y en a pas ;
#                                                           les numéros de plus de 9 chiffres sont ignorés) ; ligne = numéro, dans le fichier, de la ligne qui le porte (la première s'il y en a
#                                                           plusieurs), ou de la ligne de séparation s'il n'y en a pas : la nouvelle décision s'insère juste après
decisions_lire() {
  LC_ALL=C awk -v OFS="$CONSTAT_SEP" "$BESOINS_AWK_CELLULES"'
    function separation(   k, s) { s = 1; for (k = 1; k <= nc; k++) if (c[k] !~ /^:?-+:?$/) s = 0; return s }
    etat == 3 && $0 !~ /^[[:space:]]*\|/ { exit }
    $0 !~ /^[[:space:]]*\|/ { etat = 0; next }
    {
      cellules($0)
      if (etat == 0) {
        ci = 0; cd = 0; ce = 0; cb = 0
        for (k = 1; k <= nc; k++) { if (c[k] == "ID") ci = k; if (c[k] == "Date") cd = k; if (c[k] == "Décision") ce = k; if (c[k] == "Besoin") cb = k }
        etat = (ci && cd && ce && cb) ? 1 : 2; ncol = nc; next
      }
      if (etat == 1) { if (separation()) { etat = 3; sepl = NR; ligne = NR; max = 0 } else etat = 2; next }
      if (etat != 3 || separation()) next
      if (ci <= nc && c[ci] ~ /^D-[0-9]+$/ && length(c[ci]) <= 11) { v = substr(c[ci], 3) + 0; if (v > max || max == 0 && ligne == sepl) { max = v; ligne = NR } }
    }
    END { if (etat == 3) print "T", ncol, ci, cd, ce, cb, max, ligne; else print "N" }' backlog.md
}

# backlog_fin_conserver <sortie> : si backlog.md ne finit pas par un saut de ligne, le fichier de sortie n'en reçoit pas non plus (awk en ajoute un à la dernière ligne).
backlog_fin_conserver() {
  [ -z "$(tail -c 1 backlog.md)" ] || { head -c "$(($(wc -c < "$1") - 1))" "$1" > "$1.fin" && cat "$1.fin" > "$1" && rm -f "$1.fin"; }
}

# besoins_cellules_ecrire <sortie> <ligne> <colonne> <valeur> [<colonne> <valeur>]... : écrit dans <sortie> le contenu de backlog.md où seules les cellules nommées de la ligne <ligne> changent
# (rangs de colonne de besoins_lire). Une valeur « =<texte> » remplace la cellule ; « +<texte> » l'ajoute à sa fin, après « ; » (sans « ; » si la cellule est vide ou vaut « - », qu'elle remplace).
# Le contenu d'une cellule change entre ses deux barres, une espace de chaque côté ; barres, espaces de bord de ligne et tout autre octet restent ceux du fichier (« \| » compris, comme besoins_lire).
# <texte> est déjà neutralisé par l'appelant, ses barres écrites « \| ». Valeurs transmises par l'environnement : jamais lues comme du code ni comme des échappements.
besoins_cellules_ecrire() {
  local sortie="$1" ligne="$2" cols="" vals=""; shift 2
  while [ $# -ge 2 ]; do cols="$cols${cols:+ }$1"; vals="$vals${vals:+$'\002'}$2"; shift 2; done
  COLS="$cols" VALS="$vals" LC_ALL=C awk -v ligne="$ligne" '
    BEGIN { nv = split(ENVIRON["COLS"], col, " "); split(ENVIRON["VALS"], val, "\002") }
    NR != ligne { print; next }
    {
      l = $0; gsub(/\\\|/, "\001", l)
      match(l, /^[[:space:]]*\|/); tete = substr(l, 1, RLENGTH); reste = substr(l, RLENGTH + 1)
      queue = ""; if (match(reste, /\|[[:space:]]*$/)) { queue = substr(reste, RSTART); reste = substr(reste, 1, RSTART - 1) }
      n = split(reste, c, "|")
      for (i = 1; i <= nv; i++) {
        mode = substr(val[i], 1, 1); v = substr(val[i], 2); ancien = c[col[i]]; gsub(/^[[:space:]]+|[[:space:]]+$/, "", ancien)
        if (mode == "+" && ancien != "" && ancien != "-") v = ancien " ; " v
        c[col[i]] = " " v " "
      }
      sortie = tete; for (i = 1; i <= n; i++) sortie = sortie c[i] (i < n ? "|" : "")
      sortie = sortie queue
      while ((p = index(sortie, "\001")) > 0) sortie = substr(sortie, 1, p - 1) "\\|" substr(sortie, p + 1)
      print sortie
    }' backlog.md > "$sortie" && backlog_fin_conserver "$sortie"
}

# decision_inserer <sortie> <ligne> <nouvelle ligne> : écrit dans <sortie> le contenu de backlog.md avec la nouvelle ligne juste après la ligne <ligne> ; rien d'autre ne change.
decision_inserer() {
  NOUVELLE="$3" LC_ALL=C awk -v ligne="$2" '{ print } NR == ligne { print ENVIRON["NOUVELLE"] }' backlog.md > "$1" && backlog_fin_conserver "$1"
}

# controle_besoins : E02 (aucun tableau), E03 (ligne illisible), E04 (identifiant en double), E05 (statut inconnu) pour les besoins de backlog.md ; remplit les tableaux bes_*.
controle_besoins() {
  local typ id statut dup prd decisions chemins trop deps ligne rang=0 attendus etat
  bes_table=0; bes_types=(); bes_ids=(); bes_statuts=(); bes_prds=(); bes_decisions=(); bes_chemins=(); bes_etats=(); bes_dep_trop=(); bes_deps=()
  table_statuts_de besoin; attendus="$statuts_de"
  while IFS="$CONSTAT_SEP" read -r typ id statut dup prd decisions chemins trop deps ligne; do
    if [ "$typ" = N ]; then
      constat_ajouter ERREUR E02 0 0 backlog "tableau des besoins introuvable (colonnes ID, Statut, PRD attendues)"; continue
    fi
    [ "$typ" != H ] || continue # description des colonnes, pas un besoin
    bes_table=1; rang=$((rang + 1)); etat=ignoree
    bes_types+=("$typ"); bes_ids+=("$id"); bes_statuts+=("${statut:-}"); bes_prds+=("${prd:-}"); bes_decisions+=("${decisions:-}"); bes_chemins+=("${chemins:-}")
    bes_dep_trop+=("${trop:-0}"); bes_deps+=("${deps:-}")
    constat_neutraliser "$id"; id="$neutre"
    if [ "$typ" = L ]; then
      bes_etats+=(ignoree)
      constat_ajouter ERREUR E03 1 "$rang" "besoin $id" "ligne illisible (nombre de colonnes différent de l'en-tête)"; continue
    fi
    [ "$dup" != 1 ] || constat_ajouter ERREUR E04 1 "$rang" "besoin $id" "identifiant en double dans le backlog"
    if table_statut_connu besoin "$statut"; then
      [ "$dup" != 0 ] || etat=controlee
    else
      constat_neutraliser "$statut"
      constat_ajouter ERREUR E05 1 "$rang" "besoin $id" "statut inconnu « $neutre » (attendus : $attendus)"
    fi
    bes_etats+=("$etat")
  done < <(besoins_lire)
}

# --- Dépendances entre besoins : E15 et A18 (PRD 011, RG-01 à RG-13) -----------------------------------------------------------------------------
# besoins_dependances_flux : le flux d'entrée de besoins_dependances, une ligne par enregistrement, champs séparés par CONSTAT_SEP :
#   K <id> <fin> <statut>                   identifiant d'une ligne du tableau, lisible ou non (RG-04 : une ligne douteuse existe comme cible) ; pour une ligne contrôlée,
#                                           fin = F si son statut est le dernier du cycle de la table (dépendance terminée), N sinon, et son statut ; vides pour une ligne
#                                           douteuse (E03, E04, E05 : jamais jugée comme dépendance, RG-12)
#   D <rang> <id> <trop> <démarré> <deps>   besoin contrôlé qui a une cellule « Dépend de » non vide (RG-05 : les autres lignes ne sont pas jugées) ; démarré = 1 si son statut
#                                           est « en travail » selon la table (RG-11), 0 sinon
besoins_dependances_flux() {
  local i fin statut demarre
  for i in "${!bes_ids[@]}"; do
    fin=""; statut=""
    if [ "${bes_etats[$i]}" = controlee ]; then
      statut="${bes_statuts[$i]}"; fin=N; ! statut_dernier besoin "$statut" || fin=F
    fi
    printf 'K%s%s%s%s%s%s\n' "$CONSTAT_SEP" "${bes_ids[$i]}" "$CONSTAT_SEP" "$fin" "$CONSTAT_SEP" "$statut"
    [ "$fin" != "" ] || continue
    [ -n "${bes_deps[$i]}" ] || [ "${bes_dep_trop[$i]}" != 0 ] || continue
    demarre=0; ! statut_en_travail besoin "$statut" || demarre=1
    printf 'D%s%s%s%s%s%s%s%s%s%s\n' "$CONSTAT_SEP" "$((i + 1))" "$CONSTAT_SEP" "${bes_ids[$i]}" "$CONSTAT_SEP" "${bes_dep_trop[$i]}" "$CONSTAT_SEP" "$demarre" \
      "$CONSTAT_SEP" "${bes_deps[$i]}"
  done
}

# besoins_dependances_resoudre : lit le flux de besoins_dependances_flux et écrit, séparés par CONSTAT_SEP et dans l'ordre des rangs (un seul passage, coût linéaire ; les identifiants ne sont que
# des clés de tableau, jamais des motifs) :
#   U <rang> <identifiant>              dépendance qui n'est l'identifiant d'aucune ligne du tableau (RG-07), dans l'ordre de la cellule
#   T <rang>                            cellule de plus de 64 identifiants (RG-09)
#   C <rang> <total> <identifiants>     besoin d'un cycle (RG-08) : nombre de besoins du cycle, puis les 10 premiers dans l'ordre du tableau, séparés par DEP_SEP
#   A <rang> <identifiant> <statut>     besoin démarré dont la dépendance, d'une ligne contrôlée, n'est pas au dernier statut du cycle (RG-11), dans l'ordre de la cellule, sauf lui-même (E15 le dit déjà)
# Les cycles sont les composantes fortement connexes de plus d'un besoin, ou d'un besoin qui dépend de lui-même (Tarjan, sans récursion : une chaîne de milliers de besoins ne la fait pas déborder).
besoins_dependances_resoudre() {
  LC_ALL=C awk 'BEGIN { FS = OFS = "\037"; SEP = "\036" }
    $1 == "K" { connu[$2] = 1; if ($3 == "") douteux[$2] = 1; else { fin[$2] = $3; statut[$2] = $4 }; next }
    $1 == "D" {
      nb++; r = $2; ordre[nb] = r; ident[r] = $3; trop[r] = $4; demarre[r] = $5; noeud[$3] = r
      nd[r] = ($6 == "") ? 0 : split($6, tmp, SEP); for (j = 1; j <= nd[r]; j++) dep[r, j] = tmp[j]
    }
    END {
      for (k = 1; k <= nb; k++) {
        r = ordre[k]
        for (j = 1; j <= nd[r]; j++) if (dep[r, j] in noeud) { ne[r]++; vers[r, ne[r]] = noeud[dep[r, j]]; if (noeud[dep[r, j]] == r) soi[r] = 1 }
      }
      for (k = 1; k <= nb; k++) {
        s = ordre[k]; if (s in num) continue
        sp = 1; pile[1] = s; num[s] = bas[s] = ++cpt; sommet[++top] = s; surpile[s] = 1; it[s] = 0
        while (sp > 0) {
          v = pile[sp]
          if (it[v] < ne[v]) {
            w = vers[v, ++it[v]]
            if (!(w in num)) { num[w] = bas[w] = ++cpt; sommet[++top] = w; surpile[w] = 1; it[w] = 0; pile[++sp] = w }
            else if (surpile[w] && num[w] < bas[v]) bas[v] = num[w]
          } else {
            if (bas[v] == num[v]) { nc++; do { w = sommet[top--]; surpile[w] = 0; comp[w] = nc; taille[nc]++ } while (w != v) }
            sp--; if (sp > 0 && bas[v] < bas[pile[sp]]) bas[pile[sp]] = bas[v]
          }
        }
      }
      for (k = 1; k <= nb; k++) { # les besoins d un cycle, dans l ordre du tableau
        r = ordre[k]; c = comp[r]
        if (taille[c] > 1 || soi[r]) { cycle[c] = 1; total[c]++; if (total[c] <= 10) liste[c] = liste[c] (total[c] > 1 ? SEP : "") ident[r] }
      }
      for (k = 1; k <= nb; k++) {
        r = ordre[k]
        for (j = 1; j <= nd[r]; j++) if (!(dep[r, j] in connu)) print "U", r, dep[r, j]
        if (trop[r] == 1) print "T", r
        if (comp[r] in cycle) print "C", r, total[comp[r]], liste[comp[r]]
        if (demarre[r] == 1) for (j = 1; j <= nd[r]; j++) { d = dep[r, j]; if (fin[d] == "N" && !(d in douteux) && d != ident[r]) print "A", r, d, statut[d] }
      }
    }' < <(besoins_dependances_flux)
}

# besoins_dependances : E15 (RG-07 à RG-10) sur les besoins contrôlés : dépendance inconnue, cellule de plus de 64 identifiants, besoin d'un cycle ; A18 (RG-11 à RG-13) : besoin
# démarré dont une dépendance n'est pas terminée. Une valeur lue est neutralisée avant d'entrer dans un message.
besoins_dependances() {
  local t rang a b id liste v statut dernier="" dernier_liste=""
  while IFS="$CONSTAT_SEP" read -r t rang a b; do
    constat_neutraliser "${bes_ids[$((rang - 1))]}"; id="besoin $neutre"
    case "$t" in
      U) constat_neutraliser "$a"; constat_ajouter ERREUR E15 1 "$rang" "$id" "dépend de « $neutre », besoin inconnu du backlog" ;;
      T) constat_ajouter ERREUR E15 1 "$rang" "$id" "colonne « Dépend de » : plus de 64 identifiants" ;;
      C)
        if [ "$a|$b" != "$dernier" ]; then # les besoins d'un même cycle se suivent souvent : la liste n'est neutralisée qu'une fois
          liste=""
          while IFS= read -r v; do constat_neutraliser "$v"; liste="$liste${liste:+, }$neutre"; done < <(printf '%s\n' "$b" | tr "$DEP_SEP" '\n')
          [ "$a" -le 10 ] || liste="$liste, …"
          dernier="$a|$b"; dernier_liste="$liste"
        fi
        liste="$dernier_liste"
        constat_ajouter ERREUR E15 1 "$rang" "$id" "dépendance en cycle ($liste)" ;;
      A)
        constat_neutraliser "${bes_statuts[$((rang - 1))]}"; statut="$neutre"
        constat_neutraliser "$b"; v="$neutre"; constat_neutraliser "$a"
        constat_ajouter AVIS A18 1 "$rang" "$id" "statut $statut alors que la dépendance $neutre est $v" ;;
    esac
  done < <(besoins_dependances_resoudre)
}

# --- Cohérence des besoins avec leurs issues (RG-05, RG-09, RG-17) -------------------------------------------------------------------------------
# Suppose les tableaux d'issues de statuts.sh (iss_fichiers, iss_ids, iss_rangs, iss_etats, iss_statuts, iss_effectifs, iss_refs) remplis par controle_issues.
# Valeurs lues de l'en-tête de chaque issue contrôlée (indice des tableaux d'issues) : besoin, prd et branche déclarée, sans espaces de bord.
iss_besoins=(); iss_prds=(); iss_branches=()

# Besoins listés par chaque issue contrôlée (PRD 023, RG-01 à RG-05) : une valeur de « besoin: » qui commence par « [ » et finit par « ] » est une liste, toute autre valeur est un scalaire
# (un seul élément, la valeur entière). bes_el_textes : les éléments de toutes les issues, bout à bout ; iss_el_debut et iss_el_nb : la plage de chaque issue (indice d'issue).
# Les valeurs ne sont que des clés de texte : jamais évaluées, jamais utilisées comme motif, option ni chemin.
BESOINS_LISTE_MAX=64
bes_el_textes=(); iss_el_debut=(); iss_el_nb=()

# besoins_liste_decouper <valeur sans espaces de bord> : met dans bl_elements les identifiants de la valeur (un scalaire : lui-même, vide compris ; une liste : ses éléments sans espaces ni
# guillemets de bord, vides et répétitions écartés, au plus BESOINS_LISTE_MAX) et dans bl_motif « vide » (liste sans identifiant) ou « trop » (plus de BESOINS_LISTE_MAX identifiants distincts).
besoins_liste_decouper() {
  local brut e vus=$'\n' morceaux=()
  bl_elements=(); bl_motif=""
  case "$1" in
    '['*']') ;;
    *) bl_elements=("$1"); return 0 ;;
  esac
  brut="${1#[}"; brut="${brut%]}"
  IFS=, read -r -a morceaux <<< "$brut"
  for e in ${morceaux[@]+"${morceaux[@]}"}; do
    table_nettoyer "$e"; e="$nettoye"
    e="${e#[\"\']}"; e="${e%[\"\']}"
    [ -n "$e" ] || continue
    case "$vus" in *$'\n'"$e"$'\n'*) continue ;; esac
    if [ "${#bl_elements[@]}" -ge "$BESOINS_LISTE_MAX" ]; then bl_motif=trop; return 0; fi
    bl_elements+=("$e"); vus="$vus$e"$'\n'
  done
  [ "${#bl_elements[@]}" -gt 0 ] || bl_motif=vide
}

# besoins_issues_lire : remplit iss_besoins, iss_prds et iss_branches depuis les en-têtes déjà lus (issues_en_tetes_charger), puis les besoins listés de chaque issue (E12 pour une
# liste vide ou de plus de BESOINS_LISTE_MAX identifiants).
besoins_issues_lire() {
  local i e objet
  iss_besoins=(); iss_prds=(); iss_branches=(); bes_el_textes=(); iss_el_debut=(); iss_el_nb=()
  for i in "${!iss_fichiers[@]}"; do
    iss_besoins+=(""); iss_prds+=(""); iss_branches+=(""); iss_el_debut+=("${#bes_el_textes[@]}"); iss_el_nb+=(0)
    [ "${iss_etats[$i]}" = controlee ] || continue
    table_nettoyer "${ent_besoins[$i]}"; iss_besoins[$i]="$nettoye"
    table_nettoyer "${ent_prds[$i]}"; iss_prds[$i]="$nettoye"
    table_nettoyer "${ent_branches[$i]}"; iss_branches[$i]="$nettoye"
    besoins_liste_decouper "${iss_besoins[$i]}"
    iss_el_nb[$i]="${#bl_elements[@]}"
    for e in ${bl_elements[@]+"${bl_elements[@]}"}; do bes_el_textes+=("$e"); done
    case "$bl_motif" in
      vide) constat_neutraliser "${iss_ids[$i]}"; objet="issue $neutre"; constat_ajouter ERREUR E12 2 "${iss_rangs[$i]}" "$objet" "liste de besoins vide" ;;
      trop) constat_neutraliser "${iss_ids[$i]}"; objet="issue $neutre"; constat_ajouter ERREUR E12 2 "${iss_rangs[$i]}" "$objet" "liste de besoins : plus de $BESOINS_LISTE_MAX identifiants" ;;
    esac
  done
}

# issue_classe <statut effectif> : met dans $classe la classe de l'issue pour le rapprochement avec son besoin : T (pas commencée), D (démarrée, pas terminée),
# F (terminée), A (abandonnée, écartée de tous les comptes).
issue_classe() {
  case "$1" in
    Fait) classe=F ;;
    Abandonnée) classe=A ;;
    *) if statut_en_travail issue "$1"; then classe=D; else classe=T; fi ;;
  esac
}

# besoins_flux : le flux d'entrée de besoins_agreger, une ligne par enregistrement, champs séparés par CONSTAT_SEP :
#   K <id>                                              identifiant d'une ligne du tableau (lisible ou non)
#   B <rang> <id>                                       besoin contrôlé (rang = rang de sa ligne)
#   I <indice> <besoin> <classe> <ref> <existe> <fait> <élément>  un besoin listé d'une issue contrôlée (un enregistrement par élément ; élément = son rang dans bes_el_textes ; indice dans les tableaux d'issues, classe : issue_classe, ref = branche retenue refs/heads/<nom> ou vide,
#                                                       existe = 0 si la branche déclarée est absente (la fusion se lit alors dans le fichier), fait = 1 si son fichier est Fait
#                                                       dans develop, lu seulement sans branche retenue) ; un besoin qui contient CONSTAT_SEP est envoyé vide (il ne peut désigner
#                                                       aucune ligne)
besoins_flux() {
  local i k classe besoin
  for i in "${!bes_ids[@]}"; do
    printf 'K%s%s\n' "$CONSTAT_SEP" "${bes_ids[$i]}"
    [ "${bes_etats[$i]}" != controlee ] || printf 'B%s%s%s%s\n' "$CONSTAT_SEP" "$((i + 1))" "$CONSTAT_SEP" "${bes_ids[$i]}"
  done
  for i in "${!iss_fichiers[@]}"; do
    [ "${iss_etats[$i]}" = controlee ] || continue
    issue_classe "${iss_effectifs[$i]}"
    for ((k = iss_el_debut[i]; k < iss_el_debut[i] + iss_el_nb[i]; k++)); do
      besoin="${bes_el_textes[$k]}"; case "$besoin" in *"$CONSTAT_SEP"*) besoin="" ;; esac
      printf 'I%s%s%s%s%s%s%s%s%s%s%s%s%s%s\n' "$CONSTAT_SEP" "$i" "$CONSTAT_SEP" "$besoin" "$CONSTAT_SEP" "$classe" "$CONSTAT_SEP" "${iss_fusion_refs[$i]}" "$CONSTAT_SEP" "${iss_fusion_existe[$i]}" \
        "$CONSTAT_SEP" "${iss_fusion_fait[$i]}" "$CONSTAT_SEP" "$k"
    done
  done
}

# besoins_agreger : rapproche les issues des besoins en un seul passage (coût linéaire ; les valeurs sont des clés de tableau, jamais des motifs). Lit les refs fusionnées dans develop
# (fus_refs, précédées d'une ligne « # » pour que le fichier ne soit jamais vide) puis le flux de besoins_flux. Écrit, séparés par CONSTAT_SEP :
#   X <indice> <élément>                besoin listé d'une issue (rang de l'élément dans bes_el_textes) qui n'est l'identifiant d'aucune ligne du tableau
#   Y <indice> <rang> <élément>         issue rattachée au besoin contrôlé de ce rang, par cet élément de sa liste (rang dans bes_el_textes : le premier de l'issue est le principal)
#   S <rang> <n> <fait> <démarrées> <première démarrée> <première non terminée> <première non fusionnée> <fusion inconnue>
#                                       un état par besoin contrôlé : issues non abandonnées, terminées, démarrées (y compris terminées), indice de la première démarrée,
#                                       de la première ni terminée ni abandonnée et de la première terminée non fusionnée dans l'ordre des fichiers (vides s'il n'y en a pas),
#                                       nombre d'issues terminées dont la fusion n'est pas vérifiable (develop absente)
besoins_agreger() {
  LC_ALL=C awk -v connue="$fus_connue" 'BEGIN { FS = OFS = "\037" }
    FNR == NR { fusionnee[$0] = 1; next }
    $1 == "K" { connu[$2] = 1; next }
    $1 == "B" { nb++; ordre[nb] = $2; rang_de[$3] = $2; next }
    $1 == "I" {
      if (!($3 in connu)) { print "X", $2, $8; next }
      if (!($3 in rang_de)) next
      r = rang_de[$3]; classe = $4
      print "Y", $2, r, $8
      if (classe != "A") n[r]++
      if (classe == "F") fait[r]++
      if (classe == "D" || classe == "F") { dem[r]++; if (!(r in premiere)) premiere[r] = $2 }
      if ((classe == "T" || classe == "D") && !(r in nonterm)) nonterm[r] = $2
      if (classe == "F") {
        if (!connue) inconnue[r]++
        else if (((($5 != "") && ($6 != 0)) ? !($5 in fusionnee) : $7 != 1) && !(r in nonfus)) nonfus[r] = $2
      }
    }
    END { for (k = 1; k <= nb; k++) { r = ordre[k]; print "S", r, n[r] + 0, fait[r] + 0, dem[r] + 0, premiere[r], nonterm[r], nonfus[r], inconnue[r] + 0 } }' \
    <(printf '#\n%s\n' "$fus_refs") <(besoins_flux)
}

# prd_present <chemin docs/prd/<nom>.md> : vrai si le PRD est un fichier régulier, ni lien symbolique ni dans un dossier docs/prd en lien (jamais ouvert : sa présence seule compte).
prd_present() { [ -f "$1" ] && [ ! -L "$1" ] && [ ! -L docs/prd ]; }

# besoins_prd : E06 (RG-08). Un besoin Spécifié, En cours, En revue ou Fait liste au moins un chemin docs/prd/<nom>.md et chaque chemin désigne un fichier présent ;
# la cellule PRD vide s'appelle « colonne PRD vide », une cellule sans aucun chemin de cette forme est citée comme le fichier absent. Un seul constat par besoin (le premier chemin absent).
besoins_prd() {
  local i statut id chemins p motif
  for i in "${!bes_ids[@]}"; do
    [ "${bes_etats[$i]}" = controlee ] || continue
    statut="${bes_statuts[$i]}"
    statut_depuis besoin "$statut" Spécifié || continue
    chemins="${bes_chemins[$i]}"; motif=""
    if [ -z "$chemins" ]; then
      if [ -z "${bes_prds[$i]}" ]; then motif="colonne PRD vide"; else constat_neutraliser "${bes_prds[$i]}"; motif="fichier absent : $neutre"; fi
    else
      for p in $chemins; do prd_present "$p" || { motif="fichier absent : $p"; break; }; done
    fi
    [ -n "$motif" ] || continue
    constat_neutraliser "${bes_ids[$i]}"; id="$neutre"
    constat_ajouter ERREUR E06 1 $((i + 1)) "besoin $id" "statut $statut sans PRD valide ($motif)"
  done
}

# besoins_fusion_preparer : lit dans Git la fusion des issues Fait (statut effectif) des besoins pour lesquels elle compte (En cours, En revue, Fait) : la liste des branches fusionnées
# dans develop (un appel), puis une sonde par lot (un appel) : existence de la branche déclarée d'une issue Fait locale, fichier d'issue tel qu'il est dans develop pour une issue
# sans branche retenue. Aucun appel Git s'il n'y a aucune telle issue. Remplit, par indice d'issue, la branche retenue (iss_fusion_refs), l'existence de la branche déclarée
# (iss_fusion_existe : 0 ou vide) et iss_fusion_fait (1 ou 0, vide si non lu) ; avis A13 si develop est absente.
# La branche retenue d'une issue dont le statut local n'est pas Fait vient du calcul du statut effectif (iss_refs) ; pour une issue Fait locale, c'est la branche déclarée
# (existante), sinon la branche déduite (rattachements_charger) ; une branche ambiguë ou absente ne retient rien.
iss_fusion_refs=(); iss_fusion_existe=(); iss_fusion_fait=()

# besoins_pertinents : les identifiants (un par ligne) des besoins contrôlés En cours, En revue ou Fait, ceux pour lesquels la fusion de leurs issues compte. Assemblés en une fois par
# l'appelant (des ajouts successifs à une grande chaîne coûtent plus que linéaire sous bash 3.2). Une fonction à part : bash 3.2 lit mal un « case » dans « $( … ) ».
besoins_pertinents() {
  local i
  for i in "${!bes_ids[@]}"; do
    [ "${bes_etats[$i]}" = controlee ] || continue
    ! statut_depuis besoin "${bes_statuts[$i]}" "En cours" || printf '%s\n' "${bes_ids[$i]}"
  done
}

besoins_fusion_preparer() {
  local i j k pertinents pertinente besoin utile=0 noms=() cibles=() jeton ref declaree
  iss_fusion_refs=(); iss_fusion_existe=(); iss_fusion_fait=(); fus_connue=0; fus_refs=""
  pertinents=$'\n'"$(besoins_pertinents)"$'\n'
  for i in "${!iss_fichiers[@]}"; do
    iss_fusion_refs+=(""); iss_fusion_existe+=(""); iss_fusion_fait+=("")
    [ "${iss_etats[$i]}" = controlee ] && [ "${iss_effectifs[$i]}" = Fait ] || continue
    pertinente=0
    for ((k = iss_el_debut[i]; k < iss_el_debut[i] + iss_el_nb[i]; k++)); do
      besoin="${bes_el_textes[$k]}"; [ -n "$besoin" ] || continue
      case "$pertinents" in *$'\n'"$besoin"$'\n'*) pertinente=1; break ;; esac
    done
    [ "$pertinente" -eq 1 ] || continue
    utile=1
    ref="${iss_refs[$i]}"; declaree=0
    if [ -z "$ref" ] && [ "${iss_statuts[$i]}" = Fait ]; then
      if [ -z "${iss_branches[$i]}" ]; then
        [ -z "${rat_deduites[$i]:-}" ] || ref="refs/heads/${rat_deduites[$i]}"
      elif fusion_nom_sur "${iss_branches[$i]}"; then
        ref="refs/heads/${iss_branches[$i]}"; noms+=("$ref"); cibles+=("e$i"); declaree=1 # existence à sonder : absente, la fusion se lit dans le fichier
      fi
    fi
    iss_fusion_refs[$i]="$ref"
    if [ -z "$ref" ] || [ "$declaree" -eq 1 ]; then noms+=("$FUSION_REF:${iss_fichiers[$i]}"); cibles+=("f$i"); fi
  done
  [ "$utile" -eq 1 ] || return 0
  fusion_charger
  if [ "$fus_connue" -eq 0 ]; then
    constat_ajouter AVIS A13 0 0 backlog "branche develop absente : fusion non vérifiable"; return 0
  fi
  [ "${#noms[@]}" -gt 0 ] || return 0
  k=0
  while IFS= read -r jeton; do
    j="${cibles[$k]}"
    case "$j" in e*) [ "$jeton" = 1 ] || iss_fusion_existe[${j#e}]=0 ;; f*) iss_fusion_fait[${j#f}]="$jeton" ;; esac
    k=$((k + 1))
  done < <(fusion_sonder "${noms[@]}")
}

# prd_chemin_valide <valeur> : vrai si la valeur est exactement un chemin docs/prd/<nom>.md, <nom> ne contenant que [A-Za-z0-9._-] (RG-08).
prd_chemin_valide() {
  local LC_ALL=C nom="${1#docs/prd/}"
  [ "$nom" != "$1" ] || return 1
  case "$nom" in ''|*[!A-Za-z0-9._-]*|.md) return 1 ;; *.md) return 0 ;; esac
  return 1
}

# besoin_issue <indice d'issue> <rang du besoin> <élément> : pour une issue rattachée à un besoin contrôlé, A14 (PRD de l'issue non listé dans la colonne PRD du besoin principal,
# ou introuvable ; les deux peuvent se cumuler ; PRD 023, RG-10 : seul le premier élément de la liste est comparé) et A15 (besoin Abandonnée alors que l'issue est À faire,
# En cours ou En revue : un avis par besoin listé, RG-11).
besoin_issue() {
  local prd="${iss_prds[$1]}" chemins="${bes_chemins[$(($2 - 1))]}" besoin objet statut
  constat_neutraliser "${bes_ids[$(($2 - 1))]}"; besoin="$neutre"
  constat_neutraliser "${iss_ids[$1]}"; objet="issue $neutre"
  if [ -n "$prd" ] && [ "$3" -eq "${iss_el_debut[$1]}" ]; then
    constat_neutraliser "$prd"
    if prd_chemin_valide "$prd"; then
      case " $chemins " in *" $prd "*) ;; *) constat_ajouter AVIS A14 2 "${iss_rangs[$1]}" "$objet" "PRD $neutre non listé dans le backlog pour le besoin $besoin" ;; esac
      prd_present "$prd" || constat_ajouter AVIS A14 2 "${iss_rangs[$1]}" "$objet" "PRD $neutre introuvable"
    else
      constat_ajouter AVIS A14 2 "${iss_rangs[$1]}" "$objet" "PRD $neutre introuvable"
    fi
  fi
  statut="${iss_effectifs[$1]}"
  if [ "${bes_statuts[$(($2 - 1))]}" = Abandonnée ]; then
    if statut_avant_travail issue "$statut" || statut_en_travail issue "$statut"; then constat_ajouter AVIS A15 1 "$2" "besoin $besoin" "Abandonnée alors que l'issue ${objet#issue } est $statut"; fi
  fi
}

# besoins_abandon : E09 (RG-18) : un besoin Abandonnée a le mot « Abandonn » (casse comprise) dans sa colonne Décisions.
besoins_abandon() {
  local i id
  for i in "${!bes_ids[@]}"; do
    [ "${bes_etats[$i]}" = controlee ] && [ "${bes_statuts[$i]}" = Abandonnée ] || continue
    case "${bes_decisions[$i]}" in *Abandonn*) continue ;; esac
    constat_neutraliser "${bes_ids[$i]}"; id="$neutre"
    constat_ajouter ERREUR E09 1 $((i + 1)) "besoin $id" "statut Abandonnée sans raison dans la colonne Décisions"
  done
}

# besoin_ecart <rang> <n> <fait> <démarrées> <première démarrée> <première non terminée> <première non fusionnée> <fusion inconnue> : l'écart entre le statut du besoin et l'état
# de ses issues (RG-17), au plus un constat par besoin.
besoin_ecart() {
  local statut id issue
  statut="${bes_statuts[$(($1 - 1))]}"
  constat_neutraliser "${bes_ids[$(($1 - 1))]}"; id="besoin $neutre"
  if statut_avant_travail besoin "$statut"; then # pas encore démarré : avant « En cours » dans l'ordre de la table
    [ "$4" -eq 0 ] || { constat_neutraliser "${iss_ids[$5]}"; constat_ajouter ERREUR E07 1 "$1" "$id" "statut $statut en retard : l'issue $neutre est démarrée"; }
  elif statut_en_travail besoin "$statut"; then # démarré et pas terminé
    if [ "$2" -gt 0 ] && [ "$3" -eq "$2" ]; then # toutes les issues (hors Abandonnée) sont Fait
      if [ -z "$7" ] && [ "$8" -eq 0 ]; then constat_ajouter ERREUR E07 1 "$1" "$id" "statut $statut en retard : toutes les issues sont Fait et fusionnées dans develop (attendu : Fait)"
      elif [ "$statut" = "En cours" ]; then constat_ajouter ERREUR E07 1 "$1" "$id" "statut $statut en retard : toutes les issues sont Fait (attendu : En revue)"
      fi
    elif [ "$statut" = "En revue" ]; then constat_ajouter AVIS A12 1 "$1" "$id" "statut $statut en avance : toutes les issues ne sont pas Fait"
    elif [ "$4" -eq 0 ]; then constat_ajouter AVIS A12 1 "$1" "$id" "statut $statut en avance : aucune issue démarrée"
    fi
  elif [ "$statut" = Fait ]; then
    if [ "$3" -eq 0 ]; then constat_ajouter ERREUR E08 1 "$1" "$id" "statut Fait non justifié : aucune issue Fait"
    elif [ -n "$6" ]; then constat_neutraliser "${iss_ids[$6]}"; constat_ajouter ERREUR E08 1 "$1" "$id" "statut Fait non justifié : l'issue $neutre n'est ni Fait ni Abandonnée"
    elif [ -n "$7" ]; then constat_neutraliser "${iss_ids[$7]}"; constat_ajouter ERREUR E08 1 "$1" "$id" "statut Fait non justifié : la branche de l'issue $neutre n'est pas fusionnée dans develop"
    fi
  fi
}

# besoins_coherence : E06 (besoin sans PRD), E09 (besoin abandonné sans raison) et, pour les issues contrôlées, E12 (issue sans besoin connu), A14 et A15 (PRD de l'issue, besoin
# abandonné), l'écart entre chaque besoin et ses issues (E07, E08, A12) et A13 (develop absente). Ne fait rien sans tableau des besoins (E02).
besoins_coherence() {
  local t a b c d e f g h objet
  [ "$bes_table" -eq 1 ] || return 0
  besoins_prd
  besoins_abandon
  besoins_dependances
  besoins_issues_lire
  besoins_fusion_preparer
  while IFS="$CONSTAT_SEP" read -r t a b c d e f g h; do
    case "$t" in
      X)
        constat_neutraliser "${iss_ids[$a]}"; objet="issue $neutre"
        constat_neutraliser "${bes_el_textes[$b]}"
        constat_ajouter ERREUR E12 2 "${iss_rangs[$a]}" "$objet" "besoin « $neutre » inconnu du backlog" ;;
      Y) besoin_issue "$a" "$b" "$c" ;;
      S) besoin_ecart "$a" "$b" "$c" "$d" "$e" "$f" "$g" "$h" ;;
    esac
  done < <(besoins_agreger)
}

# --- Historique des statuts : âge des cartes et dates de passage (PRD 016, RG-16 à RG-20, RG-26, RG-27) ---------------------------------------------------
# Un seul appel à Git par génération lit les changements de statut des issues (champ « statut » de l'en-tête de docs/issues/<fichier>.md) et des besoins (cellule « Statut » de
# backlog.md, colonne repérée par son nom comme au dashboard) : commits hors fusion des HISTORY_DAYS derniers jours, HISTORY_COMMITS au plus, sur HEAD et les branches retenues
# données en argument, pour les seuls chemins backlog.md et docs/issues/. Rien n'est exécuté : ni pilote de diff externe ni textconv (--no-ext-diff, --no-textconv), ni signature,
# ni option tirée d'une valeur lue ; les bornes ne viennent que de valeurs validées (ages_lire). Chaque version est lue en entier (contexte illimité) : une version illisible
# (fichier binaire ou à NUL, en-tête non fermé) ne produit aucun changement ; une date de commit illisible (hors 1 à l'an 9999) fait ignorer le commit. Les messages de commit ne sont jamais lus.
# Résultat dans $historique : une ligne par élément ayant au moins un changement lu, précédée et suivie d'un saut de ligne, champs séparés par HISTORIQUE_SEP :
#   <i|b><identifiant> <date du plus récent changement> <valeur posée par ce changement> <date du plus ancien changement vers le premier statut en travail> <idem vers le dernier statut du cycle>
# (les deux dernières dates sont vides sans tel changement : elles sont lues par la section « Pilotage », issue 016-05). « i » = issue (identifiant de son en-tête), « b » = besoin.
HISTORIQUE_SEP=$'\037'
historique=$'\n\n'
h_dernier=""; h_valeur=""; h_premier_travail=""; h_premier_fin=""

# historique_lire <maintenant> <jours> <commits> <premier statut en travail> <dernier statut du cycle des issues> [refs/heads/<nom>...] : remplit $historique (vide si Git échoue : dépôt sans commit).
historique_lire() {
  local depuis jours="$2" commits="$3" en_travail="$4" fin="$5"
  historique=$'\n\n'
  case "$1$jours$commits" in ''|*[!0-9]*) return 0 ;; esac
  depuis=$(($1 - jours * 86400)); [ "$depuis" -ge 1 ] || depuis=1
  shift 5
  historique=$'\n'"$(git --no-pager --no-optional-locks -c core.quotePath=false -c diff.suppressBlankEmpty=false -c log.showSignature=false \
    log -p --no-merges --no-color --no-ext-diff --no-textconv --no-renames --relative --unified=100000 --src-prefix=a/ --dst-prefix=b/ \
    --format=%x01%ct --since="$depuis" --max-count="$commits" --end-of-options HEAD ${1+"$@"} -- backlog.md docs/issues/ 2>/dev/null | LC_ALL=C awk -v SEP="$HISTORIQUE_SEP" -v ec="$en_travail" -v fin="$fin" '
    function nettoyer(t) { gsub(/[\036\037]/, "\357\277\275", t); return t }
    function chemin_de(l) { l = substr(l, 5); sub(/\t.*$/, "", l); if (l == "/dev/null") return l; return substr(l, 3) }
    function valeur(l, cle,   v) { v = substr(l, length(cle) + 2); sub(/^[[:space:]]+/, "", v); gsub(/^["\047]|["\047]$/, "", v); sub(/[[:space:]]+$/, "", v); return v }
    function ouvrir() { no = 0; nn = 0; split("", O); split("", N); cmin = ""; cplus = ""; dans = 0; binaire = 0; hunks = 0; h_old = -1; h_new = -1; ouvert = 1 }
    function emettre(cle, v,   c) {
      cle = nettoyer(cle); v = nettoyer(v); c = ct + 0
      if (!(cle in dernier)) { nk++; ordre[nk] = cle; dernier[cle] = -1 }
      if (c > dernier[cle]) { dernier[cle] = c; dernier_ct[cle] = ct; dernier_v[cle] = v }
      if (v == ec && (!(cle in pec) || c < pec[cle])) { pec[cle] = c; pec_ct[cle] = ct }
      if (v == fin && (!(cle in pfin) || c < pfin[cle])) { pfin[cle] = c; pfin_ct[cle] = ct }
    }
    # En-tête YAML d une version (lignes L[1..n]) : lisible s il s ouvre à la ligne 1 et se ferme par une ligne --- ; e_id et e_st lus comme issue_champ (lib-issues.sh)
    function entete(L, n,   i, l, fermee, id_pris, st_pris) {
      e_etat = "I"; e_id = ""; e_st = ""; e_a = 0
      if (n < 1 || L[1] != "---") return
      for (i = 2; i <= n; i++) {
        l = L[i]
        if (l == "---") { fermee = 1; break }
        if (!id_pris && index(l, "id:") == 1) { id_pris = 1; e_id = valeur(l, "id") }
        if (!st_pris && index(l, "statut:") == 1) { st_pris = 1; e_a = 1; e_st = valeur(l, "statut") }
      }
      if (fermee) e_etat = "L"
    }
    function issue(   n_id, n_st) {
      entete(N, nn)
      if (e_etat != "L" || e_id == "" || !e_a) return
      n_id = e_id; n_st = e_st
      if (cmin == "/dev/null") { emettre("i" n_id, n_st); return }
      entete(O, no)
      if (e_etat != "L") return
      if (!e_a || e_st != n_st) emettre("i" n_id, n_st)
    }
    # Cellules de la ligne l dans cl[2..ncl] (séparateurs du flux neutralisés, « \| » littéral, espaces de bord retirés), comme besoins_backlog (dashboard.sh)
    function cellules(l,   k) {
      gsub(/[\036\037]/, "\357\277\275", l); gsub(/\\\|/, "\001", l); sub(/[[:space:]]+$/, "", l); sub(/\|$/, "", l)
      ncl = split(l, cl, "|")
      for (k = 2; k <= ncl; k++) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", cl[k]); gsub(/\001/, "|", cl[k]) }
    }
    function colonne(nom, defaut,   k, r) { r = defaut; for (k = 2; k <= ncl; k++) if (cl[k] == nom) r = k; return r }
    function positions_historiques() { cid = 2; clib = 3; cst = 5 }
    function ligne_donnee(   id) {
      id = cl[cid]
      if (id ~ /^[-: ]+$/ || id == "" || cl[clib] == "") return
      if (!(id in TAB)) TAB[id] = cl[cst]
    }
    function vider() { if (attente == "") return; cellules(attente); attente = ""; positions_historiques(); ligne_donnee() }
    # Tableau des besoins d une version : en-tête = première ligne d un tableau de la section « Besoins fonctionnels » si elle a une cellule « ID » et qu une ligne de séparation la suit ;
    # sinon positions historiques (ID, Besoin, Priorité, Statut, PRD : 1re à 5e colonne). TAB[identifiant] = statut de la première ligne de cet identifiant.
    function tableau_besoins(L, n,   i, l, actif, tableau, separation) {
      split("", TAB); actif = 0; tableau = 0; attente = ""
      for (i = 1; i <= n; i++) {
        l = L[i]
        if (l ~ /^## /) { vider(); actif = (l ~ /^## Besoins fonctionnels/); tableau = 0; continue }
        if (l !~ /^\|/) { vider(); tableau = 0; continue }
        if (!actif) continue
        if (attente != "") {
          separation = (l ~ /^\|[[:space:]]*:?-+:?[[:space:]]*(\|[[:space:]]*:?-+:?[[:space:]]*)*\|?[[:space:]]*$/)
          if (separation) { cellules(attente); attente = ""; cid = colonne("ID", 2); clib = colonne("Besoin", 3); cst = colonne("Statut", 5); continue }
          vider()
        }
        if (!tableau) {
          tableau = 1; positions_historiques(); cellules(l)
          if (colonne("ID", 0)) { attente = l; continue }
          ligne_donnee(); continue
        }
        cellules(l); ligne_donnee()
      }
      vider()
    }
    function besoins(   id) {
      tableau_besoins(N, nn); split("", NS); for (id in TAB) NS[id] = TAB[id]
      split("", OS)
      if (cmin != "/dev/null") { tableau_besoins(O, no); for (id in TAB) OS[id] = TAB[id] }
      for (id in NS) if (!(id in OS) || OS[id] != NS[id]) emettre("b" id, NS[id])
    }
    function fin_fichier(   p) {
      if (!ouvert) return
      ouvert = 0
      if (!ctok || binaire || hunks != 1 || h_old > 1 || h_new > 1) return
      p = (cplus != "/dev/null" ? cplus : cmin)
      if (p == "backlog.md") besoins()
      else if (p ~ /^docs\/issues\/[0-9][^\/]*\.md$/ && cplus != "/dev/null") issue()
    }
    /^\001/ { fin_fichier(); ct = substr($0, 2); ctok = (ct ~ /^[0-9]+$/ && length(ct) <= 12 && ct + 0 >= 1 && ct + 0 <= 253402300799); next }
    /^diff --git / { fin_fichier(); ouvrir(); next }
    !ouvert { next }
    index($0, "@@ ") == 1 {
      hunks++
      if (hunks == 1) { h = $0; sub(/^@@ -/, "", h); a = h; sub(/[ ,].*$/, "", a); sub(/^[^+]*\+/, "", h); sub(/[ ,].*$/, "", h); h_old = a + 0; h_new = h + 0 }
      dans = 1; next
    }
    !dans {
      if (index($0, "--- ") == 1) cmin = chemin_de($0)
      else if (index($0, "+++ ") == 1) cplus = chemin_de($0)
      else if (index($0, "Binary files ") == 1 || $0 == "GIT binary patch") binaire = 1
      next
    }
    { c = substr($0, 1, 1); t = substr($0, 2) }
    c == " " { no++; O[no] = t; nn++; N[nn] = t; next }
    c == "-" { no++; O[no] = t; next }
    c == "+" { nn++; N[nn] = t; next }
    END {
      fin_fichier()
      for (k = 1; k <= nk; k++) { cle = ordre[k]; print cle SEP dernier_ct[cle] SEP dernier_v[cle] SEP ((cle in pec) ? pec_ct[cle] : "") SEP ((cle in pfin) ? pfin_ct[cle] : "") }
    }')"$'\n'
}

# historique_chercher <i|b> <identifiant> : met dans h_dernier (date du plus récent changement de statut), h_valeur (valeur qu'il pose), h_premier_travail et h_premier_fin la ligne de
# l'élément ; code 1 (rien lu) sans changement dans l'historique lu. La clé est cherchée comme du texte, jamais comme un motif.
historique_chercher() {
  local cle="$1$2" reste
  cle="${cle//$'\036'/$'\357\277\275'}"; cle="${cle//$'\037'/$'\357\277\275'}"
  case "$historique" in *$'\n'"$cle$HISTORIQUE_SEP"*) ;; *) return 1 ;; esac
  reste="${historique#*$'\n'"$cle$HISTORIQUE_SEP"}"; reste="${reste%%$'\n'*}"
  IFS="$HISTORIQUE_SEP" read -r h_dernier h_valeur h_premier_travail h_premier_fin <<< "$reste"
}
