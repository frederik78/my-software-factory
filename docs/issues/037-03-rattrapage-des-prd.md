---
id: 037-03
titre: Rattrapage de la ligne besoin dans les PRD existants et preuve sur le dépôt réel
prd: docs/prd/037-lien-prd-vers-besoin.md
besoin: F-16
statut: À faire
depend_de: [037-02]
criteres: [CA-13, CA-14, CA-15, CS-05]
branche: feat/037-03-rattrapage-des-prd
commits: []
revue:
---

## Objectif
Tous les PRD de `docs/prd/` portent leur ligne `besoin:` ; `scripts/statuts.sh` ne signale plus aucun A20, A21 ni A22 sur le dépôt.

## Périmètre
- Dans : RG-15 du PRD 037 : deux lignes ajoutées (ligne de tête en troisième ligne, puis une ligne vide) à chaque PRD examiné qui n'a pas la ligne au moment de la livraison (38 au 2026-12-11 : 001 à 036, 038, 039), valeurs du tableau de la section 1, dont les deux écarts : 024 reçoit F-50 et 032 reçoit [F-50, F-52].
- Hors : tout script, prompt, fichier de configuration et `backlog.md` ; le PRD 037 (il porte déjà la ligne) ; documentation et version (037-04).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 037. Ils se vérifient sur le dépôt réel, par la session (PRD 037, section 9, seams de test) :
l'issue n'ajoute aucun fichier de test (CS-05).

## Preuve attendue
Avant / après de `scripts/statuts.sh` (nombre d'A20, A21, A22 et d'erreurs), `git diff --stat` et `git diff --numstat` (2 lignes ajoutées, 0 supprimée par PRD), `scripts/couverture-prd.sh` identique avant et après pour chaque PRD, sorties consignées dans les notes.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-12-11 : PRD 037 et découpage validés par l'utilisateur.
- 2026-12-11 : `scripts/criteres-sans-test.sh 037-03` ne compare que les identifiants, pas le PRD : des tests d'autres PRD portent déjà `ca13_`, `ca14_`, `ca15_`, `cs05_`. Son OK ne prouve rien ici ; seule la preuve ci-dessus compte.
