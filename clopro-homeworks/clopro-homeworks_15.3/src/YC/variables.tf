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
  description = "Default availability zone"
}

variable "service_account_key_file" {
  type        = string
  description = "Path to service account key file"
}

variable "ssh_public_key_path" {
  type        = string
  description = "Path to SSH public key"
}

variable "vpc_name" {
  type        = string
  default     = "netology-vpc"
  description = "VPC network name"
}

variable "public_subnet_name" {
  type        = string
  default     = "public"
  description = "Public subnet name"
}

variable "public_cidr" {
  type        = list(string)
  default     = ["192.168.10.0/24"]
  description = "Public subnet CIDR block"
}

variable "bucket_name" {
  type        = string
  description = "Globally unique Object Storage bucket name"
}

variable "image_file_path" {
  type        = string
  description = "Local path to image file"
}

variable "image_file_name" {
  type        = string
  description = "Object key name in bucket"
}

variable "image_content_type" {
  type        = string
  default     = "image/png"
  description = "MIME type for uploaded image"
}

variable "lamp_image_id" {
  type        = string
  default     = "fd827b91d99psvq5fjit"
  description = "LAMP image ID in Yandex Cloud"
}

variable "ig_size" {
  type        = number
  default     = 3
  description = "Fixed number of VMs in Instance Group"
}

variable "ig_vm_resources" {
  type = object({
    platform_id   = string
    cores         = number
    memory        = number
    core_fraction = number
    hdd_size      = number
    hdd_type      = string
  })
  default = {
    platform_id   = "standard-v3"
    cores         = 2
    memory        = 1
    core_fraction = 20
    hdd_size      = 10
    hdd_type      = "network-hdd"
  }
}

variable "enable_alb" {
  type        = bool
  default     = false
  description = "Balancer mode for Instance Group: false = NLB, true = ALB"
}

variable "kms_key_name" {
  type        = string
  default     = "bucket-kms-key"
  description = "Name of KMS symmetric key for bucket encryption"
}

variable "kms_key_algorithm" {
  type        = string
  default     = "AES_256"
  description = "Encryption algorithm for KMS key (AES_128, AES_192, AES_256)"
}

variable "kms_rotation_period" {
  type        = string
  default     = "8760h"
  description = "KMS key rotation period (default: 1 year)"
}