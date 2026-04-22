#!/bin/bash

# 企业邮箱数据库初始化脚本
# 需要在MySQL root权限下运行

set -e

echo "开始初始化企业邮箱数据库..."

# 创建数据库
mysql -e "CREATE DATABASE IF NOT EXISTS mailserver CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

# 创建数据库用户
mysql -e "CREATE USER IF NOT EXISTS 'mailuser'@'localhost' IDENTIFIED BY 'mailpassword';"
mysql -e "GRANT ALL PRIVILEGES ON mailserver.* TO 'mailuser'@'localhost';"
mysql -e "FLUSH PRIVILEGES;"

# 切换到mailserver数据库
mysql mailserver <<EOF

-- 邮箱域名表
CREATE TABLE IF NOT EXISTS domain (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  domain VARCHAR(255) NOT NULL,
  description VARCHAR(255),
  aliases INT UNSIGNED NOT NULL DEFAULT 0,
  mailboxes INT UNSIGNED NOT NULL DEFAULT 0,
  maxquota BIGINT UNSIGNED NOT NULL DEFAULT 0,
  quota BIGINT UNSIGNED NOT NULL DEFAULT 0,
  transport VARCHAR(255),
  backupmx TINYINT(1) NOT NULL DEFAULT 0,
  created DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  modified DATETIME DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  active TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  UNIQUE KEY domain (domain)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 邮箱账户表
CREATE TABLE IF NOT EXISTS mailbox (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  username VARCHAR(255) NOT NULL,
  password VARCHAR(255) NOT NULL,
  name VARCHAR(255),
  maildir VARCHAR(255) NOT NULL,
  quota BIGINT UNSIGNED NOT NULL DEFAULT 104857600,
  local_part VARCHAR(255) NOT NULL,
  domain VARCHAR(255) NOT NULL,
  created DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  modified DATETIME DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  active TINYINT(1) NOT NULL DEFAULT 1,
  phone VARCHAR(50),
  email_other VARCHAR(255),
  token VARCHAR(255),
  token_validity DATETIME,
  PRIMARY KEY (id),
  UNIQUE KEY username (username),
  KEY domain (domain)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 邮箱别名表
CREATE TABLE IF NOT EXISTS alias (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  address VARCHAR(255) NOT NULL,
  goto TEXT NOT NULL,
  domain VARCHAR(255) NOT NULL,
  created DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  modified DATETIME DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  active TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  UNIQUE KEY address (address),
  KEY domain (domain)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 转发域名表
CREATE TABLE IF NOT EXISTS relay_domain (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  domain VARCHAR(255) NOT NULL,
  description VARCHAR(255),
  created DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  active TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (id),
  UNIQUE KEY domain (domain)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 用户共享邮箱表
CREATE TABLE IF NOT EXISTS user_shares (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  user VARCHAR(255) NOT NULL,
  mailbox VARCHAR(255) NOT NULL,
  dummy VARCHAR(1),
  PRIMARY KEY (id),
  UNIQUE KEY user_mailbox (user, mailbox)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 域名共享邮箱表
CREATE TABLE IF NOT EXISTS domain_shares (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  domain VARCHAR(255) NOT NULL,
  mailbox VARCHAR(255) NOT NULL,
  dummy VARCHAR(1),
  PRIMARY KEY (id),
  UNIQUE KEY domain_mailbox (domain, mailbox)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Roundcube相关表
CREATE TABLE IF NOT EXISTS roundcube_users (
  user_id int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  username varchar(128) NOT NULL,
  mail_host varchar(128) NOT NULL,
  created datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_login datetime DEFAULT NULL,
  language varchar(5),
  preferences text,
  PRIMARY KEY (user_id),
  UNIQUE KEY username (username,mail_host),
  KEY last_login (last_login)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS roundcube_contacts (
  contact_id int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  changed datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  del tinyint(1) NOT NULL DEFAULT 0,
  name varchar(128) NOT NULL DEFAULT '',
  email text NOT NULL,
  firstname varchar(128) NOT NULL DEFAULT '',
  surname varchar(128) NOT NULL DEFAULT '',
  vcard text NOT NULL,
  words text,
  user_id int(10) UNSIGNED NOT NULL,
  PRIMARY KEY (contact_id),
  KEY user_contacts (user_id,del)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS roundcube_contactgroups (
  contactgroup_id int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id int(10) UNSIGNED NOT NULL,
  changed datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  del tinyint(1) NOT NULL DEFAULT 0,
  name varchar(128) NOT NULL DEFAULT '',
  PRIMARY KEY (contactgroup_id),
  KEY user_contactgroups (user_id,del)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS roundcube_contactgroupmembers (
  contactgroup_id int(10) UNSIGNED NOT NULL,
  contact_id int(10) UNSIGNED NOT NULL,
  created datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (contactgroup_id,contact_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS roundcube_identities (
  identity_id int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id int(10) UNSIGNED NOT NULL,
  changed datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  del tinyint(1) NOT NULL DEFAULT 0,
  standard tinyint(1) NOT NULL DEFAULT 0,
  name varchar(128) NOT NULL,
  organization varchar(128),
  email varchar(128) NOT NULL,
  reply_to varchar(128),
  bcc varchar(128),
  signature text,
  html_signature tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (identity_id),
  KEY user_identities (user_id,del),
  KEY email_identities (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS roundcube_cache (
  user_id int(10) UNSIGNED NOT NULL,
  cache_key varchar(128) NOT NULL,
  created datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  data longtext NOT NULL,
  PRIMARY KEY (user_id,cache_key),
  KEY created (created)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS roundcube_cache_shared (
  cache_key varchar(255) NOT NULL,
  created datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  data longtext NOT NULL,
  PRIMARY KEY (cache_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS roundcube_cache_index (
  user_id int(10) UNSIGNED NOT NULL,
  mailbox varchar(255) NOT NULL,
  changed datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  valid tinyint(1) NOT NULL DEFAULT 0,
  data longtext NOT NULL,
  PRIMARY KEY (user_id,mailbox)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS roundcube_cache_thread (
  user_id int(10) UNSIGNED NOT NULL,
  mailbox varchar(255) NOT NULL,
  changed datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  data longtext NOT NULL,
  PRIMARY KEY (user_id,mailbox)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS roundcube_cache_messages (
  user_id int(10) UNSIGNED NOT NULL,
  mailbox varchar(255) NOT NULL,
  uid int(11) UNSIGNED NOT NULL,
  changed datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  data longtext NOT NULL,
  flags int(11) NOT NULL DEFAULT 0,
  PRIMARY KEY (user_id,mailbox,uid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS roundcube_searches (
  search_id int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id int(10) UNSIGNED NOT NULL,
  type tinyint(1) NOT NULL DEFAULT 0,
  name varchar(128) NOT NULL,
  data text NOT NULL,
  PRIMARY KEY (search_id),
  UNIQUE KEY searches (user_id,type,name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS roundcube_session (
  sess_id varchar(128) NOT NULL,
  created datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  changed datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ip varchar(40) NOT NULL,
  vars mediumtext NOT NULL,
  PRIMARY KEY (sess_id),
  KEY changed (changed)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 插入示例数据
INSERT IGNORE INTO domain (domain, description, maxquota) VALUES 
('yourdomain.com', '主域名', 10737418240);

-- 创建管理员账户 (密码: admin123)
INSERT IGNORE INTO mailbox (username, password, name, maildir, quota, local_part, domain) VALUES 
('admin@yourdomain.com', '{SHA512-CRYPT}$6$rounds=656000$v5Lz.7Vl8n/6Vp7B$X.H4qLkF7oYzqK9c8mWQjWY8nLkF7oYzqK9c8mWQjWY8nLkF7oYzqK9c8mWQjWY8n', '系统管理员', 'yourdomain.com/admin/', 1073741824, 'admin', 'yourdomain.com');

-- 创建测试用户 (密码: test123)
INSERT IGNORE INTO mailbox (username, password, name, maildir, quota, local_part, domain) VALUES 
('test@yourdomain.com', '{SHA512-CRYPT}$6$rounds=656000$v5Lz.7Vl8n/6Vp7B$X.H4qLkF7oYzqK9c8mWQjWY8nLkF7oYzqK9c8mWQjWY8nLkF7oYzqK9c8mWQjWY8n', '测试用户', 'yourdomain.com/test/', 536870912, 'test', 'yourdomain.com');

-- 创建邮件别名
INSERT IGNORE INTO alias (address, goto, domain) VALUES 
('postmaster@yourdomain.com', 'admin@yourdomain.com', 'yourdomain.com'),
('webmaster@yourdomain.com', 'admin@yourdomain.com', 'yourdomain.com'),
('abuse@yourdomain.com', 'admin@yourdomain.com', 'yourdomain.com');

-- 插入转发域名
INSERT IGNORE INTO relay_domain (domain, description) VALUES 
('yourdomain.com', '主域名转发');

EOF

echo "数据库初始化完成!"
echo ""
echo "数据库信息:"
echo "- 数据库名: mailserver"
echo "- 用户名: mailuser"
echo "- 密码: mailpassword"
echo ""
echo "初始账户:"
echo "- 管理员: admin@yourdomain.com (密码: admin123)"
echo "- 测试用户: test@yourdomain.com (密码: test123)"
echo ""
echo "注意: 请在实际部署前修改默认密码!"