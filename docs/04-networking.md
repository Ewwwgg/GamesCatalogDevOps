# ДЗ 4. Kubernetes Networking: каталог ігор та SQL Server

Потрібні Docker Desktop (Linux-контейнери, x86-64, 4 CPU та щонайменше 6 ГБ ОЗП для Minikube), Minikube, kubectl і PowerShell. Скрипт за замовчуванням використовує профіль `gamescatalog-devops`, а параметр `-MinikubeProfile` дає змогу вказати окремий профіль (наприклад, `gamescatalog-sql`); простір імен завжди `gamescatalog-networking`. Образ MVC компілюється локально; SQL Server 2022 Developer завантажується з Microsoft Container Registry.

## Розгортання

Ознайомтеся з [умовами SQL Server Developer у Docker](https://learn.microsoft.com/sql/linux/install-upgrade/quickstart-install-docker). Якщо згодні, з кореня репозиторію запустіть:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\04-networking.ps1 -AcceptSqlServerEula -PauseForScreenshots
```

Якщо стандартний профіль `gamescatalog-devops` недоступний, запустіть той самий сценарій в окремому профілі:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\04-networking.ps1 -AcceptSqlServerEula -PauseForScreenshots -MinikubeProfile gamescatalog-sql
```

Прапорець `-DeployOnly` пропустить навмисну помилку та приведе Secret застосунку до початкового стану. Маніфести створюють:

| Ресурс | Призначення |
|---|---|
| Deployment `sqlserver`, PVC `sqlserver-data` | SQL Server 2022 Developer та збереження файлів БД при заміні пода |
| ClusterIP `sqlserver` | Внутрішнє ім'я SQL Server; SQL не виставлений назовні |
| Deployment `games-web`, Service `games-web` (NodePort) | MVC-каталог та доступ із комп'ютера |
| ConfigMap `gamescatalog-settings` | `sqlserver,1433`, `GameDb`, `sa` і порт HTTP |
| Secrets `sqlserver-credentials` та `games-web-credentials` | Початковий пароль SQL та поточний пароль клієнта. Створюються скриптом із введенням через stdin; жодних секретів у Git |

Модель доступу навчальна: SQL-користувач `sa`, локальний сертифікат, один екземпляр кожного компонента. Для production потрібні окремий користувач БД з мінімальними привілеями, перевірений TLS та централізоване керування секретами. Не використовуйте пароль цього кластера на інших сервісах. Base64 — не шифрування; доступ до об'єктів Secret має бути обмежений.

## Діагностика та відновлення

1. Скрипт очікує готовності обох Deployment і навмисно підставляє інший випадковий пароль **лише у Secret вебзастосунку**. Сам SQL Server і його пароль залишаються без змін.
2. Після перезапуску MVC відповідає на liveness, але не проходить readiness. Скрипт шукає реальний запис `Login failed` або код SQL Server `18456` у журналі вебпода.
3. У блоці `finally` скрипт повертає правильний Secret, виконує rollout і знову перевіряє `/health/ready` та каталог через HTTP. Якщо оболонка аварійно закрилася, повторіть команду з `-DeployOnly`.
4. У браузері створіть гру, відкрийте її деталі, змініть назву та видаліть. Оновіть сторінку після кожної дії для перевірки даних. Потім за потреби замініть под SQL командою `kubectl --context gamescatalog-devops -n gamescatalog-networking rollout restart deployment/sqlserver`: PVC зберігає БД. Якщо використано інший профіль, підставте його ім'я замість `gamescatalog-devops`.

Поза сценарієм із port-forward відкрийте окремий PowerShell, залиште його відкритим і перейдіть за адресою, яку надрукує Minikube для NodePort:

```powershell
minikube -p gamescatalog-devops service games-web -n gamescatalog-networking --url
```

Для профілю `gamescatalog-sql` відповідно: `minikube -p gamescatalog-sql service games-web -n gamescatalog-networking --url`.

## Докази

Зберігайте лише фактичні результати в `Screenshots/04-kubernetes-networking/`:

- `01-login-failed.png`: рядок SQL `Login failed`/18456 і вебпод не Ready;
- `02-pods-recovered.png`: обидва поди `1/1 Running`, готовність БД і MVC відповідають HTTP 200;
- `03-catalog-crud.png`: працююча сторінка MVC з доданою/відредагованою грою.

Не виконуйте команди, які друкують значення Secret або змінні середовища пода, під час знімання екрана. Для видалення навчальних ресурсів використовуйте `kubectl --context gamescatalog-devops delete namespace gamescatalog-networking` (або контекст використаного профілю). **Видалення простору імен видалить також PVC та дані каталогу**.

## Перевірено у Windows (Minikube)

Сценарій `scripts/04-networking.ps1` повністю виконано в реальному кластері Minikube 1.39.0 (Kubernetes v1.37.0, kubectl 1.36.1, Docker Desktop 4.103.0) у профілі `gamescatalog-sql` і просторі імен `gamescatalog-networking`:

- навмисно змінений Secret вебзастосунку дав у журналі пода `Login failed (SQL 18456)`, вебпод залишився `0/1 Running`, тоді як `sqlserver` був `1/1 Running`; знімок [`01-login-failed.png`](../Screenshots/04-kubernetes-networking/01-login-failed.png);
- після повернення правильного Secret і rollout обидва поди стали `1/1 Running`, `/health/ready` і головна сторінка MVC повернули HTTP 200; знімок [`02-pods-recovered.png`](../Screenshots/04-kubernetes-networking/02-pods-recovered.png);
- браузерний CRUD через Service (Chromium/Playwright) створив, прочитав, змінив і видалив гру Portal 2, після чого початкові три записи залишилися; знімок каталогу з перевіреною грою [`03-catalog-crud.png`](../Screenshots/04-kubernetes-networking/03-catalog-crud.png). Паролі, токени та вміст Secret не друкувалися.

Локальне середовище: диск Docker Desktop було перенесено з майже заповненого `C:` на `D:` (налаштування `CustomWslDistroDir`), щоб усунути стан `read-only file system` у WSL2. Старий профіль `gamescatalog-devops`, його контейнер і том не видалялися; перевірку виконано в окремому профілі `gamescatalog-sql`.

## Окрема нативна перевірка (без Kubernetes)

Реальний SQL Server 2022 Developer 16.0.4315.2 створив GameDb. Chromium перевірив початковий список, створення й читання, редагування й читання, видалення, мобільний екран, заборону POST без antiforgery-токена, відхилення порожньої назви та 404 для невідомої гри. Знімки `*_NativeSQL.png` зафіксовані під час цього тесту. Неправильний пароль дав SQL 18456, одночасно liveness залишався HTTP 200, а readiness відповідав 503. Це нативне підтвердження, а не кластерний доказ.

Браузерний сценарій можна повторити на готовому застосунку з окремою **тестовою** базою (сценарій створює й потім видаляє демонстраційну гру). Встановіть Playwright поза репозиторієм і вкажіть шлях до модуля через `NODE_PATH`. Змінні `BASE_URL` і, за потреби, `CHROMIUM_BIN`, `SCREENSHOT_DIR`, `SCREENSHOT_LABEL` налаштовують запит і знімки. Приклад є в [workflow Minikube](../.github/workflows/kubernetes-evidence.yml).
