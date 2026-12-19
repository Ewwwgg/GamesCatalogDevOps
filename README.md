# GamesCatalogDevOps

П’ять послідовних домашніх завдань IT STEP: від двох версій ASP.NET Core REST API до MVC-каталогу ігор у Kubernetes та публікації через GitHub Actions. Стек: C#, .NET 10, EF Core, Microsoft SQL Server 2022, Docker, Docker Hub, Minikube, kubectl, GitHub Actions і Telegram.

| № | Завдання | Git-тег | Інструкція | Докази |
|---|---|---|---|---|
| 1 | Docker: машина часу | `hw-docker` | [Дві версії API](docs/01-docker.md) | [v1 і v2](Screenshots/01-docker/) |
| 2 | Docker Hub і змінні оточення | `hw-dockerhub` | [STUDENT_NAME та публікація](docs/02-dockerhub.md) | [Локальний профіль та образ](Screenshots/02-dockerhub/) |
| 3 | Kubernetes: 1 → 10 → 0 | `hw-kubernetes` | [Deployment simpleapi](docs/03-kubernetes.md) | [Масштабування](Screenshots/03-kubernetes/) |
| 4 | Kubernetes Networking | `hw-kubernetes-networking` | [MVC, GameDb, Service та Secret](docs/04-networking.md) | [SQL 18456, відновлення та CRUD у Minikube](Screenshots/04-kubernetes-networking/) |
| 5 | CI/CD: GitHub Actions → Docker Hub → Telegram | `hw-cicd` | [Секрети й налаштування](docs/05-cicd.md) | [Знімок блокування запуску](Screenshots/05-cicd/github-actions-billing-blocked.jpg) · успішного запуску немає |

## Підсумок для здачі

- **ДЗ 1–2:** `v1` і `v2` одночасно працювали в Docker на 8080/8081 і повертали різні каталоги. Зміну `STUDENT_NAME` перевірено в контейнері; [образ `v2`](https://hub.docker.com/r/ewggn/gamescatalog-api/tags) опубліковано вручну.
- **ДЗ 3–4:** у реальному Minikube перевірено API й масштабування 1 → 10 → 0, відмову SQL Server з помилкою 18456, відновлення обох подів та повний MVC CRUD. Докази наведено в таблиці вище.
- **ДЗ 5:** workflow реалізовано; синтаксис перевірено через `actionlint`, а формат повідомлення Telegram протестовано локально. [GitHub Actions №7](https://github.com/Ewwwgg/GamesCatalogDevOps/actions/runs/50478693583) заблоковано до старту job. Автоматичну публікацію образу з номером збірки та доставку повідомлення не підтверджено.
- **Тести:** Release-збірка, 4 тести xUnit, 4 тести формату сповіщення та 8 браузерних перевірок (зокрема CRUD із реальним SQL Server) пройшли поза GitHub Actions.

## Швидкий старт у Windows

Встановіть Git, [SDK .NET 10](https://dotnet.microsoft.com/download/dotnet/10.0), [Docker Desktop з Linux-контейнерами](https://docs.docker.com/desktop/setup/install/windows-install/) і за можливості PowerShell 7 (`winget install --exact --id Microsoft.PowerShell`). Увімкніть WSL 2, якщо його ще немає. Для ДЗ 3–4 встановіть [Minikube](https://minikube.sigs.k8s.io/docs/start/) і [kubectl](https://kubernetes.io/docs/tasks/tools/install-kubectl-windows/), або виконайте:

```powershell
winget install --exact --id Kubernetes.minikube
winget install --exact --id Kubernetes.kubectl
```

Відкрийте новий PowerShell після встановлення. Перевірте `dotnet --version`, `docker version` (повинен бути розділ Server), `minikube version` і `kubectl version --client`.

```powershell
git clone https://github.com/Ewwwgg/GamesCatalogDevOps.git
cd GamesCatalogDevOps
dotnet build GamesCatalogDevOps.slnx -c Release
dotnet test GamesCatalogDevOps.slnx -c Release
pwsh -ExecutionPolicy Bypass -File scripts/01-docker.ps1
```

Перший запуск Docker збирає API з реєстру Microsoft. Порти 8080, 8081, 8082, 18080 та 18081 мають бути вільними для відповідних сценаріїв. Прапорець `-ExecutionPolicy Bypass` у наведених командах діє лише в дочірньому процесі оболонки. Для окремого API без Docker: `dotnet run --project src/GamesCatalogApi --launch-profile GamesCatalogApi`.

## Структура

- `src/GamesCatalogApi/` — версійний REST API: `/api/info`, `/api/games`, `/api/games/{id}`, `/healthz`.
- `src/GamesCatalogWeb/` — MVC, модель Game, GameDbContext, власний Dockerfile, форми CRUD та перевірки готовності.
- `tests/` — автоматичні перевірки API, сценарій браузерної перевірки SQL CRUD.
- `k8s/` — незалежні простори імен для масштабування та мережевого завдання.
- `scripts/`, `docs/`, `Screenshots/` — повторювані команди, пояснення та докази.
- `.github/workflows/` — випуск на `main` і ручна перевірка окремого Minikube-кластера.

## Про перевірки

Різні каталоги й локальний профіль перевіряються прямими HTTP-запитами. PNG з префіксом `host-` зроблено в Chromium з живого ASP.NET-процесу **без Docker**. Для контейнерних доказів використовуйте артефакт GitHub Actions `docker-api-evidence` після фактичного запуску або Windows-скрипти. Справжній SQL Server для нативної перевірки запускався окремо від Minikube: знімки `*_NativeSQL.png` не доводять, що Kubernetes-завдання виконувалося в кластері. Натомість [`01-login-failed.png`, `02-pods-recovered.png` і `03-catalog-crud.png`](Screenshots/04-kubernetes-networking/) знято під час реального запуску `scripts/04-networking.ps1` у Minikube-профілі `gamescatalog-sql`.

Kubernetes YAML і PowerShell мають офлайн-перевірки синтаксису/схем. Реальний кластер перевіряється через [ручний workflow Minikube](https://github.com/Ewwwgg/GamesCatalogDevOps/actions/workflows/kubernetes-evidence.yml) або локальні сценарії ДЗ 3–4. Публікація в Docker Hub і фактичне повідомлення Telegram потребують чотирьох Actions Secrets. Не публікуйте секрети, логи з токенами або файл kubeconfig; наявність workflow не означає успішного випуску.

### Додаткова перевірка у Windows

Docker Desktop підтвердив два одночасні контейнери (8080 і 8081), різні каталоги та зміну `STUDENT_NAME` у третьому контейнері на 8082. Образ [`ewggn/gamescatalog-api:v2`](https://hub.docker.com/r/ewggn/gamescatalog-api/tags) опубліковано вручну; у [ДЗ 2](docs/02-dockerhub.md) є digest і знімок фактичного `docker push`. Скриншоти Docker Desktop і Chrome є доказами Windows-запуску, їх не слід плутати зі знімками `host-*`. Ручна публікація не підтверджує роботу GitHub Actions або Telegram.

Minikube у Windows: [HTTP 200, 10 Running → 0 подів](Screenshots/03-kubernetes/) підтверджено в окремому локальному кластері.
