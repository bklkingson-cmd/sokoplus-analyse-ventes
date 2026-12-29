-- =============================================================================
-- SokoPlus Distribution — Étape SQL 5 : contrôler le nettoyage   [COMPLÉTÉ]
-- Un analyste senior prouve que ses chiffres sont justes AVANT de les présenter.
-- =============================================================================

-- [TODO 1] Ce que le nettoyage a retiré : l'entonnoir, du fichier brut à la table de ventes
SELECT 1 AS ordre, 'Clients bruts' AS etape, COUNT(*) AS nb                      FROM raw.clients
UNION ALL SELECT 2, 'Clients uniques',                            COUNT(*)       FROM clean.dim_client
UNION ALL SELECT 3, 'Commandes brutes',                           COUNT(*)       FROM raw.commandes
UNION ALL SELECT 4, 'Commandes rattachées à un client',           COUNT(*)       FROM clean.commandes
UNION ALL SELECT 5, 'Commandes livrées',                          COUNT(*)       FROM clean.commandes WHERE statut = 'Livrée'
UNION ALL SELECT 6, 'Lignes brutes',                              COUNT(*)       FROM raw.lignes_commande
UNION ALL SELECT 7, 'Lignes sans doublon',                        COUNT(DISTINCT ligne_id) FROM raw.lignes_commande
UNION ALL SELECT 8, 'Lignes de commandes livrées',                COUNT(DISTINCT l.ligne_id)
          FROM raw.lignes_commande l JOIN clean.commandes c USING (commande_id) WHERE c.statut = 'Livrée'
UNION ALL SELECT 9, 'Lignes retenues (quantité entre 1 et 999)',  COUNT(*)       FROM clean.fact_ventes
ORDER BY ordre;
-- Résultat : 914 -> 900 clients ; 14 226 -> 14 217 commandes rattachées -> 13 201 livrées ;
-- 35 517 -> 35 367 lignes sans doublon -> 32 813 de commandes livrées -> 32 641 retenues.
-- ✅ 900 clients uniques et 32 641 lignes : conforme au README.
-- L'essentiel des lignes écartées vient des commandes annulées ou retournées : c'est voulu, pas une perte.


-- [TODO 2] Il ne reste que 6 villes et 3 canaux propres
SELECT 'ville' AS colonne, COALESCE(ville, '(vide)') AS valeur, COUNT(*) AS nb FROM clean.dim_client GROUP BY ville
UNION ALL
SELECT 'canal', COALESCE(canal, '(vide)'), COUNT(*) FROM clean.commandes GROUP BY canal
UNION ALL
SELECT 'statut', COALESCE(statut, '(vide)'), COUNT(*) FROM clean.commandes GROUP BY statut
ORDER BY colonne, valeur;
-- ✅ 6 villes, 3 canaux, 3 statuts, et aucune ligne « (vide) » : rien n'a échappé aux CASE du script 04.


-- [TODO 3] Aucune date vide, période du 01/01/2025 au 31/12/2026
SELECT COUNT(*) FILTER (WHERE date_commande IS NULL) AS dates_vides,
       MIN(date_commande) AS premiere_vente,
       MAX(date_commande) AS derniere_vente
FROM clean.fact_ventes;
-- ✅ 0 date vide, première vente le 2025-01-01, dernière le 2026-12-31.


-- [TODO 4] CA brut − remises = CA net, et CA net − coût = marge, à l'arrondi près (2 centimes par ligne)
SELECT COUNT(*) FILTER (WHERE ABS(ca_brut - montant_remise - ca_net) > 0.02) AS lignes_ca_incoherentes,
       COUNT(*) FILTER (WHERE ABS(ca_net - cout_total - marge_brute) > 0.02) AS lignes_marge_incoherentes,
       ROUND(SUM(ca_brut) - SUM(montant_remise) - SUM(ca_net), 2)            AS ecart_total_usd
FROM clean.fact_ventes;
-- ✅ 0 ligne incohérente. L'écart total est de 8,03 $ sur plus de 4 millions de CA brut :
-- c'est l'accumulation des arrondis au centime sur 32 641 lignes, pas une erreur.


-- [TODO 5] Les chiffres de référence par année
SELECT EXTRACT(YEAR FROM date_commande)::INT AS annee,
       ROUND(SUM(ca_net))                    AS ca_net,
       ROUND(SUM(marge_brute))               AS marge_brute,
       COUNT(DISTINCT commande_id)           AS nb_commandes
FROM clean.fact_ventes
GROUP BY 1
ORDER BY 1;
-- ✅ 2025 : CA 1 750 572 · marge 364 643 · 6 099 commandes
-- ✅ 2026 : CA 2 166 163 · marge 423 594 · 7 082 commandes
-- Les deux CA sont ceux du README : on peut analyser.

