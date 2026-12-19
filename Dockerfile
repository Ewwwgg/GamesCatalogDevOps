FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY src/GamesCatalogApi/GamesCatalogApi.csproj src/GamesCatalogApi/
RUN dotnet restore src/GamesCatalogApi/GamesCatalogApi.csproj
COPY src/GamesCatalogApi/ src/GamesCatalogApi/
RUN dotnet publish src/GamesCatalogApi/GamesCatalogApi.csproj -c Release --no-restore -o /release

FROM mcr.microsoft.com/dotnet/aspnet:10.0
ARG APP_VERSION=v1
ENV APP_VERSION=${APP_VERSION} ASPNETCORE_HTTP_PORTS=8080
WORKDIR /app
COPY --from=build /release .
EXPOSE 8080
USER $APP_UID
ENTRYPOINT ["dotnet", "GamesCatalogApi.dll"]
