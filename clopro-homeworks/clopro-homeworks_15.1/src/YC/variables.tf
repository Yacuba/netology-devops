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
  description = "Public CIDR block"
}

variable "private_subnet_name" {
  type        = string
  default     = "private"
  description = "Private subnet name"
}

variable "private_cidr" {
  type        = list(string)
  default     = ["192.168.20.0/24"]
  description = "Private CIDR block"
}

variable "nat_instance_ip" {
  type        = string
  default     = "192.168.10.254"
  description = "Static internal IP for NAT instance"
}

variable "nat_instance_image_id" {
  type        = string
  default     = "fd80mrhj8fl2oe87o4e1"
  description = "Image ID for NAT instance (NAT-instance from YC Marketplace)"
}

variable "vm_image_family" {
  type        = string
  default     = "ubuntu-2204-lts"
  description = "OS family for test instances"
}

variable "vms_resources" {
  type = map(object({
    cores         = number
    memory        = number
    core_fraction = number
    hdd_size      = number
    hdd_type      = string
  }))
  default = {
    nat = {
      cores         = 2
      memory        = 2
      core_fraction = 20
      hdd_size      = 10
      hdd_type      = "network-hdd"
    }
    public_vm = {
      cores         = 2
      memory        = 2
      core_fraction = 20
      hdd_size      = 10
      hdd_type      = "network-hdd"
    }
    private_vm = {
      cores         = 2
      memory        = 2
      core_fraction = 20
      hdd_size      = 10
      hdd_type      = "network-hdd"
    }
  }
}

variable "ssh_public_key_path" {
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
  description = "Path to SSH public key"
}

variable "service_account_key_file" {
  type        = string
  description = "Path to service account key file"
}