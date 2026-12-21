# Pipeline Lab

[![ci](https://github.com/ssamatyya1/pipeline-lab/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/ssamatyya1/pipeline-lab/actions/workflows/ci.yml)

Лабораторная работа по [заданию vladoky](https://github.com/vladoky/pipeline-lab-students).
Flask возвращает версию сборки на `/` и состояние сервиса на `/health`.

[Выдержки из журналов](evidence/) содержат метки времени, ответы HTTP, хеши образов и вывод Docker Compose. Они приложены вместо скриншотов.

| Релиз | Проверка в GitHub Actions |
|---|---|
| 0.1.0 | [Версия из тега](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50888581159) |
| 1.0.0 | [Базовая версия](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50888580784) |
| 1.0.1 | [Ответ с полем health_url](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50888581559) |

**Результат развёртывания.** [Проверка Compose](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50889127149/job/157080496820) использовала временный Docker Registry на раннере. Все три версии запустились, откат с 1.0.1 на 1.0.0 занял 14 с. [Настройка JCR](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50888338319/job/157077777213) остановилась после успешного старта контейнеров. REST API вернул HTTP 400 и указал на требование Artifactory Pro. Кэш GHCR через JCR и копирование через jf rt docker-promote остаются непроверенными.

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

## Занятие 2. Отчёт

### 1. Кэш

[Настройки сборки](.github/workflows/ci.yml) включают `cache: pip` с ключом по `app/requirements-dev.txt` и кэш слоёв BuildKit с `cache-from: type=gha` и `cache-to: type=gha,mode=max`.
При [первой сборке](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887224114) в журнале нет операций CACHED, от начала до конца журнала прошло 43 с. Эта сборка завершилась на проверке HIGH до публикации. В [повторной](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887772363/job/157075921447) четыре операции отмечены CACHED, в том числе установка зависимостей. Время двух джоб с кэшем составило [45 с](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887744604/job/157075875175) и [31 с](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887772363/job/157075921447). Кэш экономит время установки, но общая длительность зависит и от сети. После загрузки через `load: true` команда `docker push` публикует именно проверенный образ без второй сборки.

### 2. Версии

[metadata-action](.github/workflows/ci.yml) формирует `sha-<полный SHA>` для каждой сборки, семантическую версию для тега и `latest` только для main. Автоматический latest для semver отключён. В APP_VERSION передаётся версия без v или полный SHA. [Пакет GHCR](https://github.com/users/ssamatyya1/packages/container/package/pipeline-lab).

### 3. Проверка HIGH и CRITICAL

[Полный скан](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887224114/job/157074062198) показал 51 HIGH и 0 CRITICAL. У пакетов со статусом affected отсутствует исправленная версия в дистрибутиве. Например, для CVE-2026-76642 в bsdutils 1:2.41.5-0+deb13u1 колонка Fixed Version пуста. Обновление пакета в таком случае не устраняет проблему.

После `ignore-unfixed: true` блокирующих находок не осталось. [Список исключений](.trivyignore) пуст. При появлении исправления сканер снова проверит пакет и остановит публикацию, если образ ещё уязвим.

### 4. Исправление workflow

1. Лишний отступ перед `ruff` нарушал структуру YAML. Шаг выровнен с установкой зависимостей.
2. [Заглавные буквы в DEMO-APP](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887432091) мешали сборке. Имя заменено на pipeline-lab.
3. [Публикация без авторизации](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887475690) не прошла. Перед push добавлен docker/login-action с GITHUB_TOKEN и правом packages: write.

[Исправленный запуск](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50887511367) прошёл. Временный workflow удалён.

### 5. Smoke

[Отрицательный тест](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50888174605/job/157078195892) завершился с кодом curl 22 после ответов HTTP 500. [После исправления](https://github.com/ssamatyya1/pipeline-lab/actions/runs/50888300831/job/157078337505) получены ответы:

```json
{"status":"ok"}
{"health_url":"/health","service":"demo-app","version":"4a5f47d19c3b1151a7e99fe47410c91a66e33913"}
```

Проверка с jq сравнивает точные значения. Повторы при сбросе соединения нужны, пока Flask запускается.

### 6. Promotion

[stand.sh](stand.sh) запускает JCR и PostgreSQL. Репозитории настраиваются через веб-интерфейс. [promote.sh](promote.sh) запрашивает конкретную версию через виртуальный репозиторий, загружает её в staging, проверяет HTTP и копирует в release.

```bash
jf rt docker-promote pipeline-lab docker-staging-local docker-release-local --source-tag=1.0.0 --copy
jf rt s "docker-release-local/pipeline-lab/1.0.0/manifest.json"
```

Три аргумента задают имя образа, источник и назначение. Флаг --source-tag выбирает версию, --copy сохраняет копию в staging. Так можно разграничить права на загрузку и выпуск и проверить идентичность образов. Прямой push в release обходит проверку в staging.

### 7–8. Развёртывание и откат

[Compose](docker-compose.deploy.yml) использует только docker-release-local. На локальном хосте порты 8081 и 8082 заняты Artifactory OSS, поэтому JCR доступен на 18081 и 18082. Приложение слушает localhost:8080. В 1.0.1 добавлено поле health_url.

Для повторения нужен изолированный учебный хост с Bash, Docker Compose, jq, curl, openssl и JFrog CLI. На новом стенде используются стандартные учебные реквизиты JCR и привязка портов к loopback. Выполните `bash stand.sh`, откройте http://localhost:18082 и пройдите мастер JCR. Задайте Base URL http://localhost:18081. В разделе Administration → Repositories создайте четыре Docker-репозитория.

| Имя | Тип | Настройка |
|---|---|---|
| docker-ghcr | Remote | https://ghcr.io с Docker token authentication |
| docker | Virtual | Включить docker-ghcr |
| docker-staging-local | Local | Приём образов |
| docker-release-local | Local | Проверенные версии |

При необходимости авторизации в GHCR используйте логин и токен с read:packages в настройках remote. Секреты не добавляйте в Git.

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

## Контрольный прогон без JCR

В Actions → ci → Run workflow запускается deploy-test. В нём временный registry:2 хранит staging и release в отдельных путях. После запуска staging и проверки HTTP тот же образ получает тег release. Этот тест проверяет [deploy.sh](deploy.sh) и не вызывает JFrog CLI.

[Журнал](evidence/deploy.txt) показывает, что этап выпуска 1.0.1 от скачивания готового образа до ответа HTTP занял 18 с. Откат занял 14 с, на 4 с меньше. Время CI в эти измерения не входит. После отката поле health_url исчезло, версия сменилась на 1.0.0. После возврата 1.0.1 поле снова появилось. Все пять запусков прошли проверку здоровья.

