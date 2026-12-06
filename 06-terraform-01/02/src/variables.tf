###cloud vars

variable "cloud_id" {
  type        = string
  description = "https://cloud.yandex.ru/docs/resource-manager/operations/cloud/get-id"
}

variable "folder_id" {
  type        = string
  description = "https://cloud.yandex.ru/docs/resource-manager/operations/folder/get-id"
}

variable "default_zone" {
  type        = string
  default     = "ru-central1-a"
  description = "https://cloud.yandex.ru/docs/overview/concepts/geo-scope"
}

variable "default_cidr" {
  type        = list(string)
  default     = ["10.0.1.0/24"]
  description = "https://cloud.yandex.ru/docs/vpc/operations/subnet-create"
}

variable "vpc_name" {
  type        = string
  default     = "develop"
  description = "VPC network & subnet name"
}

###ssh vars

variable "vms_ssh_root_key" {
  type        = string
  default     = "<your_ssh_ed25519_key>"
  description = "ssh-keygen -t ed25519"
}

variable "service_account_key_file" {
  type        = string
  description = "Path to service account key file"
}

# ---------------------------------------------------------
# ЗАКОММЕНТИРОВАННЫЕ ПЕРЕМЕННЫЕ (Задание 6)
# Эти переменные больше не используются, так как их значения
# перенесены в map-переменные vms_resources и metadata в vms_platform.tf
# ---------------------------------------------------------

# variable "vm_web_cores" {
#   type        = number
#   default     = 2
#   description = "Количество ядер"
# }

# variable "vm_web_memory" {
#   type        = number
#   default     = 2
#   description = "Объем памяти (ГБ)"
# }

# variable "vm_web_core_fraction" {
#   type        = number
#   default     = 20
#   description = "Гарантированная доля vCPU (%)"
# }

# variable "vm_db_cores" {
#   type        = number
#   default     = 2
#   description = "Количество ядер DB"
# }

# variable "vm_db_memory" {
#   type        = number
#   default     = 2
#   description = "Объем памяти (ГБ) DB"
# }

# variable "vm_db_core_fraction" {
#   type        = number
#   default     = 20
#   description = "Гарантированная доля vCPU (%) DB"
# }
