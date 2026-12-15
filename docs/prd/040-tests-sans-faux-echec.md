# PRD 040 : les tests de la factory ne donnent pas de faux échec quand plusieurs suites tournent
besoin: F-61

## En clair
*Lecture sans contexte : ce bloc résume le document ; les règles et critères qui suivent sont destinés aux tests.*

**Le problème.** Plusieurs suites de tests peuvent tourner en même temps (D-161). La machine est alors plus lente, et des tests qui exigent « moins de 2 secondes » échouent alors que le code est juste (constaté : 5 s pour 3 s permises ; 21 s pour 20 s). Un faux échec bloque une fusion et pousse à relancer sans comprendre.

**Ce que ce besoin change** (F-61)
1. Un test d'attente vérifie **ce qui s'est passé avant quoi**, plus combien de temps cela a pris. Une limite très large (au moins 120 s) reste, seulement pour qu'un test ne bloque jamais.
2. Un test de coût garde une mesure de temps, avec une limite large ou un rapport entre deux mesures. La borne de 40 s écrite dans deux anciens PRD passe à 120 s.
3. Les tests intermittents sont corrigés quelle qu'en soit la cause.
4. Chaque test modifié prouve qu'il échoue encore quand on casse ce qu'il protège.
5. Seuls les tests changent : un défaut établi dans un script de la factory est d'abord remonté à l'utilisateur, avec sa preuve.

Décisions : D-172, D-173, D-175 et réponses de l'utilisateur du 2026-12-11 (section 11). Tant que ce besoin n'est pas livré, le critère CA-26 du PRD 035 (deux suites en conteneur puis un `fin-issue.sh`, les trois OK) reste non atteint. Le « produit » est la suite de tests de la factory (`factory/scripts/tests/`). Contraintes : bash 3.2 à 5, macOS, Linux (dont le conteneur de suite), Windows (Git Bash et WSL), aucune dépendance ajoutée, aucun réseau. Pas d'ADR.

## 1. Contexte : ce qui est observé

Relevé par lecture du code ; rien n'a été relancé pour ce document. L'inventaire est complété par l'issue qui traite chaque fichier (RG-12).

### 1.1 Attentes mesurées par une durée
| N° | Fichier de tests, cas | Limite actuelle | Ce que le test protège |
|---|---|---|---|
| T-01 | `lancer-suite.sh`, `ca01_lancer rend la main` | moins de 3 s (le titre dit 5 s) | `lancer` n'attend pas la fin de la suite |
| T-02 | `lancer-suite.sh`, `ca03_les quatre refus` | moins de 2 s | un refus est immédiat, sans file d'attente |
| T-03 | `lancer-suite.sh`, `ca21_suite interrompue : créneau rendu` | moins de 15 s | l'interruption supprime le conteneur sans attendre sa fin |
| T-04 | `hook-agents-claude.sh`, hook de début | 2 s au plus pour 4 appels | le hook n'attend pas la description de l'agent |
| T-05 | `suite-conteneur.sh`, `ca14` durée maximale (3 cas) | moins de 20 s | le client du moteur est arrêté, le faux conteneur n'est pas attendu (faux échec observé : 21 s) |
| T-06 | `suite-conteneur.sh`, `ca14_TERM perdu` | moins de 15 s | aucune attente interne n'est subie |
| T-07 | `suite-conteneur.sh`, `ca18_TERM à tout le groupe` | moins de 15 s | la durée maximale n'est pas attendue |
| T-08 | `dashboard.sh`, `cs05` de la boucle | 2 à 6 lancements en 5 s | une génération en échec n'est pas relancée en rafale |

### 1.2 Coûts mesurés
| N° | Fichier de tests, cas | Limite actuelle |
|---|---|---|
| C-01 | `suite.sh`, `cs08_cout_borne` | 1 s en secondes entières |
| C-02 | `verify-clean.sh`, `cs03_cout_borne` | 1 s en secondes entières |
| C-03 | `statuts.sh`, `cs04_liste` | 3 fois une référence en secondes entières, plancher 1 s (faux échec observé : 5 s pour 3) |
| C-04 | `statuts.sh`, `cs04_lineaire` | rapport 4,75 (marge annoncée par le test : environ 20 %) ; porté à 5,5 par 040-03, avec un montage où chaque besoin dépend aussi de deux besoins `Fait` (rapport mesuré : 3,81 seul, 7,55 avec le défaut ; PRD 011 CS-04 et D-75, révisés le 2026-12-15) |
| C-05 | `statuts.sh`, `cs03_volumes` | 10 s |
| C-06 | `statuts.sh`, `ca07_cout_neutralisation` | 30 s annoncées dans le titre |
| C-07 | `statuts.sh`, `cs04_volumes`, `cs04_volume_chaine`, `cs04_volume_cycle` | 40 s, passe à 120 s (RG-15) |
| C-08 | `statuts.sh`, `cs03_a17` | 40 s |

Pour C-06, la lecture montre une durée affichée dans le titre ; aucune comparaison à 30 s n'a été vue à la ligne du test (à vérifier).

### 1.3 Dépendances au temps qui ne se voient pas comme une limite (absentes de l'inventaire initial)
| N° | Où | Dépendance |
|---|---|---|
| I-01 | `lancer-suite.sh`, `ca02`, `ca03`, `ca04`, `ca05` | La suite factice dure 2, 4, 5 ou 8 s et les vérifications « pendant qu'elle tourne » doivent tenir dedans. `ca03_deux lancer simultanés` : si le second démarre plus de 2 s après le premier, les deux passent |
| I-02 | Attentes bornées courtes (`lancer-suite.sh` 20 et 30 s, `suite-conteneur.sh` 20 s, faux conteneur qui abandonne à 30 s, `hook-agents-claude.sh` 5 s, `consigner.sh`, `controle-fusion.sh` et `dashboard.sh` 5 à 20 s) | L'attente expire en silence et le test continue : l'échec apparaît plus loin, avec un message sans rapport |
| I-03 | Pauses fixes avant une vérification (par exemple 0,3 s après un `KILL`, 2,5 s après un signal) | L'état attendu est supposé atteint au bout de la pause |

### 1.4 Le test intermittent `ca21_suite tuée par KILL : son créneau est repris au lancer suivant`
Observé une fois, sur la suite complète en conteneur : la sortie est la seule ligne `SUITE LANCÉE`, sans `Créneau périmé repris`.

**Établi par lecture du code**
1. Cette sortie signifie que, quand le second `lancer` a examiné les créneaux, ni le créneau 1 ni son registre de conteneur n'existaient : sinon il aurait écrit l'avis de reprise ou refusé.
2. Seuls la suite elle-même (à sa fin normale) et un autre `lancer` retirent un créneau. Une suite tuée par `KILL` pendant que son faux conteneur attend ne le peut pas. La préparation du test n'était donc pas en place au moment du `KILL`.
3. Le test ne contrôle pas sa préparation : la sortie et le code du premier `lancer` sont jetés, l'expiration de l'attente « le conteneur est prêt » est ignorée, et le numéro de processus lu dans le créneau n'est pas vérifié (vide, le `KILL` échoue sans effet visible).
4. Seconde fragilité, non observée : après le `KILL`, la suite orpheline continue et son registre tient le créneau tant qu'elle vit (D-168, comportement voulu). Le test relance aussitôt : si l'orpheline n'a pas fini, le résultat est `SUITE REFUSÉE : une suite tourne déjà`.

**Hypothèses sur la raison de la préparation manquée** (aucune reproduite ; toutes donnent la sortie observée)
- H1 : sur une machine chargée, la suite n'a pas repris le créneau dans la fenêtre d'environ 5 s du lanceur, qui l'a alors refusée (`la suite n'a pas démarré`).
- H2 : un appel au faux moteur a dépassé sa borne (20 s) et la suite s'est repliée sur la machine.
- H3 : la suite s'est arrêtée avant d'atteindre le conteneur (copie, créneau).
- H4, la moins probable : un processus fils de la suite exécute le nettoyage de fin hérité et rend le créneau. `suite-conteneur.sh` se protège de ce cas (observé sous bash 5), `lancer-suite.sh` non.

**Défaut du lanceur ?** Non établi. H1 et H4 seraient des comportements du lanceur et non du test : si l'une est établie, elle est remontée à l'utilisateur avec la preuve avant toute modification du lanceur (RG-11).

## 2. Exigences et règles de gestion

### 2.1 Tests d'attente (D-173)
- **RG-01** Un test d'attente conclut sur l'**ordre des événements** : ce qui doit « ne pas attendre » rend la main alors que la chose à ne pas attendre n'est pas finie, et ne peut pas finir avant que le test le lui permette (feu vert).
- **RG-02** Un double qui abandonne de lui-même (faux conteneur, fausse suite, fausse attente) laisse une **trace d'abandon**. Un test qui prouve qu'une attente n'a pas été subie vérifie l'absence de cette trace.
- **RG-03** Une suite factice « en cours » le reste jusqu'au feu vert du test, jamais pendant une durée choisie.
- **RG-04** Une limite de sécurité n'existe que contre le blocage. Elle vaut au moins 120 s. Quand elle expire, le test échoue **à cet endroit** avec un message qui nomme ce qui était attendu ; il ne continue pas.
- **RG-05** Avant de vérifier un effet, le test vérifie sa préparation (la commande de préparation a réussi, le processus visé est identifié et vivant). Une préparation manquée est un échec dont le message dit « préparation », avec la sortie de la commande et le journal de la suite.
- **RG-06** Une pause fixe ne sert jamais à supposer qu'un état est atteint : le test attend l'état lui-même.
- **RG-07** `cs05` de la boucle du dashboard compte des **tours** (une attente demandée par la boucle entre deux lancements) et non des secondes : au plus un lancement et un message par tour, sur 5 tours.

### 2.2 Tests de coût (D-173)
- **RG-08** Un test de coût compare soit à une limite large, soit à une autre mesure prise dans la même exécution. Il mesure plus finement que la seconde.
- **RG-09** Un rapport entre deux mesures alterne les deux mesures (A, B, A, B, A, B) et garde la meilleure de chaque côté, pour qu'une charge passagère les touche toutes deux.
- **RG-10** Une limite absolue **choisie par une issue** vaut au moins le double de la plus longue durée mesurée sur le code juste avec deux suites en cours, **et** reste inférieure à la durée mesurée avec le défaut injecté. Si les deux ne sont pas possibles, le test passe au rapport. Les mesures sont écrites dans l'issue. Une limite écrite dans un PRD ne change qu'avec l'accord de l'utilisateur. La borne de 120 s de RG-15 est fixée par l'utilisateur : RG-10 ne la recalcule pas.

### 2.3 Périmètre et lanceur
- **RG-11** Ce besoin ne modifie que les tests et leurs doubles. Un défaut établi dans un script de la factory est remonté à l'utilisateur avec la preuve avant toute modification.
- **RG-12** Chaque issue relit en entier les fichiers qu'elle touche et complète l'inventaire de 1.1 à 1.3 (limites, pauses, durées de suites factices). Chaque entrée est corrigée ou gardée avec sa raison.
- **RG-13** Aucune vérification n'est supprimée, ignorée ni relancée automatiquement jusqu'au succès. Les codes et sorties attendus restent les mêmes.
- **RG-14** La version et le journal des changements suivent la règle de versionnement de la factory.

### 2.4 Borne portée à 120 s
- **RG-15** La borne de 40 s des PRD 011 CS-04 et 037 CS-04 (cas C-07, et le test de 037 CS-04) passe à **120 s**. Conséquences :
  - un ralentissement qui reste sous 120 s n'est plus détecté par ces cas ; la croissance du coût reste surveillée par le rapport de C-04 ;
  - leur défaut injecté est choisi pour dépasser 120 s ;
  - la limite de sécurité d'une exécution mesurée par ces cas est strictement supérieure à 120 s (le code actuel coupe certaines à 120 s), pour qu'un dépassement soit dit comme tel ;
  - si le code juste dépasse 60 s avec deux suites en cours, la mesure est remontée à l'utilisateur.

### 2.5 Hors périmètre
- Réduire la durée des suites (PRD 038).
- La règle « jamais deux suites en même temps » écrite dans `AGENTS.md` et la skill `deliver` : son alignement sur D-161 relève de l'issue 035-08.
- Une machine saturée au point que les limites de sécurité expirent.
- Garantir qu'aucun autre test n'est intermittent : un nouveau cas relève d'une correction avec la même méthode.

## 3. Modèle de données
Aucune donnée persistante ni clé de configuration nouvelle.
- **Feu vert** : signal que seul le test donne à un double pour qu'il finisse.
- **Trace d'abandon** : marque laissée par un double qui finit sans feu vert.
- **Défaut injecté** : modification volontaire, dans une copie jetable, qui recrée ce que le test protège.

## 4. Contrats
Formats inchangés de la suite : `  ok`, `  ECHEC`, `TESTS OK : <n> vérifications`, `TESTS EN ECHEC : <x> sur <n>`, mêmes codes. Les identifiants de critère dans les noms de tests sont gardés ; un titre qui annonce une durée disparue ou changée est corrigé.

## 5. Cas limites
- Le défaut injecté fait bloquer la commande observée : le test échoue à la limite de sécurité, sans laisser de processus.
- Le double finit par abandon alors que le code est juste (machine très lente) : échec explicite, jamais un succès.
- Suite orpheline encore vivante après un `KILL` : le test attend sa fin (registre retiré) avant de relancer.
- `bash` 3.2 et 5, avec et sans `setsid` : les deux variantes restent vérifiées.
- Lancé sous `root` ou dans le conteneur : les cas aujourd'hui sautés le restent, sans nouveau saut.

## 6. Critères d'acceptation
Aucun critère ne se juge sur une durée serrée. « Défaut injecté » : toujours dans une copie jetable du dépôt, jamais commité. **Preuve avant / après** : pour T-01 à T-08, un retard injecté dans la commande observée, plus long que l'ancienne limite, fait échouer le test sur `develop` et le laisse réussir après ; quand le retard n'est pas injectable, l'issue le dit.

### Attentes
- **CA-01** Given une suite factice qui attend le feu vert, When `lancer` s'exécute (avec et sans `setsid`), Then il rend la main alors que le journal n'a pas de ligne de fin ; Given le défaut « `lancer` attend la fin de la suite », Then le test échoue.
- **CA-02** Given une suite qui attend le feu vert, When les quatre `lancer` concurrents et les deux `lancer` simultanés s'exécutent, Then les refus et le succès unique sont rendus avant tout feu vert, quel que soit le retard entre eux ; Given le défaut « un `lancer` concurrent attend son tour », Then le test échoue.
- **CA-03** Given une suite en conteneur interrompue (`TERM`), When son créneau est rendu, Then le faux conteneur n'a laissé aucune trace d'abandon et la suppression par le nom est consignée ; Given le défaut « l'interruption ne supprime pas le conteneur », Then le test échoue.
- **CA-04** Given une suite tuée par `KILL`, When le test relance, Then il a d'abord vérifié que la suite tenait un créneau et attendait dans le conteneur, puis que la suite orpheline a fini ; la sortie commence par `Créneau périmé repris : …`. Given le défaut « un créneau dont le processus n'existe plus n'est pas repris », Then le test échoue.
- **CA-05** Given une préparation rendue impossible (suite qui s'arrête avant le conteneur), When le cas de CA-04 s'exécute, Then il échoue avec un message de préparation qui donne la sortie du premier `lancer` et le journal, sans envoyer de signal.
- **CA-06** Given le faux conteneur sans feu vert, When les cas de durée maximale et de signaux (T-05 à T-07) s'exécutent, Then ils concluent sur le verdict, la suppression, la mort du client et l'absence de trace d'abandon ; Given tour à tour les défauts « le client n'est pas arrêté au terme », « l'attente interne est arrêtée par un signal qui peut se perdre » et « l'attente de la durée maximale n'est pas arrêtée avant d'attendre le client », Then le cas correspondant échoue.
- **CA-07** Given la description de l'agent écrite seulement après le retour des quatre appels du hook, When le test s'exécute, Then les descriptions attendues sont inscrites et la sortie des appels est vide ; Given le défaut « le hook attend la description au premier plan », Then le test échoue.
- **CA-08** Given une génération en échec permanent, When la boucle fait 5 tours, Then il y a au plus un lancement et une ligne d'erreur par tour, sans processus accumulé, quel que soit le temps d'un tour ; Given le défaut « relance sans attente après un échec », Then le test échoue.

### Coûts
- **CA-09** Given les cas C-01 à C-08, When on lit l'issue, Then chacun a ses mesures (code juste seul, code juste avec deux suites, code avec le défaut injecté) et respecte RG-08 à RG-10 ; les cas C-07 ont la borne de 120 s et respectent RG-15.
- **CA-10** Given pour chacun de C-01 à C-08 le défaut de coût qu'il protège (neutralisation sans borne préalable ; relecture du backlog pour chaque identifiant d'une liste ; recherche linéaire de chaque dépendance ; coût quadratique sur le volume), When le cas s'exécute, Then il échoue (pour C-07, avec un défaut qui dépasse 120 s). Un cas qui reste vert n'est pas accepté.

### Tout le périmètre
- **CA-11** Given chaque entrée de 1.3 et chaque entrée ajoutée par RG-12, When on lit le code des tests, Then aucune vérification ne dépend d'une durée de suite factice ni d'une pause fixe, et toute attente expirée fait échouer le test à cet endroit ; les entrées gardées sont listées avec leur raison.
- **CA-12** Given la suite avant et après, When on compare, Then aucun identifiant de critère couvert ne disparaît, le nombre de vérifications ne baisse pas et aucun cas nouveau n'est sauté.

### Preuve réelle
- **CA-13** Given la branche finale, When deux suites en conteneur de cibles différentes tournent ensemble puis un `fin-issue.sh` réel en conteneur, une fois, Then toutes finissent OK sans relance ni exclusion, les durées sont consignées et aucun conteneur ni copie ne reste. C'est la preuve attendue par CA-26 du PRD 035.
- **CA-14** Given la branche finale, When deux suites complètes tournent en même temps directement sur la machine (macOS), une fois, Then les deux finissent par `TESTS OK`, et la durée de chacune est consignée.

### Réécriture des anciens PRD (section 10)
- **CA-15** Given la branche de 040-01, When on lit les PRD 021 (RG-10, CA-01 à CA-03) et 033 (RG-06, CA-07), Then leurs durées sont remplacées par un ordre des événements (« sans attendre la fin de la suite », suite factice qui attend un feu vert), avec la limite de sécurité d'au moins 120 s, et 033 CA-07 n'exige plus que le cas CA-02 du PRD 021 passe sans modification.
- **CA-16** Given la branche de 040-02, When on lit le PRD 008 CA-14 et le test qui le contrôle dans `dashboard.sh`, Then le texte dit « aucun cas qui réussit n'attend 30 s » et le test accepte les limites de sécurité d'au moins 120 s sans accepter un cas réussi qui attend 30 s.
- **CA-17** Given la branche de 040-03, When on lit les PRD 011 (CS-04 et sa reprise plus loin dans le document) et 037 CS-04, Then la borne écrite est 120 s.

## 7. Sécurité (owasp-check)

### Modèle de menaces
- **Actifs** : le verdict des tests, qui décide d'une fusion (D-86) ; les processus et fichiers de la machine du développeur.
- **Acteurs** : un changement de code défectueux qu'un test affaibli laisserait passer ; un test qui vise le mauvais processus.
- **Points d'entrée** : les doubles et leurs variables, les fichiers temporaires, les numéros de processus lus dans des fichiers.

### Entrées externes
| Entrée | Règle | Refus | Valeur hostile testée |
|---|---|---|---|
| Numéro de processus lu par un test avant un signal | entier positif, processus du test, jamais le groupe de la suite de tests | échec de préparation, aucun signal | CS-01 |

Aucune entrée nouvelle des scripts de la factory.

### Catégories
- **A01** : un test n'écrit et ne signale que ce qu'il a créé sous le dossier temporaire de la suite (CS-01, CS-02).
- **A03** : les contenus lus dans les créneaux, journaux et fichiers de doubles restent des données, jamais évalués.
- **A04** : échec fermé : attente expirée ou préparation manquée ne donne jamais un succès (CA-05, CA-11).
- **A08** : l'intégrité du verdict est prouvée par défaut injecté (CA-01 à CA-10) ; aucune relance automatique (RG-13).
- **A09** : un échec dit quoi était attendu et montre la sortie utile (RG-04, RG-05), bornée.
- **A02, A05, A06, A07, A10** : non applicables (aucun secret, configuration exposée, dépendance, identité ni requête sortante).

### Critères d'acceptation de sécurité
- **CS-01** Given un numéro de processus vide, `0`, négatif, non numérique ou appartenant au groupe de la suite de tests, When un test s'apprête à envoyer un signal, Then aucun signal n'est envoyé et le cas échoue.
- **CS-02** Given un test interrompu par sa limite de sécurité (défaut injecté qui bloque), When la section finit, Then aucun processus lancé par ce test ne reste et rien n'est écrit hors du dossier temporaire de la suite.
- **CS-03** Given la branche livrée, When on liste les fichiers modifiés, Then seuls `factory/scripts/tests/`, `factory/VERSION`, `factory/CHANGELOG.md`, `factory/UPGRADE.md`, `docs/` et `backlog.md` (statuts) le sont, sauf accord de l'utilisateur donné sur preuve (RG-11) ; aucune dépendance n'est ajoutée.

## 8. Seams de test
La suite elle-même, par ses sections (`--section`) : chaque test modifié est lancé sur le code juste, avec retard injecté, puis avec défaut injecté. Aucun nouveau test de fonction interne.

## 9. Découpage indicatif (issues)
| Issue | Contenu | Critères | Dépend de |
|---|---|---|---|
| 040-01 | `lancer-suite.sh` : T-01 à T-03, test du `KILL`, I-01 et attentes de ce fichier ; réécriture des PRD 021 et 033 | CA-01 à CA-05, CA-15, CS-01 (7) | aucune |
| 040-02 | `suite-conteneur.sh`, hook, boucle du dashboard : T-04 à T-08 ; réécriture du PRD 008 CA-14 et de son test | CA-06 à CA-08, CA-16, CS-02 (5) | aucune |
| 040-03 | Tests de coût C-01 à C-08 ; réécriture des PRD 011 et 037 | CA-09, CA-10, CA-17 (3) | aucune |
| 040-04 | Reste de I-02 et I-03, non-régression, version, preuve réelle | CA-11 à CA-14, CS-03 (5) | 040-01 à 040-03 |

## 10. Critères d'autres PRD touchés
Ces PRD ne sont pas modifiés avec le présent document : l'issue indiquée les réécrit.

| PRD, critère | Texte écrit | Nouveau texte attendu | Issue |
|---|---|---|---|
| 021 RG-10 et CA-01 ; 033 RG-06 et CA-07 | « moins de 5 s » | « sans attendre la fin de la suite » | 040-01 |
| 021 CA-03 | « en moins de 2 s » | « sans attendre la fin de la suite en cours » | 040-01 |
| 021 CA-01, CA-02 ; 033 CA-07 | « suite factice de 3 s / 5 s » | « suite factice qui attend un feu vert » | 040-01 |
| 008 CA-14 | « aucun cas n'attend 30 s » | « aucun cas qui réussit n'attend 30 s » | 040-02 |
| 011 CS-04 ; 037 CS-04 | borne de 40 s | borne de 120 s | 040-03 |

Inchangés : 008 CS-05 (« 5 tours, au plus 6 ») ; 023 CS-04 (« au plus 3 fois ») ; 004 CS-04, 005 CS-03, 007 CS-03 (« temps borné », sans chiffre : les chiffres sont ceux des tests) ; 029 CA-48, non livré (« au plus 3 fois » ; RG-08 et RG-09 s'appliquent à son test).

Si le test de 037 CS-04 existe quand 040-03 est livrée, elle le porte à 120 s ; sinon il naît avec 120 s.

## 11. Décisions reflétées
| Décision | Contenu | Reflété dans |
|---|---|---|
| D-172 | Besoin séparé ; CA-26 du PRD 035 non atteint d'ici là | CA-13 |
| D-173 | Ordre des événements ; coût avec limite large ou rapport ; borne de PRD changée avec accord | RG-01, RG-08, RG-10, section 10 |
| D-175 | Les tests intermittents sont couverts | 1.4, CA-04, CA-05 |
| D-161 | Plusieurs suites peuvent tourner | CA-13, CA-14 |
| Q-01 et Q-03 (utilisateur, 2026-12-11) | Durées des PRD 021 et 033 réécrites en ordre des événements ; limite de sécurité d'au moins 120 s ; PRD 008 CA-14 réécrit | RG-04, CA-15, CA-16 |
| Q-02 (utilisateur, 2026-12-11) | Borne de 40 s des PRD 011 CS-04 et 037 CS-04 portée à 120 s | RG-15, CA-17 |
| Q-04 (utilisateur, 2026-12-11) | F-61 ne touche que les tests ; défaut d'un script remonté avec la preuve | RG-11, CS-03 |
| Q-05 (utilisateur, 2026-12-11) | Preuve avec deux suites faite une fois | CA-13, CA-14 |

## QUESTIONS : aucune
