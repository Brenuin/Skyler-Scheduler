#!/bin/bash
set -e

echo "==> Pulling latest code..."
cd /var/www/skyler
git pull

echo "==> Installing any new dependencies..."
source venv/bin/activate
pip install -r requirements.txt

echo "==> Restarting Skyler..."
systemctl restart skyler
systemctl status skyler --no-pager

echo "==> Done."
