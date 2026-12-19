# Docker Hub і змінні оточення

Тег: `hw-dockerhub`. `/api/info` повертає `studentName`, прочитане із `STUDENT_NAME`; відсутнє або порожнє значення показується як «Не вказано». Ім’я в локальному профілі не вбудоване в образ.

```powershell
dotnet run --project src/GamesCatalogApi --launch-profile GamesCatalogApi
```

У браузері відкрийте [localhost:5078/api/info](http://localhost:5078/api/info): локальний профіль задає «Скіденець Єгор». Далі в окремому PowerShell:

```powershell
.\scripts\02-dockerhub.ps1 -StudentName 'Гість Docker'
```

Скрипт вмикає контейнер на [localhost:8082/api/info](http://localhost:8082/api/info) із параметром `docker run -e STUDENT_NAME` і перевіряє результат. Зупинка: `docker rm -f gamescatalogdevops-env`.

## Публікація v2

Потрібен Docker Hub акаунт із правом запису. Створіть публічний репозиторій `gamescatalog-api` в обраному просторі імен, якщо його ще немає, та підтвердьте вхід у браузері:

```powershell
docker login
.\scripts\02-dockerhub.ps1 -StudentName 'Гість Docker' -DockerHubUser 'your-docker-hub-user' -PublishV2
```

Відкрийте `https://hub.docker.com/r/<користувач>/gamescatalog-api/tags` та перевірте тег `v2`. Цей самий тег також публікує CI після налаштування секретів. Не знімайте екран із кодом входу чи секретом. Очікувані докази: локальний профіль, контейнер з іншим іменем та сторінка `v2`; див. [скриншоти](../Screenshots/02-dockerhub/).
