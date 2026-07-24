# SSH 配置管理工具

一個用於管理 macOS SSH 配置檔案的終端機選單工具，使用純 Bash 編寫，無需額外依賴。

## 功能特色

- **選單式介面**: 直觀的數字選單操作
- **完整 CRUD**: 列表、新增、修改、刪除 SSH 配置
- **自動備份**: 支援配置檔案備份功能  
- **純 Bash**: 不依賴 Python 或其他外部程式
- **安全操作**: 修改前會顯示現有配置並確認

## 系統需求

- macOS (支援 Bash)
- SSH 配置檔案位置: `~/.ssh/config`

## 使用方式

### 啟動工具

```bash
./sshconfig.sh
```

### 主選單

執行後會顯示選單介面：

```
=======================================
        SSH 配置管理工具
=======================================

請選擇操作:
1) 列表 - 顯示所有 SSH 配置
2) 新增 - 添加新的 SSH 主機
3) 修改 - 修改現有主機配置
4) 刪除 - 刪除 SSH 主機
5) 備份 - 備份現有配置
6) 還原 - 還原備份配置
7) 測試 - 測試主機連線
8) 金鑰管理
   a) 列出現有金鑰
   b) 生成新金鑰
   c) 公鑰文檔
   d) PEM 金鑰檢核與修正
9) 退出

請輸入選項 (1-9 或 8a/8b/8c/8d):
```

## 功能說明

### 1. 列表功能
- 顯示所有已配置的 SSH 主機
- 包含主機別名和詳細配置資訊
- 格式化顯示，易於閱讀

**範例輸出：**
```
=== SSH 主機配置列表 ===
1. production-server
   HostName: 192.168.1.100
   User: admin
   Port: 22

2. dev-server
   HostName: dev.example.com
   User: developer
   Port: 2222
```

### 2. 新增功能
- 互動式添加新的 SSH 主機配置
- 必填欄位：主機別名、主機地址、使用者名稱
- 選填欄位：連接埠（預設 22）
- **支援三種認證方式選擇**
- 自動檢查主機別名是否重複
- 支援 PEM 金鑰檔案路徑驗證

#### 認證方式選擇
1. **密碼認證** - 傳統密碼登入方式
2. **PEM 金鑰認證** - AWS EC2 等雲端服務
3. **SSH 金鑰認證** - 使用系統預設金鑰 (~/.ssh/id_rsa)

**操作流程：**
```
添加新的 SSH 主機配置:
(輸入 'cancel' 或 'c' 可隨時取消)

主機別名: my-ec2
主機地址: ec2-xx-xx-xx-xx.compute-1.amazonaws.com
使用者名稱: ec2-user
連接埠 (預設 22): 22

請選擇認證方式:
1) 密碼認證 (預設)
2) PEM 金鑰認證 (適用於 AWS EC2)
3) 系統預設 SSH 金鑰 (如 ~/.ssh/id_rsa)

請選擇 (1-3): 2
PEM 金鑰檔案路徑 (如 ~/.ssh/my-key.pem): ~/.ssh/my-ec2-key.pem

=== 確認新增的配置 ===
主機別名: my-ec2
主機地址: ec2-xx-xx-xx-xx.compute-1.amazonaws.com
使用者名稱: ec2-user
連接埠: 22
認證方式: PEM 金鑰
金鑰檔案: /Users/username/.ssh/my-ec2-key.pem

確認新增此主機? (y/N/cancel): y
✅ 成功添加主機: my-ec2
💡 使用方式: ssh my-ec2
🔑 使用 PEM 金鑰認證，無需密碼
```

### 3. 修改功能
- 選擇式修改現有主機配置
- 先顯示所有主機供選擇
- 顯示當前配置後允許修改特定屬性
- 支援修改 hostname、user、port 等所有屬性

**操作流程：**
```
=== 選擇要修改的主機 ===
1) production-server
2) dev-server

請選擇主機編號 (1-2): 1

=== production-server 配置 ===
hostname: 192.168.1.100
user: admin  
port: 22

要修改的屬性 (hostname/user/port/...): user
新的 user 值: root
成功更新 production-server 的 user: root
```

### 4. 刪除功能
- 選擇式刪除主機配置
- 先顯示所有主機供選擇
- 顯示完整配置資訊供確認
- 需要明確確認才會執行刪除

**操作流程：**
```
=== 選擇要刪除的主機 ===
1) production-server
2) dev-server

請選擇主機編號 (1-2): 2

=== dev-server 配置 ===
hostname: dev.example.com
user: developer
port: 2222

確定要刪除主機 'dev-server' 嗎? (y/N): y
成功刪除主機: dev-server
```

### 5. 備份功能
- 自動備份當前 SSH 配置檔案
- 備份檔名包含時間戳記
- 備份位置：`~/.ssh/config.backup.YYYYMMDD_HHMMSS`

**範例：**
```
配置已備份到: /Users/username/.ssh/config.backup.20240321_143022
```

### 8. 金鑰管理功能

金鑰管理選單（主選單輸入 `8`，或直接輸入 `8a`/`8b`/`8c`/`8d`）：

- **a) 列出現有金鑰** - 掃描 `~/.ssh` 下所有私鑰，顯示類型、長度、指紋、權限與用途
- **b) 生成新金鑰** - 互動式產生 ED25519 或 RSA 金鑰
- **c) 公鑰文檔** - 匯出公鑰為 Markdown 文檔，方便貼到 GitHub / 伺服器
- **d) PEM 金鑰檢核與修正** - 診斷並自動修復常見的金鑰格式問題

#### d) PEM 金鑰檢核與修正

當 `ssh` 出現 `Load key "xxx.pem": invalid format` 或 `bad permissions` 時使用。
金鑰經 Windows 傳輸、解壓縮或複製後，常被污染成 CRLF 換行、檔尾缺換行、或權限過寬，
OpenSSH 解析很嚴格，任一情形都會直接拒用。此功能會：

1. **選擇金鑰來源**：從 `~/.ssh` 既有金鑰挑選，或手動輸入路徑（可在 `~/.ssh` 之外）
2. **檢核 5 項**：
   - 私鑰標記是否正確（並偵測 PuTTY `.ppk`，提示轉檔指令）
   - **CRLF（Windows 換行）**
   - **檔尾是否缺換行**
   - **檔案權限**（非 600/400 視為過寬）
   - `ssh-keygen` 能否解析（自動辨識有 passphrase 保護的金鑰，不會卡在密碼輸入）
3. **發現問題才修正**：先按慣例備份成 `金鑰檔名.backup.YYYYMMDD_HHMMSS`，
   再修正 CRLF→LF、補檔尾換行、`chmod 600`，最後重新驗證並回報結果

**操作範例：**
```
=== PEM / 私鑰格式檢核與修正 ===

請選擇金鑰來源:
1) 從 ~/.ssh 既有金鑰選擇
2) 手動輸入金鑰路徑 (可在 ~/.ssh 之外)
請選擇 (1-2): 2
金鑰檔案路徑: ~/keys/gcp-uark.pem

🔍 檢核中: /Users/username/keys/gcp-uark.pem
----------------------------------------
✅ 私鑰標記: -----BEGIN OPENSSH PRIVATE KEY-----
❌ 含 CRLF (Windows 換行) — 會導致 invalid format
❌ 檔尾缺少換行 — 部分 OpenSSH 版本會判為 invalid format
❌ 權限: 644 — 過寬，ssh 會拒用 (應為 600)
----------------------------------------
共發現 3 個問題

是否備份並自動修正? (y/N/cancel): y
✅ 已備份: /Users/username/keys/gcp-uark.pem.backup.20260724_154929
✅ 已修正換行格式 (CRLF→LF、補檔尾換行)
✅ 已修正權限為 600

🔍 重新驗證...
✅ 修正完成，金鑰格式正確，可正常使用
```

## 程式流程圖

```mermaid
graph TD
    A[啟動程式] --> B[顯示主選單]
    B --> C{使用者選擇}
    
    C -->|選擇1| D[列表功能]
    C -->|選擇2| E[新增功能]
    C -->|選擇3| F[修改功能]
    C -->|選擇4| G[刪除功能]
    C -->|選擇5| H[備份功能]
    C -->|選擇6| I[退出程式]
    C -->|無效選擇| J[顯示錯誤訊息]
    
    D --> D1[讀取SSH配置檔案]
    D1 --> D2[解析並顯示所有主機]
    D2 --> K[按Enter繼續]
    
    E --> E1[輸入主機別名]
    E1 --> E2[檢查是否重複]
    E2 -->|重複| E3[顯示錯誤]
    E2 -->|不重複| E4[輸入主機地址]
    E4 --> E5[輸入使用者名稱]
    E5 --> E6[輸入連接埠]
    E6 --> E7[寫入配置檔案]
    E7 --> K
    E3 --> K
    
    F --> F1[顯示主機列表]
    F1 --> F2[選擇要修改的主機]
    F2 --> F3[顯示目前配置]
    F3 --> F4[選擇要修改的屬性]
    F4 --> F5[輸入新值]
    F5 --> F6[更新配置檔案]
    F6 --> K
    
    G --> G1[顯示主機列表]
    G1 --> G2[選擇要刪除的主機]
    G2 --> G3[顯示配置供確認]
    G3 --> G4{確認刪除?}
    G4 -->|是| G5[從配置檔案移除]
    G4 -->|否| G6[取消刪除]
    G5 --> K
    G6 --> K
    
    H --> H1[讀取現有配置]
    H1 --> H2[產生帶時間戳的備份檔名]
    H2 --> H3[複製配置到備份檔案]
    H3 --> K
    
    K --> B
    J --> B
    I --> L[顯示結束訊息]
    L --> M[程式結束]
```

## 詳細操作流程圖

```mermaid
sequenceDiagram
    participant U as 使用者
    participant M as 主選單
    participant SSH as SSH配置檔案
    participant B as 備份系統
    
    U->>M: 啟動程式
    M->>U: 顯示選單 (1-6)
    
    alt 選擇1: 列表
        U->>M: 輸入 "1"
        M->>SSH: 讀取 ~/.ssh/config
        SSH->>M: 返回配置內容
        M->>U: 顯示格式化列表
    
    else 選擇2: 新增
        U->>M: 輸入 "2"
        M->>U: 詢問主機別名
        U->>M: 輸入別名
        M->>SSH: 檢查是否重複
        SSH->>M: 返回檢查結果
        alt 不重複
            M->>U: 詢問主機地址
            U->>M: 輸入地址
            M->>U: 詢問使用者名稱
            U->>M: 輸入使用者
            M->>U: 詢問連接埠
            U->>M: 輸入埠號
            M->>SSH: 寫入新配置
            SSH->>M: 確認寫入
            M->>U: 顯示成功訊息
        else 重複
            M->>U: 顯示錯誤訊息
        end
    
    else 選擇3: 修改
        U->>M: 輸入 "3"
        M->>SSH: 讀取所有主機
        SSH->>M: 返回主機列表
        M->>U: 顯示編號選單
        U->>M: 選擇主機編號
        M->>SSH: 讀取該主機配置
        SSH->>M: 返回詳細配置
        M->>U: 顯示配置並詢問修改屬性
        U->>M: 選擇屬性並輸入新值
        M->>SSH: 更新配置
        SSH->>M: 確認更新
        M->>U: 顯示成功訊息
    
    else 選擇4: 刪除
        U->>M: 輸入 "4"
        M->>SSH: 讀取所有主機
        SSH->>M: 返回主機列表
        M->>U: 顯示編號選單
        U->>M: 選擇主機編號
        M->>SSH: 讀取該主機配置
        SSH->>M: 返回詳細配置
        M->>U: 顯示配置並確認刪除
        U->>M: 確認 (y/N)
        alt 確認刪除
            M->>SSH: 從配置移除主機
            SSH->>M: 確認移除
            M->>U: 顯示成功訊息
        else 取消
            M->>U: 顯示取消訊息
        end
    
    else 選擇5: 備份
        U->>M: 輸入 "5"
        M->>SSH: 讀取現有配置
        SSH->>M: 返回配置內容
        M->>B: 產生帶時間戳檔名
        B->>B: 複製配置到備份檔
        B->>M: 返回備份路徑
        M->>U: 顯示備份完成訊息
    
    else 選擇6: 退出
        U->>M: 輸入 "6"
        M->>U: 顯示結束訊息
        M->>M: 程式結束
    end
    
    M->>U: 按Enter繼續
    U->>M: 按Enter
    M->>M: 返回主選單
```

## 檔案結構

```
sshconfig/
├── sshconfig.sh          # 主程式
├── README.md            # 說明文件
└── ~/.ssh/config        # SSH 配置檔案 (系統檔案)
```

## 安全性考量

1. **備份機制**: 每次重要操作前建議先備份
2. **確認機制**: 刪除操作需要明確確認
3. **檔案權限**: 維持 SSH 配置檔案的適當權限
4. **輸入驗證**: 對使用者輸入進行基本驗證

## 認證方式配置範例

### 1. 密碼認證配置
```bash
# 選擇認證方式: 1) 密碼認證
```
**生成配置：**
```
Host my-server
    HostName 192.168.1.100
    User admin
    Port 22
    PasswordAuthentication yes
```
**使用方式：** `ssh my-server` (會提示輸入密碼)

### 2. PEM 金鑰認證配置 (AWS EC2)
```bash
# 選擇認證方式: 2) PEM 金鑰認證
# PEM 金鑰路徑: ~/.ssh/my-ec2-key.pem
```
**生成配置：**
```
Host my-ec2-prod
    HostName ec2-54-123-45-67.compute-1.amazonaws.com
    User ec2-user
    Port 22
    IdentityFile ~/.ssh/my-ec2-key.pem
    PasswordAuthentication no
```
**使用方式：** `ssh my-ec2-prod` (自動使用 PEM 金鑰)

### 3. SSH 金鑰認證配置
```bash
# 選擇認證方式: 3) 系統預設 SSH 金鑰
```
**生成配置：**
```
Host git-server
    HostName git.company.com
    User git
    Port 22
    PasswordAuthentication no
```
**使用方式：** `ssh git-server` (使用 ~/.ssh/id_rsa)

### 常用服務設定建議

#### AWS EC2
- **認證方式**: PEM 金鑰 (選項 2)
- **使用者名稱**: 
  - Amazon Linux: `ec2-user`
  - Ubuntu: `ubuntu`
  - RHEL: `ec2-user`
  - SUSE: `ec2-user`
  - Debian: `admin`

#### VPS/一般伺服器
- **認證方式**: 密碼認證 (選項 1) 或 SSH 金鑰 (選項 3)
- **使用者名稱**: `root` 或自訂使用者

#### Git 伺服器
- **認證方式**: SSH 金鑰 (選項 3)
- **使用者名稱**: `git`

### PEM 金鑰權限設定
```bash
# 下載 PEM 檔案後設定正確權限
chmod 400 ~/.ssh/my-ec2-key.pem
```

## 取消操作功能

### 支援的取消方式
1. **輸入取消指令**: `cancel`、`c`、`取消`
2. **鍵盤中斷**: `Ctrl+C`
3. **選擇取消**: 確認步驟選擇 `N`

### 取消時機
- ✅ 任何輸入欄位都可以取消
- ✅ 選擇主機時可以取消
- ✅ 最終確認前可以取消
- 🔒 **只有確認後才會寫入檔案**

## 故障排除

### 常見問題

1. **權限問題**: 
   - 確保腳本有執行權限: `chmod +x sshconfig.sh`
   - 確保 PEM 檔案權限正確: `chmod 400 ~/.ssh/your-key.pem`

2. **配置檔案不存在**:
   - 工具會自動建立 `~/.ssh` 目錄
   - 首次使用時配置檔案會被自動建立

3. **PEM 檔案問題**:
   - 檢查檔案路徑是否正確
   - 確認檔案權限是否為 400 或 600
   - 檢查檔案是否為有效的 PEM 格式

4. **`invalid format` / `bad permissions`（金鑰無法載入）**:
   - 多半是金鑰經 Windows/解壓縮污染成 CRLF 換行、檔尾缺換行，或權限過寬
   - 使用「金鑰管理 → d) PEM 金鑰檢核與修正」（`8d`）自動診斷並修復
   - 工具會先備份原檔，再修正換行與權限

5. **格式問題**:
   - 工具會自動格式化輸出的配置
   - 支援標準的 SSH 配置格式

## 版本資訊

- **版本**: 1.0.0
- **作者**: SSH Config Manager
- **語言**: Bash
- **相容性**: macOS, Linux

## 授權

本工具為開源專案，歡迎使用和修改。