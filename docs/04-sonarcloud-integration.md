# Подключение SonarCloud

Неверов Никита и Станковский Павел.

CI и CD используют одно действие проверки коммита. Оно собирает проект, запускает JUnit и проверки CLI, формирует JaCoCo XML и передаёт исходники вместе с отчётом SonarCloud. Сканер ожидает решение Quality Gate для SHA, который workflow извлёк из Git.

1. В [SonarCloud](https://sonarcloud.io/) войдите через GitHub и импортируйте организацию и репозиторий проекта.
2. В настройках проекта включите CI-based analysis. Если используется Automatic Analysis, переключитесь на анализ из CI.
3. В GitHub откройте **Settings → Secrets and variables → Actions**. Добавьте переменные `SONAR_ORGANIZATION` и `SONAR_PROJECT_KEY`, затем добавьте токен сканирования как секрет `SONAR_TOKEN`.
4. Откройте pull request из ветки того же репозитория в основную ветку. В Actions проверьте шаг **Analyze checked-out commit and enforce Quality Gate** и результат анализа в SonarCloud.

[ci.yml](../.github/workflows/ci.yml) и [cd.yml](../.github/workflows/cd.yml) вызывают [общее действие](../.github/actions/verify/action.yml). [sonar-project.properties](../sonar-project.properties) задаёт пути к исходникам, тестам и XML-отчёту JaCoCo. Локально отчёт можно сформировать командой `./scripts/coverage.sh`.

Отсутствие конфигурации SonarCloud или отказ Quality Gate завершают проверку ошибкой. Для PR из внешнего форка GitHub ограничивает доступ к секретам. Сдачу с полным набором проверок запускайте из ветки общего репозитория.
