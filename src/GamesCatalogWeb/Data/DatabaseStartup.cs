using System.Data.Common;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace GamesCatalogWeb.Data;

public sealed class DatabaseStartup(IServiceScopeFactory scopes, ILogger<DatabaseStartup> logger)
    : BackgroundService
{
    private volatile bool _initialized;
    public bool Initialized => _initialized;

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await using var scope = scopes.CreateAsyncScope();
                var db = scope.ServiceProvider.GetRequiredService<GameDbContext>();
                // Check credentials first so a wrong password is reported promptly, without
                // the database existence retries used by EnsureCreated during initialization.
                await CheckCredentials(db, stoppingToken);
                // The course deploys one MVC replica. EnsureCreated is for a disposable lab DB.
                await db.Database.EnsureCreatedAsync(stoppingToken);
                _ = await db.Games.AnyAsync(stoppingToken);
                _initialized = true;
                logger.LogInformation("GameDb is ready.");
                return;
            }
            catch (DbException error)
            {
                Report(logger, error);
                await Task.Delay(TimeSpan.FromSeconds(5), stoppingToken);
            }
            catch (DbUpdateException error)
            {
                Report(logger, error);
                await Task.Delay(TimeSpan.FromSeconds(5), stoppingToken);
            }
        }
    }

    private static async Task CheckCredentials(GameDbContext db, CancellationToken ct)
    {
        await using var connection = new SqlConnection(db.Database.GetConnectionString());
        try
        {
            await connection.OpenAsync(ct);
        }
        catch (SqlException error) when (error.Number == 4060)
        {
            // A new installation has no GameDb yet. EnsureCreated tries master next.
        }
    }

    public static void Report(ILogger logger, Exception error)
    {
        var sql = error as SqlException ?? error.InnerException as SqlException;
        if (sql?.Number == 18456)
            logger.LogWarning("Login failed (SQL 18456). Verify the Kubernetes Secret and roll out the web Deployment again.");
        else if (sql is not null)
            logger.LogWarning("GameDb SQL operation failed (SQL {ErrorNumber}).", sql.Number);
        else
            logger.LogWarning("GameDb operation failed.");
    }
}
