#!/bin/bash
set -e
if [ -d /opt/stackstorm/virtualenvs/ansible ]; then
  . /opt/stackstorm/virtualenvs/ansible/bin/activate
  ansible-galaxy collection install -r /opt/stackstorm/requirements.yml
  deactivate
fi

# Continuar con el entrypoint original del container
exec /entrypoint.sh "$@"