# Étape 4 — Le tableau de bord, expliqué pas à pas

Le rapport est livré au format **projet Power BI** (`.pbip`). C'est un format officiel de Power BI Desktop, écrit en fichiers texte : Git peut donc suivre chaque changement.

> **À savoir :** le modèle et les pages ont été vérifiés avec la bibliothèque et les schémas de Microsoft, mais le rapport n'a pas encore été ouvert dans Power BI Desktop. C'est à vous de faire ce premier contrôle, avec le tableau de la section 2.

## 1. Ouvrir le rapport
1. Installez une version récente de Power BI Desktop.
2. Double-cliquez sur `SokoPlus_Dashboard.pbip`. Si Power BI refuse, cochez les options « projet Power BI (.pbip) », « TMDL » et « PBIR » dans *Fichier → Options → Fonctionnalités d'évaluation*, puis redémarrez.
3. Les pages sont vides au départ : le projet ne contient pas les données. Cliquez sur **Actualiser**.
4. Si Power BI ne trouve pas les fichiers : *Transformer les données → Modifier les paramètres → DossierDonnees*, et indiquez le chemin de votre dossier `data\processed\`, avec la barre oblique inverse à la fin.
5. *Fichier → Enregistrer sous* → `SokoPlus_Dashboard.pbix`, dans ce dossier. C'est le livrable demandé.

## 2. Contrôler avant de regarder
Choisissez **Année = 2026**, sans autre filtre. Si un chiffre diffère, on corrige d'abord.

| Page | Indicateur | Valeur attendue |
|---|---|---|
| Vue d'ensemble | CA net | **2 166 163** |
| Vue d'ensemble | Marge brute | 423 594 |
| Vue d'ensemble | Taux de marge | 19,6 % |
| Vue d'ensemble | Panier moyen | 305,87 |
| Vue d'ensemble | Clients actifs | 847 |
| Vue d'ensemble | CA sur un an / marge sur un an | +23,7 % / +16,2 % |
| Vue d'ensemble | Écart du taux de marge | −1,27 point |
| Vue d'ensemble | Taux de remise | 5,1 % |
| Vue d'ensemble | Objectif atteint | 99,3 % (Sénégal 111,6 %, Togo 105,8 %) |
| Diagnostic de la marge | Remise la plus forte | Sénégal · Commercial terrain, 12,7 % |
| Diagnostic de la marge | Alimentaire, 2026 T3 | 5,5 % |
| Clients | Champions / à risque / perdus | 165 / 261 / 142 |
| Clients | CA des clients à risque | 437 803 |

*Pourquoi 12,7 % ici et 14,5 % dans la synthèse ?* Le tableau de bord montre toute l'année 2026, y compris janvier à mars, quand les remises étaient encore normales. La synthèse regarde la période d'avril à décembre.

## 3. Le modèle en étoile
Au centre, `Ventes`. Autour, les tables qui servent à filtrer : `Date`, `Clients`, `Produits`, `Pays`.

| Relation | Pourquoi |
|---|---|
| Date → Ventes, Date → Objectifs | Le même filtre de date agit sur le réalisé et sur l'objectif |
| Clients → Ventes, Produits → Ventes | Un client ou un produit a plusieurs ventes |
| Pays → Clients, Pays → Objectifs | Les objectifs sont par pays, les ventes par client : `Pays` est leur point commun |
| Clients ↔ Segments (1-1) | Chaque client a un seul segment |

## 4. Les mesures DAX
Elles sont déjà dans la table `_Mesures`. À relire avant de présenter : on doit pouvoir expliquer chacune.

| Mesure | Formule | Ce qu'elle dit |
|---|---|---|
| CA Net | `SUM(Ventes[ca_net])` | Ce que les clients paient, remise déduite |
| CA Brut | `SUM(Ventes[ca_brut])` | Ventes au prix affiché, avant remise |
| Remises | `SUM(Ventes[montant_remise])` | Montant total des remises accordées |
| Marge Brute | `SUM(Ventes[marge_brute])` | Ce qui reste après le coût d'achat |
| Nb Commandes | `DISTINCTCOUNT(Ventes[commande_id])` | Une commande a plusieurs lignes : on compte les numéros distincts |
| Clients Actifs | `DISTINCTCOUNT(Ventes[client_id])` | Clients ayant acheté au moins une fois sur la période |
| Taux de Marge | `DIVIDE([Marge Brute], [CA Net])` | Marge gardée sur 100 $ vendus. DIVIDE évite l'erreur quand il n'y a pas de vente |
| Taux de Remise | `DIVIDE([Remises], [CA Brut])` | Part du prix affiché laissée au client |
| Panier Moyen | `DIVIDE([CA Net], [Nb Commandes])` | Montant moyen d'une commande |
| CA N-1 | `CALCULATE([CA Net], SAMEPERIODLASTYEAR('Date'[Date]))` | Le CA de la même période, un an plus tôt |
| Marge N-1 | `CALCULATE([Marge Brute], SAMEPERIODLASTYEAR('Date'[Date]))` | La marge de la même période, un an plus tôt |
| Taux de Marge N-1 | `CALCULATE([Taux de Marge], SAMEPERIODLASTYEAR('Date'[Date]))` | Le taux de marge un an plus tôt |
| Évol CA % | `DIVIDE([CA Net] - [CA N-1], [CA N-1])` | Progression du CA sur un an |
| Évol Marge % | `DIVIDE([Marge Brute] - [Marge N-1], [Marge N-1])` | Progression de la marge sur un an |
| Écart Taux de Marge (pts) | `IF(NOT ISBLANK([Taux de Marge N-1]), ([Taux de Marge] - [Taux de Marge N-1]) * 100)` | Différence entre deux taux : elle se lit en points, pas en % |
| Objectif CA | `SUM(Objectifs[objectif_ca])` | Les objectifs n'existent que pour 2026 |
| Atteinte Objectif % | `IF(NOT ISFILTERED(Ventes[canal]), DIVIDE(CALCULATE([CA Net], KEEPFILTERS('Date'[Année] = 2026)), [Objectif CA]))` | Réalisé 2026 sur objectif 2026. Vide si un canal est choisi, car il n'y a pas d'objectif par canal |
| Clients à Risque | `CALCULATE(COUNTROWS(Segments), Segments[segment] = "À risque")` | Ils ralentissent, mais ont commandé il y a moins de six mois |
| Clients Perdus | `CALCULATE(COUNTROWS(Segments), Segments[segment] = "Perdus")` | Aucune commande depuis plus de six mois |
| Clients Champions | `CALCULATE(COUNTROWS(Segments), Segments[segment] = "Champions")` | Récents, fréquents, gros montants |
| CA des Clients à Risque | `CALCULATE(SUM(Segments[montant]), Segments[segment] = "À risque")` | CA 2025-2026 de ces clients |
| Montant Client | `SUM(Segments[montant])` | CA 2025-2026 du client |

Deux mesures de plus, `Titre Synthèse` et `Titre Remises`, écrivent les titres. Ils changent avec les filtres : le mois prochain, ils ne raconteront pas l'histoire du mois dernier.

## 5. Les trois pages
1. **Vue d'ensemble : est-ce qu'on va bien ?** Les indicateurs, leur évolution, la courbe mensuelle, les objectifs.
2. **Diagnostic de la marge : où perd-on de l'argent ?** La matrice pays × canal colore les remises élevées. Les courbes par catégorie montrent la chute de l'alimentaire.
3. **Clients : qui faut-il protéger ?** Le poids de chaque segment et la liste d'appels. Le filtre « Segment de la liste » est réglé sur « À risque » ; choisissez « Perdus » pour voir les clients à reconquérir.

La courbe mensuelle et celle des catégories ignorent volontairement le filtre Année : une tendance se lit sur deux ans.

## 6. Se brancher sur PostgreSQL plutôt que sur les CSV
Les consignes proposent les deux. Les CSV évitent la question du mot de passe au premier essai. Pour passer à PostgreSQL : *Transformer les données*, sélectionnez `Ventes`, *Éditeur avancé*, et remplacez tout par :

```
let
    Source = PostgreSQL.Database("localhost", "sokoplus"),
    Ventes = Source{[Schema = "analytics", Item = "v_ventes"]}[Data]
in
    Ventes
```
Faites de même avec `v_clients`, `v_produits`, `v_objectifs` et `segments_clients`. Rien d'autre ne change : les noms de colonnes sont identiques.

## 7. Terminer le livrable
Exportez une capture de chaque page dans `images/` : `dashboard_page1.png`, `dashboard_page2.png`, `dashboard_page3.png`. Ajoutez ensuite la première en haut du `README.md` : `![Tableau de bord](images/dashboard_page1.png)`.
