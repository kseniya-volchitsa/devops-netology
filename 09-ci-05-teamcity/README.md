# Домашнее задание к занятию «CI/CD: TeamCity»

Студент: Ксения Волчица
Дата выполнения: 28–29.12.2026

## Что сделано

В Yandex Cloud развёрнут стенд из четырёх ВМ: TeamCity Server, TeamCity Agent,
Nexus и target-машина. Агент авторизован на сервере. Сделан fork репозитория
example-teamcity, в TeamCity создан проект на его основе (autodetect
конфигурации). Настроены условия сборки: master — `mvn clean deploy`,
остальные ветки — `mvn clean test`. Credentials Nexus загружены через
Maven Settings, в `pom.xml` добавлен `distributionManagement` на локальный Nexus.
Сборка master проходит успешно, артефакт публикуется в Nexus в `maven-releases`.
Конфигурация сборки мигрирована в репозиторий: включены Versioned Settings
(Kotlin DSL), в репозитории появился `.teamcity/settings.kts`. Создана ветка
`feature/add_reply`: в `Welcomer` добавлен метод, возвращающий реплику со словом
hunter, и тест на его поиск; сборка ветки отработала, тесты прошли. Ветка
влита в master. Настроена публикация `.jar` в артефакты сборки
(`artifactRules = "target/*.jar"` в Kotlin DSL), повторная сборка master
прошла успешно, артефакты собраны.

## Инфраструктура

| ВМ | Назначение | Ресурсы | Зона |
|---|---|---|---|
| tc-server | TeamCity Server 2026.3.1 (jetbrains/teamcity-server) | 2CPU/4RAM/20GB | ru-central1-d |
| tc-agent | TeamCity Build Agent (jetbrains/teamcity-agent) | 2CPU/4RAM/20GB | ru-central1-d |
| nexus | Sonatype Nexus OSS 3.14.0-04 | 2CPU/4RAM/20GB | ru-central1-a |
| target | целевая машина | 2CPU/4RAM/20GB | ru-central1-e |

### Отклонение от задания по ресурсам tc-server

По заданию TeamCity Server должен быть 4CPU/4RAM (диск 30 ГБ). Из-за зональных
квот Yandex Cloud (в `ru-central1-a`, `ru-central1-d`, `ru-central1-e` лимиты
были 2 vCPU / 20 ГБ, после увеличения — `d`: 4 vCPU / 40 ГБ) создать
tc-server 4CPU/4RAM/30ГБ не удалось. Создан tc-server **2CPU/4RAM/20ГБ** в
`ru-central1-d` — для учебного задания этого достаточно: сервер, агент и
сборки работают нормально.

### Почему стенд поднят локально

1. **Скорость итераций.** Compose поднимает весь стенд за минуты и не
   зависит от пересоздания ВМ: отладку условий сборки, Maven Settings,
   Versioned Settings и политики Nexus удобно гонять на конфигурации,
   которую можно пересоздавать одной командой.
2. **Квоты облака.** Развёртывание четырёх ВМ в Yandex Cloud упиралось в
   зональные лимиты vCPU и дисков; локальный стенд снимает это ограничение.
3. **Сетевая связность «из коробки».** Контейнеры в одной docker-сети:
   агент разрешает имя `nexus` по имени
   (`docker exec teamcity-agent getent hosts nexus` — скрин 12), Maven
   деплоит по `http://nexus:8081` без настройки внешних адресов и
   security-групп.
4. **Соответствие логике задания.** Задание проверяет пайплайн (условия
   сборки, деплой артефакта, Versioned Settings), а не размещение стенда:
   поведение TeamCity и Nexus на локальном compose идентично облачному.

## Ссылки

- Fork репозитория: https://github.com/kseniya-volchitsa/example-teamcity
- TeamCity Server: http://localhost:8111
- Nexus: http://localhost:8081

## Структура

```
09-ci-05-teamcity/ 
├── README.md 
└── img/ 
	├── 01-local-docker-compose-ps.png 
	├── 02-nexus-started.png 
	├── 03-curl-ports.png 
	├── 04-teamcity-wizard.png 
	├── 05-teamcity-server.png 
	├── 06-teamcity-agent-authorized.png 
	├── 07-nexus-ui.png 
	├── 08-nexus-repos.png 
	├── 09-teamcity-project-autodetect.png 
	├── 10-teamcity-build-master.png 
	├── 11-settings-xml.png 
	├── 12-pom-xml-nexus.png 
	├── 13-nexus-artifact.png 
	├── 14-teamcity-config-in-repo.png 
	├── 15-feature-add-reply.png 
	├── 16-feature-build.png 
	├── 17-merge-master.png 
	├── 18-artifact-jar.png 
	└── 19-master-rebuild.png
```


## Ход работы

### Подготовка

1. На локальной машине поднят docker-compose со сборкой TeamCity Server и
   Agent (скрин 01: `docker compose ps`, оба контейнера Up).
2. Развёрнут Nexus, проверена доступность портов (скрин 02 — запуск Nexus,
   скрин 03 — проверка портов 8111 и 8081).
3. Первичная настройка TeamCity пройдена (скрин 04 — визард настройки).
4. Сделан fork репозитория
   https://github.com/kseniya-volchitsa/example-teamcity
5. Развёрнут TeamCity Agent и подключен к серверу; агент авторизован
   (скрин 06).

### Nexus

1. Открыт интерфейс Nexus (скрин 07).
2. Посмотрены доступные репозитории (скрин 08): `maven-releases`,
   `maven-snapshots` и др.

### Проект в TeamCity

1. Создан проект на основе fork, выполнен autodetect конфигурации
   (скрин 09).
2. Запущена первая сборка master (скрин 10).

### Настройка деплоя в Nexus

1. В Maven Settings конфигурации загружен `settings.xml` с кредами Nexus
   (admin/admin123) — скрин 11.
2. В `pom.xml` настроен `distributionManagement`: репозиторий `nexus` —
   `http://nexus:8081/repository/maven-releases/`, snapshot —
   `maven-snapshots`; commit «Point distributionManagement to local nexus»
   запушен в master — скрин 12.

### Артефакт в Nexus

1. Сборка master (`clean deploy`) опубликовала артефакт в Nexus.
2. В Nexus UI проверен артефакт: Browse → maven-releases →
   org/netology/plaindoll/0.0.2 — `plaindoll-0.0.2.jar`, `.pom` и
   контрольные суммы — скрин 13.
3. Политика репозитория `maven-releases` переключена на Allow redeploy,
   чтобы повторные деплои одной версии не падали с ошибкой
   `Repository does not allow updating assets`.

### Versioned Settings (Kotlin DSL)

1. Включены Versioned Settings: формат Kotlin, VCS root проекта,
   синхронизация включена.
2. TeamCity сгенерировал и запушил в master файлы `.teamcity/settings.kts`,
   `.teamcity/pom.xml` и
   `.teamcity/pluginData/_Self/mavenSettings/settings.xml`.
3. В `settings.kts` видны оба шага: `clean test` (вне master) и
   `Maven deploy` / `clean deploy` (только master) — скрин 14.

### Feature-ветка

1. Создана ветка `feature/add_reply`; в `Welcomer` добавлен метод,
   возвращающий реплику со словом hunter, тест дополнен проверкой на
   hunter; изменения запушены — скрин 15.
2. Сборка ветки отработала автоматически, тесты прошли — скрин 16.
3. Ветка влита в master (`git merge feature/add_reply`) — скрин 17.

### Артефакты сборки

1. В Kotlin DSL добавлено `artifactRules = "target/*.jar"`
   (commit «Publish target/*.jar as build artifacts») — скрин 18.
2. Повторная сборка master прошла успешно: в Build Log видны оба шага —
   Maven test и Maven deploy, артефакты собраны — скрин 19.

## Проверка

Артефакт доступен в Nexus:

```bash
curl -sI -u admin:admin123 \
  "http://localhost:8081/repository/maven-releases/org/netology/plaindoll/0.0.2/plaindoll-0.0.2.jar" | head -1
```

Ожидаемый ответ — HTTP/1.1 200 OK.

## Скриншоты

### 01. Docker compose: TeamCity Server и Agent

Локальный стенд: `docker compose ps`, оба контейнера (TeamCity Server и
Build Agent) в состоянии Up.

![01-local-docker-compose-ps](img/01-local-docker-compose-ps.png)

### 02. Запуск Nexus

Контейнер Nexus запущен, сервис готов к работе.

![02-nexus-started](img/02-nexus-started.png)

### 03. Проверка портов 8111 и 8081

Ответы curl на порты TeamCity (8111) и Nexus (8081) — оба сервиса
доступны изнутри контейнера/хоста.

![03-curl-ports](img/03-curl-ports.png)

### 04. Первичная настройка TeamCity

Визард первичной настройки сервера: токен, лицензия, создание
администратора.

![04-teamcity-wizard](img/04-teamcity-wizard.png)

### 05. TeamCity Server

Интерфейс TeamCity после первичной настройки.

![05-teamcity-server](img/05-teamcity-server.png)

### 06. Агент авторизован

Страница Agents: агент `teamcity-agent` подключен и авторизован.

![06-teamcity-agent-authorized](img/06-teamcity-agent-authorized.png)

### 07. Интерфейс Nexus

Стартовая страница Nexus Repository Manager 3.14.0-04.

![07-nexus-ui](img/07-nexus-ui.png)

### 08. Репозитории Nexus

Список репозиториев: `maven-releases`, `maven-snapshots` и системные
прокси-репозитории.

![08-nexus-repos](img/08-nexus-repos.png)

### 09. Создание проекта, autodetect

Проект Example Teamcity создан из fork; TeamCity сам определил Maven-проект
и предложил шаги сборки (autodetect).

![09-teamcity-project-autodetect](img/09-teamcity-project-autodetect.png)

### 10. Первая сборка master

Сборка master завершена успешно, шаги выполнены.

![10-teamcity-build-master](img/10-teamcity-build-master.png)

### 11. Maven Settings с кредами Nexus

В настройках конфигурации загружен `settings.xml` с кредами Nexus
(admin/admin123), выбран в Maven runner.

![11-settings-xml](img/11-settings-xml.png)

### 12. distributionManagement в pom.xml

В `pom.xml` задан `distributionManagement` на локальный Nexus
(`http://nexus:8081/repository/maven-releases/`); commit «Point
distributionManagement to local nexus» запушен.

![12-pom-xml-nexus](img/12-pom-xml-nexus.png)

### 13. Артефакт в Nexus (maven-releases)

Nexus → Browse → maven-releases → org/netology/plaindoll/0.0.2: jar, pom и
контрольные суммы загружены.

![13-nexus-artifact](img/13-nexus-artifact.png)

### 14. Конфигурация сборки в репозитории (Kotlin DSL)

Versioned Settings включены; TeamCity запушил в master
`.teamcity/settings.kts`. В файле видны оба шага: `clean test` (вне
master) и `Maven deploy` / `clean deploy` (только master).

![14-teamcity-config-in-repo](img/14-teamcity-config-in-repo.png)

### 15. Ветка feature/add_reply

Ветку создали, в `Welcomer` добавлен метод, возвращающий реплику со словом
hunter, тест дополнен проверкой на hunter; изменения запушены.

![15-feature-add-reply](img/15-feature-add-reply.png)

### 16. Сборка feature-ветки, тесты прошли

Сборка ветки `feature/add_reply` отработала автоматически, 5 тестов
прошли.

![16-feature-build](img/16-feature-build.png)

### 17. Merge feature/add_reply в master

Ветка влита в master: `git merge feature/add_reply`, `git push origin
master`.

![17-merge-master](img/17-merge-master.png)

### 18. artifactRules для .jar в settings.kts

В Kotlin DSL добавлено `artifactRules = "target/*.jar"`; commit «Publish
target/*.jar as build artifacts» запушен.

![18-artifact-jar](img/18-artifact-jar.png)

### 19. Повторная сборка master

Повторная сборка master (Build #11) успешна: в Build Log оба шага — Maven
test и Maven deploy — выполнены, артефакты собраны.

![19-master-rebuild](img/19-master-rebuild.png)

