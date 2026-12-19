using Microsoft.Data.SqlClient;

namespace GamesCatalogWeb.Data;

public static class GameDatabaseSettings
{
    public static string ConnectionString(IConfiguration config)
    {
        var explicitConnection = config.GetConnectionString("GameDb");
        if (!string.IsNullOrWhiteSpace(explicitConnection))
            return explicitConnection;

        return new SqlConnectionStringBuilder
        {
            DataSource = config["SQL_SERVER"] ?? "sqlserver,1433",
            InitialCatalog = config["SQL_DATABASE"] ?? "GameDb",
            UserID = config["SQL_USER"] ?? "sa",
            Password = config["SQL_PASSWORD"] ?? "",
            TrustServerCertificate = true,
            ConnectTimeout = 4,
            PersistSecurityInfo = false
        }.ConnectionString;
    }
}
