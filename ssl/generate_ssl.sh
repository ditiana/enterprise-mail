#!/bin/bash

# SSL证书生成脚本
# 用于生成自签名证书或CSR

set -e

DOMAIN="yourdomain.com"
ALT_DOMAINS="mail.$DOMAIN"

echo "生成SSL证书..."
echo "域名: $DOMAIN"
echo "备用域名: $ALT_DOMAINS"
echo ""

# 创建证书目录
mkdir -p /etc/pki/tls/certs
mkdir -p /etc/pki/tls/private

# 生成私钥
echo "1. 生成私钥..."
openssl genrsa -out /etc/pki/tls/private/mail.key 2048
chmod 600 /etc/pki/tls/private/mail.key

# 生成CSR
echo "2. 生成证书签名请求(CSR)..."
cat > /tmp/mail.cnf <<EOF
[req]
default_bits = 2048
prompt = no
default_md = sha256
req_extensions = req_ext
distinguished_name = dn

[dn]
C = CN
ST = Beijing
L = Beijing
O = Your Company
OU = IT Department
CN = mail.$DOMAIN
emailAddress = admin@$DOMAIN

[req_ext]
subjectAltName = @alt_names

[alt_names]
DNS.1 = mail.$DOMAIN
DNS.2 = $DOMAIN
DNS.3 = www.$DOMAIN
EOF

openssl req -new -key /etc/pki/tls/private/mail.key \
  -out /etc/pki/tls/certs/mail.csr \
  -config /tmp/mail.cnf

# 生成自签名证书（用于测试）
echo "3. 生成自签名证书（测试用）..."
cat > /tmp/mail_cert.cnf <<EOF
authorityKeyIdentifier=keyid,issuer
basicConstraints=CA:FALSE
keyUsage = digitalSignature, nonRepudiation, keyEncipherment, dataEncipherment
subjectAltName = @alt_names

[alt_names]
DNS.1 = mail.$DOMAIN
DNS.2 = $DOMAIN
EOF

openssl x509 -req -in /etc/pki/tls/certs/mail.csr \
  -signkey /etc/pki/tls/private/mail.key \
  -out /etc/pki/tls/certs/mail.crt \
  -days 3650 \
  -sha256 \
  -extfile /tmp/mail_cert.cnf

# 设置权限
chmod 644 /etc/pki/tls/certs/mail.crt
chmod 644 /etc/pki/tls/certs/mail.csr

echo ""
echo "证书生成完成！"
echo ""
echo "文件位置："
echo "私钥: /etc/pki/tls/private/mail.key"
echo "证书: /etc/pki/tls/certs/mail.crt"
echo "CSR:   /etc/pki/tls/certs/mail.csr"
echo ""
echo "证书信息："
openssl x509 -in /etc/pki/tls/certs/mail.crt -noout -text | grep -A1 "Subject:\|Not Before\|Not After"
echo ""
echo "注意："
echo "1. 自签名证书仅用于测试环境"
echo "2. 生产环境请使用可信CA颁发的证书（如Let's Encrypt）"
echo "3. 将证书路径配置到Postfix和Dovecot中"
echo ""
echo "配置示例："
echo "Postfix:"
echo "  smtpd_tls_cert_file = /etc/pki/tls/certs/mail.crt"
echo "  smtpd_tls_key_file = /etc/pki/tls/private/mail.key"
echo ""
echo "Dovecot:"
echo "  ssl_cert = </etc/pki/tls/certs/mail.crt>"
echo "  ssl_key = </etc/pki/tls/private/mail.key>"