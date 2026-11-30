# Fin commune de la suite (PRD 022, RG-02) : récapitulatif des échecs et résumé, complet ou partiel ; chargée par run.sh et par un fichier de tests lancé seul.
[ -z "$sel_mode" ] || [ "$section_n" -eq "$sel_m" ] || { echo "GARDE-FOU : $section_n section(s) rencontrée(s) pour $sel_m dans l'index des sections : arrêt de la suite" >&2; exit 2; }
echo
[ "$echecs" -eq 0 ] || printf 'Récapitulatif des échecs (%s) :\n%s' "$echecs" "$recapitulatif"
if [ -n "$sel_partiel" ]; then # exécution partielle (RG-05) : jamais le résumé de la suite complète
  if [ "$echecs" -eq 0 ]; then echo "TESTS PARTIELS OK : $total vérifications, $sel_k section(s) sur $sel_m"; else echo "TESTS PARTIELS EN ECHEC : $echecs sur $total, $sel_k section(s) sur $sel_m"; fi
elif [ "$echecs" -eq 0 ]; then echo "TESTS OK : $total vérifications"; else echo "TESTS EN ECHEC : $echecs sur $total"; fi
[ "$echecs" -eq 0 ]
