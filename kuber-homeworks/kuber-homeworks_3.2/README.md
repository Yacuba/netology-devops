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

<img width="786" height="365" alt="task_1_screenshot_1" src="https://github.com/user-attachments/assets/9b8fa3ce-f8a5-4796-96d3-49ecc59c7cea" />

6. Для обеспечения сетевой связности подов развернут CNI-плагин Flannel. Сетевой драйвер привязан к адаптеру частной сети с помощью ключа `--iface-can-reach=192.168.56.10`.
7. Рабочие узлы `worker-1`, `worker-2`, `worker-3`, `worker-4` подключены к кластеру командой `kubeadm join`. Для исключения коллизий адресации в параметрах сервиса `kubelet` каждого узла зафиксирован собственный IP-адрес через опцию `--node-ip`.
8. Работоспособность и статус узлов проверены командой `kubectl get nodes`:

```bash
kubectl get nodes -o wide
```

<img width="1030" height="120" alt="task_1_screenshot_2" src="https://github.com/user-attachments/assets/afb0a050-ef18-48c5-bafb-cb46551b7fec" />

9. Состояние системных компонентов, сетевого плагина и пода etcd проверено командой `kubectl get pods`:

```bash
kubectl get pods -A -o wide
```

<img width="1023" height="309" alt="task_1_screenshot_3" src="https://github.com/user-attachments/assets/1dd808e5-e572-47e7-8d3b-9b23730ef32c" />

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

<img width="721" height="153" alt="task_2_screenshot_1" src="https://github.com/user-attachments/assets/7e2fb45d-3857-4f64-988a-c7f07e96ccb7" />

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

<img width="1030" height="119" alt="task_2_screenshot_2" src="https://github.com/user-attachments/assets/5b53aaa5-1539-4a9f-9b85-154cc6e8442e" />

7. Кворум распределенного хранилища состояния проверен на системных подах:

```bash
kubectl get pods -n kube-system -l component=etcd -o wide
```

<img width="797" height="86" alt="task_2_screenshot_3" src="https://github.com/user-attachments/assets/badd6658-5177-44e8-8e1a-98d03ef3fff4" />

Кластер etcd запущен в три реплики, по одной на каждом мастере.

8. Выполнено тестирование отказа ведущей ноды (failover). Служба `keepalived` на `master-1` принудительно остановлена. Виртуальный адрес `192.168.56.100` автоматически переключился на интерфейс `enp0s8` резервного узла `master-2`, и управление кластером продолжило работать штатно:

```bash
sudo systemctl stop keepalived # остановка на master-1
ip -o -4 a show enp0s8 && kubectl get nodes # проверка на master-2
```

<img width="851" height="187" alt="task_2_screenshot_4" src="https://github.com/user-attachments/assets/a5335912-4080-4d7c-ab7a-f79a5ee25ec6" />
