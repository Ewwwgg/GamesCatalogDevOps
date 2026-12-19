using System.Data.Common;
using GamesCatalogWeb.Data;
using Microsoft.AspNetCore.Localization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddControllersWithViews(options =>
    options.Filters.Add(new AutoValidateAntiforgeryTokenAttribute()));
builder.Services.AddDbContext<GameDbContext>(options =>
    options.UseSqlServer(GameDatabaseSettings.ConnectionString(builder.Configuration)));
builder.Services.AddSingleton<DatabaseStartup>();
builder.Services.AddHostedService(services => services.GetRequiredService<DatabaseStartup>());

// Avoid provider diagnostics on HTTP paths; log only sanitized SQL error numbers below.
builder.Logging.AddFilter("Microsoft.EntityFrameworkCore", LogLevel.Critical);

var app = builder.Build();
app.UseRequestLocalization(new RequestLocalizationOptions()
    .SetDefaultCulture("uk-UA")
    .AddSupportedCultures("uk-UA")
    .AddSupportedUICultures("uk-UA"));

app.Use(async (context, next) =>
{
    try
    {
        await next(context);
    }
    catch (Exception exception) when (
        !context.Response.HasStarted && (exception is DbException or DbUpdateException))
    {
        DatabaseStartup.Report(app.Logger, exception);
        context.Response.Clear();
        context.Response.StatusCode = StatusCodes.Status503ServiceUnavailable;
        await context.Response.WriteAsync(
            "База даних тимчасово недоступна. Спробуйте ще раз пізніше.", context.RequestAborted);
    }
});

app.UseStaticFiles();
app.MapGet("/health/live", () => Results.Ok(new { status = "alive" }));
app.MapGet("/health/ready", async (DatabaseStartup startup, GameDbContext db, CancellationToken ct) =>
{
    if (!startup.Initialized)
        return Results.Json(new { status = "waiting-for-database" }, statusCode: 503);

    try
    {
        // An actual query checks connectivity and the Games table rather than only TCP.
        _ = await db.Games.AnyAsync(ct);
        return Results.Ok(new { status = "ready" });
    }
    catch (SqlException error)
    {
        DatabaseStartup.Report(app.Logger, error);
        return Results.Json(new { status = "database-unavailable" }, statusCode: 503);
    }
});
app.MapControllerRoute("default", "{controller=Games}/{action=Index}/{id:int?}");
app.Run();

public partial class Program { }
