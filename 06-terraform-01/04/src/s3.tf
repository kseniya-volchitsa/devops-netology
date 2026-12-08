resource "random_string" "unique_id" {
  length  = 8
  upper   = false
  lower   = true
  numeric = true
  special = false
}

resource "yandex_storage_bucket" "this" {
  bucket = "kseniya-bucket-final-${random_string.unique_id.result}"
}
