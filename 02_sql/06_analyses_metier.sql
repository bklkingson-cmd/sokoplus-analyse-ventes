-- =============================================================================
-- SokoPlus Distribution — Étape SQL 6 : répondre aux questions de la Direction   [COMPLÉTÉ]
-- -----------------------------------------------------------------------------
-- « Nos ventes ont fortement progressé en 2026, mais notre rentabilité baisse.
--   Où perdons-nous de la marge, et que faire en 2027 ? »
-- Pour chaque question : la requête, puis le résultat et l'interprétation en commentaire.
-- =============================================================================

-- Q1. Les grands indicateurs par année, avec l'évolution
-- LAG() va chercher la valeur de la ligne précédente, donc ici de l'année d'avant.
WITH par_annee AS (
    SELECT EXTRACT(YEAR FROM date_commande)::INT AS annee,
           SUM(ca_net)                 AS ca_net,
           SUM(marge_brute)            AS marge,
           COUNT(DISTINCT commande_id) AS nb_commandes,
           COUNT(DISTINCT client_id)   AS clients_actifs
    FROM clean.fact_ventes
    GROUP BY 1
)
SELECT annee,
       ROUND(ca_net)                                                              AS ca_net,
       ROUND(100 * (ca_net / LAG(ca_net) OVER (ORDER BY annee) - 1), 1)           AS evol_ca_pct,
       ROUND(marge)                                                               AS marge,
       ROUND(100 * (marge / LAG(marge) OVER (ORDER BY annee) - 1), 1)             AS evol_marge_pct,
       ROUND(100 * marge / ca_net, 2)                                             AS taux_marge_pct,
       ROUND(100 * (marge / ca_net - LAG(marge / ca_net) OVER (ORDER BY annee)), 2) AS ecart_pts,
       nb_commandes,
       ROUND(ca_net / nb_commandes, 2)                                            AS panier_moyen,
       clients_actifs
FROM par_annee
ORDER BY annee;
-- Résultat   | CA net    | Marge   | Taux    | Commandes | Panier   | Clients actifs
--    2025    | 1 750 572 | 364 643 | 20,83 % | 6 099     | 287,03 $ | 748
--    2026    | 2 166 163 | 423 594 | 19,56 % | 7 082     | 305,87 $ | 847
-- Interprétation : le CA prend 23,7 %, la marge seulement 16,2 %. Le taux recule de 1,27 point.
-- L'entreprise gagne plus en valeur, mais garde moins sur chaque dollar vendu. Le contrôleur de gestion a raison.


-- Q2. Taux de marge par pays, 2025 et 2026 côte à côte
-- FILTER permet de calculer les deux années dans une seule lecture de la table.
SELECT cl.pays,
       ROUND(SUM(v.ca_net) FILTER (WHERE v.date_commande >= '2026-01-01')) AS ca_2026,
       ROUND(100 * SUM(v.marge_brute) FILTER (WHERE v.date_commande <  '2026-01-01')
                 / SUM(v.ca_net)      FILTER (WHERE v.date_commande <  '2026-01-01'), 2) AS taux_marge_2025,
       ROUND(100 * SUM(v.marge_brute) FILTER (WHERE v.date_commande >= '2026-01-01')
                 / SUM(v.ca_net)      FILTER (WHERE v.date_commande >= '2026-01-01'), 2) AS taux_marge_2026,
       ROUND(100 * (SUM(v.marge_brute) FILTER (WHERE v.date_commande >= '2026-01-01')
                  / SUM(v.ca_net)      FILTER (WHERE v.date_commande >= '2026-01-01')
                  - SUM(v.marge_brute) FILTER (WHERE v.date_commande <  '2026-01-01')
                  / SUM(v.ca_net)      FILTER (WHERE v.date_commande <  '2026-01-01')), 2) AS ecart_pts
FROM clean.fact_ventes v
JOIN clean.dim_client cl USING (client_id)
GROUP BY cl.pays
ORDER BY ecart_pts;
-- Résultat (écart en points) : Sénégal −3,59 · Cameroun −3,23 · Togo −0,54 · Congo −0,21 · RDC +0,02 · Gabon +0,47
-- Interprétation : la baisse n'est PAS générale. Deux pays sur six la portent presque entièrement.


-- Q3. Piste n°1, les remises : pays × canal × semestre, uniquement au-dessus de 8 %
SELECT cl.pays, v.canal,
       TO_CHAR(v.date_commande, 'YYYY') || '-S' || CASE WHEN EXTRACT(MONTH FROM v.date_commande) <= 6 THEN 1 ELSE 2 END AS semestre,
       ROUND(100 * SUM(v.montant_remise) / SUM(v.ca_brut), 1) AS taux_remise_pct,
       ROUND(SUM(v.montant_remise))                           AS remises_usd
FROM clean.fact_ventes v
JOIN clean.dim_client cl USING (client_id)
GROUP BY 1, 2, 3
HAVING SUM(v.montant_remise) / SUM(v.ca_brut) > 0.08
ORDER BY 1, 2, 3;
-- Résultat : 4 lignes seulement, toutes en « Commercial terrain » et toutes en 2026.
--    Sénégal  : 9,9 % au S1 puis 14,5 % au S2   |   Cameroun : 10,5 % au S1 puis 14,2 % au S2


-- Q3 bis. Pour comparer : le taux de remise « normal » de chaque canal en 2025
SELECT canal, ROUND(100 * SUM(montant_remise) / SUM(ca_brut), 1) AS taux_remise_2025_pct
FROM clean.fact_ventes
WHERE date_commande < '2026-01-01'
GROUP BY canal
ORDER BY 2 DESC;
-- Résultat 2025 : terrain 4,9 % · WhatsApp 2,9 % · site web 2,1 %
-- Interprétation : au Sénégal et au Cameroun, le terrain accorde environ 3 fois la remise habituelle.
-- Le S1 est un mélange : normal de janvier à mars, élevé dès avril (détail mensuel dans le notebook Python).


-- Q4. Piste n°2, les coûts : taux de marge par catégorie et par trimestre
SELECT p.categorie,
       TO_CHAR(v.date_commande, 'YYYY-"T"Q')              AS trimestre,
       ROUND(100 * SUM(v.marge_brute) / SUM(v.ca_net), 1) AS taux_marge_pct,
       ROUND(100 * SUM(v.cout_total) / SUM(v.ca_brut), 1) AS cout_sur_ca_brut_pct
FROM clean.fact_ventes v
JOIN clean.dim_produit p USING (produit_id)
GROUP BY 1, 2
ORDER BY 1, 2;
-- Résultat Alimentaire 2026 : T1 15,2 % · T2 13,5 % · T3 5,5 % · T4 5,5 %. Les 4 autres catégories restent stables.
-- Interprétation : le coût passe de 82 % à 89 % du prix de vente avant remise en juillet 2026, et y reste.
-- Le fournisseur a augmenté ses prix, SokoPlus n'a pas répercuté la hausse.


-- Q5. Tendance mensuelle : CA net, cumul annuel, moyenne mobile sur 3 mois
WITH mensuel AS (
    SELECT DATE_TRUNC('month', date_commande)::DATE AS mois, SUM(ca_net) AS ca_net
    FROM clean.fact_ventes
    GROUP BY 1
)
SELECT TO_CHAR(mois, 'YYYY-MM')                                                        AS mois,
       ROUND(ca_net)                                                                   AS ca_net,
       ROUND(SUM(ca_net) OVER (PARTITION BY EXTRACT(YEAR FROM mois) ORDER BY mois))    AS cumul_annuel,
       ROUND(AVG(ca_net) OVER (ORDER BY mois ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)) AS moyenne_mobile_3m
FROM mensuel
ORDER BY mois;
-- Résultat : de 104 118 $ en janvier 2025 à 248 131 $ en décembre 2026 (record) ; décembre est le meilleur mois des deux années.
-- Interprétation : la moyenne mobile passe de 184 838 $ (déc. 2025) à 212 201 $ (déc. 2026). La croissance est réelle.
-- À savoir : les 2 premières moyennes mobiles portent sur 1 puis 2 mois, faute d'historique.


-- Q6. Les 3 produits qui rapportent le plus de marge dans chaque catégorie en 2026
WITH classement AS (
    SELECT p.categorie, p.nom_produit,
           SUM(v.marge_brute) AS marge,
           RANK() OVER (PARTITION BY p.categorie ORDER BY SUM(v.marge_brute) DESC) AS rang
    FROM clean.fact_ventes v
    JOIN clean.dim_produit p USING (produit_id)
    WHERE v.date_commande >= '2026-01-01'
    GROUP BY 1, 2
)
SELECT categorie, rang, nom_produit, ROUND(marge) AS marge_2026
FROM classement
WHERE rang <= 3
ORDER BY categorie, rang;
-- Résultat (n°1 de chaque catégorie) : Farine de blé 50 kg 21 051 $ · Boisson énergisante 13 650 $ · Couches bébé 10 725 $ ·
--    Ventilateur sur pied 31 332 $ · Kit solaire 50 W 17 719 $
-- Interprétation : le petit électroménager rapporte le plus. Farine et riz tirent l'alimentaire :
-- c'est par ces deux produits qu'il faut commencer la révision des prix.


-- Q7. Loi de Pareto : combien de clients font 80 % du CA 2026 ?
WITH ca_client AS (
    SELECT client_id, SUM(ca_net) AS ca
    FROM clean.fact_ventes
    WHERE date_commande >= '2026-01-01'
    GROUP BY client_id
),
cumul AS (
    SELECT client_id, ca,
           ROW_NUMBER() OVER (ORDER BY ca DESC, client_id)                       AS rang,
           SUM(ca) OVER (ORDER BY ca DESC, client_id) / SUM(ca) OVER ()          AS part_cumulee
    FROM ca_client
)
SELECT MIN(rang) FILTER (WHERE part_cumulee >= 0.80)                             AS clients_pour_80_pct,
       COUNT(*)                                                                  AS clients_actifs_2026,
       ROUND(100.0 * MIN(rang) FILTER (WHERE part_cumulee >= 0.80) / COUNT(*), 1) AS part_des_clients_pct,
       ROUND(100 * MAX(part_cumulee) FILTER (WHERE rang <= 10), 1)               AS poids_du_top_10_pct
FROM cumul;
-- Résultat : 202 clients sur 847 actifs (23,8 %) font 80 % du CA 2026. Les 10 premiers pèsent 17,1 %.
-- Interprétation : concentration classique, proche du 80/20. Aucun client ne tient l'entreprise à lui seul,
-- mais en perdre quelques dizaines dans ce groupe se verrait tout de suite.


-- Q8. Clients à risque : actifs en 2025, aucune commande depuis le 1er juillet 2026
WITH silencieux AS (
    SELECT client_id,
           MAX(date_commande)                                          AS derniere_commande,
           SUM(ca_net) FILTER (WHERE date_commande < '2026-01-01')     AS ca_2025
    FROM clean.fact_ventes
    GROUP BY client_id
    HAVING MIN(date_commande) < '2026-01-01'
       AND MAX(date_commande) < '2026-07-01'
)
SELECT COUNT(*)                                             AS clients_a_risque,
       ROUND(SUM(ca_2025))                                  AS ca_2025_concerne,
       ROUND(100 * SUM(ca_2025) / (SELECT SUM(ca_net) FROM clean.fact_ventes WHERE date_commande < '2026-01-01'), 1) AS part_ca_2025_pct
FROM silencieux;
-- Résultat : 124 clients, qui avaient acheté pour 214 304 $ en 2025, soit 12,2 % du CA de l'année.
-- Interprétation : plus d'un dollar sur dix de 2025 venait de clients devenus silencieux.


-- Q8 bis. La liste nominative, les plus gros d'abord : à remettre aux commerciaux
SELECT v.client_id, cl.nom_client, cl.type_client, cl.ville,
       ROUND(SUM(v.ca_net) FILTER (WHERE v.date_commande < '2026-01-01')) AS ca_2025,
       MAX(v.date_commande)                                                AS derniere_commande
FROM clean.fact_ventes v
JOIN clean.dim_client cl USING (client_id)
GROUP BY 1, 2, 3, 4
HAVING MIN(v.date_commande) < '2026-01-01'
   AND MAX(v.date_commande) < '2026-07-01'
ORDER BY ca_2025 DESC
LIMIT 15;
-- Résultat : les 7 premiers sont des grossistes, à plus de 12 000 $ chacun en 2025. C'est la liste d'appels prioritaire.


-- Q9. Réalisé et objectif 2026 par pays
-- On agrège CHAQUE table avant de les joindre : une jointure directe multiplierait les lignes
-- d'objectifs par le nombre de ventes et gonflerait les totaux.
WITH realise AS (
    SELECT cl.pays, SUM(v.ca_net) AS ca
    FROM clean.fact_ventes v
    JOIN clean.dim_client cl USING (client_id)
    WHERE v.date_commande >= '2026-01-01'
    GROUP BY cl.pays
),
objectif AS (
    SELECT pays, SUM(objectif_ca) AS objectif
    FROM clean.objectifs
    GROUP BY pays
)
SELECT COALESCE(o.pays, 'TOTAL')                     AS pays,
       ROUND(SUM(r.ca))                              AS realise,
       ROUND(SUM(o.objectif))                        AS objectif,
       ROUND(SUM(r.ca) - SUM(o.objectif))            AS ecart,
       ROUND(100 * SUM(r.ca) / SUM(o.objectif), 1)   AS atteinte_pct
FROM objectif o
LEFT JOIN realise r USING (pays)
GROUP BY ROLLUP (o.pays)
ORDER BY atteinte_pct DESC;
-- Résultat : Sénégal 111,6 % · Togo 105,8 % · Cameroun 97,6 % · RDC 95,7 % · Congo 94,0 % · Gabon 93,2 % · TOTAL 99,3 %
-- Interprétation : 2 pays sur 6 atteignent leur objectif. L'entreprise manque la cible de 15 337 $.
-- Piège : le Sénégal dépasse son objectif de CA en accordant des remises qui détruisent sa marge.


-- =============================================================================
-- CONCLUSION SQL : ce qu'on peut déjà répondre à la Directrice
--   1. Les ventes montent de 23,7 %, mais le taux de marge passe de 20,83 % à 19,56 %.
--   2. Deux causes localisées : les remises du terrain à Dakar et Yaoundé, et le coût de l'alimentaire depuis juillet 2026.
--   3. 124 clients de 2025 (12,2 % du CA d'alors) sont silencieux : les rappeler avant de chercher de nouveaux clients.
-- =============================================================================
