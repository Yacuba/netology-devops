resource "yandex_kms_symmetric_key" "bucket_key" {
  name                = var.kms_key_name
  description         = "Symmetric KMS key for Object Storage bucket encryption"
  default_algorithm   = var.kms_key_algorithm
  rotation_period     = var.kms_rotation_period
  deletion_protection = false
}

resource "yandex_kms_symmetric_key_iam_member" "storage_sa_kms" {
  symmetric_key_id = yandex_kms_symmetric_key.bucket_key.id
  role             = "kms.keys.encrypterDecrypter"
  member           = "serviceAccount:${yandex_iam_service_account.storage_sa.id}"
}