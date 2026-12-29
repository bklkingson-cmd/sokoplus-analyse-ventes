-- =============================================================================
-- SokoPlus Distribution — Étape SQL 3 : profiler les données brutes   [COMPLÉTÉ]
-- Règle d'or : on ne nettoie JAMAIS sans avoir d'abord mesuré les problèmes.
-- Sous chaque requête : le résultat obtenu et ce qu'on en déduit.
-- =============================================================================

-- EXEMPLE (fourni) : combien de lignes dans chaque table brute ?
SELECT 'clients' AS table_source, COUNT(*) AS nb FROM raw.clients
UNION ALL SELECT 'commandes', COUNT(*) FROM raw.commandes
UNION ALL SELECT 'lignes_commande', COUNT(*) FROM raw.lignes_commande;
-- Résultat : 914 clients, 14 226 commandes, 35 517 lignes de commande.


-- [TODO 1] Quels client_id apparaissent plusieurs fois ?
-- « versions » compte les fiches DIFFÉRENTES pour un même client. S'il vaut 1, les doublons
-- sont de simples copies ; s'il vaut 2, il faudrait choisir la bonne fiche.
SELECT client_id,
       COUNT(*) AS nb_lignes,
       COUNT(DISTINCT (nom_client, type_client, ville, pays, email, date_inscription)) AS versions
FROM raw.clients
GROUP BY client_id
HAVING COUNT(*) > 1
ORDER BY client_id;
-- Résultat : 14 clients en double, chacun présent 2 fois, toujours avec versions = 1.
-- 914 − 14 = 900 clients réels. On peut supprimer les copies sans perdre d'information.


-- [TODO 2] De combien de façons différentes les villes sont-elles écrites ?
-- Les crochets rendent visibles les espaces parasites, qu'on ne voit pas à l'œil nu.
SELECT pays, '[' || ville || ']' AS ville_brute, COUNT(*) AS nb
FROM raw.clients
GROUP BY pays, ville
ORDER BY pays, ville;
-- Résultat : 25 écritures différentes pour 6 villes réelles.
-- Quatre causes : majuscules (DAKAR), espaces (« Kinshasa  »), accents oubliés (Lome), abréviations (Kin, Brazza).


-- [TODO 3] Combien de clients ont un type_client vide ? Un email vide ?
SELECT COUNT(*) FILTER (WHERE COALESCE(TRIM(type_client), '') = '') AS type_client_vide,
       COUNT(*) FILTER (WHERE COALESCE(TRIM(email), '') = '')       AS email_vide
FROM raw.clients;
-- Résultat : 21 types vides, 162 emails vides (sur 914 lignes, doublons compris).
-- Le type vide devient « Non renseigné » : on garde le client et on n'invente rien.
-- L'email vide n'a pas d'importance ici : il ne sert pas à l'analyse.


-- [TODO 4] Les dates de commande sont-elles toutes au même format ?
SELECT COUNT(*) FILTER (WHERE date_commande ~ '^\d{4}-\d{2}-\d{2}$') AS format_aaaa_mm_jj,
       COUNT(*) FILTER (WHERE date_commande ~ '^\d{2}/\d{2}/\d{4}$') AS format_jj_mm_aaaa,
       COUNT(*) FILTER (WHERE date_commande !~ '^\d{4}-\d{2}-\d{2}$'
                          AND date_commande !~ '^\d{2}/\d{2}/\d{4}$') AS autre_format,
       COUNT(*) FILTER (WHERE date_commande ~ '^\d{2}/\d{2}/\d{4}$'
                          AND SPLIT_PART(date_commande, '/', 2)::INT > 12) AS mois_impossible
FROM raw.commandes;
-- Résultat : 13 385 au format AAAA-MM-JJ, 841 au format JJ/MM/AAAA, 0 autre.
-- « mois_impossible » = 0 confirme que le 2e nombre est toujours un mois : c'est bien JJ/MM, pas MM/JJ.


-- [TODO 5] Quelles valeurs prennent les colonnes statut et canal ?
SELECT 'statut' AS colonne, '[' || statut || ']' AS valeur, COUNT(*) AS nb FROM raw.commandes GROUP BY statut
UNION ALL
SELECT 'canal', '[' || canal || ']', COUNT(*) FROM raw.commandes GROUP BY canal
ORDER BY colonne, valeur;
-- Résultat : 8 écritures pour 3 statuts, 6 écritures pour 3 canaux.
-- Danger : un simple WHERE statut = 'Livrée' oublierait 1 090 commandes livrées (LIVRÉE, Livree, livree).


-- [TODO 6] Y a-t-il des commandes dont le client n'existe pas (« orphelines ») ?
SELECT COUNT(*) AS commandes_orphelines
FROM raw.commandes co
LEFT JOIN raw.clients cl ON cl.client_id = co.client_id
WHERE cl.client_id IS NULL;
-- Résultat : 9 commandes orphelines (0,06 %). Sans client, pas de pays : on les exclut.


-- [TODO 7] Combien de lignes de commande sont en double (même ligne_id) ?
SELECT COUNT(*) - COUNT(DISTINCT ligne_id)                                            AS lignes_en_double,
       COUNT(*) - (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM raw.lignes_commande) x) AS dont_copies_exactes
FROM raw.lignes_commande;
-- Résultat : 150 lignes en double, toutes des copies exactes. Les garder gonflerait le CA.


-- [TODO 8] Quantités nulles, négatives ou aberrantes ; prix avec virgule ; remises vides
SELECT COUNT(*) FILTER (WHERE quantite::INT = 0)                      AS quantite_nulle,
       COUNT(*) FILTER (WHERE quantite::INT < 0)                      AS quantite_negative,
       COUNT(*) FILTER (WHERE quantite::INT >= 1000)                  AS quantite_aberrante,
       MAX(quantite::INT) FILTER (WHERE quantite::INT < 1000)         AS plus_grande_quantite_normale,
       COUNT(*) FILTER (WHERE prix_unitaire LIKE '%,%')               AS prix_avec_virgule,
       COUNT(*) FILTER (WHERE COALESCE(TRIM(remise_pct), '') = '')    AS remise_vide
FROM raw.lignes_commande;
-- Résultat : 120 quantités nulles, 60 négatives, 6 aberrantes, 1 006 prix avec virgule, 1 422 remises vides.
-- La plus grande quantité normale est 50 : le seuil de 1 000 ne risque pas d'écarter une vraie grosse commande.


-- =============================================================================
-- SYNTHÈSE : les règles de nettoyage appliquées au script 04
--   1. Clients en double (14)            -> on garde une seule fiche par client_id
--   2. Villes (25 écritures)             -> 6 villes officielles
--   3. Type de client vide (21)          -> « Non renseigné »
--   4. Dates en deux formats             -> un vrai type DATE
--   5. Canaux (6) et statuts (8)         -> 3 canaux et 3 statuts
--   6. Commandes orphelines (9)          -> exclues
--   7. Lignes en double (150)            -> supprimées
--   8. Prix avec virgule (1 006)         -> convertis en nombres
--   9. Remise vide (1 422)               -> 0. HYPOTHÈSE à faire confirmer par la Direction commerciale
--  10. Quantités <= 0 ou >= 1 000 (186)  -> exclues
--  11. Commandes annulées ou retournées  -> exclues (définition du brief)
-- =============================================================================
