# Ansible Role: vector-role

## Описание

Роль устанавливает Vector (версия 0.49.0), деплоит конфигурацию из шаблона Jinja2 и перезапускает сервис при изменении конфига.

## Требования

- Ansible 2.19+
- Ubuntu/Debian (используется `apt`)
- Доступ к GitHub Releases для скачивания `.deb` пакета

## Переменные

| Переменная | Тип | Значение по умолчанию | Описание |
|---|---|---|---|
| `vector_version` | string | `0.49.0` | Версия Vector |
| `vector_download_url` | string | `https://github.com/vectordotdev/vector/releases/download/v{{ vector_version }}/vector_{{ vector_version }}-1_amd64.deb` | URL для скачивания `.deb` пакета |
| `vector_config_dir` | string | `/etc/vector` | Директория для конфигурации Vector |

## Пример использования

```yaml
- name: Install Vector
  hosts: vector
  roles:
    - vector-role
```

## Лицензия

MIT
