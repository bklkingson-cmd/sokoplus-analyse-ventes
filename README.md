# SokoPlus Distribution — Pourquoi la marge baisse quand les ventes montent ?

**Projet de data analyst de bout en bout : Excel · SQL (PostgreSQL) · Python · Power BI · GitHub**

> Projet de fin de bootcamp DataLendo. Entreprise et données fictives.

![Tableau de bord Power BI, vue d'ensemble](images/dashboard_page1.png)

## Le contexte
SokoPlus Distribution approvisionne des commerçants dans six capitales africaines. En 2026, ses ventes progressent nettement, mais sa rentabilité baisse. La Directrice commerciale veut savoir **où la marge se perd, pourquoi, et que faire en 2027**.

## Les résultats en 30 secondes
| Constat | Chiffre |
|---|---|
| Croissance du CA 2026 | +23,7 % (2 166 163 $) |
| Évolution du taux de marge | −1,27 point (20,83 % → 19,56 %) |
| Marge perdue, cause n°1 : remises du terrain à Dakar et Yaoundé depuis avril 2026 | ≈ 33 900 $ |
| Marge perdue, cause n°2 : hausse des coûts alimentaires non répercutée depuis juillet 2026 | ≈ 27 300 $ |
| Pays ayant atteint leur objectif | 2 sur 6 (Sénégal, Togo) |
| Clients qui font 80 % du CA 2026 | 202 sur 847 |

**Recommandations 2027 :** plafonner les remises terrain à 5 % · revoir les prix ou les achats alimentaires · rappeler 67 gros clients qui ralentissent ou sont partis · ajouter la marge aux objectifs → [synthèse complète](05_rapport/synthese.md)

## La démarche
```mermaid
flowchart LR
    A[ERP<br/>CSV bruts] --> C[(PostgreSQL<br/>raw → clean → analytics)]
    B[Fichiers Excel] -->|Power Query| C
    C --> D[Python<br/>pandas · Plotly · RFM]
    D -->|segments| C
    C --> E[Power BI]
    E --> F[Recommandations]
```

| Étape | Outil | Ce que j'ai fait |
|---|---|---|
| 1 | Excel | Nettoyage reproductible du catalogue (48 produits) et dépivotage des objectifs (72 lignes) avec Power Query |
| 2 | SQL | Mesure de la qualité, modèle en étoile (32 641 ventes, 900 clients), contrôles, 9 questions métier |
| 3 | Python | Visualisation, chiffrage des deux causes en dollars, segmentation RFM de 882 clients |
| 4 | Power BI | Modèle en étoile, mesures DAX, rapport de 3 pages : une page, une question |

## Le tableau de bord Power BI
**Diagnostic de la marge : où perd-on de l'argent ?**

![Diagnostic de la marge](images/dashboard_page2.png)

**Clients : qui faut-il protéger ?**

![Segmentation des clients](images/dashboard_page3.png)

## Les analyses Python
**Deux marches dans le taux de marge, en avril puis en juillet 2026**

![CA net et taux de marge par mois](images/01_ca_et_taux_de_marge.png)

**Les remises triplent à deux endroits précis**

![Taux de remise par pays et canal](images/02_remises_pays_canal.png)

**L'alimentaire décroche au 3e trimestre 2026**

![Taux de marge par catégorie](images/03_marge_par_categorie.png)

**Ce que chaque cause retire au taux de marge**

![Cascade du taux de marge](images/04_cascade_taux_de_marge.png)

## Reproduire le projet
Prérequis : PostgreSQL 15+, Python 3.10+, Excel 2016+, Power BI Desktop.

```bash
python -m venv .venv
.venv\Scripts\activate            # macOS / Linux : source .venv/bin/activate
pip install -r requirements.txt
psql -U postgres -c "CREATE DATABASE sokoplus;"
```
1. Copier `.env.example` en `.env` et y mettre son mot de passe PostgreSQL.
2. Depuis la racine du projet, lancer les scripts de `02_sql/` dans l'ordre, de 01 à 08 : `psql -U postgres -d sokoplus -f 02_sql/01_creer_schemas.sql`, etc.
3. Exécuter `03_python/analyse_sokoplus.ipynb`.
4. Ouvrir `04_powerbi/SokoPlus_Dashboard.pbip`, adapter le paramètre `DossierDonnees`, puis cliquer sur Actualiser.

## Compétences démontrées
- Nettoyer des données de façon reproductible et prouver par des contrôles que le résultat est juste
- Modéliser en étoile et écrire des requêtes avec CTE et fonctions de fenêtrage
- Isoler les causes d'une baisse de marge et les chiffrer en dollars
- Segmenter une clientèle (RFM) et en tirer une liste d'actions
- Restituer à une direction : une page, des chiffres, des décisions

## Auteur
**[bklkingson-cmd](https://github.com/bklkingson-cmd)** sur GitHub
