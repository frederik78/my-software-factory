#!/usr/bin/env bash
# Vérifie le bloc lisible par machine qui termine un rapport d'agent (PRD 034, issue 034-01 : rôle « relecteur »).
#
# Usage : scripts/valider-rapport.sh <rôle> <fichier>      <rôle> = relecteur ; <fichier> = le rapport, « - » : entrée standard
# Sortie d'erreur : une ligne par erreur, « valider-rapport.sh : ligne <n> : <code> <message> » (n = 0 si l'erreur ne vise pas une ligne),
#   20 erreurs au plus puis « valider-rapport.sh : … 20 premières erreurs seulement » ; un avis V01 a la même forme.
# Dernière ligne de la sortie standard : « RAPPORT OK <rôle> : <c> constat(s), <a> avis » ou « RAPPORT REFUSÉ <rôle> : <e> erreur(s) ».
# Code de sortie : 0 rapport valide (avis permis) ; 1 rapport refusé ; 64 mauvais usage (rôle inconnu, fichier absent ou illisible, option inconnue,
#   argument manquant).
#
# Le rapport est une donnée non fiable : chaque ligne est comparée comme du texte à une liste fermée ou à une grammaire fixe, jamais évaluée,
# jamais passée à une commande, jamais utilisée pour construire un motif ; aucun message ne recopie un morceau du rapport. Le chemin d'un CONSTAT
# est lu comme une chaîne : il n'est jamais ouvert. Lecture seule : aucun fichier écrit, aucun réseau, aucun accès à Git.
#
# Bloc : deux lignes exactes, en début de ligne, « RAPPORT-MACHINE DEBUT » et « RAPPORT-MACHINE FIN », chacune exactement une fois dans le rapport,
# le bloc étant la dernière chose du rapport (seules des lignes vides après la fin). Un bloc cité compte comme une occurrence : refus, jamais de
# « premier bloc retenu ». Dans le bloc, du rôle relecteur : exactement une ligne « VERDICT|APPROUVÉ » ou « VERDICT|CHANGEMENTS DEMANDÉS » (égale à la
# première ligne « VERDICT: … » du rapport), puis zéro ou plusieurs lignes « CONSTAT|<gravité>|<fichier:ligne>|<catégorie>|<texte> » :
#   gravité BLOQUANT, IMPORTANT ou MINEUR ; fichier:ligne = chemin relatif (lettres ASCII, chiffres, . _ - /, sans segment vide ni .., sans « / » ni « - » de
#   tête) puis « : » et un entier de 1 à 6 chiffres sans zéro de tête, ou le seul « - » ; catégorie vide ou A01 à A10 ; texte de 1 à 400 caractères, sans
#   espace de bord, avec un caractère qui n'est pas une espace. Le caractère « | » n'existe dans aucun champ.
# Bornes : 600 octets par ligne du bloc, 250 lignes dans le bloc, 1 Mio pour le rapport (au-delà : refusé sans lecture complète).
# Caractères refusés dans le bloc (B09) : contrôles C0 (tabulation, retour chariot, ESC, DEL compris) et C1, U+2028, U+2029, contrôles bidirectionnels
#   (U+200E, U+200F, U+061C, U+202A à U+202E, U+2066 à U+2069), UTF-8 invalide.
# Codes d'erreur : B01 bloc absent ; B02 début en nombre différent de 1 ; B03 fin en nombre différent de 1 ou avant le début ; B04 contenu après le bloc ;
#   B05 bloc vide ; B06 ligne vide ; B07 genre inconnu ou en nombre incorrect ; B08 nombre de champs ; B09 caractère interdit ; B10 ligne trop longue ;
#   B11 trop de lignes ; B12 verdict absent, invalide ou différent de la première ligne ; B13 gravité ; B14 fichier:ligne ; B15 catégorie ; B16 texte.
# Avis V01 : APPROUVÉ avec un constat BLOQUANT ou IMPORTANT (la règle 6 reste à la session ; code 0).
# Compatible bash 3.2 (macOS) et bash 5 ; seule dépendance : awk.
set -uo pipefail
export LC_ALL=C

usage() { echo "Usage : $0 <rôle> <fichier>   (rôle : relecteur ; fichier : « - » pour l'entrée standard)" >&2; exit 64; }

[ "${1:-}" != "--" ] || shift
[ $# -eq 2 ] || usage
role="$1"; fichier="$2"
case "$role" in
  relecteur) ;;
  -*) usage ;;
  *) usage ;;
esac
if [ "$fichier" != "-" ]; then
  case "$fichier" in -*) usage ;; esac
  { [ -f "$fichier" ] && [ -r "$fichier" ]; } || { echo "valider-rapport.sh : fichier absent ou illisible" >&2; exit 64; }
fi

# Le programme awk (texte fixe : rien du rapport n'y entre). Un octet NUL du rapport devient \001 avant la lecture (awk tronquerait la ligne).
read -r -d '' programme <<'AWK' || true
function err(n, code, msg) {
  ne++
  if (ne <= 20) printf "valider-rapport.sh : ligne %d : %s %s\n", n, code, msg > "/dev/stderr"
}
function nchars(t,   c) { c = t; return length(t) - gsub(/[\200-\277]/, "", c) }
function utf8_valide(t,   c) {
  c = t
  gsub(/[\001-\177]|[\302-\337][\200-\277]|\340[\240-\277][\200-\277]|[\341-\354\356\357][\200-\277][\200-\277]|\355[\200-\237][\200-\277]|\360[\220-\277][\200-\277][\200-\277]|[\361-\363][\200-\277][\200-\277][\200-\277]|\364[\200-\217][\200-\277][\200-\277]/, "", c)
  return c == ""
}
function interdit(t) {
  return t ~ /[\001-\037\177]/ || t ~ /\302[\200-\237]/ || t ~ /\342\200[\216\217\250-\256]/ || t ~ /\342\201[\246-\251]/ || t ~ /\330\234/
}
function chemin_ok(s,   parts, segs, k, i, p, num) {
  if (s == "-") return 1
  if (split(s, parts, ":") != 2) return 0
  p = parts[1]; num = parts[2]
  if (p !~ /^[-A-Za-z0-9._\/]+$/) return 0
  if (substr(p, 1, 1) == "/" || substr(p, 1, 1) == "-") return 0
  k = split(p, segs, "/")
  for (i = 1; i <= k; i++) if (segs[i] == "" || segs[i] == "..") return 0
  return num ~ /^[1-9][0-9]*$/ && length(num) <= 6
}
function fini() {
  if (ne > 0) {
    if (ne > 20) print "valider-rapport.sh : … 20 premières erreurs seulement" > "/dev/stderr"
    printf "RAPPORT REFUSÉ %s : %d erreur(s)\n", ROLE, ne
    exit 1
  }
  if (na > 0) printf "valider-rapport.sh : ligne %d : V01 APPROUVÉ avec un constat BLOQUANT ou IMPORTANT (règle 6 à appliquer par la session)\n", ligne_verdict > "/dev/stderr"
  printf "RAPPORT OK %s : %d constat(s), %d avis\n", ROLE, nc, na
  exit 0
}
{
  total += length($0) + 1
  if (total > 1048577) { trop = 1; exit }
  n++; L[n] = $0
}
END {
  if (trop) { err(0, "B11", "trop de lignes ou rapport trop volumineux"); fini() }
  DEB = "RAPPORT-MACHINE DEBUT"; FIN = "RAPPORT-MACHINE FIN"
  for (i = 1; i <= n; i++) {
    if (L[i] == DEB) { nd++; if (nd == 1) d = i; else if (nd == 2) d2 = i }
    else if (L[i] == FIN) { nf++; if (nf == 1) f = i; else if (nf == 2) f2 = i }
  }
  if (nd == 0 && nf == 0) { err(0, "B01", "bloc absent"); fini() }
  if (nd != 1) err(nd > 1 ? d2 : 0, "B02", "délimiteur de début en nombre différent de 1")
  if (nf != 1 || (nd == 1 && f < d)) err(nf > 1 ? f2 : (nf == 1 ? f : 0), "B03", "délimiteur de fin en nombre différent de 1 ou avant le début")
  if (ne > 0) fini()
  for (i = f + 1; i <= n; i++) if (L[i] != "") { err(i, "B04", "contenu après le bloc"); break }
  m = f - d - 1
  if (m == 0) err(d, "B05", "bloc vide")
  if (m > 250) { err(d + 251, "B11", "trop de lignes"); m = 250 }
  for (i = d + 1; i <= d + m; i++) {
    t = L[i]
    if (t == "") { err(i, "B06", "ligne vide dans le bloc"); continue }
    if (length(t) > 600) { err(i, "B10", "ligne trop longue"); continue }
    if (!utf8_valide(t) || interdit(t)) { err(i, "B09", "caractère interdit ou UTF-8 invalide"); continue }
    k = split(t, F, "|")
    g = F[1]
    if (g == "VERDICT") {
      nv++
      if (nv > 1) { err(i, "B07", "genre inconnu, interdit pour ce rôle ou en nombre incorrect"); continue }
      ligne_verdict = i
      if (k != 2) { err(i, "B08", "nombre de champs incorrect"); continue }
      if (F[2] == "APPROUV\303\211" || F[2] == "CHANGEMENTS DEMAND\303\211S") verdict = F[2]
      else err(i, "B12", "verdict absent, invalide ou différent de la première ligne")
    } else if (g == "CONSTAT") {
      if (k != 5) { err(i, "B08", "nombre de champs incorrect"); continue }
      nc++
      if (F[2] != "BLOQUANT" && F[2] != "IMPORTANT" && F[2] != "MINEUR") err(i, "B13", "gravité inconnue")
      else if (F[2] != "MINEUR") grave = 1
      if (!chemin_ok(F[3])) err(i, "B14", "fichier:ligne mal formé")
      if (F[4] != "" && F[4] !~ /^(A0[1-9]|A10)$/) err(i, "B15", "catégorie inconnue")
      tn = nchars(F[5])
      if (tn < 1 || tn > 400 || F[5] !~ /[^ ]/ || F[5] ~ /^ / || F[5] ~ / $/) err(i, "B16", "texte vide ou trop long")
    } else err(i, "B07", "genre inconnu, interdit pour ce rôle ou en nombre incorrect")
  }
  if (nv == 0 && ne == 0) err(d, "B12", "verdict absent, invalide ou différent de la première ligne")
  else if (nv > 0 && ne == 0 && verdict != "") {
    p = L[1]; pv = ""
    if (substr(p, 1, 8) == "VERDICT:") { pv = substr(p, 9); sub(/^ +/, "", pv); sub(/ +$/, "", pv) }
    if (pv == "") err(1, "B12", "verdict absent, invalide ou différent de la première ligne")
    else if (pv != verdict) err(ligne_verdict, "B12", "verdict absent, invalide ou différent de la première ligne")
    if (verdict == "APPROUV\303\211" && grave) na = 1
  }
  fini()
}
AWK

# Rapport de 1 Mio au plus : la lecture s'arrête à 1 Mio + 1 octet (un rapport plus gros est refusé sans être lu en entier) ; la ligne vide finale
# termine une dernière ligne sans fin de ligne et sert de sentinelle de taille (awk ne dit pas si la dernière ligne finissait par un retour).
{ if [ "$fichier" = "-" ]; then head -c 1048577; else head -c 1048577 -- "$fichier"; fi; printf '\n'; } | tr '\000' '\001' | awk -v ROLE="$role" "$programme"
exit "${PIPESTATUS[2]}"
