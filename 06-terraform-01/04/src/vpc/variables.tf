variable "env_name" {
  type        = string
  description = "Имя сети"
}

variable "subnets" {
  type = list(object({
    zone = string
    cidr = string
  }))
  description = "Список подсетей (зона и CIDR)"
}
