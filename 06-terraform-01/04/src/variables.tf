variable "cloud_id" {
  type        = string
  description = "Yandex Cloud ID"
}

variable "folder_id" {
  type        = string
  description = "Yandex Cloud Folder ID"
}

variable "default_zone" {
  type        = string
  default     = "ru-central1-a"
  description = "Зона доступности"
}

variable "vms_ssh_root_key" {
  type        = string
  description = "Публичный SSH-ключ для доступа к ВМ"
}

# ===== Задание 4: переменные с валидацией =====

variable "ip_address" {
  type        = string
  description = "ip-адрес"

  default = "192.168.0.1" # для теста ошибки поставить: "1920.1680.0.1"

  validation {
    condition     = can(regex("^(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$", var.ip_address))
    error_message = "Значение переменной ip_address должно быть корректным IPv4-адресом (например, 192.168.0.1)."
  }
}

variable "ip_address_list" {
  type        = list(string)
  description = "список ip-адресов"

  default = ["192.168.0.1", "1.1.1.1", "127.0.0.1"] # для теста ошибки поставить: ["192.168.0.1", "1.1.1.1", "1270.0.0.1"]

  validation {
    condition     = alltrue([for ip in var.ip_address_list : can(regex("^(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$", ip))])
    error_message = "Каждый элемент списка ip_address_list должен быть корректным IPv4-адресом."
  }
}
