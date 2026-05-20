#!/bin/bash
set -euo pipefail

# --- настройки ---
VERSION="1.11.1"
ARCH="linux-amd64"
URL="https://github.com/prometheus/node_exporter/releases/download/v${VERSION}/node_exporter-${VERSION}.${ARCH}.tar.gz"
FILE_NAME="node_exporter-${VERSION}.${ARCH}.tar.gz"
DIR_NAME="node_exporter-${VERSION}.${ARCH}"
SERVICE_FILE="/etc/systemd/system/node_exporter.service"

# проверка прав
if [[ $EUID -ne 0 ]]; then
    echo "Этот скрипт нужно запускать с правами root (sudo)."
    exit 1
fi

# работаем во временной директории
cd /tmp

echo ">>> Скачиваем node_exporter v${VERSION}..."
wget -q --show-progress "$URL"

echo ">>> Распаковываем..."
tar -xzf "$FILE_NAME"
rm "$FILE_NAME"

cd "$DIR_NAME"

echo ">>> Устанавливаем бинарник..."
install -m 755 node_exporter /usr/bin/node_exporter

# создаём системного пользователя, если его ещё нет
if ! id -u node_exporter &>/dev/null; then
    useradd -r -s /bin/false node_exporter
    echo "Пользователь node_exporter создан."
else
    echo "Пользователь node_exporter уже существует."
fi

# возвращаемся в /tmp и подчищаем
cd /tmp
rm -rf "$DIR_NAME"

echo ">>> Создаём systemd-юнит..."
cat <<EOF > "$SERVICE_FILE"
[Unit]
Description=Prometheus Node Exporter
After=network.target

[Service]
User=node_exporter
Group=node_exporter
Type=simple
Restart=on-failure
ExecStart=/usr/bin/node_exporter

[Install]
WantedBy=multi-user.target
EOF

echo ">>> Активируем сервис..."
systemctl daemon-reload
systemctl enable --now node_exporter

echo ">>> Установка завершена. Статус:"
systemctl status node_exporter --no-pager
