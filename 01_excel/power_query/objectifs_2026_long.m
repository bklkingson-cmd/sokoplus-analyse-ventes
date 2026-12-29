// Requête « objectifs_2026_long »
let
    // 1. Ouvrir le fichier de la Direction commerciale
    Source = Excel.Workbook(File.Contents(DossierProjet & "01_excel\objectifs_2026.xlsx"), null, true),
    Feuille = Source{[Item = "Objectifs 2026", Kind = "Sheet"]}[Data],

    // 2. Sauter le titre, puis utiliser la ligne « Pays, Ville, Janv... » comme en-têtes
    SansTitre = Table.Skip(Feuille, each [Column1] <> "Pays"),
    EnTetes = Table.PromoteHeaders(SansTitre, [PromoteAllScalars = true]),

    // 3. Retirer les totaux : ils se recalculent, et les garder doublerait les montants
    SansLigneTotal = Table.SelectRows(EnTetes, each [Pays] <> null and [Pays] <> "TOTAL"),
    SansColonneTotal = Table.RemoveColumns(SansLigneTotal, {"Total"}),

    // 4. Dépivoter : 12 colonnes de mois deviennent 12 lignes par pays
    Depivote = Table.UnpivotOtherColumns(SansColonneTotal, {"Pays", "Ville"}, "mois_texte", "objectif_ca"),

    // 5. « Janv » -> 01/01/2026 : la position du mois dans la liste donne son numéro
    ListeMois = {"Janv", "Févr", "Mars", "Avr", "Mai", "Juin", "Juil", "Août", "Sept", "Oct", "Nov", "Déc"},
    AvecDate = Table.AddColumn(Depivote, "mois", each #date(2026, List.PositionOf(ListeMois, [mois_texte]) + 1, 1), type date),

    // 6. Noms et ordre des colonnes attendus par PostgreSQL
    Renommees = Table.RenameColumns(AvecDate, {{"Pays", "pays"}, {"Ville", "ville"}}),
    Colonnes = Table.SelectColumns(Renommees, {"pays", "ville", "mois", "objectif_ca"}),
    Typees = Table.TransformColumnTypes(Colonnes, {{"pays", type text}, {"ville", type text}, {"objectif_ca", type number}}),
    Triees = Table.Sort(Typees, {{"pays", Order.Ascending}, {"mois", Order.Ascending}})
in
    Triees
