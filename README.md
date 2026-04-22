# 企业邮箱系统 - 宝塔面板部署方案

## 项目概述

这是一个完整的企业邮箱系统，包含Postfix（SMTP）、Dovecot（IMAP/POP3）、Roundcube（Webmail）和MySQL数据库。系统设计用于在宝塔面板上部署，支持多域名、多用户、邮件过滤、SSL加密等功能。

## 系统架构

```
用户客户端 (Outlook/Thunderbird/手机)
        ↓
    Roundcube Webmail (HTTPS)
        ↓
    Dovecot (IMAP/POP3) + Postfix (SMTP)
        ↓
      MySQL数据库
        ↓
    邮件存储 (Maildir)
```

## 功能特性

- ✅ 完整的SMTP/IMAP/POP3邮件服务
- ✅ 现代化的Webmail界面（Roundcube）
- ✅ 多域名支持
- ✅ 用户配额管理
- ✅ SSL/TLS加密
- ✅ 垃圾邮件过滤（可扩展）
- ✅ 病毒扫描（可扩展）
- ✅ 邮件转发和别名
- ✅ 自动回复（假期回复）
- ✅ 联系人管理
- ✅ 日历功能（可扩展）
- ✅ 移动设备支持

## 系统要求

- 服务器：1核CPU，2GB内存，20GB硬盘（最低）
- 操作系统：CentOS 7+/Ubuntu 18.04+
- 宝塔面板：7.0+
- 软件：Nginx 1.20+, MySQL 5.7+, PHP 7.4+
- 端口开放：25, 110, 143, 465, 587, 993, 995, 80, 443

## 快速部署

### 第一步：准备工作

1. 安装宝塔面板
2. 解析域名到服务器IP
3. 准备SSL证书（可使用宝塔免费证书）

### 第二步：一键部署

```bash
# 上传项目文件到服务器
cd /root
git clone <项目地址> enterprise-mail
cd enterprise-mail

# 运行部署脚本
chmod +x scripts/btpanel_deploy.sh
./scripts/btpanel_deploy.sh
```

### 第三步：分步部署

#### 1. 安装系统依赖

```bash
# CentOS/RHEL
sudo yum install -y postfix postfix-mysql dovecot dovecot-mysql mysql

# Ubuntu/Debian
sudo apt-get install -y postfix postfix-mysql dovecot-core dovecot-imapd dovecot-pop3d dovecot-mysql mysql-server
```

#### 2. 初始化数据库

```bash
# 运行数据库初始化脚本
sudo bash scripts/init_database.sh
```

#### 3. 配置邮件服务

```bash
# 复制配置文件
sudo cp -r postfix/* /etc/postfix/
sudo cp -r dovecot/* /etc/dovecot/

# 创建系统用户
sudo groupadd -g 5000 vmail
sudo useradd -g vmail -u 5000 vmail -d /var/vmail -m
sudo mkdir -p /var/vmail
sudo chown -R vmail:vmail /var/vmail
```

#### 4. 配置SSL证书

```bash
# 使用自签名证书（测试）
sudo bash ssl/generate_ssl.sh

# 或使用Let's Encrypt（生产）
sudo bash ssl/get_letsencrypt.sh
```

#### 5. 部署Roundcube

```bash
# 下载Roundcube
cd /var/www
wget https://github.com/roundcube/roundcubemail/releases/download/1.6.0/roundcubemail-1.6.0-complete.tar.gz
tar -xzf roundcubemail-1.6.0-complete.tar.gz
mv roundcubemail-1.6.0 roundcubemail

# 复制配置文件
cp roundcube/config/config.inc.php /var/www/roundcubemail/config/
```

#### 6. 配置宝塔网站

1. 登录宝塔面板
2. 添加网站：mail.yourdomain.com
3. 根目录：/var/www/roundcubemail
4. PHP版本：7.4+
5. 配置SSL证书

#### 7. 启动服务

```bash
sudo systemctl restart postfix dovecot nginx mysql
sudo systemctl enable postfix dovecot nginx mysql
```

## 配置文件说明

### Postfix 配置

- `postfix/main.cf` - 主配置文件
- `postfix/master.cf` - 服务进程配置
- `postfix/mysql_*.cf` - MySQL查询配置
- `postfix/sasl/smtpd.conf` - SASL认证配置

### Dovecot 配置

- `dovecot/dovecot.conf` - 主配置文件
- `dovecot/dovecot-sql.conf.ext` - SQL认证配置
- `dovecot/dovecot-dict-sql.conf.ext` - 字典配置

### Roundcube 配置

- `roundcube/config/config.inc.php` - Webmail配置

### 数据库结构

- `domain` - 域名表
- `mailbox` - 邮箱账户表
- `alias` - 邮件别名表
- `relay_domain` - 转发域名表

## 域名解析配置

### A 记录
```
mail.yourdomain.com → 服务器IP
```

### MX 记录
```
yourdomain.com → mail.yourdomain.com (优先级10)
```

### TXT 记录（SPF）
```
yourdomain.com → "v=spf1 mx ~all"
```

### TXT 记录（DKIM）
```
mail._domainkey.yourdomain.com → "k=rsa; p=DKIM公钥"
```

### TXT 记录（DMARC）
```
_dmarc.yourdomain.com → "v=DMARC1; p=none; rua=mailto:admin@yourdomain.com"
```

## 管理操作

### 添加新用户

```sql
INSERT INTO mailbox (username, password, name, maildir, quota, local_part, domain)
VALUES ('newuser@yourdomain.com', '{SHA512-CRYPT}$6$...', '新用户', 'yourdomain.com/newuser/', 1073741824, 'newuser', 'yourdomain.com');
```

### 添加邮件别名

```sql
INSERT INTO alias (address, goto, domain)
VALUES ('sales@yourdomain.com', 'user1@yourdomain.com,user2@yourdomain.com', 'yourdomain.com');
```

### 修改用户密码

```bash
# 使用doveadm生成密码
sudo doveadm pw -s SHA512-CRYPT
# 输入密码，复制输出结果

# 更新数据库
UPDATE mailbox SET password = '{SHA512-CRYPT}$6$...' WHERE username = 'user@yourdomain.com';
```

### 查看邮件队列

```bash
sudo postqueue -p
```

### 清空邮件队列

```bash
sudo postsuper -d ALL
```

## 故障排除

### 检查服务状态

```bash
sudo systemctl status postfix dovecot nginx mysql
```

### 查看日志

```bash
# Postfix日志
sudo tail -f /var/log/mail.log

# Dovecot日志
sudo tail -f /var/log/dovecot.log

# Roundcube日志
sudo tail -f /var/log/roundcubemail/errors
```

### 测试邮件发送

```bash
# 使用mail命令测试
echo "测试邮件内容" | mail -s "测试主题" test@yourdomain.com

# 使用telnet测试SMTP
telnet localhost 25
```

### 测试邮件接收

```bash
# 使用telnet测试IMAP
telnet localhost 143
```

## 安全建议

1. **修改默认密码**
   - 数据库密码（mailuser）
   - 管理员账户密码（admin@yourdomain.com）
   - 测试账户密码（test@yourdomain.com）

2. **配置防火墙**
   ```bash
   # 只开放必要端口
   sudo firewall-cmd --permanent --add-service={smtp,smtps,imap,imaps,pop3,pop3s,http,https}
   sudo firewall-cmd --reload
   ```

3. **启用Fail2ban**
   ```bash
   sudo apt-get install fail2ban
   sudo cp /etc/fail2ban/jail.conf /etc/fail2ban/jail.local
   sudo systemctl restart fail2ban
   ```

4. **定期备份**
   ```bash
   # 备份数据库
   mysqldump -u mailuser -p mailserver > backup_$(date +%Y%m%d).sql

   # 备份邮件数据
   tar -czf maildata_$(date +%Y%m%d).tar.gz /var/vmail
   ```

5. **监控系统**
   - 监控磁盘空间
   - 监控邮件队列
   - 监控系统日志

## 性能优化

### 数据库优化

```sql
-- 添加索引
ALTER TABLE mailbox ADD INDEX idx_domain_active (domain, active);
ALTER TABLE alias ADD INDEX idx_domain_active (domain, active);
```

### Postfix优化

```bash
# 调整main.cf中的参数
default_process_limit = 100
default_destination_concurrency_limit = 20
smtpd_client_connection_count_limit = 10
smtpd_client_connection_rate_limit = 30
```

### Dovecot优化

```bash
# 调整dovecot.conf中的参数
mail_max_userip_connections = 50
mail_process_size = 256M
```

## 扩展功能

### 垃圾邮件过滤（SpamAssassin）

```bash
sudo apt-get install spamassassin spamc
sudo systemctl start spamassassin
sudo systemctl enable spamassassin
```

### 病毒扫描（ClamAV）

```bash
sudo apt-get install clamav clamav-daemon
sudo freshclam  # 更新病毒库
sudo systemctl start clamav-daemon
sudo systemctl enable clamav-daemon
```

### Web管理界面（可选）

考虑集成以下管理界面：
- PostfixAdmin
- iRedMail
- Mailu

## 技术支持

### 常见问题

1. **邮件发送失败**
   - 检查25端口是否开放
   - 检查DNS解析
   - 检查SPF/DKIM配置

2. **无法接收邮件**
   - 检查MX记录
   - 检查防火墙设置
   - 检查磁盘空间

3. **Webmail无法登录**
   - 检查数据库连接
   - 检查PHP配置
   - 检查SSL证书

### 获取帮助

- 查看系统日志：`/var/log/mail.log`
- 测试配置：`sudo postfix check`
- 在线文档：参考官方文档

## 更新日志

### v1.0.0 (2026-04-22)
- 初始版本发布
- 完整的企业邮箱系统
- 宝塔面板部署支持
- 包含所有必要配置文件
- 详细的部署文档

## 许可证

本项目采用MIT许可证。详见LICENSE文件。

## 免责声明

本系统为开源项目，作者不对使用本系统造成的任何损失负责。生产环境部署前请充分测试。

---

**祝您部署顺利！如有问题，请参考文档或联系技术支持。**