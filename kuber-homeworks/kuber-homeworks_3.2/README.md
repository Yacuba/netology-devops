# Домашнее задание к занятию «Установка Kubernetes»

### Задание 1. Установить кластер k8s с 1 master node

1. Для развертывания стенда подготовлены 5 виртуальных машин под управлением Ubuntu 22.04 LTS: 1 мастер-нода и 4 рабочие ноды. Развертывание локальной инфраструктуры автоматизировано. Описание конфигурации хостов находится в файле [task_1/vagrant/Vagrantfile](task_1/vagrant/Vagrantfile).
2. На всех нодах выполнена базовая подготовка операционной системы:
   - Отключен раздел подкачки (swap).
   - Загружены системные модули ядра `overlay` и `br_netfilter`.
   - Настроены параметры `sysctl` для пересылки пакетов и работы мостов iptables (`net.bridge.bridge-nf-call-iptables = 1`, `net.ipv4.ip_forward = 1`).
3. В качестве среды выполнения контейнеров (CRI) на всех узлах настроен `containerd`. Для интеграции с systemd активирован параметр `SystemdCgroup = true`.
4. Установлены компоненты Kubernetes версии `v1.30.14` (`kubelet`, `kubeadm`, `kubectl`). Версии пакетов зафиксированы через `apt-mark hold`.
5. Инициализация управляющего узла (control-plane) выполнена с помощью `kubeadm init`:

```bash
sudo kubeadm init \
  --apiserver-advertise-address=192.168.56.10 \
  --pod-network-cidr=10.244.0.0/16
```

![Инициализация control-plane через kubeadm init](task_1_screenshot_1)

6. Для обеспечения сетевой связности подов развернут CNI-плагин Flannel. Сетевой драйвер привязан к адаптеру частной сети с помощью ключа `--iface-can-reach=192.168.56.10`.
7. Рабочие узлы `worker-1`, `worker-2`, `worker-3`, `worker-4` подключены к кластеру командой `kubeadm join`. Для исключения коллизий адресации в параметрах сервиса `kubelet` каждого узла зафиксирован собственный IP-адрес через опцию `--node-ip`.
8. Работоспособность и статус узлов проверены командой `kubectl get nodes`:

```bash
kubectl get nodes -o wide
```

![Список узлов кластера в статусе Ready с containerd runtime](task_1_screenshot_2)

9. Состояние системных компонентов, сетевого плагина и пода etcd проверено командой `kubectl get pods`:

```bash
kubectl get pods -A -o wide
```

![Системные компоненты кластера и статический под etcd на мастере](task_1_screenshot_3)

Хранилище `etcd-master` запущено непосредственно на мастер-ноде в виде статического пода с IP-адресом `192.168.56.10`. Все ноды находятся в состоянии `Ready`.

### Задание 2*. Установить HA кластер

1. Для организации отказоустойчивого кластера развернуты 5 виртуальных машин на базе Ubuntu 22.04 LTS. Выбрана нечетная топология из 3 управляющих нод (`master-1`, `master-2`, `master-3`) и 2 рабочих узлов (`worker-1`, `worker-2`). Инфраструктура стенда описана в файле [task_2/vagrant/Vagrantfile](task_2/vagrant/Vagrantfile).
2. Плавающий адрес кластера (VIP) `192.168.56.100` реализован через службу `keepalived`. Для защиты от конфликтов маршрутизации в виртуальной сети настроена работа VRRP в режиме `unicast_peer`. Мастеры распределены по приоритетам 103, 102 и 101. Файлы конфигурации вынесены в каталог репозитория:
   - [keepalived-master-1.conf](task_2/configs/keepalived-master-1.conf)
   - [keepalived-master-2.conf](task_2/configs/keepalived-master-2.conf)
   - [keepalived-master-3.conf](task_2/configs/keepalived-master-3.conf)
3. На первом мастере проверена привязка виртуального IP к сетевому интерфейсу частной сети:

```bash
ip a show enp0s8
```

![Виртуальный IP 192.168.56.100 на интерфейсе enp0s8 ноды master-1](task_2_screenshot_1)

4. Первый управляющий узел `master-1` инициализирован через `kubeadm init` с указанием балансируемого эндпоинта `--control-plane-endpoint` и загрузкой общих сертификатов:

```bash
sudo kubeadm init \
  --control-plane-endpoint "192.168.56.100:6443" \
  --upload-certs \
  --apiserver-advertise-address=192.168.56.21 \
  --pod-network-cidr=10.244.0.0/16
```

5. Развернут сетевой плагин Flannel (CNI). Затем к управляющему сегменту подключены `master-2` и `master-3`, а рабочие узлы `worker-1` и `worker-2` присоединены к кластеру через общий VIP `192.168.56.100:6443`.
6. Состав кластера и статусы всех нод проверены командой `kubectl get nodes`:

```bash
kubectl get nodes -o wide
```

![Все узлы HA-кластера в статусе Ready с 3 нодами control-plane](task_2_screenshot_2)

7. Кворум распределенного хранилища состояния проверен на системных подах:

```bash
kubectl get pods -n kube-system -l component=etcd -o wide
```

![Три экземпляра etcd на мастер-нодах кластера](task_2_screenshot_3)

Кластер etcd запущен в три реплики, по одной на каждом мастере.

8. Выполнено тестирование отказа ведущей ноды (failover). Служба `keepalived` на `master-1` принудительно остановлена. Виртуальный адрес `192.168.56.100` автоматически переключился на интерфейс `enp0s8` резервного узла `master-2`, и управление кластером продолжило работать штатно:

```bash
sudo systemctl stop keepalived # остановка на master-1
ip -o -4 a show enp0s8 && kubectl get nodes # проверка на master-2
```

![Переключение VIP 192.168.56.100 на master-2 и успешный ответ кластера](task_2_screenshot_4)