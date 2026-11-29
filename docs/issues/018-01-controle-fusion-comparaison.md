---
id: 018-01
titre: Contrôle de fusion : avant et après, comparaison par clé, refus et sécurité des sorties
prd: docs/prd/018-fusion-sans-nouvelle-erreur.md
besoin: F-38
statut: Fait
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CA-08, CS-01, CS-02, CS-03]
criteres_justification: la comparaison et la sécurité des sorties se testent ensemble, sur les mêmes dépôts jetables (PRD 018, section 9)
branche: feat/018-01-controle-fusion-comparaison
commits: [505c78d, df0e56a, d97cb43, 183efe3, 9e33c85, 3b9284a, 07951ec, d0b6719, 1e3615d, 8e01571, 5af0b74, 5297ef9, 793131b, a740c27, dee88bd]
revue: docs/reviews/018-01.md
---

## Objectif
`scripts/controle-fusion.sh`, appelé par un hook `pre-merge-commit` posé par le test, lance `scripts/statuts.sh` sur l'état avant et l'état après d'une fusion dans `develop` et refuse la fusion si une erreur nouvelle (clé code + objet) apparaît ; les avis ne comptent pas ; les sorties sont neutralisées et jamais évaluées (PRD 018, RG-02 à RG-07, RG-13, section 4).

## Périmètre
- Dans : la commande `scripts/controle-fusion.sh` et le hook `pre-merge-commit` minimal qui l'appelle (posé par les tests) ; états avant (HEAD) et après (index fusionné), mêmes références Git, même `statuts.sh` (celui de l'état après) ; comparaison littérale par clé ; messages de succès et de refus (50 lignes au plus) ; neutralisation et troncature à 300 caractères.
- Hors : branches autres que `develop`, avance rapide, `--no-verify`, hook `pre-commit`, contrôle impossible, coût et absence de trace (018-02) ; installation par `sync.sh` et `init-projet.sh`, règles de refus de `settings.json` (018-03) ; documentation et version (018-04).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca01_…`, `cs01_…`). Texte du PRD :
- **CA-01** Given un dépôt jetable sur `develop` avec le hook, sans erreur de statut, et une branche qui change le statut d'une issue de façon légale, When on lance `git merge --no-ff <branche>`, Then le commit de fusion est créé, la sortie d'erreur contient `STATUTS FUSION OK : aucune nouvelle erreur de statut (0 déjà présente(s))` et le code est 0.
- **CA-02** Given le même dépôt et une branche qui passe le besoin F-01 à `Spécifié` sans PRD (cas de F-37), When on lance `git merge --no-ff <branche>`, Then aucun commit n'est créé (HEAD inchangé), la fusion est en suspens (`git merge --abort` réussit ensuite), la sortie contient exactement `STATUTS FUSION REFUSÉE : 1 nouvelle(s) erreur(s) de statut`, la ligne `ERREUR E06 besoin F-01 : …` de l'état après et les deux lignes de RG-09, et le code de `git merge` est non nul.
- **CA-03** Given `develop` qui porte déjà E07 sur le besoin F-02, et une branche qui change le motif de cette erreur sans en ajouter, When on fusionne, Then la fusion est acceptée et la ligne de succès dit `(1 déjà présente(s))`.
- **CA-04** Given `develop` qui porte E05 sur le besoin F-03 et une branche après laquelle F-03 porte E06 à la place, When on fusionne, Then la fusion est refusée et seule `ERREUR E06 besoin F-03 : …` est listée ; et Given une branche qui supprime une erreur sans en ajouter, Then la fusion est acceptée.
- **CA-05** Given une branche qui n'ajoute que des avis (par exemple A10, dépendance inconnue), When on fusionne, Then la fusion est acceptée (RG-06).
- **CA-06** Given `develop` dont la dernière issue d'un besoin `En revue` est sur une branche à `Fait`, When on fusionne cette branche, Then la fusion est acceptée (RG-03) ; et Given une modification non indexée de `backlog.md` qui provoquerait une erreur, When on fusionne une branche sans erreur, Then la fusion est acceptée (RG-04).
- **CA-07** Given une branche qui modifie `statuts.sh` pour émettre une erreur supplémentaire sur des données déjà présentes dans `develop`, When on fusionne, Then la fusion est acceptée (RG-05) ; et Given la même branche dont les données ajoutent une nouvelle occurrence de cette erreur sur un autre objet, Then elle est refusée.
- **CA-08** Given une branche qui ajoute 60 erreurs nouvelles de clés distinctes, When on fusionne, Then le refus liste les 50 premières dans l'ordre de `statuts.sh` suivies de `… et 10 autre(s)`.
- **CS-01** Given un backlog de branche dont un identifiant de besoin contient des séquences d'échappement de terminal et un retour chariot, et un `statuts.sh` double qui recopie ces octets bruts dans une ligne `ERREUR`, When on fusionne, Then le message de refus ne contient aucun caractère de contrôle (hors fins de ligne des messages) et chaque ligne fait 300 caractères au plus.
- **CS-02** Given des objets d'erreur contenant `$(touch pwned)`, des accents graves, `;`, `*` et `.*`, When on fusionne, Then aucun fichier `pwned` n'est créé, et `E06 besoin F-1.` avant n'est pas confondu avec `E06 besoin F-10` après (erreur nouvelle, refus).
- **CS-03** Given `statuts.sh` qui écrit une ligne `ERREUR` de plus de 10 000 caractères, When on fusionne, Then le contrôle conclut (accepte ou refuse selon la clé) sans erreur du shell et la ligne affichée est tronquée à 300 caractères.

## Preuve attendue
Un test par critère dans `factory/scripts/tests/run.sh`, sur dépôts jetables isolés : RED constaté sur `develop` avant la livraison (la fusion de CA-02 crée son commit), GREEN après ; sorties de refus recopiées dans la PR ; `scripts/criteres-sans-test.sh 018-01` répond OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-28 : PRD 018 validé par l'utilisateur (Q-01 et Q-02 réponse b ; formes `-n` gardées).
- 2026-11-28 : choix du developer retenus par la session (à confirmer à la relecture du PRD par l'utilisateur) : une clé nouvelle portée par plusieurs lignes n'est listée qu'une fois (première ligne) ; la coupe à 300 caractères inclut « … ».
- 2026-11-28 : revue 2, constat de conformité (garde `|| exit 1` du chargement de lib-constats.sh, sans test) transféré à 018-02 par la session : relève de RG-08 (contrôle impossible, message et test CA-14).
- 2026-11-29 : FIN-ISSUE OK 018-01 fa14c5f : 3664 tests, 0 échec, 0 ignoré
