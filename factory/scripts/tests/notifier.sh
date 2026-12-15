#!/usr/bin/env bash
# Tests de factory/scripts/notifier.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "notifier.sh (courriel par commande paramétrable)" \
  factory/scripts/lib-config.sh factory/scripts/notifier.sh scripts/migrer-config.sh scripts/notifier.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
mkdir outils; printf 'Constat bloquant restant\nBranche : feat/x\n' > corps.txt
cat > outils/faux-envoi.sh <<'FIN'
#!/bin/sh
# Commande d'envoi factice : écrit ses arguments (un par ligne) et son entrée standard à côté d'elle.
: > "$(dirname "$0")/args.txt"; for a in "$@"; do printf '%s\n' "$a" >> "$(dirname "$0")/args.txt"; done
cat > "$(dirname "$0")/message.txt"
FIN
chmod +x outils/faux-envoi.sh
verifier "sans argument = usage (64), même non configuré" 64 "^Usage" scripts/notifier.sh
verifier "option inconnue = 64" 64 "^Usage" scripts/notifier.sh --bidon
verifier "--sujet sans valeur = 64" 64 "^Usage" scripts/notifier.sh --sujet
verifier "--test et --sujet ensemble = 64" 64 "^Usage" scripts/notifier.sh --test --sujet s
verifier_exact "non configuré : code 3 et message exact" 3 "Notification non envoyée : configuration incomplète (renseignez NOTIFICATION_COMMAND, NOTIFICATION_RECIPIENT dans .factory.local.conf)." scripts/notifier.sh --sujet s --corps-fichier corps.txt
printf 'NOTIFICATION_COMMAND=%s -a compte\n' "$p/outils/faux-envoi.sh" > .factory.local.conf
verifier_exact "destinataire seul manquant : code 3, message ne citant que lui" 3 "Notification non envoyée : configuration incomplète (renseignez NOTIFICATION_RECIPIENT dans .factory.local.conf)." scripts/notifier.sh --sujet s --corps-fichier corps.txt
printf 'NOTIFICATION_RECIPIENT=-oQ/tmp/x\n' >> .factory.local.conf
verifier_exact "cs_notif destinataire commençant par « - » refusé (pas d'option injectée dans la commande)" 3 "Notification non envoyée : NOTIFICATION_RECIPIENT invalide (une adresse sans espace, ne commençant pas par « - ») ; corrigez-le dans .factory.local.conf." scripts/notifier.sh --sujet s --corps-fichier corps.txt
[ ! -e outils/args.txt ] && ok "cs_notif commande non lancée quand le destinataire est invalide" || ko "commande lancée malgré un destinataire invalide"
printf 'NOTIFICATION_COMMAND=%s -a compte\nNOTIFICATION_RECIPIENT=dest@example.com\nNOTIFICATION_SENDER=Factory <factory@example.com>\n' "$p/outils/faux-envoi.sh" > .factory.local.conf
verifier_exact "envoi : code 0 et confirmation" 0 "Notification envoyée à dest@example.com." scripts/notifier.sh --sujet "[factory] 001-02 bloquée après 5 revues" --corps-fichier corps.txt
[ "$(cat outils/args.txt 2>/dev/null)" = "$(printf -- '-a\ncompte\ndest@example.com')" ] && ok "commande découpée en mots, destinataire en dernier argument" || ko "arguments de la commande" "$(tr '\n' '|' < outils/args.txt 2>&1)"
printf 'From: Factory <factory@example.com>\nTo: dest@example.com\nSubject: =?UTF-8?B?W2ZhY3RvcnldIDAwMS0wMiBibG9xdcOpZSBhcHLDqHMgNSByZXZ1?=\n =?UTF-8?B?ZXM=?=\nMIME-Version: 1.0\nContent-Type: text/plain; charset=UTF-8\nContent-Transfer-Encoding: 8bit\n\nConstat bloquant restant\nBranche : feat/x\n' > attendu.txt
cmp -s attendu.txt outils/message.txt && ok "message sur l'entrée standard : From, To, Subject (RFC 2047, valeur connue), en-têtes MIME, ligne vide, corps" || ko "message transmis" "$(diff attendu.txt outils/message.txt 2>&1 | head -6 | tr '\n' '|')"
printf 'NOTIFICATION_COMMAND=%s\nNOTIFICATION_RECIPIENT=dest@example.com\n' "$p/outils/faux-envoi.sh" > .factory.local.conf
printf 'corps lu sur stdin\n' | scripts/notifier.sh --sujet "Essai" >/dev/null 2>&1
[ "$(head -1 outils/message.txt)" = "To: dest@example.com" ] && [ "$(tail -1 outils/message.txt)" = "corps lu sur stdin" ] && ok "sans expéditeur : pas d'en-tête From ; corps lu sur l'entrée standard" || ko "sans expéditeur / corps sur stdin" "$(tr '\n' '|' < outils/message.txt)"
scripts/notifier.sh --sujet "$(printf 'a\r\nBcc: espion@example.com')" --corps-fichier corps.txt >/dev/null 2>&1
! grep -q '^Bcc:' outils/message.txt && grep -qx 'Subject: a  Bcc: espion@example.com' outils/message.txt && [ "$(grep -c '^Subject:' outils/message.txt)" -eq 1 ] && ok "cs_notif CR/LF du sujet neutralisés : aucun en-tête injecté" || ko "injection d'en-tête par le sujet" "$(tr '\n' '|' < outils/message.txt)"
env FACTORY_NOTIFICATION_SENDER="$(printf 'x@example.com\r\nBcc: y@example.com')" scripts/notifier.sh --sujet s --corps-fichier corps.txt >/dev/null 2>&1
! grep -q '^Bcc:' outils/message.txt && grep -qx 'From: x@example.com  Bcc: y@example.com' outils/message.txt && [ "$(grep -c '^From:' outils/message.txt)" -eq 1 ] && ok "cs_notif CR/LF de l'expéditeur neutralisés : From sur une seule ligne, aucun en-tête injecté" || ko "injection d'en-tête par l'expéditeur" "$(tr '\r\n' '^|' < outils/message.txt)"
# Sujet RFC 2047 : mots encodés de l'en-tête Subject (pliage compris), un par ligne ; decoder_mot <mot> : texte décodé.
mots_sujet() { awk '/^Subject:/ { sub(/^Subject: /, ""); print; s = 1; next } s && /^ / { sub(/^ /, ""); print; next } { s = 0 }' outils/message.txt; }
lignes_entete() { awk -v n="$1" 'index($0, n ": ") == 1 { print; s = 1; next } s && /^ / { print; next } { s = 0 }' outils/message.txt; } # lignes brutes (pliage compris)
plus_longue() { lignes_entete "$1" | awk '{ if (length($0) > m) m = length($0) } END { print m + 0 }'; }
decoder_mot() { local b="${1#=?UTF-8?B?}"; printf '%s' "${b%?=}" | base64 --decode; }
scripts/notifier.sh --sujet "[factory] 001-02 bloquée après 5 revues" --corps-fichier corps.txt >/dev/null 2>&1
grep -qx 'Subject: =?UTF-8?B?W2ZhY3RvcnldIDAwMS0wMiBibG9xdcOpZSBhcHLDqHMgNSByZXZ1?=' outils/message.txt && grep -qx ' =?UTF-8?B?ZXM=?=' outils/message.txt && [ "$(mots_sujet | while IFS= read -r m; do decoder_mot "$m"; done)" = "[factory] 001-02 bloquée après 5 revues" ] && ok "sujet non ASCII encodé RFC 2047 (=?UTF-8?B?…?=) et décodable" || ko "sujet RFC 2047" "$(grep '^Subject' outils/message.txt)"
printf 'NOTIFICATION_COMMAND=%s\nNOTIFICATION_RECIPIENT=dest@example.com\n' "$p/outils/faux-envoi.sh" > .factory.local.conf
scripts/notifier.sh --sujet "[factory] Essai ASCII 1" --corps-fichier corps.txt >/dev/null 2>&1
grep -qx 'Subject: \[factory\] Essai ASCII 1' outils/message.txt && ok "sujet ASCII pur : inchangé" || ko "sujet ASCII" "$(grep '^Subject' outils/message.txt)"
# 38 octets ASCII puis « é » (2 octets) : la limite du premier mot (39 octets, « Subject: » compris dans les 76 caractères de la ligne)
# tombe au milieu de ce caractère, qui doit passer entier au mot suivant.
long="[factory] 001-02 bloquee apres 5 rev: éèàçô sur la branche feat/001-02-créer 🙂 et encore des accents ÉÈÀ fin"
scripts/notifier.sh --sujet "$long" --corps-fichier corps.txt >/dev/null 2>&1
n=0; trop_long=0; mal_forme=0; decode=""
while IFS= read -r m; do
  n=$((n + 1)); [ "${#m}" -le 75 ] || trop_long=1
  printf '%s' "$m" | LC_ALL=C grep -Eqx '=\?UTF-8\?B\?[A-Za-z0-9+/=]+\?=' || mal_forme=1
  decoder_mot "$m" | iconv -f UTF-8 -t UTF-8 >/dev/null 2>&1 || mal_forme=1
  decode="$decode$(decoder_mot "$m")"
done <<FIN
$(mots_sujet)
FIN
[ "$n" -ge 2 ] && [ "$trop_long" -eq 0 ] && [ "$mal_forme" -eq 0 ] && [ "$decode" = "$long" ] && ok "sujet long : $n mots encodés de 75 caractères au plus, caractères UTF-8 entiers, décodage concaténé = sujet" || ko "sujet long RFC 2047" "n=$n trop_long=$trop_long mal_forme=$mal_forme ; $(mots_sujet | tr '\n' '|')"
[ "$(plus_longue Subject)" -le 76 ] && [ "$(plus_longue Subject)" -ge 60 ] && ok "sujet long : chaque ligne pliée de l'en-tête Subject fait 76 caractères au plus (RFC 2047 §2), « Subject: » compris" || ko "longueur des lignes Subject" "$(lignes_entete Subject | awk '{ print length($0) }' | tr '\n' ' ')"
nom_long="Fabrique logicielle très spéciale de l'équipe qualité, édition « été »"
env FACTORY_NOTIFICATION_SENDER="$nom_long <f@example.com>" scripts/notifier.sh --sujet s --corps-fichier corps.txt >/dev/null 2>&1
nom_decode="$(lignes_entete From | sed -e 's/^From: //' -e 's/^ //' | tr ' ' '\n' | grep '^=?UTF-8?B?' | while IFS= read -r m; do decoder_mot "$m"; done)"
[ "$(plus_longue From)" -le 76 ] && [ "$(lignes_entete From | wc -l | tr -d ' ')" -ge 2 ] && [ "$nom_decode" = "$nom_long" ] && lignes_entete From | grep_entier '<f@example.com>$' && ok "expéditeur au nom long : lignes From de 76 caractères au plus, nom décodé intact, adresse conservée" || ko "expéditeur au nom long" "$(lignes_entete From | tr '\n' '|')"
env FACTORY_NOTIFICATION_SENDER="Fabrique é <f@example.com>" scripts/notifier.sh --sujet s --corps-fichier corps.txt >/dev/null 2>&1
de="$(grep '^From:' outils/message.txt)"; nom="${de#From: }"; nom="${nom% <f@example.com>}"
[ "${de% <f@example.com>}" != "$de" ] && [ "$(decoder_mot "$nom")" = "Fabrique é" ] && ok "expéditeur : nom non ASCII encodé RFC 2047, adresse intacte" || ko "expéditeur RFC 2047" "$de"
env FACTORY_NOTIFICATION_SENDER="Factory <factory@example.com>" scripts/notifier.sh --sujet s --corps-fichier corps.txt >/dev/null 2>&1
grep -qx 'From: Factory <factory@example.com>' outils/message.txt && ok "expéditeur ASCII : inchangé" || ko "expéditeur ASCII" "$(grep '^From:' outils/message.txt)"
rm -f outils/args.txt outils/message.txt
verifier_exact "cs_notif destinataire avec retour à la ligne refusé (code 3)" 3 "Notification non envoyée : NOTIFICATION_RECIPIENT invalide (une adresse sans espace, ne commençant pas par « - ») ; corrigez-le dans .factory.local.conf." env FACTORY_NOTIFICATION_RECIPIENT="$(printf 'a@example.com\nBcc: x@example.com')" scripts/notifier.sh --sujet s --corps-fichier corps.txt
[ ! -e outils/args.txt ] && [ ! -e outils/message.txt ] && ok "cs_notif destinataire avec retour à la ligne : rien transmis à la commande" || ko "commande lancée malgré un destinataire avec retour à la ligne"
verifier_exact "cs_notif destinataire avec espace refusé (code 3)" 3 "Notification non envoyée : NOTIFICATION_RECIPIENT invalide (une adresse sans espace, ne commençant pas par « - ») ; corrigez-le dans .factory.local.conf." env FACTORY_NOTIFICATION_RECIPIENT="a@example.com b@example.com" scripts/notifier.sh --sujet s --corps-fichier corps.txt
[ ! -e outils/args.txt ] && ok "cs_notif destinataire avec espace : commande non lancée" || ko "commande lancée malgré un destinataire avec espace"
verifier_exact "--test : message d'essai envoyé" 0 "Notification envoyée à dest@example.com." scripts/notifier.sh --test
grep -qx "Subject: \[factory\] Notification d'essai" outils/message.txt && grep -q "^Message d'essai" outils/message.txt && ok "--test : sujet et corps d'essai" || ko "--test : sujet et corps" "$(tr '\n' '|' < outils/message.txt)"
verifier_exact "commande en échec : code 4 et message" 4 "Notification non envoyée : la commande NOTIFICATION_COMMAND a échoué (code 1)." env FACTORY_NOTIFICATION_COMMAND=false scripts/notifier.sh --sujet s --corps-fichier corps.txt
# Commande qui échoue sans lire le message, corps de 1,1 Mo (plus grand que le tampon d'un tube) et SIGPIPE ignoré comme sur les
# exécuteurs GitHub Actions : une écriture vers la commande ne peut alors que finir en « write error: Broken pipe », sur toute machine.
printf '#!/bin/sh\nexit 1\n' > outils/echec-sans-lire.sh; chmod +x outils/echec-sans-lire.sh
head -c 1100000 /dev/zero | tr '\0' 'x' > gros-corps.txt
sans_sigpipe() { (trap '' PIPE; exec "$@"); }
verifier_exact "commande en échec sans lire un gros message (SIGPIPE ignoré) : code 4, message exact, aucun « Broken pipe »" 4 "Notification non envoyée : la commande NOTIFICATION_COMMAND a échoué (code 1)." sans_sigpipe env FACTORY_NOTIFICATION_COMMAND="$p/outils/echec-sans-lire.sh" scripts/notifier.sh --sujet s --corps-fichier gros-corps.txt
# Fichier temporaire du message : créé dans TMPDIR (ici un dossier dédié), droits 0600, supprimé après un envoi, un échec ou une interruption.
# Les commandes espions listent TMPDIR pendant l'envoi (preuve que le fichier existait, donc que le dossier vide après n'est pas un faux positif).
mkdir tmp-notif
printf '#!/bin/sh\nls -l "$TMPDIR" > "$(dirname "$0")/tmp-pendant.txt"\ncat > /dev/null\nexit "${ESPION_CODE:-0}"\n' > outils/espion.sh
printf '#!/bin/sh\nls -l "$TMPDIR" > "$(dirname "$0")/tmp-pendant.txt"\necho $$ > "$(dirname "$0")/lent.pid"\nexec sleep 30\n' > outils/espion-lent.sh
chmod +x outils/espion.sh outils/espion-lent.sh
# Droits lus par ls -l : « @ » (attributs étendus, macOS), « . » ou « + » (contexte de sécurité, ACL) peuvent suivre les 10 caractères.
un_fichier_0600() { [ "$(grep -c '^[-dl]' outils/tmp-pendant.txt 2>/dev/null)" = "1" ] && grep -Eq '^-rw-------[@.+ ]' outils/tmp-pendant.txt; }
tmp_vide() { [ -z "$(ls -A tmp-notif)" ]; }
rm -f outils/tmp-pendant.txt
verifier_exact "fichier temporaire : envoi réussi (code 0)" 0 "Notification envoyée à dest@example.com." env TMPDIR="$p/tmp-notif" FACTORY_NOTIFICATION_COMMAND="$p/outils/espion.sh" scripts/notifier.sh --sujet s --corps-fichier corps.txt
un_fichier_0600 && tmp_vide && ok "fichier temporaire : un seul fichier 0600 pendant l'envoi, aucun après un envoi réussi" || ko "fichier temporaire après envoi réussi" "pendant : $(tr '\n' '|' < outils/tmp-pendant.txt 2>&1) ; après : $(ls -A tmp-notif | tr '\n' ' ')"
rm -f outils/tmp-pendant.txt
verifier_exact "fichier temporaire : commande en échec (code 4)" 4 "Notification non envoyée : la commande NOTIFICATION_COMMAND a échoué (code 1)." env TMPDIR="$p/tmp-notif" ESPION_CODE=1 FACTORY_NOTIFICATION_COMMAND="$p/outils/espion.sh" scripts/notifier.sh --sujet s --corps-fichier corps.txt
un_fichier_0600 && tmp_vide && ok "fichier temporaire : aucun après un échec de la commande (code 4)" || ko "fichier temporaire après échec" "pendant : $(tr '\n' '|' < outils/tmp-pendant.txt 2>&1) ; après : $(ls -A tmp-notif | tr '\n' ' ')"
rm -f outils/tmp-pendant.txt outils/lent.pid
env TMPDIR="$p/tmp-notif" FACTORY_NOTIFICATION_COMMAND="$p/outils/espion-lent.sh" scripts/notifier.sh --sujet s --corps-fichier corps.txt >/dev/null 2>&1 &
pid_notif=$!; n=0
while [ ! -s outils/lent.pid ] && [ "$n" -lt 100 ]; do sleep 0.1; n=$((n + 1)); done
kill -TERM "$pid_notif" 2>/dev/null; [ -s outils/lent.pid ] && kill -TERM "$(cat outils/lent.pid)" 2>/dev/null
wait "$pid_notif"; code_notif=$?
[ "$code_notif" -ne 0 ] && un_fichier_0600 && tmp_vide && ok "fichier temporaire : aucun après une interruption (SIGTERM pendant l'envoi, code $code_notif)" || ko "fichier temporaire après interruption" "code $code_notif ; pendant : $(tr '\n' '|' < outils/tmp-pendant.txt 2>&1) ; après : $(ls -A tmp-notif | tr '\n' ' ')"
verifier "commande introuvable : code 4" 4 "a échoué" env FACTORY_NOTIFICATION_COMMAND="$p/outils/absente.sh" scripts/notifier.sh --sujet s --corps-fichier corps.txt
verifier "--corps-fichier introuvable = 64" 64 "introuvable" scripts/notifier.sh --sujet s --corps-fichier absent.txt
printf 'NOTIFICATION_COMMAND=%s ; touch pwned $(touch pwned2)\nNOTIFICATION_RECIPIENT=dest@example.com\n' "$p/outils/faux-envoi.sh" > .factory.local.conf
scripts/notifier.sh --sujet s --corps-fichier corps.txt >/dev/null 2>&1
[ ! -e pwned ] && [ ! -e pwned2 ] && [ "$(cat outils/args.txt)" = "$(printf ';\ntouch\npwned\n$(touch\npwned2)\ndest@example.com')" ] && ok "cs_notif commande ni évaluée ni passée à un shell : « ; » et « \$( ) » restent des arguments" || ko "commande évaluée par un shell" "$(ls pwned* 2>&1) $(tr '\n' '|' < outils/args.txt)"
# non_ascii, extraite du script et lancée par /bin/bash sans aucun temporaire inscriptible (ulimit -f 0) : une here-string n'y lance plus grep et un sujet accentué partait sans encodage.
nf_juge() { # nf_juge <texte>
  /bin/bash -c 'eval "$(sed -n "/^non_ascii()/p" "$1")"
    ( trap "" XFSZ; ulimit -f 0; if non_ascii "$2"; then echo "non ASCII"; else echo ASCII; fi ) 2>/dev/null | cat' _ "$p/scripts/notifier.sh" "$1"
}
verifier_exact "non_ascii sans temporaire inscriptible : « bloquée » est non ASCII" 0 "non ASCII" nf_juge "bloquée"
verifier_exact "non_ascii sans temporaire inscriptible : « Essai 1 » est ASCII" 0 "ASCII" nf_juge "Essai 1"

# PRD 020, issue 020-02 : CA-04 (nouveaux noms lus), CA-08 (valeur vide sous l'ancien nom, plus prioritaire : notification désactivée, avec l'avertissement de RG-05)
rm -f .factory.conf .factory.local.conf outils/args.txt outils/message.txt
printf 'NOTIFICATION_COMMAND=%s\nNOTIFICATION_RECIPIENT=cible@example.com\nNOTIFICATION_SENDER=Fabrique <fab@example.com>\n' "$p/outils/faux-envoi.sh" > .factory.conf
verifier_exact "ca04_--test avec NOTIFICATION_COMMAND, NOTIFICATION_RECIPIENT et NOTIFICATION_SENDER : envoyé, sortie d'erreur vide" 0 "Notification envoyée à cible@example.com." scripts/notifier.sh --test
[ "$(tail -1 outils/args.txt)" = "cible@example.com" ] && [ "$(sed -n 1p outils/message.txt)" = "From: Fabrique <fab@example.com>" ] && [ "$(sed -n 2p outils/message.txt)" = "To: cible@example.com" ] && ok "ca04_le double reçoit le destinataire réglé en dernier argument et l'en-tête From réglé" || ko "ca04_le double reçoit le destinataire et l'en-tête From" "$(tr '\n' '|' < outils/args.txt 2>&1) $(head -2 outils/message.txt | tr '\n' '|')"
printf 'NOTIFICATION_COMMAND=\n' > .factory.local.conf
verifier_exact "ca08_NOTIFICATION_COMMAND= (vide) dans .factory.local.conf : notification désactivée (3), message de configuration incomplète" 3 "Notification non envoyée : configuration incomplète (renseignez NOTIFICATION_COMMAND dans .factory.local.conf)." scripts/notifier.sh --test
printf 'NOTIFICATION_COMMANDE=\n' > .factory.local.conf
verifier_exact "ca08_NOTIFICATION_COMMANDE= (vide, ancien nom) dans .factory.local.conf et NOTIFICATION_COMMAND dans .factory.conf : désactivée comme avec le nouveau nom vide, avertissement de RG-05" 3 "AVERTISSEMENT : clé NOTIFICATION_COMMANDE obsolète (.factory.local.conf) : renommez-la NOTIFICATION_COMMAND (scripts/migrer-config.sh)
Notification non envoyée : configuration incomplète (renseignez NOTIFICATION_COMMAND dans .factory.local.conf)." scripts/notifier.sh --test
rm -f .factory.conf .factory.local.conf
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
