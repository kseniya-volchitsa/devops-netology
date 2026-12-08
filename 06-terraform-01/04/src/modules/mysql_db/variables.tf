variable "cluster_id" {
  type        = string
  description = "ID кластера MySQL"
}

variable "db_name" {
  type        = string
  description = "Имя базы данных"
}

variable "user_name" {
  type        = string
  description = "Имя пользователя"
}

variable "user_password" {
  type        = string
  description = "Пароль пользователя"
  sensitive   = true
}
