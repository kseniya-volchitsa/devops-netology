# Переменные для ВМ WEB (Задание 2)
variable "vm_web_family" {
  type        = string
  default     = "ubuntu-2004-lts"
  description = "Семейство образов для ВМ"
}

variable "vm_web_name_suffix" {
  type        = string
  default     = "platform-web"
  description = "Суффикс имени для WEB ВМ"
}

variable "vm_web_platform_id" {
  type        = string
  default     = "standard-v3"
  description = "Платформа для ВМ"
}

variable "vm_web_preemptible" {
  type        = bool
  default     = true
  description = "Прерываемая ВМ"
}

# Переменные для ВМ DB (Задание 3)
variable "vm_db_family" {
  type        = string
  default     = "ubuntu-2004-lts"
  description = "Семейство образов для ВМ DB"
}

variable "vm_db_name_suffix" {
  type        = string
  default     = "platform-db"
  description = "Суффикс имени для DB ВМ"
}

variable "vm_db_platform_id" {
  type        = string
  default     = "standard-v3"
  description = "Платформа для ВМ DB"
}

variable "vm_db_preemptible" {
  type        = bool
  default     = true
  description = "Прерываемая ВМ DB"
}

variable "vm_db_zone" {
  type        = string
  default     = "ru-central1-a"
  description = "Зона доступности для ВМ DB"
}

# Map-переменная для ресурсов (Задание 6)
variable "vms_resources" {
  type = map(object({
    cores         = number
    memory        = number
    core_fraction = number
  }))
  default = {
    web = {
      cores         = 2
      memory        = 2
      core_fraction = 20
    }
    db = {
      cores         = 2
      memory        = 2
      core_fraction = 20
    }
  }
  description = "Ресурсы для ВМ"
}

# Map-переменная для metadata (Задание 6)
variable "metadata" {
  type = map(string)
  default = {
    serial-port-enable = "1"
    # ssh-keys подставляется через locals или в main.tf, так как зависит от переменной
  }
  description = "Общие метаданные для ВМ"
}

variable "test" {
  type = list(map(list(string)))
  default = [
    {
      "dev1" = [
        "ssh -o 'StrictHostKeyChecking=no' ubuntu@62.84.124.117",
        "10.0.1.7",
      ]
    },
    {
      "dev2" = [
        "ssh -o 'StrictHostKeyChecking=no' ubuntu@84.252.140.88",
        "10.0.2.29",
      ]
    },
    {
      "prod1" = [
        "ssh -o 'StrictHostKeyChecking=no' ubuntu@51.250.2.101",
        "10.0.1.30",
      ]
    },
  ]
  description = "Тестовая переменная для задания 8*"
}
