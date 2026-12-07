variable "image_name" {
  type    = string
  default = "ghcr.io/ralphdevlab/disney-watchlist"
}

variable "image_tag" {
  type    = string
  default = "eb671346424cd618241b372d7ce7d635a8b404d0"
}

variable "instance_count" {
  type    = number
  default = 2
}

variable "base_port" {
  type    = number
  default = 8090
}

variable "memory_mb" {
  type    = number
  default = 768
}

variable "log_level" {
  type    = string
  default = "INFO"
}

variable "db_name" {
  type    = string
  default = "disney_watchlist"
}

variable "db_user" {
  type    = string
  default = "disney"
}

variable "db_password" {
  type      = string
  default   = "disney"
  sensitive = true
}