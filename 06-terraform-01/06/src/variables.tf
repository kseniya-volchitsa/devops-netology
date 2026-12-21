variable "cloud_id" {
  type = string
}

variable "folder_id" {
  type = string
}

variable "default_zone" {
  type    = string
  default = "ru-central1-a"
}

variable "vpc_name" {
  type    = string
  default = "final-project"
}

variable "subnet_cidr" {
  type    = string
  default = "10.0.1.0/24"
}

variable "vm_image_family" {
  type    = string
  default = "ubuntu-2204-lts"
}

variable "vm_user" {
  type    = string
  default = "ubuntu"
}

variable "ssh_public_key" {
  type = string
}

variable "mysql_version" {
  type    = string
  default = "8.0"
}

variable "mysql_db_name" {
  type    = string
  default = "appdb"
}

variable "mysql_user" {
  type    = string
  default = "app"
}

variable "mysql_password" {
  type      = string
  sensitive = true
}
