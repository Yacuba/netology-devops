resource "yandex_kms_symmetric_key" "k8s_key" {
  name                = var.kms_key_name
  description         = "Symmetric KMS key for Kubernetes secrets encryption"
  default_algorithm   = var.kms_key_algorithm
  rotation_period     = var.kms_rotation_period
  deletion_protection = false
}

resource "yandex_kms_symmetric_key_iam_member" "k8s_sa_kms" {
  symmetric_key_id = yandex_kms_symmetric_key.k8s_key.id
  role             = "kms.keys.encrypterDecrypter"
  member           = "serviceAccount:${yandex_iam_service_account.k8s_sa.id}"
}