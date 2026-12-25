# Ansible Role: lighthouse-role

## Описание

Роль устанавливает Nginx и статику LightHouse (из репозитория `VKCOM/lighthouse`), настраивает конфиг Nginx для открытия LightHouse.

## Требования

- Ansible 2.19+
- Ubuntu/Debian (используется `apt`)
- Доступ к GitHub для скачивания архива LightHouse

## Переменные

| Переменная | Тип | Значение по умолчанию | Описание |
|---|---|---|---|
| `lighthouse_download_url` | string | `https://github.com/VKCOM/lighthouse/archive/refs/heads/master.tar.gz` | URL для скачивания архива LightHouse |
| `lighthouse_dir` | string | `/var/www/lighthouse` | Директория для статики LightHouse |

## Пример использования

```yaml
- name: Install LightHouse
  hosts: lighthouse
  roles:
    - lighthouse-role
```

## Лицензия

MIT
