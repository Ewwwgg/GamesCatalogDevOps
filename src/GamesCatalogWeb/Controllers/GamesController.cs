using GamesCatalogWeb.Data;
using GamesCatalogWeb.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace GamesCatalogWeb.Controllers;

public sealed class GamesController(GameDbContext db, DatabaseStartup startup) : Controller
{
    public async Task<IActionResult> Index(CancellationToken ct)
    {
        if (!startup.Initialized)
        {
            Response.StatusCode = StatusCodes.Status503ServiceUnavailable;
            return View("Unavailable");
        }

        return View(await db.Games.AsNoTracking()
            .OrderByDescending(game => game.ReleaseYear).ThenBy(game => game.Title)
            .ToListAsync(ct));
    }

    public async Task<IActionResult> Details(int id, CancellationToken ct)
    {
        var game = await Find(id, ct);
        return game is null ? NotFound() : View(game);
    }

    public IActionResult Create() => View(new Game { ReleaseYear = DateTime.UtcNow.Year });

    [HttpPost]
    public async Task<IActionResult> Create(
        [Bind("Title,Developer,Genre,ReleaseYear,Description")] Game input, CancellationToken ct)
    {
        if (!ModelState.IsValid)
            return View(input);

        var game = new Game();
        game.CopyFieldsFrom(input);
        db.Games.Add(game);
        await db.SaveChangesAsync(ct);
        TempData["Notice"] = "Гру додано до каталогу.";
        return RedirectToAction(nameof(Index));
    }

    public async Task<IActionResult> Edit(int id, CancellationToken ct)
    {
        var game = await Find(id, ct);
        return game is null ? NotFound() : View(game);
    }

    [HttpPost]
    public async Task<IActionResult> Edit(int id,
        [Bind("Title,Developer,Genre,ReleaseYear,Description")] Game input, CancellationToken ct)
    {
        input.Id = id;
        if (!ModelState.IsValid)
            return View(input);

        var game = await db.Games.FindAsync(new object[] { id }, ct);
        if (game is null)
            return NotFound();

        game.CopyFieldsFrom(input);
        await db.SaveChangesAsync(ct);
        TempData["Notice"] = "Зміни збережено.";
        return RedirectToAction(nameof(Index));
    }

    public async Task<IActionResult> Delete(int id, CancellationToken ct)
    {
        var game = await Find(id, ct);
        return game is null ? NotFound() : View(game);
    }

    [HttpPost, ActionName(nameof(Delete))]
    public async Task<IActionResult> DeleteConfirmed(int id, CancellationToken ct)
    {
        var game = await db.Games.FindAsync(new object[] { id }, ct);
        if (game is null)
            return NotFound();

        db.Games.Remove(game);
        await db.SaveChangesAsync(ct);
        TempData["Notice"] = "Гру видалено з каталогу.";
        return RedirectToAction(nameof(Index));
    }

    private Task<Game?> Find(int id, CancellationToken ct) =>
        db.Games.AsNoTracking().SingleOrDefaultAsync(game => game.Id == id, ct);
}
