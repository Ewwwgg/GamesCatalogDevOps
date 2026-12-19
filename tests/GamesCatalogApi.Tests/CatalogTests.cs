using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using GamesCatalogApi;
using Microsoft.AspNetCore.Mvc.Testing;
using Xunit;

public class CatalogTests
{
    [Fact]
    public void VersionsContainDifferentGameTitles()
    {
        var titles = Catalog.ForVersion("v1").Select(x => x.Title).ToHashSet();
        Assert.DoesNotContain(Catalog.ForVersion("v2"), x => titles.Contains(x.Title));
    }

    [Fact]
    public void UnknownVersionIsRejected() => Assert.Throws<ArgumentException>(() => Catalog.ForVersion("v0"));

    [Fact]
    public async Task HealthAndGameRoutesUseExpectedStatusCodes()
    {
        using var factory = new WebApplicationFactory<Program>();
        using var client = factory.CreateClient();
        Assert.Equal(HttpStatusCode.OK, (await client.GetAsync("/healthz")).StatusCode);
        Assert.Equal(3, (await client.GetFromJsonAsync<Game[]>("/api/games"))!.Length);
        Assert.Equal(1, (await client.GetFromJsonAsync<Game>("/api/games/1"))!.Id);
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync("/api/games/90")).StatusCode);
    }

    [Fact]
    public async Task InfoIncludesTheDeployedVersionAndGames()
    {
        using var factory = new WebApplicationFactory<Program>();
        using var client = factory.CreateClient();
        var info = await client.GetFromJsonAsync<JsonElement>("/api/info");
        Assert.Matches("^v[12]$", info.GetProperty("version").GetString()!);
        Assert.False(string.IsNullOrWhiteSpace(info.GetProperty("studentName").GetString()));
        Assert.Equal(3, info.GetProperty("games").GetArrayLength());
    }
}
