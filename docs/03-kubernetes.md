# ДЗ 3. Kubernetes: масштабування API

Потрібні Windows 10/11 x64, Docker Desktop з Linux-контейнерами, PowerShell, Minikube та kubectl. У Docker Desktop має бути доступно щонайменше 4 CPU і 6 ГБ ОЗП. Команди виконуються з кореня репозиторію.

1. Зберіть локальний образ `gamescatalog-api:v2` за інструкцією ДЗ 1. Публічний реєстр не потрібний.
2. Запустіть `powershell -ExecutionPolicy Bypass -File .\scripts\03-kubernetes.ps1 -PauseForScreenshots`.
3. Скрипт запускає окремий профіль Minikube `gamescatalog-devops`, завантажує туди локальний образ та розгортає Deployment і Service `simpleapi` в просторі імен `gamescatalog-scaling`.
4. Фактичний виклик до сервісу через локальний port-forward на 18080 має повернути HTTP 200 і список ігор. Далі скрипт перевіряє рівно 10 подів одночасно у фазі `Running` та стані `Ready`, а потім чекає зникнення всіх подів. Deployment і Service залишаються, Deployment має 0 бажаних реплік.

На кожній паузі зробіть знімок екрана з видимими результатами та збережіть його в `Screenshots/03-kubernetes/`:

- `01-api-running.png`: HTTP 200, список ігор та под `Running`;
- `02-ten-running.png`: усі десять рядків `1/1 Running`;
- `03-zero-pods.png`: Deployment з 0 реплік і повідомлення про відсутність подів.

Для повторного запуску достатньо запустити той самий скрипт. Щоб видалити ресурси лише цього завдання: `kubectl --context gamescatalog-devops delete namespace gamescatalog-scaling`.

## Перевірено у Windows

Minikube 1.39.0, Docker Desktop 4.103.0, клієнт kubectl 1.36.1 і Kubernetes 1.37.0. API відповів HTTP 200 та повернув три ігри; масштабування підтверджено рядком `10/10` з десятьма `1/1 Running` і потім `0/0`, `No resources found`. Докази: [HTTP 200](../Screenshots/03-kubernetes/01-api-running.png), [10 подів](../Screenshots/03-kubernetes/02-ten-running.png), [0 подів](../Screenshots/03-kubernetes/03-zero-pods.png).
