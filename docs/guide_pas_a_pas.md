# Comprendre le projet, étape par étape

Ce guide explique **ce qui a été fait et pourquoi**, avec des mots simples. L'idée : que vous puissiez défendre chaque chiffre devant un jury ou un manager.

## L'histoire en une minute
Un commerçant vend plus qu'avant, mais il lui reste moins sur chaque vente. Où part l'argent ? Il n'y a que trois réponses possibles : il **vend moins cher** (remises), il **achète plus cher** (coûts), ou il **vend davantage de produits peu rentables** (mélange des ventes). Tout le projet consiste à vérifier ces pistes, une par une, avec des données fiables.

La réponse tient en deux points :
- à Dakar et Yaoundé, les commerciaux terrain accordent des remises trois fois plus fortes depuis avril 2026 ;
- depuis juillet 2026, l'alimentaire coûte plus cher à l'achat, et les prix de vente n'ont pas suivi.

## Quatre mots à maîtriser
Prenons une vente : 10 articles affichés à 10 $, achetés 7 $ pièce, avec 5 % de remise.

| Mot | Calcul | Résultat |
|---|---|---|
| CA brut | 10 × 10 $ | 100 $ |
| CA net | 100 $ − 5 % | 95 $ |
| Marge brute | 95 $ − (10 × 7 $) | 25 $ |
| Taux de marge | 25 ÷ 95 | 26,3 % |

Passez la remise à 15 % : le CA net tombe à 85 $, la marge à **15 $**. Dix points de remise ont fait disparaître **40 % de la marge**. C'est ce mécanisme qui joue à Dakar et Yaoundé.

## Étape 1 — Excel : nettoyer sans retoucher à la main
**Fichier :** `01_excel/preparation_sokoplus.xlsx`

Corriger une cellule à la main va vite, mais le mois prochain il faut recommencer, et personne ne sait ce qui a été changé. Power Query fait l'inverse : on écrit la recette une fois, et on la rejoue d'un clic.

- **Tâche A, le catalogue.** Sept défauts repérés, puis corrigés dans un ordre qui compte. On supprime le doublon **en dernier** : deux lignes identiques peuvent paraître différentes à cause d'un simple espace.
- **Tâche B, les objectifs.** Le fichier a un mois par colonne. « Dépivoter », c'est remettre les mois en lignes : 6 villes × 12 mois = 72 lignes.
- **Tâche A4.** L'alimentaire a la marge la plus faible du catalogue (16,7 %, contre 29,6 % pour le petit électroménager). Un indice pour la suite.
- **Tâche D, le contrôle croisé.** `controle_croise_ventes.xlsx` retrouve le CA net des deux années avec un tableau croisé dynamique.

## Étape 2 — SQL : une base à laquelle on peut se fier
**Fichiers :** `02_sql/`, de 01 à 08

On travaille en trois couches, comme dans une cuisine : `raw` (les courses, telles que livrées), `clean` (les ingrédients lavés et coupés), `analytics` (les assiettes prêtes à servir).

- **03, mesurer.** On compte les problèmes avant de les corriger. Exemple : 25 façons d'écrire 6 villes.
- **04, nettoyer.** Le piège principal est le statut. Un filtre sur « Livrée » seul oublierait 1 090 commandes écrites « LIVRÉE », « Livree » ou « livree ».
- **05, prouver.** 32 641 lignes, 1 750 572 $ et 2 166 163 $ : les trois chiffres de contrôle sont retrouvés.
- **06, répondre.** Neuf questions, chacune avec son résultat et son interprétation.
- **07, publier.** Des vues propres, sans les emails des clients : on n'expose pas une donnée personnelle dont le rapport n'a pas besoin.

**Question probable du jury : pourquoi agréger avant de joindre, en Q9 ?** Parce que chaque objectif serait répété autant de fois qu'il y a de ventes. Le total serait faux, sans aucun message d'erreur.

## Étape 3 — Python : mettre un montant sur chaque cause
**Fichier :** `03_python/analyse_sokoplus.ipynb`, déjà exécuté. L'énoncé vide reste à côté.

« Les remises sont trop fortes » est une opinion. « Elles ont coûté 33 900 $ » est un argument. Pour chiffrer, on compare la réalité à une **situation normale** :

| Cause | Situation normale | Perte |
|---|---|---|
| Remises | Le taux de remise 2025 du même canal | ≈ 33 900 $ |
| Alimentaire | Le rapport coût sur prix du 1er semestre 2026 | ≈ 27 300 $ |

**Et si on vous dit que les remises ont fait vendre plus ?** C'est possible, mais elles n'ont pas payé. Avec 14,5 % de remise au lieu de 4,9 %, il fallait vendre **112 % de plus** pour gagner autant. Les ventes ont augmenté de 34,5 %.

**La segmentation RFM** note chaque client de 1 à 5 sur trois questions : a-t-il acheté récemment ? souvent ? beaucoup ? On obtient cinq groupes, et surtout deux listes d'appels.

## Étape 4 — Power BI : un outil pour chaque mois
**Fichiers :** `04_powerbi/SokoPlus_Dashboard.pbip` et `04_powerbi/GUIDE_POWERBI.md`

Trois pages, une question par page. Le guide donne les étapes d'ouverture, les valeurs à retrouver et l'explication de chaque mesure DAX.

## Étape 5 — La synthèse
**Fichiers :** `05_rapport/synthese.md` et `synthese.pdf`

Une page, sans jargon, avec des actions, des responsables et des gains estimés. Les limites sont écrites noir sur blanc : une analyse honnête est plus convaincante qu'une analyse sans défaut.

## Étape 6 — GitHub
Le `README.md` est prêt pour votre portfolio. Suivez `docs/publier_sur_github.md` pour les commits.

## Ce qu'il vous reste à faire
- [ ] Écrire votre nom dans `README.md` et dans `05_rapport/synthese.md`, puis refaire le PDF (extension « Markdown PDF » de VS Code)
- [ ] Ouvrir `preparation_sokoplus.xlsx`, faire *Données → Actualiser tout*, vérifier que l'onglet Contrôles affiche partout OK
- [ ] Créer votre base PostgreSQL et lancer les scripts 01 à 08, pour les voir tourner chez vous
- [ ] Ouvrir le rapport Power BI, contrôler les valeurs, enregistrer le `.pbix` et les trois captures
- [ ] Publier sur GitHub avec votre compte

## Les hypothèses à connaître
1. Une remise vide compte pour 0. Cela concerne 1 422 lignes : à faire confirmer par la Direction commerciale.
2. Dix-huit clients n'ont aucune vente retenue : ils sont dans la base, mais pas dans la segmentation.
3. Les gains annoncés pour 2027 supposent des ventes stables. Ce sont des ordres de grandeur, pas des promesses.
