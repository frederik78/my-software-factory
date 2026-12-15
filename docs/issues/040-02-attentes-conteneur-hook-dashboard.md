---
id: 040-02
titre: Attentes de suite-conteneur.sh, du hook et de la boucle du dashboard sans durée serrée, réécriture du PRD 008 CA-14
prd: docs/prd/040-tests-sans-faux-echec.md
besoin: F-61
statut: Fait
depend_de: []
criteres: [CA-06, CA-07, CA-08, CA-16, CS-02]
branche: feat/040-02-attentes-conteneur-hook-dashboard
commits: [0c56967, 675ae4a, 5e8616b, 8ffbf43, 9a83d2b, cbcd3d2]
revue: docs/reviews/040-02.md
---

## Objectif
Les tests de durée maximale et de signaux du conteneur, du hook de début d'agent et de la boucle du dashboard concluent sur les événements et les tours, plus sur des secondes.

## Périmètre
- Dans : T-04 à T-08 (`hook-agents-claude.sh`, `suite-conteneur.sh`, `dashboard.sh` sous `factory/scripts/tests/`, avec leurs doubles) ; règles RG-01 à RG-07 ; les attentes bornées (I-02) et pauses fixes (I-03) de `suite-conteneur.sh`, du hook et du cas de la boucle ; aucun processus ni écriture hors du dossier temporaire après une limite de sécurité (CS-02).
- Dans : relecture complète des fichiers touchés et inventaire complété (RG-12) ; titres qui annoncent une durée disparue corrigés.
- Dans, réécriture d'un ancien PRD (PRD 040, section 10) : PRD 008 CA-14 devient « aucun cas qui réussit n'attend 30 s » ; son test dans `dashboard.sh` accepte les limites de sécurité d'au moins 120 s sans accepter un cas réussi qui attend 30 s. PRD 008 CS-05 reste inchangé.
- Hors : modification d'un script de la factory (RG-11 : défaut établi remonté à l'utilisateur avec la preuve) ; `lancer-suite.sh` (040-01) ; coûts (040-03) ; I-02 et I-03 des autres fichiers ou sections, version, CHANGELOG et preuve réelle (040-04).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 040. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca06_…`, `cs02_…`). Aucune vérification supprimée, ignorée ni relancée jusqu'au succès (RG-13) ; variantes `bash` 3.2 et 5, avec et sans `setsid`, conservées.

## Preuve attendue
Pour chaque test modifié : réussite sur le code juste (`--section`) ; T-04 à T-08, un retard injecté plus long que l'ancienne limite fait échouer le test sur `develop` et le laisse réussir après (si non injectable, le dire) ; chaque défaut injecté de CA-06 à CA-08 (copie jetable, jamais commité) fait échouer son cas ; CA-16 : texte avant / après du PRD 008 et test qui refuse un cas réussi attendant 30 s ; `scripts/criteres-sans-test.sh 040-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-15 : FIN-ISSUE OK 040-02 cbcd3d2 : 7896 tests, 0 échec, 0 ignoré ; suite en conteneur
