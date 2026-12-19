using System.ComponentModel.DataAnnotations;

namespace GamesCatalogWeb.Models;

public sealed class Game
{
    public int Id { get; set; }

    [Display(Name = "Назва")]
    [Required(ErrorMessage = "Вкажіть назву гри.")]
    [StringLength(120, ErrorMessage = "Назва може містити не більше 120 символів.")]
    public string Title { get; set; } = "";

    [Display(Name = "Розробник")]
    [Required(ErrorMessage = "Вкажіть розробника.")]
    [StringLength(100, ErrorMessage = "Назва студії може містити не більше 100 символів.")]
    public string Developer { get; set; } = "";

    [Display(Name = "Жанр")]
    [Required(ErrorMessage = "Вкажіть жанр.")]
    [StringLength(60, ErrorMessage = "Жанр може містити не більше 60 символів.")]
    public string Genre { get; set; } = "";

    [Display(Name = "Рік випуску")]
    [Range(1950, 2100, ErrorMessage = "Вкажіть рік від 1950 до 2100.")]
    public int ReleaseYear { get; set; }

    [Display(Name = "Опис")]
    [StringLength(1000, ErrorMessage = "Опис може містити не більше 1000 символів.")]
    public string? Description { get; set; }

    public void CopyFieldsFrom(Game input)
    {
        Title = input.Title.Trim();
        Developer = input.Developer.Trim();
        Genre = input.Genre.Trim();
        ReleaseYear = input.ReleaseYear;
        Description = string.IsNullOrWhiteSpace(input.Description) ? null : input.Description.Trim();
    }
}
