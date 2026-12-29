-- =============================================================================
-- SokoPlus Distribution — Étape SQL 7 : vues pour Power BI et Python   [COMPLÉTÉ]
-- Power BI et Python se connectent UNIQUEMENT au schéma analytics : si demain on
-- change le nettoyage, le rapport ne casse pas.
-- =============================================================================

-- EXEMPLE (fourni)
CREATE OR REPLACE VIEW analytics.v_objectifs AS
SELECT pays, ville, mois, objectif_ca
FROM clean.objectifs;

-- [TODO 1] Les ventes. On nomme les colonnes (pas de SELECT *) : la vue reste stable
-- même si quelqu'un ajoute une colonne technique dans clean.fact_ventes.
CREATE OR REPLACE VIEW analytics.v_ventes AS
SELECT ligne_id, commande_id, date_commande, client_id, produit_id, canal,
       quantite, prix_unitaire, cout_unitaire, remise_pct,
       ca_brut, montant_remise, ca_net, cout_total, marge_brute
FROM clean.fact_ventes;


-- [TODO 2] Les clients, SANS l'email : donnée personnelle inutile au rapport
CREATE OR REPLACE VIEW analytics.v_clients AS
SELECT client_id, nom_client, type_client, ville, pays, date_inscription
FROM clean.dim_client;


-- [TODO 3] Le catalogue
CREATE OR REPLACE VIEW analytics.v_produits AS
SELECT produit_id, nom_produit, categorie, fournisseur, prix_achat_catalogue, prix_vente_catalogue
FROM clean.dim_produit;


-- Table remplie par le notebook Python (segmentation RFM) — fournie
CREATE TABLE IF NOT EXISTS analytics.segments_clients (
    client_id   TEXT PRIMARY KEY,
    recence_j   INT,
    frequence   INT,
    montant     NUMERIC(12,2),
    score_rfm   TEXT,
    segment     TEXT
);
