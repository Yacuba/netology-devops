resource "yandex_storage_bucket" "images" {
  access_key    = yandex_iam_service_account_static_access_key.storage_sa_key.access_key
  secret_key    = yandex_iam_service_account_static_access_key.storage_sa_key.secret_key
  bucket        = var.bucket_name
  force_destroy = true

  anonymous_access_flags {
    read        = true
    list        = false
    config_read = false
  }

  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        kms_master_key_id = yandex_kms_symmetric_key.bucket_key.id
        sse_algorithm     = "aws:kms"
      }
    }
  }

  depends_on = [
    yandex_resourcemanager_folder_iam_member.storage_admin,
    yandex_kms_symmetric_key_iam_member.storage_sa_kms
  ]
}

resource "yandex_storage_object" "picture" {
  access_key   = yandex_iam_service_account_static_access_key.storage_sa_key.access_key
  secret_key   = yandex_iam_service_account_static_access_key.storage_sa_key.secret_key
  bucket       = yandex_storage_bucket.images.bucket
  key          = var.image_file_name
  source       = var.image_file_path
  content_type = var.image_content_type
  acl          = "public-read"

  depends_on = [yandex_storage_bucket.images]
}