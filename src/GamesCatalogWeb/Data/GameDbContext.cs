using GamesCatalogWeb.Models;
using Microsoft.EntityFrameworkCore;

namespace GamesCatalogWeb.Data;

public sealed class GameDbContext(DbContextOptions<GameDbContext> options) : DbContext(options)
{
    public DbSet<Game> Games => Set<Game>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        var games = modelBuilder.Entity<Game>();
        games.ToTable("Games", table =>
            table.HasCheckConstraint("CK_Games_ReleaseYear", "[ReleaseYear] BETWEEN 1950 AND 2100"));
        games.HasData(
            new Game { Id = 1, Title = "S.T.A.L.K.E.R. 2: Heart of Chornobyl", Developer = "GSC Game World",
                Genre = "Шутер", ReleaseYear = 2024,
                Description = "Подорож до Чорнобильської зони відчуження." },
            new Game { Id = 2, Title = "Metro Exodus", Developer = "4A Games",
                Genre = "Шутер", ReleaseYear = 2019,
                Description = "Мандрівка за межами метро у постапокаліптичному світі." },
            new Game { Id = 3, Title = "Hades", Developer = "Supergiant Games",
                Genre = "Roguelike", ReleaseYear = 2020,
                Description = "Втеча з підземного царства у світі грецьких міфів." });
    }
}
