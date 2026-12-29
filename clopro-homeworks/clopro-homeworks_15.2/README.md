# Домашнее задание к занятию «Вычислительные мощности. Балансировщики нагрузки»

## Задание 1. Yandex Cloud

С помощью Terraform в Yandex Cloud развернуты публичный бакет Object Storage с картинкой, группа ВМ фиксированного размера на базе образа LAMP и балансировщики нагрузки (NLB и L7 ALB).

API Yandex Cloud не позволяет одновременно объявить блоки `load_balancer` и `application_load_balancer` в одной группе ВМ. Чтобы избежать дублирования кода и сохранить нативную интеграцию с автовосстановлением для обоих типов балансировщиков, добавлен флаг `enable_alb` (`bool`, по умолчанию `false`):

```bash
# Instance Group + NLB
terraform apply

# Переключение на Instance Group + ALB
terraform apply -var="enable_alb=true"
```

### Структура конфигурации

Манифесты размещены в каталоге [`src/YC/`](./src/YC/):
- [`providers.tf`](./src/YC/providers.tf) - объявление провайдера Yandex Cloud и авторизация через сервисный аккаунт.
- [`variables.tf`](./src/YC/variables.tf) - входные переменные сети, бакета, файла изображения, параметров группы ВМ, путей к ключам и переключатель `enable_alb`.
- [`iam.tf`](./src/YC/iam.tf) - сервисные аккаунты `storage-sa` и `instance-group-sa`, назначение ролей через `yandex_resourcemanager_folder_iam_member` (условные роли `load-balancer.editor` и `alb.editor` по флагу `enable_alb`) и статический ключ для Object Storage.
- [`network.tf`](./src/YC/network.tf) - сеть VPC и публичная подсеть `public` (`192.168.10.0/24`).
- [`storage.tf`](./src/YC/storage.tf) - бакет Object Storage с публичным чтением и объект `catops.png` с ACL `public-read`.
- [`instance_group.tf`](./src/YC/instance_group.tf) - группа из трех ВМ с образом LAMP (`fd827b91d99psvq5fjit`), скриптом `user_data` для генерации `index.html`, проверками состояния и `dynamic`-блоками `load_balancer` / `application_load_balancer`.
- [`balancer.tf`](./src/YC/balancer.tf) - сетевой балансировщик NLB (порт `80`, HTTP healthcheck), активен при `enable_alb = false`.
- [`alb.tf`](./src/YC/alb.tf) - цепочка L7 ALB (backend group с HTTP healthcheck, HTTP-роутер, виртуальный хост и балансировщик), активна при `enable_alb = true`.
- [`outputs.tf`](./src/YC/outputs.tf) - публичный URL картинки, внешние адреса активного балансировщика и список ВМ группы.
- [`terraform.tfvars.example`](./src/YC/terraform.tfvars.example) - шаблон файла переменных.

### Пункты 1-3. Object Storage, Instance Group и Network Load Balancer

Применение базовой конфигурации (`enable_alb = false`) завершилось созданием 13 ресурсов. В `Outputs` получены ссылка на объект в бакете, внешний адрес NLB `51.250.4.7` и три ВМ в статусе `RUNNING_ACTUAL`:

![Вывод команды terraform apply с блоком Outputs](task_1_screenshot_1)

Прямая доступность файла `catops.png` из интернета проверена запросом `curl -I`. Object Storage возвращает статус `HTTP/2 200` и заголовок `content-type: image/png`:

![Проверка доступности файла в Object Storage через curl](task_1_screenshot_2)

Серия из шести запросов к внешнему адресу `51.250.4.7` подтверждает распределение трафика между всеми тремя узлами группы (`ydur`, `ovan`, `icot`). Каждая страница содержит ссылку на картинку из бакета:

![Проверка балансировки запросов между тремя ВМ через curl](task_1_screenshot_3)

Страница, открытая в браузере по адресу `http://51.250.4.7`, отображает имя обслуживающей ВМ и загружает изображение из Object Storage:

![Стартовая страница LAMP с картинкой из бакета, открытая через NLB](task_1_screenshot_4)

Для проверки отказоустойчивости удалена ВМ `cl1j0o4kmsgu37gtb4os-ovan`. Сразу после удаления балансировщик продолжил отдавать страницу с оставшегося узла `cl1j0o4kmsgu37gtb4os-ydur`. В логах Instance Group зафиксировано срабатывание проверки (`not found`), переход размера `2 -> 3` и автоматический запуск замены (`DELETED -> CREATING_INSTANCE`):

![Удаление одной ВМ, доступность сайта через NLB и автовосстановление в логах Instance Group](task_1_screenshot_5)

### Пункт 4*. Application Load Balancer

Команда `terraform apply -var="enable_alb=true"` переключила группу ВМ на целевую группу L7-балансировщика и развернула цепочку ресурсов ALB. Внешний адрес балансировщика - `93.77.180.71`, все три машины в статусе `RUNNING_ACTUAL`:

![Вывод terraform apply в режиме enable_alb=true с адресом ALB](task_1_screenshot_6)

Шесть последовательных запросов к `93.77.180.71` распределились между всеми тремя узлами (`ijyw`, `izit`, `izym`). Заголовок ответа `server: ycalb` подтверждает терминацию HTTP-соединения на L7-балансировщике. В выводе CLI видны активный балансировщик `lamp-application-lb` и целевая группа `lamp-alb-target-group` с тремя целями:

![Проверка L7-балансировки, заголовков ответа и статуса ALB](task_1_screenshot_7)