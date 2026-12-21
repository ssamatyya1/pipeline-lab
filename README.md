# Pipeline Lab

[![ci](https://github.com/ssamatyya1/pipeline-lab/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/ssamatyya1/pipeline-lab/actions/workflows/ci.yml)

Лабораторная работа по [заданию vladoky](https://github.com/vladoky/pipeline-lab-students).
Flask возвращает версию сборки на `/` и состояние сервиса на `/health`.

[Выдержки из журналов](evidence/) содержат метки времени, ответы HTTP, хеши образов и вывод Docker Compose.

| Релиз | Проверка в GitHub Actions |
|---|---|
| 0.1.0 | [Версия из тега](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50888581159) |
| 1.0.0 | [Базовая версия](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50888580784) |
| 1.0.1 | [Ответ с полем health_url](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50888581559) |

[Полный цикл через Artifactory JCR](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50892335284/job/157091564085) успешно завершен на временном стенде GitHub Actions. [Журнал JCR](evidence/jcr.txt) содержит вывод JFrog CLI, пути манифестов, результаты docker compose ps и ответы приложения.

| Проверка | Фактический результат |
|---|---|
| Получение из GHCR через docker-ghcr | 0.1.0, 1.0.0 и 1.0.1 получены через виртуальный docker |
| Перенос в release | Для всех трех версий команда jf rt docker-promote с флагом --copy завершилась успешно |
| Выпуск 1.0.1 | 28 с от начала переноса готового образа до ответа HTTP, из них 14 с на развертывание |
| Откат до 1.0.0 | 14 с без пересборки. В ответе / исчезло поле health_url |
| Возврат к 1.0.1 | 14 с, контейнер healthy, /health вернул {"status":"ok"} |

Для повторения на отдельной машине откройте Actions → ci → Run workflow и подтвердите EULA JFrog, если согласны с ее условиями. Окружение временное, после завершения запуска оно удаляется. [Механизм импорта JFrog](https://docs.jfrog.com/installation/docs/artifactory-configuration-descriptors) позволяет использовать настройки репозиториев при старте JCR.

В [повторном прогоне](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50894378761/job/157098522433) хеш коммита 0d02017 совпал с версией приложения при загрузке latest через JCR. Поиск JFrog CLI подтвердил наличие манифестов latest и 1.0.0 в кеше, а также 1.0.0 в staging после копирования. Откат снова занял 14 с.

[Отчет со скриншотами](pipeline-lab.pdf)

## Как показать работу на занятии

1. В [GitHub Actions](https://github.com/ssamatyya1/pipeline-lab/actions/workflows/ci.yml) выберите **Run workflow**, ветку main и подтвердите EULA JFrog, если согласны с ее условиями. Выполните запуск.
2. Откройте задачу **lab**. Она поднимает временный JCR и PostgreSQL. Отдельный сервер и локальная сборка образов для этого показа не нужны.
3. В шаге первого развертывания сравните `Revision` с полем `version`. Образ latest приходит через виртуальный Docker-репозиторий.
4. В следующем шаге найдите `Promoting 1.0.0` и `Promoting 1.0.1`. После сообщения `Promoted image` виден путь к манифесту в release. У версии 1.0.1 появляется `health_url`.
5. После `Rollback` сравните JSON с предыдущим ответом. После `Restore` проверьте возврат версии 1.0.1. Строки `deploy` показывают время переключения.
6. По окончании запуска GitHub удаляет временный сервер. Адрес localhost в журнале принадлежит этому серверу. Для проверки с личного компьютера используйте локальный вариант из раздела 7-8.

На push в main или при выпуске тега работает другая часть того же сценария. Она запускает тесты, сборку, Trivy, публикацию и smoke. Поэтому в ручном показе эти шаги отмечены как пропущенные.

## Структура проекта

| Путь | Назначение |
|---|---|
| `.github/workflows/` | Сценарии автоматизации GitHub Actions. |
| `.github/workflows/ci.yml` | Проверяет код, запускает тесты, собирает образ, сканирует его, публикует в GHCR и проверяет HTTP. Отдельный ручной запуск предназначен для JCR. |
| `app/` | Исходный код и контекст сборки контейнера. |
| `app/app.py` | Приложение Flask с маршрутами / и /health. |
| `app/Dockerfile` | Задает базовый образ Python, устанавливает зависимости и передает приложению версию. |
| `app/requirements.txt` | Библиотеки для работы сервиса. |
| `app/requirements-dev.txt` | Зависимости приложения, pytest и Ruff для разработки. |
| `app/tests/` | Каталог автоматических тестов сервиса. |
| `app/tests/test_app.py` | Тесты кода ответа, версии сервиса и состояния приложения. |
| `pytest.ini` | Путь импорта приложения и каталог тестов. |
| `.trivyignore` | Список обоснованных исключений сканера. Нет исключений по CVE. |
| `docker-compose.yml` | Поднимает Artifactory JCR и PostgreSQL. |
| `stand.sh` | Готовит ключ и пароль базы данных, ожидает готовности контейнеров. |
| `configure.py` | Формирует описание репозиториев для импорта в JCR из стандартных настроек Docker. |
| `jcr.sh` | Настраивает Docker-репозитории учебного стенда. |
| `promote.sh` | Доставляет образ через кеш, проверяет staging и копирует версию в release. |
| `docker-compose.deploy.yml` | Запускает приложение из release на порту 8080. |
| `deploy.sh` | Переключает версию без сборки и проверяет ответы HTTP. |
| `evidence/` | Выдержки из журналов. Файлы с числовыми именами соответствуют номерам задач Actions. |
| `evidence/157072899503.txt` | Критические находки в старом образе Python. |
| `evidence/157075921447.txt` | Повторное использование слоев Docker. |
| `evidence/157078195892.txt` и `157078337505.txt` | Отрицательная и положительная проверки HTTP. |
| `evidence/157079495865.txt`, `157079376303.txt` и `157079394930.txt` | Ответы версий 0.1.0, 1.0.0 и 1.0.1 соответственно. |
| `evidence/high.txt` | Результат сканирования с уровнем HIGH. |
| `evidence/deploy.txt` | Первичная проверка механизма отката на тестовом реестре. |
| `.gitattributes` | Сохраняет переводы строк LF для Bash. |
| `.gitignore` | Исключает ключи, пароли, кеш и локальное окружение из Git. |
| `README.md` | Описание, порядок запуска и результаты работы. |

| `pipeline-lab.pdf` | Результаты работы, скриншоты и ссылки на прогоны. |
| `evidence/lesson1.txt` | Сверка latest с хешем коммита, поиск манифестов и повторный откат. |
| `evidence/jcr.txt` | Операции на стенде JCR, версии и время отката. |

## Занятие 1. От коммита до GHCR

| Этап | Результат |
|---|---|
| [Ruff и pytest](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50886893161) | Три исходных теста пройдены |
| [Сканирование Python 3.8](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50886897083) | 9 находок CRITICAL остановили сборку |
| [Переход на Python 3.12](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887135894) | Проверка CRITICAL пройдена |
| [Публикация и запуск](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50888300831) | Контейнер из GHCR вернул ожидаемый SHA и HTTP 200 |

Локальный прогон из корня проекта в виртуальном окружении Python 3.12:

```bash
python -m pip install -r app/requirements-dev.txt
ruff check app
pytest app/tests -v
```

## Занятие 2. Отчет

### 1. Кэш

[Настройки сборки](.github/workflows/ci.yml) включают `cache: pip` с ключом по `app/requirements-dev.txt` и кэш слоев BuildKit с `cache-from: type=gha` и `cache-to: type=gha,mode=max`.
При [первой сборке](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887224114) в журнале нет операций CACHED, от начала до конца журнала прошло 43 с, интерфейс Actions показывает 47 с с учетом запуска задачи. Эта сборка завершилась на проверке HIGH до публикации. В [повторной](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887772363/job/157075921447) четыре операции отмечены CACHED, в том числе установка зависимостей. Время двух джоб с кэшем составило [45 с](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887744604/job/157075875175) и [31 с](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887772363/job/157075921447). Кэш экономит время установки, но общая длительность зависит и от сети. После загрузки через `load: true` команда `docker push` публикует именно проверенный образ без второй сборки.

### 2. Версии

[metadata-action](.github/workflows/ci.yml) формирует `sha-<полный SHA>` для каждой сборки, семантическую версию для тега и `latest` только для main. Автоматический latest для semver отключен. В APP_VERSION передается версия без v или полный SHA. [Пакет GHCR](https://github.com/users/ssamatyya1/packages/container/package/pipeline-lab).

### 3. Проверка HIGH и CRITICAL

[Полный скан](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887224114/job/157074062198) показал 51 HIGH и 0 CRITICAL. У пакетов со статусом affected отсутствует исправленная версия в дистрибутиве. Например, для CVE-2026-76642 в bsdutils 1:2.41.5-0+deb13u1 колонка Fixed Version пуста. Обновление пакета в таком случае не устраняет проблему.

После `ignore-unfixed: true` блокирующих находок не осталось. [Список исключений](.trivyignore) пуст. При появлении исправления сканер снова проверит пакет и остановит публикацию, если образ еще уязвим.

### 4. Исправление workflow

1. Лишний отступ перед `ruff` нарушал структуру YAML. Шаг выровнен с установкой зависимостей.
2. [Заглавные буквы в DEMO-APP](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887432091) мешали сборке. Имя заменено на pipeline-lab.
3. [Публикация без авторизации](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887475690) не прошла. Перед push добавлен docker/login-action с GITHUB_TOKEN и правом packages: write.

[Исправленный запуск](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887511367) прошел. Временный workflow удален.

### 5. Smoke

[Отрицательный тест](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50888174605/job/157078195892) завершился с кодом curl 22 после ответов HTTP 500. [После исправления](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50888300831/job/157078337505) получены ответы:

```text
{"status":"ok"}
{"health_url":"/health","service":"demo-app","version":"4a5f47d19c3b1151a7e99fe47410c91a66e33913"}
```

Проверка с jq сравнивает точные значения. Повторы при сбросе соединения нужны, пока Flask запускается.

### 6. Promotion

[stand.sh](stand.sh) запускает JCR и PostgreSQL. В Actions скрипт [jcr.sh](jcr.sh) импортирует конфигурацию при повторном запуске JCR. При ручном запуске можно использовать веб-интерфейс. [promote.sh](promote.sh) запрашивает конкретную версию через виртуальный репозиторий, загружает ее в staging, проверяет HTTP и копирует в release.

```bash
jf rt docker-promote pipeline-lab docker-staging-local docker-release-local --source-tag=1.0.0 --copy
jf rt s "docker-release-local/pipeline-lab/1.0.0/manifest.json"
```

Три аргумента задают имя образа, источник и назначение. Флаг --source-tag выбирает версию, --copy сохраняет копию в staging. Так можно разграничить права на загрузку и выпуск и проверить идентичность образов. Прямой push в release обходит проверку в staging.

### 7-8. Развертывание и откат

[Compose](docker-compose.deploy.yml) использует только docker-release-local. На локальном хосте порты 8081 и 8082 заняты Artifactory OSS, поэтому JCR доступен на 18081 и 18082. Приложение слушает localhost:8080. В 1.0.1 добавлено поле health_url.

Для повторения нужен изолированный учебный хост с Bash, Docker Compose, jq, curl, openssl и JFrog CLI. На новом стенде используются стандартные учебные реквизиты JCR и привязка портов к loopback. Выполните `bash stand.sh`, откройте http://localhost:18082 и пройдите мастер JCR. Задайте Base URL http://localhost:18081. В разделе Administration → Repositories создайте четыре Docker-репозитория.

| Имя | Тип | Настройка |
|---|---|---|
| docker-ghcr | Remote | https://ghcr.io с Docker token authentication |
| docker | Virtual | Включить docker-ghcr |
| docker-staging-local | Local | Прием образов |
| docker-release-local | Local | Проверенные версии |

В GitHub Actions для стенда используется отдельная задача lab. Для ручной настройки после создания репозиториев выполните команды ниже.

```bash
docker login localhost:18081
jf c add pipeline-lab --url=http://localhost:18082
jf c use pipeline-lab
jf rt ping
for v in 0.1.0 1.0.0 1.0.1; do
  bash promote.sh "$v"
  bash deploy.sh "$v"
done
bash deploy.sh 1.0.0
bash deploy.sh 1.0.1
```

Откат меняет VERSION и выполняет pull и up --no-build. Повторная сборка на сервере зависела бы от доступности репозиториев и текущих версий зависимостей. latest меняется при каждом выпуске. Для воспроизводимости сохраняют теги версий без перезаписи или закрепляют digest.


