# Docker: машина часу

Тег: `hw-docker`. Дві версії API відрізняються демонстраційними даними, які вибирає `APP_VERSION`. Це не каталог із базою: SQL Server з’являється у четвертому завданні.

Встановіть Docker Desktop з Linux containers, запустіть його та виконайте в PowerShell із кореня репозиторію:

```powershell
.\scripts\01-docker.ps1
docker ps --filter label=edu.itstep.gamescatalog.stage=01
```

Відкрийте [v1 :8080](http://localhost:8080/api/info) і [v2 :8081](http://localhost:8081/api/info). Скрипт перевіряє статус, версію та відсутність спільних назв. `GET /api/games` показує каталог, `GET /api/games/1` одну гру, `GET /healthz` стан сервера.

Завершення: `docker rm -f gamescatalogdevops-v1 gamescatalogdevops-v2`. Докази мають показувати два рядки в `docker ps` та обидві відповіді з видимими портами. Див. [скриншоти](../Screenshots/01-docker/).

Додані `host-api-8080.png` і `host-api-8081.png` зняті з реальних одночасних запусків ASP.NET Core **на хості без Docker**. Це доказ різних відповідей API, не скриншот контейнерів. Контейнерний доказ має бути окремим.

## Перевірено на Windows у Docker Desktop

Обидва контейнери працювали одночасно: `v1` на 8080 і `v2` на 8081. `docker ps` показав стан `Up`, а відповіді `/api/info` містили різні каталоги. Докази: [docker ps](../Screenshots/01-docker/docker-ps-windows.png), [API v1](../Screenshots/01-docker/docker-v1-windows.png), [API v2](../Screenshots/01-docker/docker-v2-windows.png). На знімках приховано локальний шлях профілю та непотрібні закладки; команди, порти й дані не змінено.
