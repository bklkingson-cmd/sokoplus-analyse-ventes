-- =============================================================================
-- SokoPlus Distribution — Étape SQL 4 : nettoyer et construire le modèle en étoile   [COMPLÉTÉ]
-- -----------------------------------------------------------------------------
--            dim_client           dim_produit
--                  \                 /
--                    fact_ventes  (1 ligne = 1 produit vendu dans une commande livrée)
--                         |
--                  objectifs (par pays et par mois, venant d'Excel)
-- =============================================================================

-- ------------------------------------------------------------- dim_client
DROP TABLE IF EXISTS clean.dim_client CASCADE;
CREATE TABLE clean.dim_client AS
WITH dedoublonne AS (
    -- [TODO 1] Une seule ligne par client_id.
    -- Les 14 doublons mesurés au script 03 sont des copies strictement identiques :
    -- garder l'une ou l'autre ne change rien, aucun arbitrage à faire.
    SELECT DISTINCT ON (client_id) *
    FROM raw.clients
    ORDER BY client_id
)
SELECT
    client_id,
    TRIM(nom_client)                                         AS nom_client,
    COALESCE(NULLIF(TRIM(type_client), ''), 'Non renseigné') AS type_client,
    -- [TODO 2] 25 écritures -> 6 villes. TRIM retire les espaces, LOWER règle les majuscules :
    -- il ne reste que les abréviations et les accents oubliés à traiter.
    -- Pas de ELSE : une ville inconnue donnerait NULL, et le contrôle du script 05 la signalerait.
    CASE LOWER(TRIM(ville))
        WHEN 'kinshasa'    THEN 'Kinshasa'
        WHEN 'kin'         THEN 'Kinshasa'
        WHEN 'brazzaville' THEN 'Brazzaville'
        WHEN 'brazza'      THEN 'Brazzaville'
        WHEN 'dakar'       THEN 'Dakar'
        WHEN 'yaoundé'     THEN 'Yaoundé'
        WHEN 'yaounde'     THEN 'Yaoundé'
        WHEN 'lomé'        THEN 'Lomé'
        WHEN 'lome'        THEN 'Lomé'
        WHEN 'libreville'  THEN 'Libreville'
    END                                                      AS ville,
    TRIM(pays)                                               AS pays,
    NULLIF(TRIM(email), '')                                  AS email,
    date_inscription::DATE                                   AS date_inscription
FROM dedoublonne;

ALTER TABLE clean.dim_client ADD PRIMARY KEY (client_id);

-- ------------------------------------------------------------ dim_produit (fourni)
-- Le catalogue a déjà été nettoyé dans Excel : on le type.
-- REPLACE(',', '.') : un CSV enregistré par un Excel français écrit "12,5"
DROP TABLE IF EXISTS clean.dim_produit CASCADE;
CREATE TABLE clean.dim_produit AS
SELECT
    TRIM(produit_id)                             AS produit_id,
    TRIM(nom_produit)                            AS nom_produit,
    TRIM(categorie)                              AS categorie,
    REPLACE(prix_achat, ',', '.')::NUMERIC(10,2) AS prix_achat_catalogue,
    REPLACE(prix_vente, ',', '.')::NUMERIC(10,2) AS prix_vente_catalogue,
    TRIM(fournisseur)                            AS fournisseur
FROM raw.produits_excel;

ALTER TABLE clean.dim_produit ADD PRIMARY KEY (produit_id);

-- -------------------------------------------------------------- commandes
DROP TABLE IF EXISTS clean.commandes CASCADE;
CREATE TABLE clean.commandes AS
SELECT
    c.commande_id,
    -- [TODO 3] Deux formats de date : on reconnaît la forme, puis on applique le bon modèle.
    CASE
        WHEN c.date_commande ~ '^\d{4}-\d{2}-\d{2}$' THEN TO_DATE(c.date_commande, 'YYYY-MM-DD')
        WHEN c.date_commande ~ '^\d{2}/\d{2}/\d{4}$' THEN TO_DATE(c.date_commande, 'DD/MM/YYYY')
    END AS date_commande,
    c.client_id,
    -- [TODO 4] 6 écritures -> 3 canaux (« Terrain » est l'abréviation de « Commercial terrain »)
    CASE LOWER(TRIM(c.canal))
        WHEN 'commercial terrain' THEN 'Commercial terrain'
        WHEN 'terrain'            THEN 'Commercial terrain'
        WHEN 'whatsapp'           THEN 'WhatsApp'
        WHEN 'site web'           THEN 'Site web'
    END AS canal,
    -- [TODO 5] 8 écritures -> 3 statuts. LIKE 'livr%' attrape Livrée, LIVRÉE, Livree et livree.
    CASE
        WHEN LOWER(TRIM(c.statut)) LIKE 'livr%'   THEN 'Livrée'
        WHEN LOWER(TRIM(c.statut)) LIKE 'annul%'  THEN 'Annulée'
        WHEN LOWER(TRIM(c.statut)) LIKE 'retourn%' THEN 'Retournée'
    END AS statut
FROM raw.commandes c
-- [TODO 6] La jointure interne ne garde que les commandes dont le client existe (9 orphelines écartées)
JOIN clean.dim_client d ON d.client_id = c.client_id
;

ALTER TABLE clean.commandes ADD PRIMARY KEY (commande_id);

-- ------------------------------------------------------------ fact_ventes
DROP TABLE IF EXISTS clean.fact_ventes CASCADE;
CREATE TABLE clean.fact_ventes AS
WITH lignes AS (
    SELECT DISTINCT ON (ligne_id)                         -- supprime les doublons
        ligne_id::INT                                     AS ligne_id,
        commande_id,
        produit_id,
        quantite::INT                                     AS quantite,
        -- [TODO 7] "12,50" -> "12.50" -> nombre
        REPLACE(prix_unitaire, ',', '.')::NUMERIC(10,2)   AS prix_unitaire,
        cout_unitaire::NUMERIC(10,2)                      AS cout_unitaire,
        -- [TODO 8] Remise vide = pas de remise, donc 0
        COALESCE(NULLIF(TRIM(remise_pct), ''), '0')::NUMERIC(5,4) AS remise_pct
    FROM raw.lignes_commande
    ORDER BY ligne_id
)
SELECT
    l.ligne_id,
    l.commande_id,
    c.date_commande,
    c.client_id,
    l.produit_id,
    c.canal,
    l.quantite,
    l.prix_unitaire,
    l.cout_unitaire,
    l.remise_pct,
    -- [TODO 9] Les définitions validées dans le brief, arrondies au centime
    ROUND(l.quantite * l.prix_unitaire, 2)                                             AS ca_brut,
    ROUND(l.quantite * l.prix_unitaire * l.remise_pct, 2)                              AS montant_remise,
    ROUND(l.quantite * l.prix_unitaire * (1 - l.remise_pct), 2)                        AS ca_net,
    ROUND(l.quantite * l.cout_unitaire, 2)                                             AS cout_total,
    ROUND(l.quantite * l.prix_unitaire * (1 - l.remise_pct)
          - l.quantite * l.cout_unitaire, 2)                                           AS marge_brute
FROM lignes l
JOIN clean.commandes   c ON c.commande_id = l.commande_id
JOIN clean.dim_produit p ON p.produit_id  = l.produit_id
-- [TODO 10] Ventes réelles uniquement : livrées, avec une quantité plausible
WHERE c.statut = 'Livrée'
  AND l.quantite BETWEEN 1 AND 999
;

ALTER TABLE clean.fact_ventes ADD PRIMARY KEY (ligne_id);
ALTER TABLE clean.fact_ventes ADD FOREIGN KEY (client_id)  REFERENCES clean.dim_client(client_id);
ALTER TABLE clean.fact_ventes ADD FOREIGN KEY (produit_id) REFERENCES clean.dim_produit(produit_id);
CREATE INDEX idx_fact_date ON clean.fact_ventes (date_commande);

-- -------------------------------------------------------------- objectifs (fourni)
DROP TABLE IF EXISTS clean.objectifs CASCADE;
CREATE TABLE clean.objectifs AS
SELECT
    TRIM(pays)  AS pays,
    TRIM(ville) AS ville,
    CASE                                    -- Excel peut exporter 2026-01-01 ou 01/01/2026
        WHEN mois ~ '^\d{4}-\d{2}-\d{2}' THEN TO_DATE(LEFT(mois, 10), 'YYYY-MM-DD')
        ELSE TO_DATE(LEFT(mois, 10), 'DD/MM/YYYY')
    END AS mois,
    REPLACE(REPLACE(objectif_ca, ' ', ''), ',', '.')::NUMERIC(12,2) AS objectif_ca
FROM raw.objectifs_excel;
