#!/bin/bash
set -e

echo "==> Updating system packages..."
apt update && apt upgrade -y

echo "==> Installing Python, nginx, git..."
apt install -y python3-pip python3-venv nginx git

echo "==> Cloning repo..."
mkdir -p /var/www
cd /var/www
if [ -d "skyler" ]; then
    echo "    Directory exists, pulling latest..."
    cd skyler && git pull
else
    git clone https://github.com/Brenuin/Skyler-Scheduler.git skyler
    cd skyler
fi

echo "==> Setting up Python virtual environment..."
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt

echo ""
echo "======================================================"
echo "  ACTION REQUIRED: Add your API key"
echo "======================================================"
echo "  Run: nano /var/www/skyler/.env"
echo "  Paste: ANTHROPIC_API_KEY=sk-ant-..."
echo "  Save: Ctrl+O, Enter, Ctrl+X"
echo "======================================================"
echo ""
read -p "Press Enter once you've saved the .env file..."

echo "==> Installing systemd service..."
cat > /etc/systemd/system/skyler.service << 'EOF'
[Unit]
Description=Skyler Chat App
After=network.target

[Service]
User=root
WorkingDirectory=/var/www/skyler
ExecStart=/var/www/skyler/venv/bin/uvicorn main:app --host 127.0.0.1 --port 8000
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable skyler
systemctl start skyler

echo "==> Configuring nginx..."
SERVER_IP=$(curl -s ifconfig.me)

cat > /etc/nginx/sites-available/skyler << EOF
server {
    listen 80;
    server_name $SERVER_IP;

    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
    }
}
EOF

ln -sf /etc/nginx/sites-available/skyler /etc/nginx/sites-enabled/skyler
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl restart nginx

echo ""
echo "======================================================"
echo "  Skyler is live at: http://$SERVER_IP"
echo "======================================================"
echo ""
echo "Useful commands:"
echo "  systemctl status skyler     — check if app is running"
echo "  journalctl -u skyler -f     — live logs"
echo "  systemctl restart skyler    — restart after code changes"
