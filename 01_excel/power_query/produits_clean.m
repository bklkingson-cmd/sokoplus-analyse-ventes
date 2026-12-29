// Requête « produits_clean »
let
    // 1. Ouvrir le classeur du service Achats, tel quel
    Source = Excel.Workbook(File.Contents(DossierProjet & "01_excel\produits_brut.xlsx"), null, true),
    Feuille = Source{[Item = "Catalogue", Kind = "Sheet"]}[Data],

    // 2. Le vrai tableau commence à la ligne « Code produit » : on saute tout ce qui précède
    SansTitre = Table.Skip(Feuille, each [Column1] <> "Code produit"),
    EnTetes = Table.PromoteHeaders(SansTitre, [PromoteAllScalars = true]),

    // 3. Les noms de colonnes attendus par PostgreSQL
    Renommees = Table.RenameColumns(EnTetes, {
        {"Code produit", "produit_id"}, {"Désignation", "nom_produit"}, {"Catégorie", "categorie"},
        {"Prix d'achat", "prix_achat"}, {"Prix de vente", "prix_vente"}, {"Fournisseur", "fournisseur"}}),

    // 4. Retirer les espaces en trop au début et à la fin des textes
    SansEspaces = Table.TransformColumns(Renommees, {
        {"produit_id", Text.Trim, type text}, {"nom_produit", Text.Trim, type text},
        {"categorie", Text.Trim, type text}, {"fournisseur", Text.Trim, type text}}),

    // 5. Les deux catégories vides sont de l'Électronique (confirmé par le service Achats)
    CategorieRemplie = Table.ReplaceValue(SansEspaces, null, "Électronique", Replacer.ReplaceValue, {"categorie"}),

    // 6. Ramener chaque écriture à l'un des 5 noms officiels, sans tenir compte des majuscules.
    //    Une catégorie inconnue donnerait une case vide, que l'onglet Contrôles signalerait.
    Officielles = {"Alimentaire", "Boissons", "Hygiène & Entretien", "Petit électroménager", "Électronique"},
    CategorieNormalisee = Table.TransformColumns(CategorieRemplie, {
        {"categorie", (ecrit) => List.First(List.Select(Officielles, (nom) => Text.Lower(nom) = Text.Lower(ecrit))), type text}}),

    // 7. « 24,30 $ » -> 24.30 : on retire le symbole, puis on lit le nombre à la française
    VersNombre = (texte) => Number.FromText(Text.Trim(Text.Replace(texte, "$", "")), "fr-FR"),
    PrixNumeriques = Table.TransformColumns(CategorieNormalisee, {
        {"prix_achat", VersNombre, type number}, {"prix_vente", VersNombre, type number}}),

    // 8. Supprimer la ligne en double (P106), une fois les textes nettoyés
    SansDoublon = Table.Distinct(PrixNumeriques)
in
    SansDoublon
