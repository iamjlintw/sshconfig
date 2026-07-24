#!/bin/bash

SSH_CONFIG_FILE="$HOME/.ssh/config"

show_banner() {
    clear
    echo "======================================="
    echo "        SSH 配置管理工具"
    echo "======================================="
    echo
}

show_menu() {
    echo "請選擇操作:"
    echo "1) 列表 - 顯示所有 SSH 配置"
    echo "2) 新增 - 添加新的 SSH 主機"
    echo "3) 修改 - 修改現有主機配置"
    echo "4) 刪除 - 刪除 SSH 主機"
    echo "5) 備份 - 備份現有配置"
    echo "6) 還原 - 還原備份配置"
    echo "7) 測試 - 測試主機連線"
    echo "8) 金鑰管理"
    echo "   a) 列出現有金鑰"
    echo "   b) 生成新金鑰"
    echo "   c) 公鑰文檔"
    echo "   d) PEM 金鑰檢核與修正"
    echo "9) 退出"
    echo
    echo -n "請輸入選項 (1-9 或 8a/8b/8c/8d): "
}

pause_continue() {
    echo
    echo -n "按 Enter 鍵繼續..."
    read
}

cancel_check() {
    local input="$1"
    if [[ "$input" == "cancel" || "$input" == "c" || "$input" == "取消" ]]; then
        echo "操作已取消"
        return 0
    fi
    return 1
}

list_hosts() {
    if [[ ! -f "$SSH_CONFIG_FILE" ]]; then
        echo "SSH 配置文件不存在: $SSH_CONFIG_FILE"
        return
    fi
    
    echo
    echo "=== SSH 主機配置列表 ==="
    
    local host_count=0
    local current_host=""
    
    while IFS= read -r line; do
        line=$(echo "$line" | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*$//')
        
        if [[ -z "$line" || "$line" =~ ^# ]]; then
            continue
        fi
        
        if [[ "$line" =~ ^[Hh]ost[[:space:]]+ ]]; then
            if [[ -n "$current_host" ]]; then
                echo
            fi
            current_host=$(echo "$line" | sed 's/^[Hh]ost[[:space:]]*//')
            ((host_count++))
            echo "$host_count. $current_host"
        elif [[ -n "$current_host" && "$line" =~ [[:space:]] ]]; then
            key=$(echo "$line" | cut -d' ' -f1)
            value=$(echo "$line" | cut -d' ' -f2-)
            echo "   $key: $value"
        fi
    done < "$SSH_CONFIG_FILE"
    
    if [[ $host_count -eq 0 ]]; then
        echo "沒有找到任何 SSH 主機配置"
    fi
    echo
}

show_host() {
    local target_host="$1"
    
    if [[ -z "$target_host" ]]; then
        echo "用法: show <主機名稱>"
        return
    fi
    
    if [[ ! -f "$SSH_CONFIG_FILE" ]]; then
        echo "SSH 配置文件不存在: $SSH_CONFIG_FILE"
        return
    fi
    
    local found=false
    local in_host=false
    
    echo
    echo "=== $target_host 配置 ==="
    
    while IFS= read -r line; do
        line=$(echo "$line" | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*$//')
        
        if [[ -z "$line" || "$line" =~ ^# ]]; then
            continue
        fi
        
        if [[ "$line" =~ ^[Hh]ost[[:space:]]+ ]]; then
            local host_name=$(echo "$line" | sed 's/^[Hh]ost[[:space:]]*//')
            if [[ "$host_name" == "$target_host" ]]; then
                found=true
                in_host=true
            else
                in_host=false
            fi
        elif [[ $in_host == true && "$line" =~ [[:space:]] ]]; then
            key=$(echo "$line" | cut -d' ' -f1)
            value=$(echo "$line" | cut -d' ' -f2-)
            echo "$key: $value"
        fi
    done < "$SSH_CONFIG_FILE"
    
    if [[ $found == false ]]; then
        echo "主機 '$target_host' 不存在"
    fi
    echo
}

add_host() {
    echo "添加新的 SSH 主機配置:"
    echo "(輸入 'cancel' 或 'c' 可隨時取消)"
    echo
    
    read -p "主機別名: " host_name
    if cancel_check "$host_name"; then return; fi
    if [[ -z "$host_name" ]]; then
        echo "主機別名不能為空"
        return
    fi
    
    if host_exists "$host_name"; then
        echo "主機 '$host_name' 已存在，請使用修改功能"
        return
    fi
    
    read -p "主機地址: " hostname
    if cancel_check "$hostname"; then return; fi
    if [[ -z "$hostname" ]]; then
        echo "主機地址不能為空"
        return
    fi
    
    read -p "使用者名稱: " user
    if cancel_check "$user"; then return; fi
    if [[ -z "$user" ]]; then
        echo "使用者名稱不能為空"
        return
    fi
    
    read -p "連接埠 (預設 22): " port
    if cancel_check "$port"; then return; fi
    port=${port:-22}
    
    echo
    echo "請選擇認證方式:"
    echo "1) 密碼認證 (預設)"
    echo "2) PEM 金鑰認證 (適用於 AWS EC2)"
    echo "3) SSH 金鑰認證"
    echo "   a) 使用系統預設金鑰 (~/.ssh/id_rsa)"
    echo "   b) 指定自訂金鑰路徑"
    echo
    read -p "請選擇 (1-3 或 3a/3b): " auth_choice
    if cancel_check "$auth_choice"; then return; fi
    
    local identity_file=""
    local auth_type="密碼"
    local additional_config=""
    
    case "$auth_choice" in
        1|"")
            auth_type="密碼"
            additional_config="    PasswordAuthentication yes"
            ;;
        2)
            auth_type="PEM 金鑰"
            read -p "PEM 金鑰檔案路徑 (如 ~/.ssh/my-key.pem): " identity_file
            if cancel_check "$identity_file"; then return; fi
            
            if [[ -z "$identity_file" ]]; then
                echo "PEM 金鑰路徑不能為空"
                return
            fi
            
            # 展開 ~ 符號
            identity_file="${identity_file/#\~/$HOME}"
            if [[ ! -f "$identity_file" ]]; then
                echo "⚠️  警告: PEM 檔案 '$identity_file' 不存在"
                read -p "是否繼續? (y/N): " continue_anyway
                if [[ ! "$continue_anyway" =~ ^[Yy] ]]; then
                    echo "已取消新增"
                    return
                fi
            fi
            additional_config="    PasswordAuthentication no"
            ;;
        3|3a)
            auth_type="SSH 金鑰 (預設)"
            echo "將使用系統預設 SSH 金鑰 (通常是 ~/.ssh/id_rsa)"
            additional_config="    PasswordAuthentication no"
            ;;
        3b)
            auth_type="SSH 金鑰 (自訂)"
            read -p "SSH 金鑰檔案路徑 (如 ~/.ssh/my-custom-key): " identity_file
            if cancel_check "$identity_file"; then return; fi
            
            if [[ -z "$identity_file" ]]; then
                echo "SSH 金鑰路徑不能為空"
                return
            fi
            
            # 展開 ~ 符號
            identity_file="${identity_file/#\~/$HOME}"
            if [[ ! -f "$identity_file" ]]; then
                echo "⚠️  警告: SSH 金鑰檔案 '$identity_file' 不存在"
                read -p "是否繼續? (y/N): " continue_anyway
                if [[ ! "$continue_anyway" =~ ^[Yy] ]]; then
                    echo "已取消新增"
                    return
                fi
            fi
            additional_config="    PasswordAuthentication no"
            ;;
        *)
            echo "無效選擇，使用預設密碼認證"
            auth_type="密碼"
            additional_config="    PasswordAuthentication yes"
            ;;
    esac
    
    echo
    echo "=== 確認新增的配置 ==="
    echo "主機別名: $host_name"
    echo "主機地址: $hostname"
    echo "使用者名稱: $user"
    echo "連接埠: $port"
    echo "認證方式: $auth_type"
    [[ -n "$identity_file" ]] && echo "金鑰檔案: $identity_file"
    echo
    
    read -p "確認新增此主機? (y/N/cancel): " confirm
    if cancel_check "$confirm"; then return; fi
    
    if [[ "$confirm" =~ ^[Yy] ]]; then
        mkdir -p "$(dirname "$SSH_CONFIG_FILE")"
        
        {
            echo "Host $host_name"
            echo "    HostName $hostname"
            echo "    User $user"
            echo "    Port $port"
            [[ -n "$identity_file" ]] && echo "    IdentityFile $identity_file"
            [[ -n "$additional_config" ]] && echo "$additional_config"
            echo
        } >> "$SSH_CONFIG_FILE"
        
        echo "✅ 成功添加主機: $host_name"
        echo "💡 使用方式: ssh $host_name"
        
        case "$auth_choice" in
            1|"")
                echo "🔐 首次連線會要求輸入密碼"
                ;;
            2)
                echo "🔑 使用 PEM 金鑰認證，無需密碼"
                ;;
            3|3a)
                echo "🔑 使用預設 SSH 金鑰認證，確保已設定公鑰"
                ;;
            3b)
                echo "🔑 使用自訂 SSH 金鑰認證，確保已設定公鑰"
                ;;
        esac
    else
        echo "已取消新增"
    fi
}

host_exists() {
    local target_host="$1"
    
    if [[ ! -f "$SSH_CONFIG_FILE" ]]; then
        return 1
    fi
    
    while IFS= read -r line; do
        if [[ "$line" =~ ^[Hh]ost[[:space:]]+([^[:space:]]+) ]]; then
            local host_name=$(echo "$line" | sed 's/^[Hh]ost[[:space:]]*//')
            if [[ "$host_name" == "$target_host" ]]; then
                return 0
            fi
        fi
    done < "$SSH_CONFIG_FILE"
    
    return 1
}

update_host() {
    local target_host="$1"
    
    if [[ -z "$target_host" ]]; then
        echo "(輸入 'cancel' 或 'c' 可取消)"
        read -p "要修改的主機名稱: " target_host
        if cancel_check "$target_host"; then return; fi
    fi
    
    if [[ -z "$target_host" ]]; then
        echo "主機名稱不能為空"
        return
    fi
    
    if ! host_exists "$target_host"; then
        echo "主機 '$target_host' 不存在"
        return
    fi
    
    echo "修改主機 '$target_host' 的配置:"
    show_host "$target_host"
    echo "(輸入 'cancel' 或 'c' 可隨時取消)"
    
    read -p "要修改的屬性 (hostname/user/port/...): " key
    if cancel_check "$key"; then return; fi
    if [[ -z "$key" ]]; then
        echo "屬性名稱不能為空"
        return
    fi
    
    read -p "新的 $key 值: " value
    if cancel_check "$value"; then return; fi
    if [[ -z "$value" ]]; then
        echo "屬性值不能為空"
        return
    fi
    
    echo
    echo "=== 確認修改 ==="
    echo "主機: $target_host"
    echo "屬性: $key"
    echo "新值: $value"
    echo
    
    read -p "確認修改此配置? (y/N/cancel): " confirm
    if cancel_check "$confirm"; then return; fi
    
    if [[ ! "$confirm" =~ ^[Yy] ]]; then
        echo "已取消修改"
        return
    fi
    
    local temp_file=$(mktemp)
    local in_host=false
    local updated=false
    
    while IFS= read -r line; do
        if [[ "$line" =~ ^[Hh]ost[[:space:]]+([^[:space:]]+) ]]; then
            local host_name=$(echo "$line" | sed 's/^[Hh]ost[[:space:]]*//')
            if [[ "$host_name" == "$target_host" ]]; then
                in_host=true
            else
                in_host=false
            fi
            echo "$line" >> "$temp_file"
        elif [[ $in_host == true && "$line" =~ ^[[:space:]]*${key}[[:space:]]+ ]]; then
            echo "    ${key^} $value" >> "$temp_file"
            updated=true
        else
            echo "$line" >> "$temp_file"
        fi
    done < "$SSH_CONFIG_FILE"
    
    if [[ $updated == true ]]; then
        mv "$temp_file" "$SSH_CONFIG_FILE"
        echo "成功更新 $target_host 的 $key: $value"
    else
        rm "$temp_file"
        echo "屬性 '$key' 不存在於主機 '$target_host'"
    fi
}

delete_host() {
    local target_host="$1"
    
    if [[ -z "$target_host" ]]; then
        echo "(輸入 'cancel' 或 'c' 可取消)"
        read -p "要刪除的主機名稱: " target_host
        if cancel_check "$target_host"; then return; fi
    fi
    
    if [[ -z "$target_host" ]]; then
        echo "主機名稱不能為空"
        return
    fi
    
    if ! host_exists "$target_host"; then
        echo "主機 '$target_host' 不存在"
        return
    fi
    
    echo "=== 即將刪除的主機配置 ==="
    show_host "$target_host"
    echo "⚠️  警告：此操作將永久刪除主機配置！"
    echo
    
    read -p "確定要刪除主機 '$target_host' 嗎? (y/N/cancel): " confirm
    if cancel_check "$confirm"; then return; fi
    
    if [[ "$confirm" =~ ^[Yy] ]]; then
        local temp_file=$(mktemp)
        local in_host=false
        local skip_until_next_host=false
        
        while IFS= read -r line; do
            if [[ "$line" =~ ^[Hh]ost[[:space:]]+ ]]; then
                local host_name=$(echo "$line" | sed 's/^[Hh]ost[[:space:]]*//')
                if [[ "$host_name" == "$target_host" ]]; then
                    skip_until_next_host=true
                else
                    skip_until_next_host=false
                    echo "$line" >> "$temp_file"
                fi
            elif [[ $skip_until_next_host == false ]]; then
                echo "$line" >> "$temp_file"
            fi
        done < "$SSH_CONFIG_FILE"
        
        mv "$temp_file" "$SSH_CONFIG_FILE"
        echo "✅ 成功刪除主機: $target_host"
    else
        echo "已取消刪除"
    fi
}

backup_config() {
    if [[ -f "$SSH_CONFIG_FILE" ]]; then
        local backup_file="${SSH_CONFIG_FILE}.backup.$(date +%Y%m%d_%H%M%S)"
        cp "$SSH_CONFIG_FILE" "$backup_file"
        echo "✅ 配置已備份到: $backup_file"
    else
        echo "SSH 配置文件不存在，無法備份"
    fi
}

restore_config() {
    echo "=== 還原備份配置 ==="
    echo "(輸入 'cancel' 或 'c' 可取消)"
    echo
    
    local backup_dir="$(dirname "$SSH_CONFIG_FILE")"
    local backup_files=($(ls -1 "${SSH_CONFIG_FILE}".backup.* 2>/dev/null | sort -r))
    
    if [[ ${#backup_files[@]} -eq 0 ]]; then
        echo "沒有找到任何備份檔案"
        return
    fi
    
    echo "可用的備份檔案:"
    for i in "${!backup_files[@]}"; do
        local backup_file="${backup_files[$i]}"
        local backup_date=$(basename "$backup_file" | sed 's/.*backup\.//')
        local formatted_date=$(echo "$backup_date" | sed 's/\([0-9]\{4\}\)\([0-9]\{2\}\)\([0-9]\{2\}\)_\([0-9]\{2\}\)\([0-9]\{2\}\)\([0-9]\{2\}\)/\1-\2-\3 \4:\5:\6/')
        echo "$((i+1))) $formatted_date"
    done
    
    echo
    read -p "請選擇要還原的備份 (1-${#backup_files[@]}): " selection
    if cancel_check "$selection"; then return; fi
    
    if [[ "$selection" =~ ^[0-9]+$ ]] && [[ $selection -ge 1 && $selection -le ${#backup_files[@]} ]]; then
        local selected_backup="${backup_files[$((selection-1))]}"
        
        echo
        echo "=== 即將還原的備份 ==="
        echo "備份檔案: $(basename "$selected_backup")"
        echo "⚠️  警告: 這將覆蓋目前的 SSH 配置！"
        echo
        
        if [[ -f "$SSH_CONFIG_FILE" ]]; then
            echo "是否先備份目前配置? (建議選擇 y)"
            read -p "(y/N/cancel): " backup_current
            if cancel_check "$backup_current"; then return; fi
            
            if [[ "$backup_current" =~ ^[Yy] ]]; then
                backup_config
                echo
            fi
        fi
        
        read -p "確定要還原此備份嗎? (y/N/cancel): " confirm
        if cancel_check "$confirm"; then return; fi
        
        if [[ "$confirm" =~ ^[Yy] ]]; then
            cp "$selected_backup" "$SSH_CONFIG_FILE"
            echo "✅ 成功還原備份配置"
            echo "💡 配置已從 $(basename "$selected_backup") 還原"
        else
            echo "已取消還原"
        fi
    else
        echo "無效的選擇"
    fi
}

test_connection() {
    echo "=== 測試主機連線 ==="
    echo "(輸入 'cancel' 或 'c' 可取消)"
    
    if [[ ! -f "$SSH_CONFIG_FILE" ]]; then
        echo "SSH 配置文件不存在"
        return
    fi
    
    local hosts=()
    local host_count=0
    
    while IFS= read -r line; do
        if [[ "$line" =~ ^[Hh]ost[[:space:]]+ ]]; then
            local host_name=$(echo "$line" | sed 's/^[Hh]ost[[:space:]]*//')
            hosts+=("$host_name")
            ((host_count++))
            echo "$host_count) $host_name"
        fi
    done < "$SSH_CONFIG_FILE"
    
    if [[ $host_count -eq 0 ]]; then
        echo "沒有找到任何主機配置"
        return
    fi
    
    echo
    read -p "請選擇要測試的主機 (1-$host_count): " selection
    if cancel_check "$selection"; then return; fi
    
    if [[ "$selection" =~ ^[0-9]+$ ]] && [[ $selection -ge 1 && $selection -le $host_count ]]; then
        local selected_host="${hosts[$((selection-1))]}"
        
        echo
        echo "🔍 測試連線到 $selected_host..."
        echo "正在執行: ssh -o ConnectTimeout=10 -o BatchMode=yes $selected_host exit"
        echo
        
        if timeout 15 ssh -o ConnectTimeout=10 -o BatchMode=yes "$selected_host" exit 2>/dev/null; then
            echo "✅ 連線成功！主機 $selected_host 可以正常連接"
        else
            echo "❌ 連線失敗！"
            echo
            echo "可能的原因:"
            echo "• 主機地址錯誤或主機離線"
            echo "• 認證失敗 (密碼/金鑰問題)"
            echo "• 網路連線問題"
            echo "• 防火牆封鎖"
            echo
            echo "💡 建議檢查:"
            echo "• 主機配置是否正確"
            echo "• PEM 金鑰權限是否為 400"
            echo "• 網路連線是否正常"
        fi
    else
        echo "無效的選擇"
    fi
}

list_ssh_keys() {
    echo "=== SSH 金鑰列表 ==="
    echo
    
    if [[ ! -d "$HOME/.ssh" ]]; then
        echo "SSH 目錄不存在: $HOME/.ssh"
        return
    fi
    
    # 搜尋所有可能的 SSH 金鑰檔案
    local key_files=($(find "$HOME/.ssh" -type f \( -name "id_*" -o -name "*_rsa" -o -name "*_ed25519" -o -name "*_ecdsa" -o -name "*.pem" \) ! -name "*.pub" 2>/dev/null | sort))
    
    if [[ ${#key_files[@]} -eq 0 ]]; then
        echo "沒有找到任何 SSH 金鑰檔案"
        return
    fi
    
    local key_count=0
    
    for key_file in "${key_files[@]}"; do
        ((key_count++))
        local pub_file="${key_file}.pub"
        local filename=$(basename "$key_file")
        
        echo "🔑 $key_count) $filename"
        echo "   路徑: $key_file"
        
        # 檢查檔案權限
        local perms=$(stat -f "%Mp%Lp" "$key_file" 2>/dev/null)
        if [[ "$perms" == "600" ]]; then
            echo "   權限: ✅ 600 (安全)"
        else
            echo "   權限: ⚠️  $perms (建議改為 600)"
        fi
        
        # 檢查檔案大小和修改時間
        if [[ -f "$key_file" ]]; then
            local size=$(stat -f %z "$key_file" 2>/dev/null)
            local mtime=$(stat -f "%Sm" -t "%Y-%m-%d %H:%M" "$key_file" 2>/dev/null)
            echo "   大小: ${size} bytes"
            echo "   建立: $mtime"
        fi
        
        # 嘗試獲取金鑰類型和指紋
        if command -v ssh-keygen >/dev/null 2>&1; then
            local key_info=""
            if [[ -f "$pub_file" ]]; then
                # 從公鑰檔案獲取資訊
                key_info=$(ssh-keygen -lf "$pub_file" 2>/dev/null)
                if [[ -n "$key_info" ]]; then
                    local bits=$(echo "$key_info" | awk '{print $1}')
                    local fingerprint=$(echo "$key_info" | awk '{print $2}')
                    local type=$(echo "$key_info" | awk '{print $4}' | tr -d '()')
                    echo "   類型: $type"
                    echo "   長度: $bits bits"
                    echo "   指紋: $fingerprint"
                fi
                
                # 顯示公鑰內容前 50 字元
                local pub_preview=$(head -1 "$pub_file" 2>/dev/null | cut -c1-50)
                if [[ -n "$pub_preview" ]]; then
                    echo "   公鑰: ${pub_preview}..."
                fi
            else
                # 嘗試從私鑰獲取資訊
                key_info=$(ssh-keygen -yf "$key_file" 2>/dev/null | ssh-keygen -lf - 2>/dev/null)
                if [[ -n "$key_info" ]]; then
                    local bits=$(echo "$key_info" | awk '{print $1}')
                    local fingerprint=$(echo "$key_info" | awk '{print $2}')
                    local type=$(echo "$key_info" | awk '{print $4}' | tr -d '()')
                    echo "   類型: $type"
                    echo "   長度: $bits bits"
                    echo "   指紋: $fingerprint"
                    echo "   狀態: ⚠️  無對應公鑰檔案"
                fi
            fi
        fi
        
        # 檢查金鑰是否在 SSH Agent 中
        if command -v ssh-add >/dev/null 2>&1 && ssh-add -l >/dev/null 2>&1; then
            local key_loaded=""
            if [[ -f "$pub_file" ]]; then
                key_loaded=$(ssh-add -l 2>/dev/null | grep -q "$(ssh-keygen -lf "$pub_file" 2>/dev/null | awk '{print $2}')" && echo "是" || echo "否")
            else
                key_loaded="無法檢查"
            fi
            echo "   已加載到 SSH Agent: $key_loaded"
        fi
        
        # 分析用途
        case "$filename" in
            *github*|*git*)
                echo "   用途: 🐙 Git/GitHub"
                ;;
            *aws*|*ec2*|*.pem)
                echo "   用途: ☁️  AWS/雲端服務"
                ;;
            id_rsa|id_ed25519|id_ecdsa)
                echo "   用途: 🔧 系統預設金鑰"
                ;;
            *)
                echo "   用途: 🖥️  一般伺服器"
                ;;
        esac
        
        echo
    done
    
    if [[ $key_count -gt 0 ]]; then
        echo "共找到 $key_count 個 SSH 金鑰"
        echo
        echo "💡 使用建議:"
        echo "• 確保私鑰權限為 600"
        echo "• 定期檢查不再使用的金鑰"
        echo "• 重要金鑰建議設定 passphrase"
        echo "• 可使用 ssh-add 將金鑰加載到 SSH Agent"
    fi
}

export_public_keys() {
    echo "=== 公鑰文檔生成 ==="
    echo "(輸入 'cancel' 或 'c' 可取消)"
    echo
    
    if [[ ! -d "$HOME/.ssh" ]]; then
        echo "SSH 目錄不存在: $HOME/.ssh"
        return
    fi
    
    # 搜尋所有公鑰檔案
    local pub_files=($(find "$HOME/.ssh" -name "*.pub" -type f 2>/dev/null | sort))
    
    if [[ ${#pub_files[@]} -eq 0 ]]; then
        echo "沒有找到任何公鑰檔案"
        return
    fi
    
    echo "找到的公鑰檔案:"
    local pub_count=0
    for pub_file in "${pub_files[@]}"; do
        ((pub_count++))
        local filename=$(basename "$pub_file" .pub)
        local key_info=$(ssh-keygen -lf "$pub_file" 2>/dev/null)
        local type="未知"
        local bits="N/A"
        
        if [[ -n "$key_info" ]]; then
            bits=$(echo "$key_info" | awk '{print $1}')
            type=$(echo "$key_info" | awk '{print $4}' | tr -d '()')
        fi
        
        echo "$pub_count) $filename ($type $bits bits)"
    done
    
    echo
    echo "請選擇操作:"
    echo "1) 選擇特定公鑰"
    echo "2) 生成所有公鑰文檔"
    echo "3) 複製單一公鑰到剪貼板"
    echo
    read -p "請選擇 (1-3): " export_choice
    if cancel_check "$export_choice"; then return; fi
    
    case "$export_choice" in
        1)
            select_and_export_key
            ;;
        2)
            export_all_keys_to_markdown
            ;;
        3)
            copy_key_to_clipboard
            ;;
        *)
            echo "無效的選擇"
            ;;
    esac
}

select_and_export_key() {
    echo
    echo "=== 選擇公鑰 ==="
    
    local pub_files=($(find "$HOME/.ssh" -name "*.pub" -type f 2>/dev/null | sort))
    
    for i in "${!pub_files[@]}"; do
        local pub_file="${pub_files[$i]}"
        local filename=$(basename "$pub_file" .pub)
        local key_info=$(ssh-keygen -lf "$pub_file" 2>/dev/null)
        local type="未知"
        local bits="N/A"
        
        if [[ -n "$key_info" ]]; then
            bits=$(echo "$key_info" | awk '{print $1}')
            type=$(echo "$key_info" | awk '{print $4}' | tr -d '()')
        fi
        
        echo "$((i+1))) $filename ($type $bits bits)"
    done
    
    echo
    read -p "請選擇公鑰編號 (1-${#pub_files[@]}): " selection
    if cancel_check "$selection"; then return; fi
    
    if [[ "$selection" =~ ^[0-9]+$ ]] && [[ $selection -ge 1 && $selection -le ${#pub_files[@]} ]]; then
        local selected_pub="${pub_files[$((selection-1))]}"
        local filename=$(basename "$selected_pub" .pub)
        
        generate_single_key_markdown "$selected_pub" "$filename"
    else
        echo "無效的選擇"
    fi
}

generate_single_key_markdown() {
    local pub_file="$1"
    local key_name="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local md_file="$HOME/.ssh/${key_name}_public_key.md"
    
    # 獲取金鑰資訊
    local key_content=$(cat "$pub_file" 2>/dev/null)
    local key_info=$(ssh-keygen -lf "$pub_file" 2>/dev/null)
    local fingerprint=""
    local type=""
    local bits=""
    
    if [[ -n "$key_info" ]]; then
        bits=$(echo "$key_info" | awk '{print $1}')
        fingerprint=$(echo "$key_info" | awk '{print $2}')
        type=$(echo "$key_info" | awk '{print $4}' | tr -d '()')
    fi
    
    # 生成 Markdown 內容
    cat > "$md_file" << EOF
# SSH 公鑰 - $key_name

**生成時間**: $timestamp  
**金鑰類型**: $type  
**金鑰長度**: $bits bits  
**指紋**: $fingerprint

## 公鑰內容

\`\`\`
$key_content
\`\`\`

## 使用方式

### GitHub 設定
1. 複製上方公鑰內容
2. 前往 GitHub > Settings > SSH and GPG keys
3. 點擊 "New SSH key"
4. 貼上公鑰內容

### 伺服器設定
\`\`\`bash
# 將公鑰添加到目標伺服器
echo "$key_content" >> ~/.ssh/authorized_keys

# 設定正確權限
chmod 600 ~/.ssh/authorized_keys
chmod 700 ~/.ssh
\`\`\`

### 連線測試
\`\`\`bash
# 測試 GitHub 連線
ssh -T git@github.com

# 測試伺服器連線
ssh -i ~/.ssh/$key_name user@hostname
\`\`\`

## 一鍵複製指令

\`\`\`bash
# macOS
cat ~/.ssh/${key_name}.pub | pbcopy

# Linux
cat ~/.ssh/${key_name}.pub | xclip -selection clipboard

# 顯示公鑰
cat ~/.ssh/${key_name}.pub
\`\`\`

---
*此文檔由 SSH 配置管理工具自動生成*
EOF
    
    echo "✅ Markdown 文檔已生成: $md_file"
    echo
    echo "📋 一鍵複製公鑰到剪貼板:"
    echo "cat '$pub_file' | pbcopy"
    echo
    
    # 直接複製到剪貼板 (macOS)
    if command -v pbcopy >/dev/null 2>&1; then
        cat "$pub_file" | pbcopy
        echo "✅ 公鑰已複製到剪貼板！"
    elif command -v xclip >/dev/null 2>&1; then
        cat "$pub_file" | xclip -selection clipboard
        echo "✅ 公鑰已複製到剪貼板！"
    else
        echo "💡 請手動複製上方公鑰內容"
    fi
    
    echo
    read -p "是否要開啟 Markdown 檔案? (y/N): " open_file
    if [[ "$open_file" =~ ^[Yy] ]]; then
        if command -v open >/dev/null 2>&1; then
            open "$md_file"
        elif command -v xdg-open >/dev/null 2>&1; then
            xdg-open "$md_file"
        else
            echo "請手動開啟: $md_file"
        fi
    fi
}

export_all_keys_to_markdown() {
    echo
    echo "=== 生成所有公鑰文檔 ==="
    
    local pub_files=($(find "$HOME/.ssh" -name "*.pub" -type f 2>/dev/null | sort))
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local md_file="$HOME/.ssh/all_public_keys.md"
    
    # 生成主文檔
    cat > "$md_file" << EOF
# SSH 公鑰集合

**生成時間**: $timestamp  
**系統**: $(uname -s) $(uname -r)  
**主機**: $(hostname)

EOF
    
    local key_count=0
    for pub_file in "${pub_files[@]}"; do
        ((key_count++))
        local filename=$(basename "$pub_file" .pub)
        local key_content=$(cat "$pub_file" 2>/dev/null)
        local key_info=$(ssh-keygen -lf "$pub_file" 2>/dev/null)
        
        local fingerprint=""
        local type=""
        local bits=""
        
        if [[ -n "$key_info" ]]; then
            bits=$(echo "$key_info" | awk '{print $1}')
            fingerprint=$(echo "$key_info" | awk '{print $2}')
            type=$(echo "$key_info" | awk '{print $4}' | tr -d '()')
        fi
        
        # 判斷用途
        local purpose="一般伺服器"
        case "$filename" in
            *github*|*git*) purpose="Git/GitHub" ;;
            *aws*|*ec2*) purpose="AWS/雲端服務" ;;
            id_rsa|id_ed25519|id_ecdsa) purpose="系統預設" ;;
        esac
        
        cat >> "$md_file" << EOF
## $key_count. $filename

**用途**: $purpose  
**類型**: $type  
**長度**: $bits bits  
**指紋**: $fingerprint

### 公鑰內容
\`\`\`
$key_content
\`\`\`

### 一鍵複製
\`\`\`bash
cat ~/.ssh/${filename}.pub | pbcopy
\`\`\`

---

EOF
    done
    
    cat >> "$md_file" << EOF

## 快速操作

### 複製所有公鑰
\`\`\`bash
# 顯示所有公鑰
find ~/.ssh -name "*.pub" -exec echo "=== {} ===" \\; -exec cat {} \\; -exec echo \\;

# 複製特定公鑰
$(for pub_file in "${pub_files[@]}"; do
    local filename=$(basename "$pub_file" .pub)
    echo "cat ~/.ssh/${filename}.pub | pbcopy  # $filename"
done)
\`\`\`

### SSH 配置範例
\`\`\`
$(for pub_file in "${pub_files[@]}"; do
    local filename=$(basename "$pub_file" .pub)
    if [[ "$filename" =~ github|git ]]; then
        echo "Host github.com"
        echo "    HostName github.com"
        echo "    User git"
        echo "    IdentityFile ~/.ssh/${filename}"
        echo ""
    fi
done)
\`\`\`

---
*此文檔包含 $key_count 個公鑰，由 SSH 配置管理工具自動生成*
EOF
    
    echo "✅ 完整公鑰文檔已生成: $md_file"
    echo "📄 包含 $key_count 個公鑰的完整說明"
    echo
    
    read -p "是否要開啟文檔? (y/N): " open_file
    if [[ "$open_file" =~ ^[Yy] ]]; then
        if command -v open >/dev/null 2>&1; then
            open "$md_file"
        elif command -v xdg-open >/dev/null 2>&1; then
            xdg-open "$md_file"
        else
            echo "請手動開啟: $md_file"
        fi
    fi
}

copy_key_to_clipboard() {
    echo
    echo "=== 複製公鑰到剪貼板 ==="
    
    local pub_files=($(find "$HOME/.ssh" -name "*.pub" -type f 2>/dev/null | sort))
    
    for i in "${!pub_files[@]}"; do
        local pub_file="${pub_files[$i]}"
        local filename=$(basename "$pub_file" .pub)
        echo "$((i+1))) $filename"
    done
    
    echo
    read -p "請選擇要複製的公鑰 (1-${#pub_files[@]}): " selection
    if cancel_check "$selection"; then return; fi
    
    if [[ "$selection" =~ ^[0-9]+$ ]] && [[ $selection -ge 1 && $selection -le ${#pub_files[@]} ]]; then
        local selected_pub="${pub_files[$((selection-1))]}"
        local filename=$(basename "$selected_pub" .pub)
        
        if command -v pbcopy >/dev/null 2>&1; then
            cat "$selected_pub" | pbcopy
            echo "✅ $filename 公鑰已複製到剪貼板！"
        elif command -v xclip >/dev/null 2>&1; then
            cat "$selected_pub" | xclip -selection clipboard
            echo "✅ $filename 公鑰已複製到剪貼板！"
        else
            echo "📋 請手動複製以下公鑰內容:"
            echo "$(cat "$selected_pub")"
        fi
        
        echo
        echo "💡 現在可以直接貼到 GitHub SSH Keys 或伺服器的 authorized_keys"
    else
        echo "無效的選擇"
    fi
}

check_fix_pem() {
    echo "=== PEM / 私鑰格式檢核與修正 ==="
    echo "(輸入 'cancel' 或 'c' 可取消)"
    echo
    echo "常見問題：Windows 傳輸或解壓造成 CRLF 換行、檔尾缺換行、權限過寬，"
    echo "會讓 ssh 報 'invalid format' 或 'bad permissions'。"
    echo

    # 選擇金鑰來源
    local key_file=""
    echo "請選擇金鑰來源:"
    echo "1) 從 ~/.ssh 既有金鑰選擇"
    echo "2) 手動輸入金鑰路徑 (可在 ~/.ssh 之外)"
    echo
    read -p "請選擇 (1-2): " src_choice
    if cancel_check "$src_choice"; then return; fi

    case "$src_choice" in
        1)
            local key_files=($(find "$HOME/.ssh" -type f \( -name "id_*" -o -name "*_rsa" -o -name "*_ed25519" -o -name "*_ecdsa" -o -name "*.pem" \) ! -name "*.pub" 2>/dev/null | sort))
            if [[ ${#key_files[@]} -eq 0 ]]; then
                echo "沒有找到任何金鑰檔案"
                return
            fi
            for i in "${!key_files[@]}"; do
                echo "$((i+1))) $(basename "${key_files[$i]}")"
            done
            echo
            read -p "請選擇金鑰編號 (1-${#key_files[@]}): " sel
            if cancel_check "$sel"; then return; fi
            if [[ "$sel" =~ ^[0-9]+$ ]] && [[ $sel -ge 1 && $sel -le ${#key_files[@]} ]]; then
                key_file="${key_files[$((sel-1))]}"
            else
                echo "無效的選擇"
                return
            fi
            ;;
        2|"")
            read -p "金鑰檔案路徑: " key_file
            if cancel_check "$key_file"; then return; fi
            # 展開 ~ 符號
            key_file="${key_file/#\~/$HOME}"
            ;;
        *)
            echo "無效的選擇"
            return
            ;;
    esac

    if [[ -z "$key_file" || ! -f "$key_file" ]]; then
        echo "❌ 檔案不存在: $key_file"
        return
    fi

    echo
    echo "🔍 檢核中: $key_file"
    echo "----------------------------------------"

    local issues=0
    local has_crlf=false
    local no_final_newline=false
    local bad_perms=false

    # 1) 是否為私鑰 / 特殊格式判斷
    local first_line=$(head -1 "$key_file" 2>/dev/null)
    if [[ "$first_line" == *"PuTTY-User-Key-File"* ]]; then
        echo "⚠️  這是 PuTTY (.ppk) 格式，OpenSSH 無法直接使用"
        echo "   請先轉換: puttygen '$key_file' -O private-openssh -o key_openssh.pem"
        return
    fi
    if [[ "$first_line" != *"PRIVATE KEY"* ]]; then
        echo "⚠️  開頭不是私鑰標記 (應為 BEGIN ... PRIVATE KEY)"
        echo "   目前開頭: $first_line"
        echo "   這可能是公鑰或非金鑰檔案，仍可繼續檢查換行/權限"
    else
        echo "✅ 私鑰標記: $first_line"
    fi

    # 2) CRLF 檢查
    if LC_ALL=C grep -q $'\r' "$key_file" 2>/dev/null; then
        echo "❌ 含 CRLF (Windows 換行) — 會導致 invalid format"
        has_crlf=true
        ((issues++))
    else
        echo "✅ 換行格式: 純 LF"
    fi

    # 3) 檔尾換行
    if [[ -n "$(tail -c1 "$key_file")" ]]; then
        echo "❌ 檔尾缺少換行 — 部分 OpenSSH 版本會判為 invalid format"
        no_final_newline=true
        ((issues++))
    else
        echo "✅ 檔尾換行: 正常"
    fi

    # 4) 權限
    local perms=$(stat -f "%Lp" "$key_file" 2>/dev/null)
    if [[ "$perms" == "600" || "$perms" == "400" ]]; then
        echo "✅ 權限: $perms (安全)"
    else
        echo "❌ 權限: $perms — 過寬，ssh 會拒用 (應為 600)"
        bad_perms=true
        ((issues++))
    fi

    # 5) 嘗試解析 (以空 passphrase 嘗試，避免卡在密碼輸入)
    local parse_err=$(ssh-keygen -y -P "" -f "$key_file" 2>&1 >/dev/null)
    if [[ -z "$parse_err" ]]; then
        echo "✅ 可被 ssh-keygen 解析"
    elif echo "$parse_err" | grep -qi "passphrase"; then
        echo "🔒 金鑰有 passphrase 保護 (格式正常，需密碼才能解析)"
    else
        echo "❌ 目前無法解析: $(echo "$parse_err" | head -1)"
        echo "   (若上方有 CRLF/檔尾問題，修正後通常即可解析)"
    fi

    echo "----------------------------------------"

    if [[ $issues -eq 0 ]]; then
        echo "🎉 未發現格式問題，無需修正"
        return
    fi

    echo "共發現 $issues 個問題"
    echo
    read -p "是否備份並自動修正? (y/N/cancel): " confirm
    if cancel_check "$confirm"; then return; fi
    if [[ ! "$confirm" =~ ^[Yy] ]]; then
        echo "已取消修正"
        return
    fi

    # 備份 (沿用工具的 .backup.時間戳 慣例)
    local backup_file="${key_file}.backup.$(date +%Y%m%d_%H%M%S)"
    cp "$key_file" "$backup_file"
    echo "✅ 已備份: $backup_file"

    # 修正 CRLF + 檔尾換行
    if [[ "$has_crlf" == true || "$no_final_newline" == true ]]; then
        local tmp=$(mktemp)
        tr -d '\r' < "$key_file" > "$tmp"          # 去除 CR
        if [[ -n "$(tail -c1 "$tmp")" ]]; then      # 補檔尾換行
            printf '\n' >> "$tmp"
        fi
        cat "$tmp" > "$key_file"
        rm -f "$tmp"
        echo "✅ 已修正換行格式 (CRLF→LF、補檔尾換行)"
    fi

    # 修正權限
    if [[ "$bad_perms" == true ]]; then
        chmod 600 "$key_file"
        echo "✅ 已修正權限為 600"
    fi

    # 重新驗證
    echo
    echo "🔍 重新驗證..."
    local re_err=$(ssh-keygen -y -P "" -f "$key_file" 2>&1 >/dev/null)
    if [[ -z "$re_err" ]]; then
        echo "✅ 修正完成，金鑰格式正確，可正常使用"
    elif echo "$re_err" | grep -qi "passphrase"; then
        echo "✅ 格式已修正 (金鑰有 passphrase 保護，屬正常)"
    else
        echo "⚠️  仍無法解析: $(echo "$re_err" | head -1)"
        echo "   可能是金鑰內容本身損壞，原檔已備份於: $backup_file"
    fi
}

manage_ssh_keys() {
    echo "=== SSH 金鑰管理 ==="
    echo "(輸入 'cancel' 或 'c' 可取消)"
    echo
    echo "請選擇操作:"
    echo "1) 列出現有金鑰"
    echo "2) 生成新金鑰"
    echo "3) 公鑰文檔"
    echo "4) PEM 金鑰檢核與修正"
    echo
    read -p "請選擇 (1-4): " key_action
    if cancel_check "$key_action"; then return; fi

    case "$key_action" in
        1|"")
            list_ssh_keys
            ;;
        2)
            generate_ssh_key
            ;;
        3)
            export_public_keys
            ;;
        4)
            check_fix_pem
            ;;
        *)
            echo "無效的選擇"
            ;;
    esac
}

generate_ssh_key() {
    echo "=== 生成 SSH 金鑰 ==="
    echo "(輸入 'cancel' 或 'c' 可隨時取消)"
    echo
    
    echo "請選擇金鑰類型:"
    echo "1) ED25519 (推薦) - 現代加密，安全性高"
    echo "2) RSA 4096 - 廣泛支援，相容性好" 
    echo "3) RSA 2048 - 標準 RSA"
    echo
    read -p "請選擇金鑰類型 (1-3): " key_type_choice
    if cancel_check "$key_type_choice"; then return; fi
    
    local key_type=""
    local key_size=""
    local key_ext=""
    
    case "$key_type_choice" in
        1|"")
            key_type="ed25519"
            key_ext="ed25519"
            echo "已選擇: ED25519 (推薦)"
            ;;
        2)
            key_type="rsa"
            key_size="4096"
            key_ext="rsa"
            echo "已選擇: RSA 4096"
            ;;
        3)
            key_type="rsa" 
            key_size="2048"
            key_ext="rsa"
            echo "已選擇: RSA 2048"
            ;;
        *)
            echo "無效選擇，使用預設 ED25519"
            key_type="ed25519"
            key_ext="ed25519"
            ;;
    esac
    
    echo
    read -p "金鑰用途描述 (如 github, work-server): " purpose
    if cancel_check "$purpose"; then return; fi
    if [[ -z "$purpose" ]]; then
        purpose="default"
    fi
    
    read -p "Email 註解 (選填): " email_comment
    if cancel_check "$email_comment"; then return; fi
    
    # 生成檔名
    local filename="id_${key_ext}"
    if [[ "$purpose" != "default" ]]; then
        filename="${purpose}_${key_ext}"
    fi
    
    local key_path="$HOME/.ssh/$filename"
    
    # 檢查檔案是否已存在
    if [[ -f "$key_path" ]]; then
        echo
        echo "⚠️  金鑰檔案已存在: $key_path"
        read -p "是否覆蓋現有金鑰? (y/N/cancel): " overwrite
        if cancel_check "$overwrite"; then return; fi
        if [[ ! "$overwrite" =~ ^[Yy] ]]; then
            echo "已取消生成"
            return
        fi
    fi
    
    echo
    echo "=== 確認金鑰生成設定 ==="
    echo "金鑰類型: $key_type"
    [[ -n "$key_size" ]] && echo "金鑰長度: $key_size"
    echo "用途描述: $purpose"
    [[ -n "$email_comment" ]] && echo "Email 註解: $email_comment"
    echo "儲存路徑: $key_path"
    echo "公鑰路徑: ${key_path}.pub"
    echo
    
    read -p "確認生成此金鑰? (y/N/cancel): " confirm
    if cancel_check "$confirm"; then return; fi
    
    if [[ "$confirm" =~ ^[Yy] ]]; then
        echo
        echo "🔐 正在生成 SSH 金鑰..."
        
        # 準備 ssh-keygen 參數
        local comment=""
        if [[ -n "$email_comment" ]]; then
            comment="$email_comment"
        else
            comment="${purpose}@$(hostname)"
        fi
        
        # 生成金鑰
        mkdir -p "$HOME/.ssh"
        
        if [[ "$key_type" == "ed25519" ]]; then
            ssh-keygen -t ed25519 -f "$key_path" -C "$comment" -N ""
        else
            ssh-keygen -t rsa -b "$key_size" -f "$key_path" -C "$comment" -N ""
        fi
        
        if [[ $? -eq 0 ]]; then
            # 設定正確權限
            chmod 600 "$key_path"
            chmod 644 "${key_path}.pub"
            
            echo "✅ SSH 金鑰生成成功！"
            echo
            echo "📁 檔案位置:"
            echo "   私鑰: $key_path"
            echo "   公鑰: ${key_path}.pub"
            echo
            echo "🔑 公鑰內容:"
            echo "$(cat "${key_path}.pub")"
            echo
            echo "💡 使用說明:"
            case "$purpose" in
                *github*|*git*)
                    echo "• 複製上方公鑰內容到 GitHub SSH Keys 設定"
                    echo "• 測試連線: ssh -T git@github.com"
                    ;;
                *)
                    echo "• 將公鑰內容添加到目標伺服器的 ~/.ssh/authorized_keys"
                    echo "• 使用此金鑰: ssh -i $key_path user@hostname"
                    ;;
            esac
            echo
            
            # 詢問是否要添加到 SSH 配置
            if [[ "$purpose" =~ github|git ]]; then
                read -p "是否要為此金鑰添加 SSH 主機配置? (y/N): " add_config
                if [[ "$add_config" =~ ^[Yy] ]]; then
                    echo "請稍後使用「新增主機」功能添加 SSH 配置"
                fi
            fi
        else
            echo "❌ 金鑰生成失敗"
        fi
    else
        echo "已取消生成"
    fi
}

select_host_to_modify() {
    echo
    echo "=== 選擇要修改的主機 ==="
    echo "(輸入 'cancel' 或 'c' 可取消)"
    
    if [[ ! -f "$SSH_CONFIG_FILE" ]]; then
        echo "SSH 配置文件不存在"
        return 1
    fi
    
    local hosts=()
    local host_count=0
    
    while IFS= read -r line; do
        if [[ "$line" =~ ^[Hh]ost[[:space:]]+ ]]; then
            local host_name=$(echo "$line" | sed 's/^[Hh]ost[[:space:]]*//')
            hosts+=("$host_name")
            ((host_count++))
            echo "$host_count) $host_name"
        fi
    done < "$SSH_CONFIG_FILE"
    
    if [[ $host_count -eq 0 ]]; then
        echo "沒有找到任何主機配置"
        return 1
    fi
    
    echo
    echo -n "請選擇主機編號 (1-$host_count): "
    read selection
    if cancel_check "$selection"; then return 1; fi
    
    if [[ "$selection" =~ ^[0-9]+$ ]] && [[ $selection -ge 1 && $selection -le $host_count ]]; then
        local selected_host="${hosts[$((selection-1))]}"
        update_host "$selected_host"
        return 0
    else
        echo "無效的選擇"
        return 1
    fi
}

select_host_to_delete() {
    echo
    echo "=== 選擇要刪除的主機 ==="
    echo "(輸入 'cancel' 或 'c' 可取消)"
    
    if [[ ! -f "$SSH_CONFIG_FILE" ]]; then
        echo "SSH 配置文件不存在"
        return 1
    fi
    
    local hosts=()
    local host_count=0
    
    while IFS= read -r line; do
        if [[ "$line" =~ ^[Hh]ost[[:space:]]+ ]]; then
            local host_name=$(echo "$line" | sed 's/^[Hh]ost[[:space:]]*//')
            hosts+=("$host_name")
            ((host_count++))
            echo "$host_count) $host_name"
        fi
    done < "$SSH_CONFIG_FILE"
    
    if [[ $host_count -eq 0 ]]; then
        echo "沒有找到任何主機配置"
        return 1
    fi
    
    echo
    echo -n "請選擇主機編號 (1-$host_count): "
    read selection
    if cancel_check "$selection"; then return 1; fi
    
    if [[ "$selection" =~ ^[0-9]+$ ]] && [[ $selection -ge 1 && $selection -le $host_count ]]; then
        local selected_host="${hosts[$((selection-1))]}"
        delete_host "$selected_host"
        return 0
    else
        echo "無效的選擇"
        return 1
    fi
}

main() {
    while true; do
        show_banner
        show_menu
        
        read choice
        
        case "$choice" in
            1)
                show_banner
                list_hosts
                pause_continue
                ;;
            2)
                show_banner
                add_host
                pause_continue
                ;;
            3)
                show_banner
                select_host_to_modify
                pause_continue
                ;;
            4)
                show_banner
                select_host_to_delete
                pause_continue
                ;;
            5)
                show_banner
                backup_config
                pause_continue
                ;;
            6)
                show_banner
                restore_config
                pause_continue
                ;;
            7)
                show_banner
                test_connection
                pause_continue
                ;;
            8|8a|8b|8c|8d)
                show_banner
                if [[ "$choice" == "8a" ]]; then
                    list_ssh_keys
                elif [[ "$choice" == "8b" ]]; then
                    generate_ssh_key
                elif [[ "$choice" == "8c" ]]; then
                    export_public_keys
                elif [[ "$choice" == "8d" ]]; then
                    check_fix_pem
                else
                    manage_ssh_keys
                fi
                pause_continue
                ;;
            9)
                clear
                echo "感謝使用 SSH 配置管理工具！"
                echo "再見！"
                exit 0
                ;;
            *)
                echo "無效的選擇，請輸入 1-9"
                sleep 1
                ;;
        esac
    done
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi