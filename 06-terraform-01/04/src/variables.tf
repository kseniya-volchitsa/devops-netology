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
