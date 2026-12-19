namespace GamesCatalogApi;

public sealed record Game(int Id, string Title, string Genre, int Year);

public static class Catalog
{
    public static IReadOnlyList<Game> ForVersion(string version) => version switch
    {
        "v1" => Array.AsReadOnly(new Game[]
        {
            new(1, "S.T.A.L.K.E.R.: Shadow of Chornobyl", "Шутер", 2007),
            new(2, "Metro 2033", "Шутер", 2010),
            new(3, "Portal 2", "Головоломка", 2011)
        }),
        "v2" => Array.AsReadOnly(new Game[]
        {
            new(1, "S.T.A.L.K.E.R. 2: Heart of Chornobyl", "Шутер", 2024),
            new(2, "Clair Obscur: Expedition 33", "Рольова гра", 2025),
            new(3, "Hades II", "Роуґлайк", 2025)
        }),
        _ => throw new ArgumentException("APP_VERSION має дорівнювати v1 або v2.", nameof(version))
    };
}
