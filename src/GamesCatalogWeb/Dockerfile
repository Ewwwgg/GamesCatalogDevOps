FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY src/GamesCatalogWeb/GamesCatalogWeb.csproj src/GamesCatalogWeb/
RUN dotnet restore src/GamesCatalogWeb/GamesCatalogWeb.csproj
COPY src/GamesCatalogWeb/ src/GamesCatalogWeb/
RUN dotnet publish src/GamesCatalogWeb/GamesCatalogWeb.csproj -c Release --no-restore -o /release

FROM mcr.microsoft.com/dotnet/aspnet:10.0
ENV ASPNETCORE_HTTP_PORTS=8080
WORKDIR /app
COPY --from=build /release .
EXPOSE 8080
USER $APP_UID
ENTRYPOINT ["dotnet", "GamesCatalogWeb.dll"]
