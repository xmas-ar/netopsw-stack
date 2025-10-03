#!/bin/bash
set -e

echo "[INFO] Inicializando virtualenv de Ansible en StackStorm..."

# Crear venv de ansible si no existe
if [ ! -d "/opt/stackstorm/virtualenvs/ansible" ]; then
    python3 -m venv /opt/stackstorm/virtualenvs/ansible
fi

# Instalar dependencias dentro del venv
/opt/stackstorm/virtualenvs/ansible/bin/pip install --no-cache-dir \
    "ansible-core==2.13.13" \
    paramiko \
    junos-eznc \
    jxmlease \
    ansible-pylibssh

# Instalar collections dentro del venv
/opt/stackstorm/virtualenvs/ansible/bin/ansible-galaxy collection install \
    ansible.netcommon \
    junipernetworks.junos

echo "[INFO] Virtualenv ansible listo."

# 👇 Arrancar el proceso real
exec st2actionrunner
