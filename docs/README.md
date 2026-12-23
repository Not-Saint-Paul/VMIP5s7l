# Контроль доступа к ресурсам

Лабораторная работа №6 «CI/CD» по дисциплине «Высокоуровневые методы программирования». Неверов Никита и Станковский Павел.

Приложение на Kotlin проверяет права пользователя на иерархические ресурсы. Пользователи, ресурсы и разрешения хранятся в локальной H2.

## Сборка и запуск

Нужны JDK 11 или новее с командами `java` и `jar`, Kotlin CLI 2.1.21 и Bash. На Windows команды можно выполнить в WSL. Драйвер H2, библиотеки JUnit и JaCoCo находятся в `lib/`.

Из корня проекта выполните команды.

```bash
./scripts/init-db.sh
./scripts/build.sh
./scripts/run.sh --login alice --password qwerty --action read --resource A.B.C --volume 10
echo $?
```

Последняя команда выводит `0`. Справка и таблица кодов доступны через `./scripts/run.sh --help`. Из корня проекта доступен и прежний вызов `java -jar out/app.jar` с теми же аргументами.

По умолчанию скрипт создаёт `data/access.mv.db`. Для другой базы задайте переменную `LAB_DB_PATH` одинаково при инициализации и запуске. Укажите путь без расширения `.mv.db`. Относительный путь отсчитывается от корня проекта при запуске через скрипты.

```bash
export LAB_DB_PATH=data/other
./scripts/init-db.sh
./scripts/run.sh --login alice --password qwerty --action read --resource A --volume 1
```

## Тестирование

```bash
./scripts/test.sh --unit-only
./scripts/test.sh
./scripts/coverage.sh
```

Полный тестовый прогон собирает проект и создаёт отдельную временную БД. Режим `./scripts/test.sh --unit-only` запускает только JUnit, в том числе тесты JDBC. Команда покрытия сохраняет XML в `out/coverage/jacoco.xml`.

Для запуска в IntelliJ IDEA отметьте `src/` как **Sources Root**, а `tests/` как **Test Sources Root**. Добавьте драйвер H2 из `lib/` с областью **Compile**. Для тестов добавьте отдельные JAR JUnit Jupiter, Platform, OpenTest4J и API Guardian с областью **Test**. Консольный JAR JUnit предназначен для терминального запуска. Рабочий каталог конфигурации запуска — корень проекта.

## Docker и fat JAR

Соберите проверяемый JAR, затем упакуйте его в образ. Dockerfile добавляет рабочую демонстрационную базу H2 из `scripts/init.sql`.

```bash
./scripts/build.sh
./scripts/fat-jar.sh
docker build -t kotlin-access:local .
./scripts/docker-smoke.sh kotlin-access:local
docker run --rm kotlin-access:local --login alice --password qwerty --action read --resource A.B.C --volume 10
echo $?
```

Команда `docker-smoke.sh` проверяет разрешённое чтение с кодом `0`, отказ в записи с кодом `5` и вывод справки с кодом `1`. При публикации используется тот же `out/app-all.jar`, который скопирован в Docker-образ.

Из GitHub Release можно скачать `app-all.jar` и `init.sql`. Для запуска в новом каталоге нужны Java и эти два файла. Драйвер H2 включён в JAR.

```bash
mkdir -p data
java -cp app-all.jar org.h2.tools.RunScript -url 'jdbc:h2:file:./data/access' -user sa -script init.sql
java -jar app-all.jar --login alice --password qwerty --action read --resource A.B.C --volume 10
```

## GitHub Actions и публикация

| Workflow | Запуск | Что выполняется |
| --- | --- | --- |
| [CI](../.github/workflows/ci.yml) | Открытие, обновление или повторное открытие PR в основную ветку | Сборка, JUnit, проверки CLI, SonarCloud с Quality Gate и уведомление Telegram |
| [CD](../.github/workflows/cd.yml) | Push в основную ветку | Те же проверки для SHA отправленного коммита, fat JAR, сборка и проверка контейнера, публикация образа и релиза, уведомление Telegram |

Основная ветка определяется настройками GitHub. Workflow поддерживают `main` и `master` и выбирают ветку, указанную в репозитории как default branch. Публикация выполняется после успешных сборки, JUnit, проверок CLI, Quality Gate и трёх проверок контейнера. Образ и релиз получают тег `sha-<полный SHA>`. В релизе публикуется ссылка на Docker Hub, digest образа, fat JAR и `init.sql`.

### Настройка репозитория

Создайте публичный репозиторий в Docker Hub. Его адрес имеет вид `https://hub.docker.com/r/OWNER/REPOSITORY`. В GitHub сохраните фактическое имя `OWNER/REPOSITORY` в переменной `DOCKERHUB_IMAGE`. После успешного CD ссылка на опубликованный тег появится в GitHub Release и в сводке workflow.

Откройте **Settings → Secrets and variables → Actions**.

| Тип | Имя | Значение |
| --- | --- | --- |
| Variable | `DOCKERHUB_IMAGE` | Публичное имя образа на Docker Hub в формате `OWNER/REPOSITORY` |
| Variable | `SONAR_ORGANIZATION`, `SONAR_PROJECT_KEY` | Ключи организации и проекта SonarCloud |
| Secret | `SONAR_TOKEN` | Токен анализа SonarCloud |
| Secret | `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN` | Учётная запись и токен с правом записи в репозиторий образа |
| Secret | `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` | Токен бота и ID чата для уведомлений |

Напишите боту в личном чате или добавьте его в выбранную группу, чтобы бот мог отправить уведомление. GitHub предоставляет служебный `GITHUB_TOKEN` для создания релиза. Подробности подключения анализа описаны в [плане SonarCloud](04-sonarcloud-integration.md).

Откройте PR из ветки общего репозитория. После успешного CI слейте PR и дождитесь завершения CD. Для сдачи приложите URL PR и URL релиза из сводки CD. У релиза доступны файлы `app-all.jar` и `init.sql`, а в описании указан опубликованный образ.

## Результаты локальной проверки

- Прошли 45 из 45 тестов JUnit и 34 из 34 проверок CLI. Сформирован отчёт JaCoCo.
- Fat JAR инициализировал H2 и прошёл проверку доступа через `java -jar` в отдельном каталоге без `lib/`.
- В изолированной файловой системе закреплённого базового образа проверены три сценария и их коды `0`, `5` и `1`. Запуск через Docker Engine входит в workflow CD на GitHub.
- Синтаксис обоих workflow проверен с Actionlint. На имитации внешних команд проверены уведомления об успехе и ошибке, а также остановка релиза после неудачного `docker push`.

## Текст для pull request

**Название** — ЛР №6. CI/CD для Kotlin-приложения контроля доступа

Добавлены CI с JUnit, CLI и SonarCloud, а также CD для проверенного коммита. CD собирает fat JAR и Docker-образ, проверяет коды контейнера и выпускает образ и GitHub Release после всех проверок. Инструкции по настройке GitHub Secrets, Docker Hub и Telegram находятся в этом README.

## Документация

- [SQL-план, ER-диаграмма, результаты и текст PR](../doc/lab6/sql-plan.md)
- [Отчёт по модульному тестированию ЛР №5](testable.md)
- [Отчёт по рефакторингу ЛР №4](05-refactoring-result.md)
- [Настройка SonarCloud](04-sonarcloud-integration.md)

## Поставляемые библиотеки

- H2 2.4.240. [Исходники](https://github.com/h2database/h2database/tree/version-2.4.240) · [Лицензия MPL 2.0](../lib/LICENSE-H2-MPL-2.0.txt)
- JUnit Jupiter 5.12.2 и JUnit Platform 1.12.2. [Исходники и лицензия](https://github.com/junit-team/junit5/tree/r5.12.2)
- OpenTest4J 1.3.0 и API Guardian 1.1.2. Тексты лицензий поставляются внутри JAR. [OpenTest4J](https://github.com/ota4j-team/opentest4j/tree/r1.3.0) · [API Guardian](https://github.com/apiguardian-team/apiguardian/tree/r1.1.2)

- JaCoCo 0.8.13. [Исходники](https://github.com/jacoco/jacoco/tree/v0.8.13) · [Лицензия](../lib/LICENSE-JaCoCo.txt)
