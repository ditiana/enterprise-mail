#!/bin/bash

# Let's Encrypt证书获取脚本
# 用于获取免费SSL证书

set -e

DOMAIN="yourdomain.com"
EMAIL="admin@$DOMAIN"

echo "获取Let's Encrypt SSL证书..."
echo "域名: $DOMAIN"
echo "邮箱: $EMAIL"
echo ""

# 检查certbot是否安装
if ! command -v certbot &> /dev/null; then
    echo "安装certbot..."
    if [ -f /etc/redhat-release ]; then
        sudo yum install -y epel-release
        sudo yum install -y certbot
    elif [ -f /etc/debian_version ]; then
        sudo apt-get update
        sudo apt-get install -y certbot
    else
        echo "无法确定系统类型，请手动安装certbot"
        echo "参考: https://certbot.eff.org/"
        exit 1
    fi
fi

# 获取证书
echo "获取证书..."
sudo certbot certonly --standalone \
  -d "mail.$DOMAIN" \
  -d "$DOMAIN" \
  -m "$EMAIL" \
  --agree-tos \
  --non-interactive

# 复制证书到邮件服务目录
echo "复制证书到邮件服务目录..."
sudo cp /etc/letsencrypt/live/mail.$DOMAIN/fullchain.pem /etc/pki/tls/certs/mail.crt
sudo cp /etc/letsencrypt/live/mail.$DOMAIN/privkey.pem /etc/pki/tls/private/mail.key

# 设置权限
sudo chmod 600 /etc/pki/tls/private/mail.key
sudo chmod 644 /etc/pki/tls/certs/mail.crt

# 创建自动续期脚本
echo "创建自动续期脚本..."
sudo cat > /etc/letsencrypt/renewal-hooks/post/mail.sh <<EOF
#!/bin/bash
cp /etc/letsencrypt/live/mail.$DOMAIN/fullchain.pem /etc/pki/tls/certs/mail.crt
cp /etc/letsencrypt/live/mail.$DOMAIN/privkey.pem /etc/pki/tls/private/mail.key
chmod 600 /etc/pki/tls/private/mail.key
chmod 644 /etc/pki/tls/certs/mail.crt
systemctl reload postfix
systemctl reload dovecot
EOF

sudo chmod +x /etc/letsencrypt/renewal-hooks/post/mail.sh

echo ""
echo "证书获取完成！"
echo ""
echo "文件位置："
echo "Let's Encrypt证书: /etc/letsencrypt/live/mail.$DOMAIN/"
echo "邮件服务证书: /etc/pki/tls/certs/mail.crt"
echo "邮件服务私钥: /etc/pki/tls/private/mail.key"
echo ""
echo "证书信息："
sudo openssl x509 -in /etc/pki/tls/certs/mail.crt -noout -text | grep -A1 "Subject:\|Not Before\|Not After"
echo ""
echo "自动续期已配置，证书将在到期前自动续期。"
echo ""
echo "测试续期："
echo "sudo certbot renew --dry-run"
echo ""
echo "手动续期："
echo "sudo certbot renew"
echo ""
echo "注意："
echo "1. 确保80端口在续期时可用"
echo "2. 防火墙需要开放80和443端口"
echo "3. 续期后服务会自动重载"