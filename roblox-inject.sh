cat << 'EOF' > roblox-inject.sh
#!/data/data/com.termux/files/usr/bin/bash
# ROBLOX COOKIE INJECTOR — Root Required (v2.0 Menu)

RED='\033[0;31m'; GRN='\033[0;32m'; YLW='\033[1;33m'; CYN='\033[0;36m'; NC='\033[0m'

echo -e "${CYN}"
echo "╔════════════════════════════════════════╗"
echo "║   ROBLOX COOKIE INJECTOR - AUTO MENU   ║"
echo "╚════════════════════════════════════════╝"
echo -e "${NC}"

ROOT_EXEC() {
    if [ "$(id -u)" = "0" ]; then eval "$@"; else su -c "$@"; fi
}

echo -e "${YLW}[1/5] Kiểm tra root...${NC}"
if ! ROOT_EXEC "id" 2>/dev/null | grep -q "uid=0"; then
    echo -e "${RED}❌ Không có root.${NC}"; exit 1
fi
echo -e "${GRN}✅ Root OK${NC}"

echo -e "\n${YLW}[2/5] Cài dependencies...${NC}"
for p in curl jq sqlite; do pkg install -y "$p" >/dev/null 2>&1; done
echo -e "${GRN}✅ OK${NC}"

echo -e "\n${YLW}[3/5] Chọn tài khoản${NC}"

COOKIE=""
if [ -f "cookies.txt" ]; then
    echo -e "${CYN}Danh sách tài khoản có sẵn:${NC}"
    awk -F'|' '{print "  " NR". " $1}' cookies.txt
    
    echo -n "Nhập số thứ tự để chọn (hoặc nhấn Enter để nhập tay): "
    read -r CHOICE < /dev/tty
    
    if [[ "$CHOICE" =~ ^[0-9]+$ ]]; then
        COOKIE=$(sed -n "${CHOICE}p" cookies.txt | cut -d'|' -f2-)
        echo -e "${GRN}Đã chọn cookie số $CHOICE.${NC}"
    fi
fi

if [ -z "$COOKIE" ]; then
    echo -e "${YLW}Không chọn từ danh sách. Hãy dán cookie vào đây:${NC}"
    read -e -p "Dán cookie: " COOKIE < /dev/tty
fi

COOKIE=$(printf '%s' "$COOKIE" | tr -d '\r\n' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
[ -z "$COOKIE" ] && { echo -e "${RED}❌ Cookie trống.${NC}"; exit 1; }

echo -e "\n${YLW}[4/5] Xác thực...${NC}"
RESP=$(curl -s -m 20 -w "\n%{http_code}" \
    -H "Cookie: .ROBLOSECURITY=$COOKIE" \
    -H "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64)" \
    "https://users.roblox.com/v1/users/authenticated")
CODE=$(echo "$RESP" | tail -n1)
BODY=$(echo "$RESP" | sed '$d')

[ "$CODE" != "200" ] && { echo -e "${RED}❌ Cookie sai hoặc đã chết (HTTP $CODE)${NC}"; exit 1; }
UNAME=$(echo "$BODY" | jq -r '.name // "?"')
UID_=$(echo "$BODY" | jq -r '.id   // "?"')
echo -e "${GRN}✅ Hợp lệ: $UNAME (ID: $UID_)${NC}"

echo -e "\n${YLW}[5/5] Inject...${NC}"
PKG="com.roblox.client"; DATA="/data/data/$PKG"
ROOT_EXEC "test -d $DATA" || { echo -e "${RED}❌ Chưa cài Roblox.${NC}"; exit 1; }

ROOT_EXEC "am force-stop $PKG"; sleep 1
DB="$DATA/app_webview/Default/Cookies"
ROOT_EXEC "test -f $DB" || { echo -e "${RED}❌ Mở Roblox 1 lần rồi chạy lại.${NC}"; exit 1; }

BAK="/sdcard/roblox_cookies_$(date +%s).db"
ROOT_EXEC "cp $DB $BAK" && echo -e "${GRN}• Backup: $BAK${NC}"

HEADER=$(ROOT_EXEC "head -c 15 $DB")
if [ "$HEADER" != "SQLite format 3" ]; then
    echo -e "${RED}❌ Cookie DB bị mã hoá — không inject được.${NC}"
    echo -e "${YLW}Dùng Reconnect Pro hoặc Android cũ hơn.${NC}"; exit 2
fi

NOW=$(($(date +%s) + 11644473600)); EXP=$((NOW + 31536000))
NOW_US=$((NOW * 1000000)); EXP_US=$((EXP * 1000000))

SQL="DELETE FROM cookies WHERE host_key LIKE '%roblox%';
INSERT INTO cookies (creation_utc,host_key,name,value,path,expires_utc,is_secure,is_httponly,last_access_utc,has_expires,is_persistent,priority,samesite)
VALUES ($NOW_US,'.roblox.com','.ROBLOSECURITY','$COOKIE','/',$EXP_US,1,1,$NOW_US,1,1,1,0);"

ROOT_EXEC "sqlite3 '$DB' \"$SQL\"" 2>/dev/null \
  && echo -e "${GRN}✅ Inject xong! Mở Roblox để kiểm tra.${NC}" \
  || { echo -e "${RED}❌ Ghi DB lỗi. Backup: $BAK${NC}"; exit 3; }
EOF