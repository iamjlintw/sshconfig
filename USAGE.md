# SSH 配置管理工具 - 快速使用指南

## 🚀 快速開始

```bash
# 給腳本執行權限
chmod +x sshconfig.sh

# 啟動工具
./sshconfig.sh
```

## 📋 主要功能

### 1️⃣ 列表 - 查看所有配置
顯示當前所有 SSH 主機配置，包含主機名、使用者、連接埠等資訊。

### 2️⃣ 新增 - 添加新主機
支援三種認證方式：
- **密碼認證** - 傳統密碼登入
- **PEM 金鑰** - AWS EC2 等雲端服務  
- **SSH 金鑰** - 系統預設金鑰 (~/.ssh/id_rsa)

### 3️⃣ 修改 - 更新主機配置
可修改主機的任何屬性：hostname、user、port、identityfile 等。

### 4️⃣ 刪除 - 移除主機配置
安全刪除主機配置，有確認機制防止誤刪。

### 5️⃣ 備份 - 保存當前配置
自動產生帶時間戳的備份檔案：
```
~/.ssh/config.backup.20240321_143022
```

### 6️⃣ 還原 - 恢復備份配置
從之前的備份還原配置，支援多個備份版本選擇。

### 7️⃣ 測試 - 驗證連線
測試主機是否可以正常連接，診斷連線問題。

### 8️⃣ 金鑰管理 - 管理 SSH / PEM 金鑰
子選單（可直接輸入 `8a`~`8d`）：
- **a) 列出現有金鑰** - 掃描 `~/.ssh`，顯示類型、指紋、權限
- **b) 生成新金鑰** - 產生 ED25519 或 RSA 金鑰
- **c) 公鑰文檔** - 匯出公鑰為 Markdown
- **d) PEM 金鑰檢核與修正** - 診斷並修復 `invalid format` / 權限問題

### 9️⃣ 退出 - 結束程式

## 🔐 認證方式使用指南

### 密碼認證
```
請選擇認證方式: 1
```
**適用場景**: 傳統 VPS、自建伺服器
**連線方式**: `ssh hostname` (會提示輸入密碼)

### PEM 金鑰認證  
```
請選擇認證方式: 2
PEM 金鑰路徑: ~/.ssh/my-ec2-key.pem
```
**適用場景**: AWS EC2、阿里雲、GCP 等
**準備工作**: `chmod 400 ~/.ssh/my-ec2-key.pem`
**連線方式**: `ssh hostname` (自動使用金鑰)

### SSH 金鑰認證
```
請選擇認證方式: 3
```
**適用場景**: Git 伺服器、已設定公鑰的伺服器
**準備工作**: 確保已生成並上傳公鑰到目標伺服器
**連線方式**: `ssh hostname` (使用 ~/.ssh/id_rsa)

## 🔑 PEM 金鑰檢核與修正（8d）

當 `ssh` 報 `Load key "xxx.pem": invalid format` 或 `bad permissions`，
通常是金鑰經 Windows 傳輸 / 解壓縮後被污染。使用 `8d` 一鍵診斷修復：

```
主選單輸入: 8d

請選擇金鑰來源:
1) 從 ~/.ssh 既有金鑰選擇
2) 手動輸入金鑰路徑 (可在 ~/.ssh 之外)
請選擇 (1-2): 2
金鑰檔案路徑: ~/keys/gcp-uark.pem
```

檢核項目：
- ✅ 私鑰標記（並偵測 PuTTY `.ppk` 提示轉檔）
- ❌ CRLF（Windows 換行）→ 導致 invalid format
- ❌ 檔尾缺換行 → 導致 invalid format
- ❌ 權限過寬（非 600/400）→ ssh 拒用
- 🔒 有 passphrase 保護的金鑰會正確辨識，不會卡住

**發現問題才會修**：自動備份成 `金鑰檔名.backup.時間戳` → 修正換行/權限 → 重新驗證。

## 🛡️ 安全功能

### 取消操作
任何操作過程中都可以輸入以下指令取消：
- `cancel`
- `c` 
- `取消`
- `Ctrl+C`

### 確認機制
- 新增配置前會顯示完整資訊供確認
- 修改前會顯示當前配置
- 刪除前會顯示即將刪除的配置並警告
- 還原前會提醒備份當前配置

### 備份保護
- 還原前自動詢問是否備份當前配置
- 支援多版本備份管理
- 備份檔案包含時間戳，易於識別

## 🔧 常見使用場景

### AWS EC2 主機
```
主機別名: my-ec2-prod
主機地址: ec2-54-123-45-67.compute-1.amazonaws.com
使用者名稱: ec2-user
連接埠: 22
認證方式: 2 (PEM 金鑰)
PEM 金鑰: ~/.ssh/my-ec2-key.pem
```

### 公司開發伺服器
```
主機別名: dev-server
主機地址: dev.company.com
使用者名稱: developer
連接埠: 22
認證方式: 1 (密碼)
```

### Git 伺服器
```
主機別名: git-server
主機地址: git.company.com
使用者名稱: git
連接埠: 22
認證方式: 3 (SSH 金鑰)
```

## 📝 配置檔案範例

### 生成的配置格式
```
# 密碼認證
Host my-server
    HostName 192.168.1.100
    User admin
    Port 22
    PasswordAuthentication yes

# PEM 金鑰認證
Host my-ec2
    HostName ec2-xxx.amazonaws.com
    User ec2-user
    Port 22
    IdentityFile ~/.ssh/my-ec2-key.pem
    PasswordAuthentication no

# SSH 金鑰認證
Host git-server
    HostName git.company.com
    User git
    Port 22
    PasswordAuthentication no
```

## 🚨 故障排除

### 連線測試失敗
1. 檢查主機地址是否正確
2. 確認網路連線正常
3. 檢查 PEM 檔案權限 (`chmod 400`)
4. 確認使用者名稱正確
5. 檢查防火牆設定

### PEM 檔案問題
```bash
# 檢查檔案權限
ls -la ~/.ssh/my-key.pem

# 設定正確權限
chmod 400 ~/.ssh/my-key.pem

# 測試金鑰
ssh-keygen -y -f ~/.ssh/my-key.pem
```

### `invalid format` / `bad permissions`（金鑰無法載入）
金鑰經 Windows / 解壓縮污染成 CRLF 換行、檔尾缺換行或權限過寬所致。
最快解法：金鑰管理 → **`8d) PEM 金鑰檢核與修正`**，自動備份並修復。

手動修復（進階）：
```bash
# 去除 CRLF、補檔尾換行
tr -d '\r' < broken.pem > fixed.pem
[ -n "$(tail -c1 fixed.pem)" ] && printf '\n' >> fixed.pem
chmod 600 fixed.pem
ssh-keygen -y -P "" -f fixed.pem   # 驗證
```

### 備份還原問題
- 備份檔案位於 `~/.ssh/config.backup.*`
- 可手動複製備份檔案
- 確保有足夠的磁碟空間

## 💡 使用技巧

1. **定期備份**: 修改配置前先執行備份
2. **測試連線**: 新增配置後使用測試功能驗證
3. **命名規範**: 使用有意義的主機別名 (如 prod-web, dev-db)
4. **權限管理**: 確保 PEM 檔案權限正確
5. **版本控制**: 重要配置變更後保留備份

## 🔄 工作流程建議

1. **新增主機**: 備份 → 新增 → 測試 → 確認
2. **修改配置**: 備份 → 修改 → 測試 → 確認
3. **刪除主機**: 備份 → 刪除 → 確認
4. **還原配置**: 備份當前 → 選擇版本 → 還原 → 測試