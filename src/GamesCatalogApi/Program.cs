using GamesCatalogApi;

var builder = WebApplication.CreateBuilder(args);
var version = builder.Configuration["APP_VERSION"] ?? "v1";
var games = Catalog.ForVersion(version);
var studentName = Environment.GetEnvironmentVariable("STUDENT_NAME")?.Trim();
if (string.IsNullOrWhiteSpace(studentName)) studentName = "Не вказано";
var app = builder.Build();

app.MapGet("/", () => Results.Redirect("/api/info"));
app.MapGet("/healthz", () => Results.Ok(new { status = "ok" }));
app.MapGet("/api/info", () => Results.Ok(new { version, studentName, games }));
app.MapGet("/api/games", () => Results.Ok(games));
app.MapGet("/api/games/{id:int}", (int id) =>
    games.FirstOrDefault(game => game.Id == id) is { } game
        ? Results.Ok(game)
        : Results.NotFound());

app.Run();

public partial class Program { }
