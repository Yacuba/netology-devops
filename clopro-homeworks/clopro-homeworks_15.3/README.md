# Домашнее задание к занятию «Безопасность в облачных провайдерах»

## Задание 1. Yandex Cloud

### Пункт 1. Шифрование бакета через KMS

За основу взята инфраструктура из задания 15.2 (Object Storage, группа из трех ВМ с образом LAMP, NLB и опциональный ALB по флагу `enable_alb`). Добавлено серверное шифрование бакета и загружаемого объекта через симметричный ключ Yandex KMS (`aws:kms`).

#### Структура конфигурации

Манифесты размещены в каталоге [`src/YC/`](./src/YC/):
- [`providers.tf`](./src/YC/providers.tf) - объявление провайдера Yandex Cloud и авторизация через сервисный аккаунт.
- [`variables.tf`](./src/YC/variables.tf) - параметры сети, бакета, группы ВМ, ключа KMS (`kms_key_name`, `kms_key_algorithm`, `kms_rotation_period`) и переключатель `enable_alb`.
- [`iam.tf`](./src/YC/iam.tf) - сервисные аккаунты `storage-sa` и `instance-group-sa`, назначение ролей каталога и статический ключ для Object Storage.
- [`kms.tf`](./src/YC/kms.tf) - симметричный ключ `bucket-kms-key` (`AES_256`, ротация раз в год) и привязка роли `kms.keys.encrypterDecrypter` для `storage-sa` точечно на этот ключ.
- [`network.tf`](./src/YC/network.tf) - сеть VPC и публичная подсеть `public` (`192.168.10.0/24`).
- [`storage.tf`](./src/YC/storage.tf) - бакет Object Storage с включенным блоком `server_side_encryption_configuration` (`aws:kms` с ключом KMS) и публичный объект `catops.png`.
- [`instance_group.tf`](./src/YC/instance_group.tf) - группа ВМ на образе LAMP с проверками состояния и `dynamic`-блоками балансировщиков.
- [`balancer.tf`](./src/YC/balancer.tf) - сетевой балансировщик NLB (активен при `enable_alb = false`).
- [`alb.tf`](./src/YC/alb.tf) - цепочка ресурсов L7 ALB (активна при `enable_alb = true`).
- [`outputs.tf`](./src/YC/outputs.tf) - ID ключа KMS (`kms_key_id`), URL изображения, адреса активного балансировщика и список ВМ.
- [`terraform.tfvars.example`](./src/YC/terraform.tfvars.example) - шаблон файла переменных.

#### Результаты развертывания и проверок

Команда `terraform apply` создала 15 ресурсов. В блоке `Outputs` получены ID созданного ключа KMS `abj7kipbuicf7vc1ik87`, ссылка на картинку, адрес балансировщика `89.169.131.14` и три ВМ в статусе `RUNNING_ACTUAL`:

<img width="633" height="471" alt="task_1_screenshot_1" src="https://github.com/user-attachments/assets/0dfd29c4-60b4-446b-bb7c-c5e35d654cc6" />

Проверка через CLI подтверждает активный статус ключа `bucket-kms-key` (`AES_256`, период ротации `31536000s`), назначение роли `kms.keys.encrypterDecrypter` сервисному аккаунту и привязку `kms_master_key_id: abj7kipbuicf7vc1ik87` со схемой `aws:kms` в настройках бакета:

<img width="715" height="435" alt="task_1_screenshot_2" src="https://github.com/user-attachments/assets/8d82029b-4fd4-4340-b636-773dad4763b0" />

Заголовки ответа на запрос `curl -I` подтверждают, что объект `catops.png` доступен публично (`HTTP/2 200`) и зашифрован ключом KMS: присутствуют `x-amz-server-side-encryption: aws:kms` и `x-amz-server-side-encryption-aws-kms-key-id: abj7kipbuicf7vc1ik87`:

<img width="493" height="214" alt="task_1_screenshot_3" src="https://github.com/user-attachments/assets/b69ea145-7663-4f39-97e3-05f2d1cf37ba" />

В веб-консоли Yandex Cloud в свойствах объекта `catops.png` указаны алгоритм `aws:kms` и идентификатор ключа `abj7kipbuicf7vc1ik87`:

<img width="697" height="422" alt="task_1_screenshot_4" src="https://github.com/user-attachments/assets/d5029a5a-7dcf-491b-a4d0-e6bb35ffd286" />

### Пункт 2*. Статический сайт в Object Storage с HTTPS

Настройка выполнена через веб-консоль и `yc` CLI:
1. На сервисе Dynu создан бесплатный домен `yacuba-lab.ddnsfree.com`. Wildcard-записи `A` и `AAAA` отключены, для поддомена `site` добавлена запись `CNAME` на `site.yacuba-lab.ddnsfree.com.website.yandexcloud.net`.
2. В Yandex Object Storage создан бакет `site.yacuba-lab.ddnsfree.com` с публичным чтением объектов (список объектов и настройки закрыты). В бакет загружены `index.html` и `catops.png` с относительной ссылкой на картинку.
3. В **Certificate Manager** выпущен управляемый сертификат Let's Encrypt `static-site-cert` (`fpqgqpo2ke6ap448ma1s`) для домена `site.yacuba-lab.ddnsfree.com`. Проверка прав пройдена через `CNAME`-запись `_acme-challenge.site.yacuba-lab.ddnsfree.com` -> `fpqgqpo2ke6ap448ma1s.cm.yandexcloud.net`, статус переведен в `ISSUED`.
4. На бакете включен хостинг статического сайта (`index.html`) и привязан сертификат через CLI:

```bash
yc storage bucket update \
  --name site.yacuba-lab.ddnsfree.com \
  --website-settings '{"index":"index.html"}'

yc storage bucket set-https \
  --name site.yacuba-lab.ddnsfree.com \
  --certificate-id fpqgqpo2ke6ap448ma1s
```

Сайт открывается по адресу `https://site.yacuba-lab.ddnsfree.com` с действующим сертификатом `Let's Encrypt` (`CN = YR2`, срок действия с 30 декабря 2026 по 30 марта 2027) и загружает картинку из этого же бакета:

<img width="1232" height="628" alt="task_1_screenshot_5" src="https://github.com/user-attachments/assets/805c63fa-9566-4d6e-a636-689b035800a8" />
