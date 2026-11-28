---
id: 008-02
titre: Boucle du dashboard : erreur de génération sans arrêt, signaux, page atomique
prd: docs/prd/008-boucle-dashboard-code-a-jour.md
besoin: F-11
statut: Fait
depend_de: [008-01]
criteres: [CA-07, CA-08, CA-09, CA-10, CS-03, CS-04, CS-05]
branche: feat/008-02-erreur-generation-sans-arret
commits: [2196106, 45152b5, a69de52, a77237d, 0d32e90, 58e4107, b9bf249, 16cc85b, 7054b45, 7fc6308, b98dd7a, 14e16d6, f9d035a]
revue: APPROUVÉ (itération 2, docs/reviews/008-02.md)
---

## Objectif
Erreur de génération sans arrêt, signaux, page atomique, pas de boucle serrée, sortie d'erreur et temporaires.

## Périmètre
- Dans : Erreur de génération sans arrêt, signaux, page atomique, pas de boucle serrée, sortie d'erreur et temporaires.
- Hors : les autres issues du PRD 008 (voir le découpage de sa section 9).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca10_…`, `cs07_…`).

## Preuve attendue
Un test par critère qui échoue puis réussit (RED constaté), suite verte, `scripts/criteres-sans-test.sh 008-02` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-25 : RED constaté : ca07, cs03, cs05 (2196106, 3 sur 3) ; ca08 bibliothèque absente (a69de52 ; les variantes script absent ou illisible passaient déjà après 45152b5, lib-config illisible donnait déjà une erreur) ; ca09 6 sur 6 et cs04 4 sur 5 (b9bf249 ; lien vers un fichier déjà remplacé sans suivre la cible).
- 2026-11-25 : ca10 sans RED (écriture atomique existante conservée) ; utilité prouvée par mutation (écriture directe dans la page : 4 lectures incomplètes sur 60).
- 2026-11-25 : effets visibles aussi en mode une génération (choix du développeur, à confirmer) : bibliothèque absente ou illisible = code 1 sans page (avant : page sans ses fonctions, code 0) ; lien symbolique à la place de la page = remplacé par la page, jamais suivi.
- 2026-11-25 : FIN-ISSUE OK 008-02 a3cf361 : 2611 tests, 0 échec, 0 ignoré (un premier passage sous charge : 1 échec non identifié, non reproduit).
- 2026-11-25 (itération 2) : cas réécrit d'un test de 008-01 : `ca03` (b98dd7a). Cause de l'instabilité : un signal arrête désormais la boucle génération en cours comprise (CA-09) ; l'exécution du contrôle de statuts doublé alors en cours, tuée avec son groupe au milieu de sa remontée des ancêtres, laissait une chaîne partielle, comptée comme exécution sans processus de génération. Le code de dashboard.sh n'est pas en cause. Le doublé écrit maintenant une ligne FIN ; seules les exécutions terminées sont comptées et au plus une exécution interrompue est admise. Preuves : 3 échecs sur 6 sous charge avant, 3 sur 3 en forçant l'arrêt en pleine remontée ; après, 0 sur 10 sous charge et 0 sur 3 forcés ; mutations « deux contrôles par génération » et « génération dans le processus de la boucle » toujours tuées.
- 2026-11-25 (itération 2) : `ca08` vérifie le code de la génération en échec (127, 126, 1) (14e16d6) : la mutation M2 (lib-config illisible en 64) échoue.
- 2026-11-25 (itération 2) : FIN-ISSUE OK 008-02 08e1d92 : 2611 tests, 0 échec, 0 ignoré (pendant 4 autres fin-issue en parallèle) ; ca03 hors suite : 89 passages verts sur 89 sous charge (charge 17 à 100).
- 2026-11-25 : revue 2 APPROUVÉ ; FIN-ISSUE OK 008-02 91f19ee : 2611 tests, 0 échec, 0 ignoré (session).
