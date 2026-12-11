# Домашнее задание к занятию «Использование Terraform в команде»

**Студент:** Ксения Волчица
**Дата выполнения:** 11.12.2026

## Чек-лист выполненных заданий

- [x] **Задание 0:** Прочитана статья https://neprivet.com/ (принципы командной работы).
- [x] **Задание 1:** Проверка кода с помощью tflint и checkov (выявлены типы ошибок).
- [x] **Задание 2:** Настройка remote state с блокировками (use_lockfile = true).
- [x] **Задание 3:** Hotfix-ветка и Pull Request.
- [x] **Задание 4:** Переменные с валидацией.
- [ ] **Задание 5***: Переменные с валидацией (дополнительное).
- [ ] **Задание 6***: CI/CD-система (дополнительное).
- [ ] **Задание 7***: Модуль для remote state (дополнительное).

## Задание 0: Принципы командной работы

Прочитана статья https://neprivet.com/ о важности командной работы и доверия между коллегами.

## Задание 1: Анализ кода с помощью tflint и checkov

### Версии инструментов

**tflint:** версия 0.66.0 (с ruleset.terraform 0.17.0)

![Версия tflint](img/01-tflint-version.png)
*Рис. 1: Версия tflint.*

**checkov:** версия 3.4.14

![Версия checkov](img/02-checkov-version.png)
*Рис. 2: Версия checkov.*

### Результаты tflint

Обнаружено 4 предупреждения (все одного типа):
- **`terraform_required_providers`** — в `required_providers` не указаны версии для провайдеров `yandex`, `template`, `random`, `vault`.

![Вывод tflint](img/03-tflint-output.png)
*Рис. 3: Вывод tflint с предупреждениями.*

### Результаты checkov

Обнаружено 9 ошибок. Типы ошибок (без дублей):
1.  **`CKV_SECRET_6`** — Base64 High Entropy String (найдены секреты в коде: пароль в `main.tf`, токен в `vault.tf`).
2.  **`CKV_YC_1`** — Ensure security group is assigned to database cluster (у MySQL-кластера нет security group).
3.  **`CKV_TF_1`** — Ensure Terraform module sources use a commit hash (в модуле используется `ref=main` вместо хэша коммита).
4.  **`CKV_TF_2`** — Ensure Terraform module sources use a tag with a version number (в модуле используется `ref=main` вместо тега версии).
5.  **`CKV_YC_2`** — Ensure compute instance does not have public IP (у ВМ есть публичный IP).
6.  **`CKV_YC_11`** — Ensure security group is assigned to network interface (у ВМ нет security group в `network_interface`).
7.  **`CKV_YC_3`** — Ensure storage bucket is encrypted (S3-бакет не зашифрован).

**Примечание:** checkov также выдал ошибку подключения к `api0.prismacloud.io` (таймаут), но это не влияет на анализ кода.

![Вывод checkov](img/04-checkov-output.png)
*Рис. 4: Вывод checkov с ошибками.*

## Задание 2: Настройка remote state с блокировками

### Создание S3-бакета и сервисного аккаунта

Создан S3-бакет `kseniya-terraform-state` для хранения state и сервисный аккаунт `terraform-sa-state` с ролью `storage.editor`. Для доступа к бакету создан статический ключ.

### Настройка backend в `providers.tf`

В `providers.tf` добавлен блок `backend "s3"` с использованием встроенного механизма блокировок (`use_lockfile = true`):

```hcl
backend "s3" {
  bucket = "kseniya-terraform-state"
  key    = "terraform.tfstate"
  region = "ru-central1"
  use_lockfile = true
  endpoints = {
    s3 = "https://storage.yandexcloud.net"
  }
  skip_region_validation      = true
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_s3_checksum            = true
}
```

### Миграция state

Выполнена команда terraform init -migrate-state для копирования state из локального файла в S3.

![Миграция state](img/05-terraform-init-migrate.png)
*Рис. 5: Миграция state в S3 (успешная инициализация backend).*

![State в S3](img/06-state-in-s3.png)
*Рис. 6: Файл `terraform.tfstate` в бакете `kseniya-terraform-state`.*

### Проверка блокировки

При попытке выполнить terraform plan во время работы другого процесса (terraform apply) возникла ошибка:

```text

Error: Error acquiring the state lock
Lock Info:
  ID:        8e14d9ab-7e1d-1c19-ef73-65c60012a7bf
  Path:      kseniya-terraform-state/terraform.tfstate
  Operation: OperationTypeApply
```

Это подтверждает, что встроенный механизм блокировок работает.

![Ошибка блокировки](img/07-state-lock-error.png)
*Рис. 7: Ошибка `Error acquiring the state lock` (блокировка активна).*

### ринудительная разблокировка

Выполнена команда terraform force-unlock 8e14d9ab-7e1d-1c19-ef73-65c60012a7bf. Terraform выдал ошибку NoSuchKey (lock-файл уже был удалён после завершения первого процесса), но state был успешно разблокирован (последующий terraform plan прошёл без ошибок).

![Принудительная разблокировка](img/08-force-unlock.png)
*Рис. 8: Команда `terraform force-unlock` и успешный `terraform plan` после разблокировки.*

## Задание 3: Hotfix-ветка и Pull Request

### 1. Создание ветки `terraform-hotfix`

Из ветки `terraform-04-new` создана новая ветка `terraform-hotfix`:

```bash
git checkout terraform-05
git checkout -b terraform-hotfix
```

### 2. Исправление предупреждений tflint

Запущен tflint в папке 04/src. После добавления версий провайдеров в required_providers (в providers.tf) предупреждения исчезли.

![tflint без предупреждений](img/09-tflint-fixed.png)
*Рис. 9: Вывод `tflint` после исправления (предупреждений нет).*

### 3. Анализ checkov

Запущен checkov в папке 04/src. Часть ошибок исправлена (пароль и токен закомментированы), но остались следующие ошибки:

    - CKV_SECRET_6 — ложное срабатывание на закомментированные строки (пароль и токен).

    - CKV_YC_1 — у MySQL-кластера нет security group (не критично для учебного задания).

    - CKV_TF_1 и CKV_TF_2 — модуль использует ref=main вместо хеша/тега (особенность remote-модуля, исправление требует локальной копии).

    - CKV_YC_2 — у ВМ есть публичный IP (необходим для SSH-доступа).

    - CKV_YC_11 — у ВМ нет security group в network_interface (можно добавить, но не обязательно для задания).

    - CKV_YC_3 — S3-бакет не зашифрован (можно добавить шифрование, но для учебного бакета не критично).

![checkov с ошибками](img/10-checkov-fixed.png)
*Рис. 10: Вывод `checkov` с оставшимися ошибками (часть исправлена, часть оставлена как принятые риски).*

### 4. План изменений инфраструктуры

Выполнен terraform plan для проверки изменений перед PR.

![terraform plan для PR](img/11-terraform-plan-for-pr.png)
*Рис. 11: Вывод `terraform plan` (изменений нет или минимальные).*

### 5. Создание Pull Request

Создан Pull Request из ветки terraform-hotfix в terraform-04-new. В комментарии к PR приложены результаты tflint, checkov и terraform plan. PR не влит (по условию задания).

![Pull Request](img/12-pull-request.png)
*Рис. 12: Созданный Pull Request `terraform-hotfix` → `terraform-05`.*

## Задание 4: Валидация IP-адресов

Реализована валидация для одиночного IP-адреса и списка IP-адресов с использованием регулярных выражений.

### Тесты

1. **Невалидный одиночный IP** (`1920.1680.0.1`) вызывает ошибку валидации при старте `terraform console`.  
   ![Невалидный IP](img/13-invalid-ip-error.png)

2. **Валидный одиночный IP** (`192.168.0.1`) успешно возвращается в консоли.  
   ![Валидный IP](img/14-valid-ip-console.png)

3. **Невалидный список IP** (содержит `1270.0.0.1`) вызывает ошибку валидации.  
   ![Невалидный список](img/15-invalid-list-error.png)

4. **Валидный список IP** успешно возвращается в консоли.  
   ![Валидный список](img/16-valid-list-console.png)
