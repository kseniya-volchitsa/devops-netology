variable "cluster_name" {
  type        = string
  description = "Имя кластера MySQL"
}

variable "network_id" {
  type        = string
  description = "ID сети"
}

variable "subnet_id" {
  type        = string
  description = "ID подсети"
}

variable "ha" {
  type        = bool
  default     = false
  description = "Флаг высокой доступности (2 хоста, если true)"
}
