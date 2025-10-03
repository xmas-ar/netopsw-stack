#!/usr/bin/env bash
set -euo pipefail

ANSIBLE_VENV=/opt/ansible-venv
PACK_VENV_BIN=/opt/stackstorm/virtualenvs/ansible/bin

echo "[shim] Ensuring ansible pack venv uses modern Ansible from ${ANSIBLE_VENV}..."

if [ -d "${PACK_VENV_BIN}" ]; then
  ln -sf "${ANSIBLE_VENV}/bin/ansible"          "${PACK_VENV_BIN}/ansible" || true
  ln -sf "${ANSIBLE_VENV}/bin/ansible-playbook" "${PACK_VENV_BIN}/ansible-playbook" || true
  ln -sf "${ANSIBLE_VENV}/bin/ansible-galaxy"   "${PACK_VENV_BIN}/ansible-galaxy" || true
  ln -sf "${ANSIBLE_VENV}/bin/ansible-config"   "${PACK_VENV_BIN}/ansible-config" || true
  ln -sf "${ANSIBLE_VENV}/bin/ansible-doc"      "${PACK_VENV_BIN}/ansible-doc" || true
  echo "[shim] Symlinks created in ${PACK_VENV_BIN}."
else
  echo "[shim] Pack venv ${PACK_VENV_BIN} not found yet (pack not installed?). Continuing..."
fi

exit 0
