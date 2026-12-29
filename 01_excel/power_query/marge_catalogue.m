// Requête « marge_catalogue »
let
    // On repart de la requête déjà nettoyée : aucun nettoyage n'est refait ici
    Source = produits_clean,
    AvecTaux = Table.AddColumn(Source, "taux_marge_catalogue", each ([prix_vente] - [prix_achat]) / [prix_vente], Percentage.Type)
in
    AvecTaux
