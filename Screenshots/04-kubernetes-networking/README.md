# Докази: Kubernetes Networking

Знімки з реального Minikube-кластера (профіль `gamescatalog-sql`) під час запуску `scripts/04-networking.ps1`:

- [`01-login-failed.png`](01-login-failed.png) — `Login failed (SQL 18456)` у журналі вебпода, вебпод `0/1 Running`, SQL Server `1/1 Running`;
- [`02-pods-recovered.png`](02-pods-recovered.png) — обидва поди `1/1 Running`, `HTTP 200: /health/ready` і `HTTP 200: MVC catalog`;
- [`03-catalog-crud.png`](03-catalog-crud.png) — каталог у браузері після створення, читання й редагування гри Portal 2 (перед видаленням тестового запису).

Файли `*_NativeSQL.png` належать окремій нативній перевірці без Kubernetes і не є кластерними доказами. Див. [інструкцію](../../docs/04-networking.md).
