#!/bin/sh
set -eu

# ── Constants ────────────────────────────────────────────────────────────────
REPO="shiyi-log/MTProxyL"
# Панель живёт в репозитории MTProxyL, но выпускается отдельно — её релизы
# помечаются собственным префиксом тега.
RELEASE_TAG_PREFIX="mtproxyl-panel-v"
BINARY_NAME="mtproxyl-panel"
SERVICE_NAME="mtproxyl-panel"
SYSTEM_USER="mtproxyl-panel"
BIN_DIR="/usr/local/bin"
PANEL_BINARY_PATH="${BIN_DIR}/${BINARY_NAME}"
CONFIG_DIR="/etc/mtproxyl-panel"
CONFIG_FILE="${CONFIG_DIR}/config.toml"
DATA_DIR="/var/lib/mtproxyl-panel"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
SUDOERS_FILE="/etc/sudoers.d/${SERVICE_NAME}"
MTPROXYL_SUDOERS_FILE="/etc/sudoers.d/${SERVICE_NAME}-mtproxyl"
MTPROXYL_SCRIPT="/opt/mtproxyl/mtproxyl.sh"
MTPROXYL_INSTALL_DIR="/opt/mtproxyl"
LEGACY_BIN_DIR="/opt/bin/telemt"
LEGACY_CONFIG_DIR="/opt/etc/mtproxyl-panel"

# Conventional installation paths with a non-root service user

# ── Utilities ────────────────────────────────────────────────────────────────
say()  { printf '[信息]  %s\n' "$*"; }
die()  { printf '[错误] %s\n' "$*" >&2; exit 1; }

# В Ubuntu 26+ sudo по умолчанию — sudo-rs, и его visudo не принимает
# wildcard в аргументах команд, на которых держатся здешние правила.
hint_sudo_rs_wildcards() {
  say "如果上面出现 'wildcards are not allowed in command arguments'："
  say "  当前使用的是 sudo-rs（Ubuntu 26+ 的新实现），其 visudo 暂不"
  say "  支持 sudoers 命令参数中的 * 通配符。"
  say "  请切换回传统 sudo 后重试安装："
  say "    sudo update-alternatives --set sudo /usr/bin/sudo.ws"
}

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  SUDO="sudo"
fi

write_root() {
  $SUDO tee "$1" >/dev/null
}

TEMP_DIR=""
cleanup() {
  if [ -n "$TEMP_DIR" ] && [ -d "$TEMP_DIR" ]; then
    rm -rf -- "$TEMP_DIR"
  fi
}
trap cleanup EXIT INT TERM

ensure_temp_dir() {
  if [ -z "$TEMP_DIR" ]; then
    TEMP_DIR=$(mktemp -d)
  fi
}

command_path() {
  _path=$(command -v "$1" 2>/dev/null || true)
  [ -n "$_path" ] || die "找不到命令 '$1'。请安装后重试。"
  echo "$_path"
}

toml_value() {
  _file="$1"
  _section="$2"
  _key="$3"
  awk -v section="[$_section]" -v key="$_key" '
    /^[[:space:]]*#/ { next }
    /^[[:space:]]*\[[^[]/ {
      in_section = ($0 == section)
      next
    }
    in_section {
      line = $0
      sub(/[[:space:]]*#.*/, "", line)
      split(line, parts, "=")
      current_key = parts[1]
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", current_key)
      if (current_key == key) {
        value = substr(line, index(line, "=") + 1)
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", value)
        # Одинарные кавычки в TOML — такая же строка, как двойные (литеральная).
        # Мы их не пишем, но конфиг правят и руками, а неснятая кавычка потом
        # уезжает в sudoers, и visudo отвергает файл целиком.
        gsub(/^"|"$/, "", value)
        gsub(/^'"'"'|'"'"'$/, "", value)
        print value
        exit
      }
    }
  ' "$_file"
}

# ── Architecture ─────────────────────────────────────────────────────────────
detect_arch() {
  _arch=$(uname -m)
  case "$_arch" in
    x86_64)  echo "x86_64"  ;;
    aarch64) echo "aarch64" ;;
    *)       die "不支持的架构：$_arch" ;;
  esac
}

# ── Telemt binary location ───────────────────────────────────────────────────
detect_telemt() {
  # Свой бинарник MTProxyL ищем первым только в режиме Manager: в Reanimator
  # цель чужая, и подсунуть вместо неё движок менеджера нельзя.
  _own_first=""
  [ "${MTPROXYL_MODE_DETECTED:-}" = "manager" ] && _own_first="$MTPROXYL_INSTALL_DIR/engine/mtproxyl-telemt"
  for _candidate in \
    $_own_first \
    "$BIN_DIR/telemt" \
    "$LEGACY_BIN_DIR/telemt" \
    /bin/telemt \
    /usr/bin/telemt \
    /usr/local/bin/telemt; do
    if [ -x "$_candidate" ]; then
      echo "$_candidate"
      return
    fi
  done
  echo "/bin/telemt"
}

# Имя systemd-службы движка. Оно не всегда "telemt": установки бывают под
# разными именами, а панель по этому имени перезапускает движок — ошибиться
# здесь значит получить нерабочую кнопку перезапуска.
detect_telemt_service() {
  _units="telemt mtproxy-telemt telemt-server"
  [ "${MTPROXYL_MODE_DETECTED:-}" = "manager" ] && _units="mtproxyl-telemt $_units"
  for _unit in $_units; do
    if systemctl list-unit-files "${_unit}.service" 2>/dev/null | grep -q "^${_unit}.service"; then
      echo "$_unit"
      return
    fi
  done
  echo ""
}

# Слушает ли кто-нибудь порт. Коды: 0 — да, 1 — нет, 2 — проверить нечем.
# Последние два путать нельзя: без ss и netstat это не «порт закрыт».
port_is_listening() {
  _p="$1"
  if command -v ss >/dev/null 2>&1; then
    ss -ltn 2>/dev/null | awk '{print $4}' | grep -qE "[:.]${_p}\$" && return 0
    return 1
  fi
  if command -v netstat >/dev/null 2>&1; then
    netstat -ltn 2>/dev/null | awk '{print $4}' | grep -qE "[:.]${_p}\$" && return 0
    return 1
  fi
  # Ни ss, ни netstat — пробуем подключиться. curl отдаёт код 7 именно на
  # «соединение не установлено», а любой ответ означает, что порт занят.
  if command -v curl >/dev/null 2>&1; then
    curl -s -o /dev/null --max-time 3 --connect-timeout 2 --noproxy '*' \
      "http://127.0.0.1:${_p}/" 2>/dev/null
    [ "$?" -eq 7 ] && return 1
    return 0
  fi
  return 2
}

# Работает ли движок вообще: в режиме менеджера это контейнер Docker, иначе
# systemd-служба. Нужно, чтобы сказать «включите движок», а не просто
# «API не отвечает».
engine_looks_running() {
  if [ "$MTPROXYL_MODE_DETECTED" = "manager" ]; then
    # В Manager движок бывает и контейнером, и службой MTProxyL-Telemt —
    # что именно, говорит сам MTProxyL в 'mode --json'.
    if [ "${LOG_KIND_DETECTED:-docker}" = "service" ]; then
      command -v systemctl >/dev/null 2>&1 || return 2
      $SUDO systemctl is-active --quiet "${LOG_TARGET_DETECTED:-mtproxyl-telemt}" 2>/dev/null && return 0
      return 1
    fi
    command -v docker >/dev/null 2>&1 || return 2
    $SUDO docker ps --format '{{.Names}}' 2>/dev/null | grep -qx "mtproxyl" && return 0
    return 1
  fi
  [ -n "${TELEMT_SERVICE:-}" ] || return 2
  command -v systemctl >/dev/null 2>&1 || return 2
  $SUDO systemctl is-active --quiet "$TELEMT_SERVICE" 2>/dev/null && return 0
  return 1
}

# Живой ли API по указанному адресу. Проверяем до записи конфига: иначе
# неверный адрес всплывёт только пустым дашбордом после установки.
probe_telemt_api() {
  _url="$1"
  _auth="$2"
  command -v curl >/dev/null 2>&1 || return 0  # нечем проверить — не мешаем
  if [ -n "$_auth" ]; then
    _body=$(curl -fsS --max-time 4 --connect-timeout 2 --noproxy '*' \
      -H "Authorization: $_auth" "${_url%/}/v1/health" 2>/dev/null) || return 1
  else
    _body=$(curl -fsS --max-time 4 --connect-timeout 2 --noproxy '*' \
      "${_url%/}/v1/health" 2>/dev/null) || return 1
  fi
  # Движок отвечает конвертом {"ok":true,"data":{...}}; довольно самого факта
  # валидного ответа — версии отличаются составом полей.
  case "$_body" in
    *'"ok"'*|*'"status"'*) return 0 ;;
    *) return 1 ;;
  esac
}

# ── Install helper ───────────────────────────────────────────────────────────
install_binary() {
  _src="$1"
  _dst="$2"
  $SUDO install -m 0755 "$_src" "$_dst"
}

# ── Create system user ───────────────────────────────────────────────────────
create_system_user() {
  if id "$SYSTEM_USER" >/dev/null 2>&1; then
    say "系统用户 '$SYSTEM_USER' 已存在"
  else
    $SUDO useradd --system --shell /usr/sbin/nologin --home /nonexistent "$SYSTEM_USER" 2>/dev/null \
      || $SUDO adduser --system --shell /usr/sbin/nologin --home /nonexistent --disabled-password "$SYSTEM_USER" 2>/dev/null \
      || die "无法创建用户 '$SYSTEM_USER'。请手动创建后重试。"
    say "已创建系统用户 '$SYSTEM_USER'"
  fi
}

# ── Join telemt group for config access ─────────────────────────────────────
join_telemt_group() {
  _telemt_group=""
  # Detect telemt group from its config directory
  if [ -d "/etc/telemt" ]; then
    _telemt_group=$(stat -c '%G' /etc/telemt 2>/dev/null || true)
  fi
  # Fallback: check if 'telemt' group exists directly
  if [ -z "$_telemt_group" ] || [ "$_telemt_group" = "root" ]; then
    if command -v getent >/dev/null 2>&1; then
      getent group telemt >/dev/null 2>&1 && _telemt_group="telemt"
    elif grep -q "^telemt:" /etc/group 2>/dev/null; then
      _telemt_group="telemt"
    fi
  fi

  if [ -n "$_telemt_group" ] && [ "$_telemt_group" != "root" ]; then
    if id -nG "$SYSTEM_USER" 2>/dev/null | tr ' ' '\n' | grep -qx "$_telemt_group"; then
      say "用户 '$SYSTEM_USER' 已在组 '$_telemt_group' 中"
    else
      $SUDO usermod -aG "$_telemt_group" "$SYSTEM_USER" 2>/dev/null \
        || $SUDO adduser "$SYSTEM_USER" "$_telemt_group" 2>/dev/null \
        || { say "警告：无法将 '$SYSTEM_USER' 加入组 '$_telemt_group'，请手动添加以访问 telemt 配置"; return; }
      say "用户 '$SYSTEM_USER' 已加入组 '$_telemt_group'，可访问 telemt 配置"
    fi
  elif [ "$MTPROXYL_MODE_DETECTED" = "manager" ]; then
    # В режиме Manager движок наш: ни группы telemt, ни её конфига на хосте
    # нет и быть не должно. Панель читает конфиг через CLI MTProxyL, а логи —
    # из контейнера либо из журнала mtproxyl-telemt.service.
    :
  else
    say "警告：找不到 telemt 组，面板将无法访问 telemt 配置"
    say "安装 telemt 后请重试，或执行：sudo usermod -aG telemt $SYSTEM_USER"
  fi
}

# ── Journal access for engine logs ──────────────────────────────────────────
# Без членства в systemd-journal журнал юнита панели не виден, причём молча:
# journalctl отдаёт пустой вывод с кодом 0.
join_journal_group() {
  _journal_group=""
  if command -v getent >/dev/null 2>&1; then
    getent group systemd-journal >/dev/null 2>&1 && _journal_group="systemd-journal"
  elif grep -q "^systemd-journal:" /etc/group 2>/dev/null; then
    _journal_group="systemd-journal"
  fi

  [ -n "$_journal_group" ] || return 0

  if id -nG "$SYSTEM_USER" 2>/dev/null | tr ' ' '\n' | grep -qx "$_journal_group"; then
      say "用户 '$SYSTEM_USER' 已在组 '$_journal_group' 中"
    return 0
  fi

  $SUDO usermod -aG "$_journal_group" "$SYSTEM_USER" 2>/dev/null \
    || $SUDO adduser "$SYSTEM_USER" "$_journal_group" 2>/dev/null \
    || { say "警告：无法将 '$SYSTEM_USER' 加入 '$_journal_group'，引擎日志将为空"; return 0; }
  say "用户 '$SYSTEM_USER' 已加入 '$_journal_group'，可读取引擎日志"
}

# ── Existing certificates ───────────────────────────────────────────────────
# Файлы на месте, домен покрыт, до истечения больше 30 дней. Наличия файла
# мало: просроченный никуда не девается, а браузер его уже не примет.
cert_is_valid() {
  _dir="$1"
  _domain="$2"
  [ -f "$_dir/fullchain.pem" ] && [ -f "$_dir/privkey.pem" ] || return 1
  command -v openssl >/dev/null 2>&1 || return 1
  $SUDO openssl x509 -in "$_dir/fullchain.pem" -noout -checkend 2592000 >/dev/null 2>&1 || return 1
  # Домен сверяем по SAN точным совпадением: поиск подстроки принял бы и
  # чужой сертификат, где наш домен — лишь часть другого имени.
  $SUDO openssl x509 -in "$_dir/fullchain.pem" -noout -text 2>/dev/null \
    | grep -oE 'DNS:[^,[:space:]]+' | cut -d: -f2 | grep -Fxq "$_domain"
}

# Копирует найденный сертификат в каталог панели и сообщает, удалось ли.
# Панель работает под своим непривилегированным пользователем и читать
# /etc/letsencrypt не может — поэтому именно копия, а не путь напрямую.
adopt_existing_cert() {
  _domain="$1"
  _src="/etc/letsencrypt/live/$_domain"
  cert_is_valid "$_src" "$_domain" || return 1

  _until=$($SUDO openssl x509 -in "$_src/fullchain.pem" -noout -enddate 2>/dev/null | cut -d= -f2)
  say "找到 $_domain 的 Let's Encrypt 证书，将使用该证书"
  [ -n "$_until" ] && say "有效期至：$_until"

  $SUDO mkdir -p "$DATA_DIR/certs"
  $SUDO install -o "$SYSTEM_USER" -g "$SYSTEM_USER" -m 0644 \
    "$_src/fullchain.pem" "$DATA_DIR/certs/panel.crt" 2>/dev/null || return 1
  $SUDO install -o "$SYSTEM_USER" -g "$SYSTEM_USER" -m 0600 \
    "$_src/privkey.pem" "$DATA_DIR/certs/panel.key" 2>/dev/null || return 1
  say "面板不需要占用 80 端口，证书续期由 certbot 完成"
  return 0
}

# Есть ли на сервере MTProxyL. Каталог /opt/mtproxyl закрыт от посторонних,
# поэтому проверка [ -x ] от обычного пользователя врёт — спрашиваем через sudo.
mtproxyl_present() {
  [ -x "$MTPROXYL_SCRIPT" ] && return 0
  $SUDO test -x "$MTPROXYL_SCRIPT" 2>/dev/null
}

port80_busy() {
  if command -v ss >/dev/null 2>&1; then
    ss -tln 2>/dev/null | awk '{print $4}' | grep -qE '(^|:|])80$'
  elif command -v netstat >/dev/null 2>&1; then
    netstat -tln 2>/dev/null | awk '{print $4}' | grep -qE '(^|:|])80$'
  else
    return 1
  fi
}

# ── Check required commands ──────────────────────────────────────────────────
check_deps() {
  for _cmd in curl tar openssl systemctl; do
    command -v "$_cmd" >/dev/null 2>&1 || die "找不到命令 '$_cmd'。请安装后重试。"
  done
  # sha256sum is optional (used for checksum verification)
  if ! command -v sha256sum >/dev/null 2>&1; then
    say "警告：找不到 sha256sum，将跳过校验和检查"
  fi
}

# ── Set up directories ──────────────────────────────────────────────────────
setup_directories() {
  say "正在创建目录……"
  $SUDO mkdir -p "$BIN_DIR"
  $SUDO mkdir -p "$CONFIG_DIR"
  $SUDO mkdir -p "$DATA_DIR/staging"
  # Сюда панель кладёт самоподписанный сертификат и кеш ACME. Приватный ключ
  # не должен читаться никем, кроме неё.
  $SUDO mkdir -p "$DATA_DIR/certs"
  $SUDO chown "$SYSTEM_USER:$SYSTEM_USER" "$CONFIG_DIR"
  $SUDO chown "$SYSTEM_USER:$SYSTEM_USER" "$DATA_DIR"
  $SUDO chown "$SYSTEM_USER:$SYSTEM_USER" "$DATA_DIR/staging"
  $SUDO chown "$SYSTEM_USER:$SYSTEM_USER" "$DATA_DIR/certs"
  $SUDO chmod 700 "$DATA_DIR/certs"
}

warn_legacy_install() {
  if [ -e "$LEGACY_BIN_DIR/$BINARY_NAME" ] || [ -d "$LEGACY_CONFIG_DIR" ]; then
    say "警告：检测到 /opt 中存在旧安装。"
    say "安装器现在使用 $PANEL_BINARY_PATH 和 $CONFIG_FILE。"
    say "确认新安装正常后，请手动删除 /opt 中的旧路径。"
  fi
}

install_sudoers_dropin() {
  _telemt_path="$1"
  _telemt_service="$2"
  _telemt_config="${3:-/etc/telemt/telemt.toml}"

  [ -n "$_telemt_path" ] || _telemt_path=$(detect_telemt)
  [ -n "$_telemt_service" ] || _telemt_service="telemt"

  _cp=$(command_path cp)
  _mv=$(command_path mv)
  _chmod=$(command_path chmod)
  _rm=$(command_path rm)
  _tee=$(command_path tee)
  _systemctl=$(command_path systemctl)
  _journalctl=$(command_path journalctl)
  # docker может отсутствовать (режим Reanimator без контейнера) — тогда
  # правило просто не пишем, а не валим установку.
  _docker=$(command -v docker 2>/dev/null || echo /usr/bin/docker)
  _visudo=$(command -v visudo 2>/dev/null || true)

  _panel_tmp="${BIN_DIR}/.${BINARY_NAME}.tmp"
  _panel_backup="${DATA_DIR}/staging/${BINARY_NAME}.bak"
  _telemt_name=$(basename "$_telemt_path")
  _telemt_dir=$(dirname "$_telemt_path")
  _telemt_tmp="${_telemt_dir}/.${_telemt_name}.tmp"
  _telemt_backup="${DATA_DIR}/staging/${_telemt_name}.bak"

  say "正在设置更新所需的 sudo 权限……"
  ensure_temp_dir
  _tmp="$TEMP_DIR/sudoers"
  cat >"$_tmp" <<EOF
$SYSTEM_USER ALL=(root) NOPASSWD: $_cp -f $PANEL_BINARY_PATH $_panel_backup
$SYSTEM_USER ALL=(root) NOPASSWD: $_cp -f $_telemt_path $_telemt_backup
$SYSTEM_USER ALL=(root) NOPASSWD: $_cp -f ${DATA_DIR}/staging/${BINARY_NAME} $_panel_tmp
$SYSTEM_USER ALL=(root) NOPASSWD: $_cp -f ${DATA_DIR}/staging/$_telemt_name $_telemt_tmp
$SYSTEM_USER ALL=(root) NOPASSWD: $_chmod 0755 $_panel_tmp
$SYSTEM_USER ALL=(root) NOPASSWD: $_chmod 0755 $_telemt_tmp
$SYSTEM_USER ALL=(root) NOPASSWD: $_mv -f $_panel_tmp $PANEL_BINARY_PATH
$SYSTEM_USER ALL=(root) NOPASSWD: $_mv -f $_telemt_tmp $_telemt_path
$SYSTEM_USER ALL=(root) NOPASSWD: $_rm -f $_panel_tmp
$SYSTEM_USER ALL=(root) NOPASSWD: $_rm -f $_telemt_tmp
$SYSTEM_USER ALL=(root) NOPASSWD: $_systemctl restart $SERVICE_NAME
$SYSTEM_USER ALL=(root) NOPASSWD: $_systemctl restart $_telemt_service
$SYSTEM_USER ALL=(root) NOPASSWD: $_systemctl start $SERVICE_NAME
$SYSTEM_USER ALL=(root) NOPASSWD: $_systemctl start $_telemt_service
$SYSTEM_USER ALL=(root) NOPASSWD: $_journalctl -u $_telemt_service -n * --no-pager -o short-iso
# Логи движка в режиме Manager лежат в контейнере Docker. Членство в группе
# docker равносильно root на хосте, поэтому вместо него — ровно эти две
# команды: чтение логов и проверка, что контейнер вообще есть.
$SYSTEM_USER ALL=(root) NOPASSWD: $_docker logs *
$SYSTEM_USER ALL=(root) NOPASSWD: $_docker ps --quiet --filter name=*
$SYSTEM_USER ALL=(root) NOPASSWD: $_journalctl -u $_telemt_service -n * --since * --no-pager -o short-iso
$SYSTEM_USER ALL=(root) NOPASSWD: $_journalctl -u $_telemt_service -f --no-pager -o short-iso
$SYSTEM_USER ALL=(root) NOPASSWD: $_journalctl -u $_telemt_service -f --since * --no-pager -o short-iso
EOF

  # Движок Manager'а можно переключить с Docker на бинарник уже после
  # установки панели — тогда логи придут из mtproxyl-telemt.service.
  if [ "$_telemt_service" != "mtproxyl-telemt" ]; then
    cat >>"$_tmp" <<EOF
$SYSTEM_USER ALL=(root) NOPASSWD: $_systemctl restart mtproxyl-telemt
$SYSTEM_USER ALL=(root) NOPASSWD: $_systemctl start mtproxyl-telemt
$SYSTEM_USER ALL=(root) NOPASSWD: $_journalctl -u mtproxyl-telemt -n * --no-pager -o short-iso
$SYSTEM_USER ALL=(root) NOPASSWD: $_journalctl -u mtproxyl-telemt -n * --since * --no-pager -o short-iso
$SYSTEM_USER ALL=(root) NOPASSWD: $_journalctl -u mtproxyl-telemt -f --no-pager -o short-iso
$SYSTEM_USER ALL=(root) NOPASSWD: $_journalctl -u mtproxyl-telemt -f --since * --no-pager -o short-iso
EOF
  fi

  # Прямая запись конфига движка нужна только без MTProxyL: с ним панель идёт
  # через 'target-config write', а тот проверяет текст и делает резервную копию.
  if [ "${MTPROXYL_ENABLED:-false}" != "true" ]; then
    printf '%s\n' "$SYSTEM_USER ALL=(root) NOPASSWD: $_tee $_telemt_config" >>"$_tmp"
  fi

  if [ -n "$_visudo" ]; then
    $SUDO "$_visudo" -cf "$_tmp" >/dev/null || { hint_sudo_rs_wildcards; die "生成的 sudoers 文件无效"; }
  fi

  $SUDO mkdir -p "$(dirname "$SUDOERS_FILE")"
  $SUDO install -m 0440 "$_tmp" "$SUDOERS_FILE"
  say "sudo 权限已安装：$SUDOERS_FILE"
}

# ── Sudoers for the MTProxyL bridge ─────────────────────────────────────────
# Отдельный drop-in: интеграция опциональна, и её снятие не должно трогать
# права на обновление.
install_mtproxyl_sudoers() {
  _script="$1"
  _install_dir="$2"

  [ -n "$_script" ] || _script="/opt/mtproxyl/mtproxyl.sh"
  [ -n "$_install_dir" ] || _install_dir="/opt/mtproxyl"

  # Пути идут в sudoers как есть, а он принимает только абсолютный путь без
  # пробелов и кавычек. Проверяем здесь: иначе visudo забракует сотню строк
  # разом, и в этом потоке не разглядеть, что виноват один ключ конфига.
  for _p in "$_script:script_path" "$_install_dir:install_dir"; do
    _v=${_p%:*}; _k=${_p##*:}
    if [ -n "$(printf '%s' "$_v" | tr -d 'A-Za-z0-9/._-')" ]; then
      die "$CONFIG_FILE 中的 mtproxyl.$_k = $_v 含有 sudoers 路径不允许的引号、空格或其他字符"
    fi
    case "$_v" in
      /*) ;;
      *) die "$CONFIG_FILE 中的 mtproxyl.$_k = $_v 必须使用绝对路径" ;;
    esac
  done

  _visudo=$(command -v visudo 2>/dev/null || true)

  say "正在设置 MTProxyL 命令所需的 sudo 权限……"
  ensure_temp_dir
  _tmp="$TEMP_DIR/sudoers-mtproxyl"

  # Разрешены только вызываемые панелью подкоманды, не `mtproxyl` целиком.
  # Арность правила не фиксируют: хвостовой `*` в sudoers жадный и допускает
  # лишние аргументы — их отбрасывает уже сам скрипт по своему каталогу.
  # env_keep обязателен: без MTPROXYL_ASSUME_YES скрипт зависнет на вопросе.
  cat >"$_tmp" <<EOF
Defaults:$SYSTEM_USER env_keep += "MTPROXYL_ASSUME_YES"

$SYSTEM_USER ALL=(root) NOPASSWD: $_script mode
$SYSTEM_USER ALL=(root) NOPASSWD: $_script mode --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script mode manager
$SYSTEM_USER ALL=(root) NOPASSWD: $_script mode reanimator remove
$SYSTEM_USER ALL=(root) NOPASSWD: $_script mode reanimator stop
$SYSTEM_USER ALL=(root) NOPASSWD: $_script mode reanimator keep
$SYSTEM_USER ALL=(root) NOPASSWD: $_script start
$SYSTEM_USER ALL=(root) NOPASSWD: $_script stop
$SYSTEM_USER ALL=(root) NOPASSWD: $_script restart
$SYSTEM_USER ALL=(root) NOPASSWD: $_script traffic --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask status --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask setup
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask apply
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask pq-install
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask settable
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask set SELFMASK_[A-Z_]* *
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask verify
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask disable
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask nginx-config show
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask nginx-config write
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask nginx-config on
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask nginx-config off
$SYSTEM_USER ALL=(root) NOPASSWD: $_script selfmask nginx-config test
$SYSTEM_USER ALL=(root) NOPASSWD: $_script web json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script web settable
$SYSTEM_USER ALL=(root) NOPASSWD: $_script web links
$SYSTEM_USER ALL=(root) NOPASSWD: $_script web set WEB_[A-Z_]* *
$SYSTEM_USER ALL=(root) NOPASSWD: $_script web enable
$SYSTEM_USER ALL=(root) NOPASSWD: $_script web disable
$SYSTEM_USER ALL=(root) NOPASSWD: $_script web mode web
$SYSTEM_USER ALL=(root) NOPASSWD: $_script web mode combined
$SYSTEM_USER ALL=(root) NOPASSWD: $_script web sync
$SYSTEM_USER ALL=(root) NOPASSWD: $_script backup
# Пользователи и настройки MTProxyL: в режиме Manager конфиг движка
# примонтирован только для чтения, менять их может лишь MTProxyL.
$SYSTEM_USER ALL=(root) NOPASSWD: $_script settings list --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script settings set [A-Z]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script settings set [A-Z]* *
$SYSTEM_USER ALL=(root) NOPASSWD: $_script secret list --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script secret add [A-Za-z0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script secret add [A-Za-z0-9]* [0-9a-fA-F]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script secret remove [A-Za-z0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script secret rotate [A-Za-z0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script secret enable [A-Za-z0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script secret disable [A-Za-z0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script secret rename [A-Za-z0-9]* [A-Za-z0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script secret setlimits [A-Za-z0-9]* * * * *
$SYSTEM_USER ALL=(root) NOPASSWD: $_script secret adtag [A-Za-z0-9]* *
$SYSTEM_USER ALL=(root) NOPASSWD: $_script dc status --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script backup list --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script backup cat mtproxyl-[0-9]*.tar.gz
$SYSTEM_USER ALL=(root) NOPASSWD: $_script restore ${_install_dir}/backups/mtproxyl-[0-9]*.tar.gz
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft status --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft settable
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft set [A-Z]* *
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft apply
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft remove
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft service
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft smart
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft drop
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft preset classic
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft preset smart
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft ios1
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft ios1-off
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft ios2
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft ios2-off
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft zapret2
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft zapret2-start
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft zapret2-stop
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft zapret2-rm
$SYSTEM_USER ALL=(root) NOPASSWD: $_script nft zapret2-wscale
$SYSTEM_USER ALL=(root) NOPASSWD: $_script geoblock list --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script geoblock add [a-z][a-z]
$SYSTEM_USER ALL=(root) NOPASSWD: $_script geoblock remove [a-z][a-z]
$SYSTEM_USER ALL=(root) NOPASSWD: $_script geoblock mode blacklist
$SYSTEM_USER ALL=(root) NOPASSWD: $_script geoblock mode whitelist
$SYSTEM_USER ALL=(root) NOPASSWD: $_script geoblock reapply
$SYSTEM_USER ALL=(root) NOPASSWD: $_script block status --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script block export
$SYSTEM_USER ALL=(root) NOPASSWD: $_script block hits --tsv
$SYSTEM_USER ALL=(root) NOPASSWD: $_script block on
$SYSTEM_USER ALL=(root) NOPASSWD: $_script block off
$SYSTEM_USER ALL=(root) NOPASSWD: $_script block action drop
$SYSTEM_USER ALL=(root) NOPASSWD: $_script block action reject
$SYSTEM_USER ALL=(root) NOPASSWD: $_script block add *
$SYSTEM_USER ALL=(root) NOPASSWD: $_script block add * *
$SYSTEM_USER ALL=(root) NOPASSWD: $_script block del *
$SYSTEM_USER ALL=(root) NOPASSWD: $_script block import - replace
$SYSTEM_USER ALL=(root) NOPASSWD: $_script block import - append
$SYSTEM_USER ALL=(root) NOPASSWD: $_script geoip status --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script geoip install
$SYSTEM_USER ALL=(root) NOPASSWD: $_script upstream list --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script upstream add [A-Za-z0-9]* * * * * * * *
$SYSTEM_USER ALL=(root) NOPASSWD: $_script upstream remove [A-Za-z0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script upstream enable [A-Za-z0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script upstream disable [A-Za-z0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script upstream test [A-Za-z0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script expert list --catalog
$SYSTEM_USER ALL=(root) NOPASSWD: $_script expert list --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script expert set [a-z]* [a-z]* * --no-apply
$SYSTEM_USER ALL=(root) NOPASSWD: $_script expert clear [a-z]* [a-z]* --no-apply
$SYSTEM_USER ALL=(root) NOPASSWD: $_script expert apply
$SYSTEM_USER ALL=(root) NOPASSWD: $_script superexpert status --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script superexpert show
$SYSTEM_USER ALL=(root) NOPASSWD: $_script superexpert write
$SYSTEM_USER ALL=(root) NOPASSWD: $_script superexpert on
$SYSTEM_USER ALL=(root) NOPASSWD: $_script superexpert off
# Конфиг цели реаниматора. Он принадлежит самой цели (у systemd-установки это
# telemt:telemt в каталоге 750), поэтому непривилегированная панель читает и
# пишет его только через MTProxyL.
$SYSTEM_USER ALL=(root) NOPASSWD: $_script target-config show
$SYSTEM_USER ALL=(root) NOPASSWD: $_script target-config write
$SYSTEM_USER ALL=(root) NOPASSWD: $_script target-config write --restart
$SYSTEM_USER ALL=(root) NOPASSWD: $_script pq-check
$SYSTEM_USER ALL=(root) NOPASSWD: $_script pq-check [A-Za-z0-9]*
# Обновление самого MTProxyL из панели. --no-restart обязателен: без него
# скрипт заканчивает работу exec в интерактивное меню.
$SYSTEM_USER ALL=(root) NOPASSWD: $_script update-check
$SYSTEM_USER ALL=(root) NOPASSWD: $_script update --no-restart
# Версия движка: список, установка и откат. Откат без аргумента — на
# предыдущую, с аргументом — на образ, который уже лежит на диске.
$SYSTEM_USER ALL=(root) NOPASSWD: $_script engine versions
$SYSTEM_USER ALL=(root) NOPASSWD: $_script engine update [A-Za-z0-9._-]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script engine rollback --yes
$SYSTEM_USER ALL=(root) NOPASSWD: $_script engine rollback [A-Za-z0-9._-]*
# Сброс накопленной статистики. Настройки и пользователи не затрагиваются.
$SYSTEM_USER ALL=(root) NOPASSWD: $_script stats --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script stats reset all
$SYSTEM_USER ALL=(root) NOPASSWD: $_script stats reset traffic
$SYSTEM_USER ALL=(root) NOPASSWD: $_script stats reset ips
$SYSTEM_USER ALL=(root) NOPASSWD: $_script stats reset orphans
$SYSTEM_USER ALL=(root) NOPASSWD: $_script stats reset user *
# Доступность из России. Проверку ведёт MTProxyL — тем же результатом
# пользуются телеграм-бот и меню, а панель только показывает и просит проверить.
$SYSTEM_USER ALL=(root) NOPASSWD: $_script availability status --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script availability details
$SYSTEM_USER ALL=(root) NOPASSWD: $_script availability check --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script availability on
$SYSTEM_USER ALL=(root) NOPASSWD: $_script availability off
$SYSTEM_USER ALL=(root) NOPASSWD: $_script availability token *
# Маршрут до Telegram через WARP. Включение уводит минуты на разведку
# эндпоинтов Cloudflare, поэтому панель зовёт его фоновой операцией.
$SYSTEM_USER ALL=(root) NOPASSWD: $_script warp status --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script warp on socks
$SYSTEM_USER ALL=(root) NOPASSWD: $_script warp on iface
$SYSTEM_USER ALL=(root) NOPASSWD: $_script warp on upstream
$SYSTEM_USER ALL=(root) NOPASSWD: $_script warp off
$SYSTEM_USER ALL=(root) NOPASSWD: $_script warp scan
$SYSTEM_USER ALL=(root) NOPASSWD: $_script warp reapply
$SYSTEM_USER ALL=(root) NOPASSWD: $_script warp location [A-Za-z]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script warp endpoint [0-9a-fA-F]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script warp endpoint clear
$SYSTEM_USER ALL=(root) NOPASSWD: $_script warp proto [a-z]*
# Телеграм-бот. Токен передаётся аргументом установки, поэтому правило на неё
# отдельное и с ним же ограничен формат: только то, что похоже на токен.
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot status --json
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot logs --json [0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot install --token [0-9]* --admin [0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot install
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot update
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot start
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot stop
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot restart
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot uninstall --yes
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot admin-add [0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot admin-rm [0-9]*
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot set [a-z]*.[a-z_]* *
# proxy — единственная настройка без точки в имени, под шаблон выше она
# не подходила, и панель не могла её задать.
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot set proxy *
$SYSTEM_USER ALL=(root) NOPASSWD: $_script tgbot set proxy
# Список разрешений устаревает, как только панель обновилась и стала звать
# новые команды. Разрешаем ей перевыпустить его самой — иначе после каждого
# обновления пришлось бы идти за правами в терминал руками.
$SYSTEM_USER ALL=(root) NOPASSWD: $_script panel grant
EOF

  if [ -n "$_visudo" ]; then
    $SUDO "$_visudo" -cf "$_tmp" >/dev/null || { hint_sudo_rs_wildcards; die "生成的 MTProxyL sudoers 文件无效"; }
  fi

  $SUDO mkdir -p "$(dirname "$MTPROXYL_SUDOERS_FILE")"
  $SUDO install -m 0440 "$_tmp" "$MTPROXYL_SUDOERS_FILE"
  say "MTProxyL sudo 权限已安装：$MTPROXYL_SUDOERS_FILE"
}

# ── Systemd unit (non-root service with sudoers-backed updates) ─────────────
generate_service() {
  cat <<EOF
[Unit]
Description=MTProxyL-Panel
After=network.target

[Service]
Type=simple
User=$SYSTEM_USER
ExecStart=$PANEL_BINARY_PATH --config $CONFIG_FILE
Restart=on-failure
RestartSec=5
LimitNOFILE=65536

# Порт 80 для HTTP-01-challenge Let's Encrypt: панель непривилегированная.
# CapabilityBoundingSet не задаём — он урезал бы и sudo, которым панель
# вызывает CLI MTProxyL (тот падает без setuid/setgid и CAP_AUDIT_WRITE).
AmbientCapabilities=CAP_NET_BIND_SERVICE

# ProtectHome и PrivateTmp не задаём: их песочницу наследует и sudo-вызов CLI
# MTProxyL, а конфиг чужого прокси в реаниматоре обычно лежит в /root или
# /home — из юнита он выглядит несуществующим.

[Install]
WantedBy=multi-user.target
EOF
}

# ── Read a value with default ────────────────────────────────────────────────
prompt() {
  _prompt="$1"
  _default="$2"
  if [ -n "$_default" ]; then
    printf '%s [%s]: ' "$_prompt" "$_default" >&2
  else
    printf '%s: ' "$_prompt" >&2
  fi
  read -r _val < /dev/tty
  echo "${_val:-$_default}"
}

# Возвращает 1 при EOF, чтобы вызывающий отличил «ничего не ввели» от
# «терминал кончился»: иначе цикл переспрашивания крутился бы вечно на
# неинтерактивном запуске.
prompt_secret() {
  _prompt="$1"
  printf '%s: ' "$_prompt" >&2
  stty -echo 2>/dev/null || true
  read -r _val < /dev/tty
  _rc=$?
  stty echo 2>/dev/null || true
  printf '\n' >&2
  echo "$_val"
  return $_rc
}

# Пароль вводится вслепую — спрашиваем дважды. Число попыток ограничено:
# иначе запуск без терминала крутился бы на EOF бесконечно.
prompt_password_confirmed() {
  _tries=0
  while [ "$_tries" -lt 5 ]; do
    _tries=$((_tries + 1))
    if ! _p1=$(prompt_secret "管理员密码"); then
      die "输入已中断——安装器需要终端"
    fi
    if [ -z "$_p1" ]; then
      printf '  密码不能为空\n' >&2
      continue
    fi
    # Меряем байтами: wc -m считает символы только при UTF-8 локали, а какая
    # локаль на сервере — заранее неизвестно. Поэтому и в тексте не обещаем
    # «символов»: для латиницы это одно и то же, для кириллицы порог мягче.
    if [ "$(printf '%s' "$_p1" | wc -c)" -lt 8 ]; then
      printf '  密码太短，请设置更长的密码\n' >&2
      continue
    fi
    if ! _p2=$(prompt_secret "再次输入密码"); then
      die "输入已中断——安装器需要终端"
    fi
    if [ "$_p1" = "$_p2" ]; then
      echo "$_p1"
      return 0
    fi
    printf '  两次密码不一致，请重试\n' >&2
  done
  die "尝试 5 次仍无法设置密码"
}

# ── Автоопределение параметров у установленного MTProxyL ─────────────────────
# Адрес API зависит от режима: у реаниматора это конфиг чужой цели со своим
# портом. Заполняет MTPROXYL_MODE_DETECTED, API_PORT_DETECTED, API_ENABLED_DETECTED.
detect_from_mtproxyl() {
  MTPROXYL_MODE_DETECTED=""
  API_PORT_DETECTED=""
  API_ENABLED_DETECTED=""
  LOG_KIND_DETECTED=""
  LOG_TARGET_DETECTED=""

  mtproxyl_present || return 1

  _json=$(MTPROXYL_ASSUME_YES=1 $SUDO "$MTPROXYL_SCRIPT" mode --json 2>/dev/null) || return 1
  # Берём первую строку, похожую на JSON: скрипт может напечатать лог раньше.
  _json=$(printf '%s\n' "$_json" | grep -m1 '^{' ) || return 1
  [ -n "$_json" ] || return 1

  MTPROXYL_MODE_DETECTED=$(printf '%s' "$_json" | sed -n 's/.*"mode"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
  API_PORT_DETECTED=$(printf '%s' "$_json" | sed -n 's/.*"api_port"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p')
  API_ENABLED_DETECTED=$(printf '%s' "$_json" | sed -n 's/.*"api_enabled"[[:space:]]*:[[:space:]]*\(true\|false\).*/\1/p')
  ENGINE_CONFIG_DETECTED=$(printf '%s' "$_json" | sed -n 's/.*"engine_config"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
  LOG_KIND_DETECTED=$(printf '%s' "$_json" | sed -n 's/.*"log_kind"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
  LOG_TARGET_DETECTED=$(printf '%s' "$_json" | sed -n 's/.*"log_target"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')

  # Заголовок авторизации читаем прямо из конфига движка, а не из вывода
  # 'mode --json': панель опрашивает его постоянно, и секрету незачем
  # оказываться в чужих логах.
  API_AUTH_DETECTED=""
  if [ -n "$ENGINE_CONFIG_DETECTED" ] && $SUDO test -f "$ENGINE_CONFIG_DETECTED" 2>/dev/null; then
    API_AUTH_DETECTED=$($SUDO sh -c "cat '$ENGINE_CONFIG_DETECTED'" 2>/dev/null \
      | sed -n "/^[[:space:]]*\[server\.api\]/,/^[[:space:]]*\[/p" \
      | sed -n "s/^[[:space:]]*auth_header[[:space:]]*=[[:space:]]*['\"]\(.*\)['\"].*/\1/p" \
      | head -1)
  fi

  [ -n "$API_PORT_DETECTED" ] || return 1
  return 0
}

# ── Usage ────────────────────────────────────────────────────────────────────
usage() {
  cat <<EOF
MTProxyL-Panel 安装器

创建独立的系统用户 '$SYSTEM_USER'，将面板安装到 Linux 标准路径，
并为更新和 MTProxyL 命令配置最小化 sudo 权限。

用法：$0 <命令> [参数]

命令：
  install [版本]          安装或更新（默认使用最新版本）
  install --from-source[=分支]
                          从源码构建（Docker 或 Go+Node）
  grant                   根据当前配置重新生成 sudo 权限
  uninstall               删除二进制文件、服务和 sudo 权限
  purge                   删除全部内容，包括配置、数据和用户
  --help                  显示此帮助

示例：
  $0 install                            安装最新面板版本
  $0 install ${RELEASE_TAG_PREFIX}1.0.2 指定版本
  $0 install --from-source=dev          从 dev 分支构建
  $0 uninstall                          删除服务和二进制文件
  $0 purge                              删除全部内容

目录：
  二进制文件：$PANEL_BINARY_PATH
  配置：      $CONFIG_FILE
  数据：      $DATA_DIR
EOF
}

# ═════════════════════════════════════════════════════════════════════════════
#  INSTALL
# ═════════════════════════════════════════════════════════════════════════════
do_install() {
  _version="${1:-}"

  printf '\n  安装 MTProxyL-Panel\n\n'

  # ── Stage 0: Check dependencies ────────────────────────────────────────
  check_deps

  # ── Stage 1: Create system user and directories ─────────────────────────
  warn_legacy_install
  create_system_user
  # Режим нужен уже здесь: в Manager группы telemt на хосте нет по устройству
  # (движок в Docker), и предупреждать о её отсутствии не о чем. Позже мастер
  # настройки вызовет детект ещё раз — он дешёвый и без побочных эффектов.
  detect_from_mtproxyl >/dev/null 2>&1 || true
  join_telemt_group
  join_journal_group
  setup_directories

  # ── Stage 2: Detect architecture ─────────────────────────────────────────
    say "正在检测架构……"
  ARCH=$(detect_arch)
    say "架构：$ARCH"

  # ── Stage 3: Obtain the binary ───────────────────────────────────────────
  FROM_SOURCE=false
  if [ "${_version#--from-source}" != "$_version" ]; then
    # --from-source[=ветка]
    FROM_SOURCE=true
    _branch="${_version#--from-source}"
    _branch="${_branch#=}"
    build_from_source "${_branch:-main}"
  elif [ -n "$_version" ]; then
    TAG="$_version"
    say "指定版本：$TAG"
  else
    say "正在查找最新版本……"
    # The panel shares a repository with MTProxyL, so /releases/latest would
    # return an MTProxyL release that carries no panel assets. Pick the newest
    # tag with the panel prefix instead.
    _releases=$(curl -fsSL "https://api.github.com/repos/$REPO/releases?per_page=100") \
      || die "无法访问 GitHub API"
    # Пустой результат — это «релизов панели пока нет», а не сбой сети:
    # grep вернул бы ненулевой код и увёл в неверное сообщение.
    TAG=$(printf '%s\n' "$_releases" | grep '"tag_name"' | cut -d'"' -f4 \
      | grep "^${RELEASE_TAG_PREFIX}" | head -1 || true)
    if [ -z "$TAG" ]; then
      say "$REPO 中没有找到 ${RELEASE_TAG_PREFIX}* 版本。"
      say "面板单独发布。请发布 '${RELEASE_TAG_PREFIX}X.Y.Z' 标签，"
      say "或明确指定版本："
      say "  sh install.sh install ${RELEASE_TAG_PREFIX}1.0.2"
      say "也可以直接从分支构建："
      say "  sh install.sh install --from-source=dev"
      die "没有可用的面板版本"
    fi
    say "最新版本：$TAG"
  fi

  if [ "$FROM_SOURCE" = "false" ]; then
  TARBALL="mtproxyl-panel-${ARCH}-linux-gnu.tar.gz"
  URL="https://github.com/$REPO/releases/download/$TAG/$TARBALL"
  ensure_temp_dir
  TMP_TAR="$TEMP_DIR/$TARBALL"

  say "正在下载 $TARBALL……"
  curl -fSL "$URL" -o "$TMP_TAR" \
    || die "下载失败，请确认版本 $TAG 存在。"

  # Verify SHA256 checksum if available
  if command -v sha256sum >/dev/null 2>&1; then
    CHECKSUM_URL="https://github.com/$REPO/releases/download/$TAG/checksums.txt"
    TMP_CHECKSUMS="$TEMP_DIR/checksums.txt"
    if curl -fsSL "$CHECKSUM_URL" -o "$TMP_CHECKSUMS" 2>/dev/null; then
      say "正在检查 SHA256 校验和……"
      EXPECTED=$(grep "$TARBALL" "$TMP_CHECKSUMS" | awk '{print $1}')
      if [ -n "$EXPECTED" ]; then
        ACTUAL=$(sha256sum "$TMP_TAR" | awk '{print $1}')
        if [ "$EXPECTED" != "$ACTUAL" ]; then
          die "校验和不匹配！期望值：$EXPECTED，实际值：$ACTUAL"
        fi
        say "校验和正确"
      else
        say "警告：校验和文件中没有 $TARBALL 的记录，跳过检查"
      fi
    else
      say "警告：无法获取校验和文件，跳过检查"
    fi
  fi

  say "正在解压……"
  tar -xzf "$TMP_TAR" -C "$TEMP_DIR"
  EXTRACTED="$TEMP_DIR/mtproxyl-panel-${ARCH}-linux"

  install_binary "$EXTRACTED" "$PANEL_BINARY_PATH"
  say "已安装：$PANEL_BINARY_PATH（$TAG）"
  fi

  # ── Stage 4: Configure ──────────────────────────────────────────────────
  if [ -f "$CONFIG_FILE" ]; then
    say "配置已存在（$CONFIG_FILE），跳过配置向导"
    TELEMT_PATH=$(toml_value "$CONFIG_FILE" telemt binary_path || true)
    TELEMT_SERVICE=$(toml_value "$CONFIG_FILE" telemt service_name || true)
    [ -n "${TELEMT_PATH:-}" ] || TELEMT_PATH=$(detect_telemt)
    [ -n "${TELEMT_SERVICE:-}" ] || TELEMT_SERVICE="telemt"
    # Honour whatever the existing config says rather than re-prompting, so a
    # re-run does not silently grant or revoke MTProxyL permissions.
    MTPROXYL_ENABLED=$(toml_value "$CONFIG_FILE" mtproxyl enabled || true)
    [ -n "${MTPROXYL_ENABLED:-}" ] || MTPROXYL_ENABLED="false"
    _cfg_script=$(toml_value "$CONFIG_FILE" mtproxyl script_path || true)
    [ -n "${_cfg_script:-}" ] && MTPROXYL_SCRIPT="$_cfg_script"
    _cfg_dir=$(toml_value "$CONFIG_FILE" mtproxyl install_dir || true)
    [ -n "${_cfg_dir:-}" ] && MTPROXYL_INSTALL_DIR="$_cfg_dir"
    $SUDO chown "$SYSTEM_USER:$SYSTEM_USER" "$CONFIG_FILE"
    $SUDO chmod 600 "$CONFIG_FILE"
  else
    say "正在进行首次配置……"
    echo ""

    # Всё, что можно определить самим, определяем и показываем на подтверждение
    # — параметры зависят от режима MTProxyL, и угадать их «по умолчанию»
    # нельзя: в реаниматоре порт API берётся из конфига чужой цели.
    API_URL_DEFAULT="http://127.0.0.1:9091"
    if detect_from_mtproxyl; then
      API_URL_DEFAULT="http://127.0.0.1:${API_PORT_DETECTED}"
      say "检测到 MTProxyL，模式：${MTPROXYL_MODE_DETECTED:-未知}"
      printf '  此模式的引擎 API：%s\n' "$API_URL_DEFAULT"
      if [ "$API_ENABLED_DETECTED" = "false" ]; then
        printf '  警告：引擎配置中的 [server.api] enabled = false，面板无法获取数据\n'
        printf '       请启用 API 并重启引擎，否则面板将为空\n'
      fi
    fi
    TELEMT_URL=$(prompt "telemt API 地址" "$API_URL_DEFAULT")

    if [ -n "$API_AUTH_DETECTED" ]; then
      printf '  引擎配置中已设置授权标头，已自动填入\n'
    fi
    TELEMT_AUTH=$(prompt "telemt API 授权标头（没有则留空）" "$API_AUTH_DETECTED")

    # Проверяем уже с заголовком — без него API с авторизацией ответил бы 401,
    # и проверка ругалась бы на совершенно верный адрес. Делаем это до записи
    # конфига: иначе ошибка всплывёт только пустым дашбордом после установки.
    if ! probe_telemt_api "$TELEMT_URL" "$TELEMT_AUTH"; then
      printf '  此地址的 API 没有响应。\n'
      # Называем конкретную причину, а не общий отказ: «API выключен в
      # конфиге», «порт никто не слушает» и «движок стоит» лечатся по-разному.
      _probe_port=$(printf '%s' "$TELEMT_URL" | sed -n 's|.*:\([0-9]\{1,5\}\)/*$|\1|p')
      if [ "$API_ENABLED_DETECTED" = "false" ]; then
        printf '  原因：引擎配置中的 [server.api] enabled = false。\n'
        printf '       请启用 API 并重启引擎。\n'
      else
        port_is_listening "${_probe_port:-0}"
        case "$?" in
          1)
            printf '  没有进程监听端口 %s。\n' "${_probe_port:-?}"
            engine_looks_running
            # 0 — работает, 1 — остановлен, 2 — проверить нечем: в последнем
            # случае молчим, а не гадаем.
            case "$?" in
              0) printf '       引擎正在运行，但该端口上的 API 未启动——\n'
                 printf '       请检查引擎配置中的 [server.api] listen。\n' ;;
              1) printf '       引擎未运行。请启动引擎后重新安装。\n' ;;
            esac
            ;;
          0)
            printf '  端口 %s 正在监听，但返回值不像 telemt API——\n' "${_probe_port:-?}"
            printf '       可能是其他服务，或需要授权标头。\n'
            ;;
        esac
      fi
      _answer=$(prompt "仍要继续吗？[y/N]" "n")
      case "$_answer" in
        [yY]*) ;;
        *) die "安装已中止，请修正 API 地址后重新运行" ;;
      esac
    else
      say "引擎 API 响应正常"
    fi

    echo ""
    say "面板管理员账户"
    ADMIN_USER=$(prompt "管理员用户名" "admin")
    ADMIN_PASS=$(prompt_password_confirmed)

    # В режиме менеджера движок живёт в Docker: ни бинарника на хосте, ни
    # systemd-службы у него нет, и спрашивать про них — сбивать с толку.
    # Встроенное обновление telemt там всё равно недоступно (см. README).
    if [ "$MTPROXYL_MODE_DETECTED" = "manager" ]; then
      say "Manager 模式：引擎由 MTProxyL 在 Docker 中运行"
      printf '  不询问二进制文件路径和 systemd 服务，因为它们不存在。\n'
      printf '  更新引擎：mtproxyl engine\n'
      TELEMT_PATH=""
      TELEMT_SERVICE=""
    else
      TELEMT_DETECTED=$(detect_telemt)
      if [ -x "$TELEMT_DETECTED" ]; then
        printf '  找到 telemt 二进制文件：%s\n' "$TELEMT_DETECTED"
      else
        printf '  未找到 telemt 二进制文件，如有请填写路径\n'
      fi
      TELEMT_PATH=$(prompt "telemt 二进制文件路径" "$TELEMT_DETECTED")

      TELEMT_SERVICE_DETECTED=$(detect_telemt_service)
      if [ -n "$TELEMT_SERVICE_DETECTED" ]; then
        printf '  找到 systemd 服务：%s\n' "$TELEMT_SERVICE_DETECTED"
      else
        TELEMT_SERVICE_DETECTED="telemt"
        printf '  未找到 telemt systemd 服务\n'
      fi
      TELEMT_SERVICE=$(prompt "telemt systemd 服务名称" "$TELEMT_SERVICE_DETECTED")
    fi

    echo ""
    say "面板端口"
    PANEL_PORT=$(prompt "面板监听端口" "8080")
    case "$PANEL_PORT" in
      ''|*[!0-9]*) die "端口必须是数字" ;;
    esac
    if [ "$PANEL_PORT" -lt 1 ] || [ "$PANEL_PORT" -gt 65535 ]; then
      die "端口必须在 1 到 65535 之间"
    fi

    # Доступ можно оставить только локальным и ходить через ssh-туннель:
    # тогда снаружи не видно ни порта, ни формы входа.
    echo ""
    say "面板访问方式"
    printf '  1) 所有接口——面板可从互联网访问\n'
    printf '  2) 仅本机（127.0.0.1）——外部不可访问，通过 SSH 隧道进入\n'
    BIND_CHOICE=$(prompt "方案" "1")

    PANEL_LOCAL_ONLY="false"
    PANEL_BIND="0.0.0.0"
    if [ "$BIND_CHOICE" = "2" ]; then
      PANEL_LOCAL_ONLY="true"
      PANEL_BIND="127.0.0.1"
    fi

    TLS_BLOCK=""
    PANEL_SCHEME="https"

    if [ "$PANEL_LOCAL_ONLY" = "true" ]; then
      # По петле трафик машину не покидает, канал даёт ssh — шифровать нечего.
      # HTTPS при необходимости включается в конфиге, секция [tls].
      PANEL_SCHEME="http"
      say "面板将监听 127.0.0.1:${PANEL_PORT}，外部无法访问"
      say "不配置 TLS：连接不会离开本机"
      TLS_CHOICE=""
    else

    # HTTPS по умолчанию: панель принимает пароль администратора и выдаёт токен
    # сессии, а сервер с прокси почти всегда торчит в интернет. По HTTP и то и
    # другое уходит открытым текстом.
    echo ""
    say "面板连接加密"
    printf '  1) 自签名证书——立即生效，浏览器只提示一次\n'
    printf '  2) Let'"'"'s Encrypt——需要指向本服务器的域名和空闲 80 端口\n'
    printf '  3) 已有证书——提供 .crt 和 .key 文件\n'
    printf '  4) 不加密（HTTP）——密码将以明文传输\n'
    TLS_CHOICE=$(prompt "方案" "1")

    case "$TLS_CHOICE" in
      2)
        TLS_DOMAIN=$(prompt "面板域名" "")
        [ -n "$TLS_DOMAIN" ] || die "Let's Encrypt 需要域名"
        # Сертификат мог уже выпустить certbot (обычно selfmask). Тогда свой
        # ACME не поднимаем: порт 80 занят его nginx, и панель осталась бы
        # без сертификата вовсе.
        if adopt_existing_cert "$TLS_DOMAIN"; then
          TLS_BLOCK="
[tls]
cert_file = \"$DATA_DIR/certs/panel.crt\"
key_file = \"$DATA_DIR/certs/panel.key\""
        elif port80_busy && mtproxyl_present; then
          # Порт 80 держит чужая служба (обычно nginx Selfmask): своё ACME
          # панели тут бесполезно. Выпуск отдаём MTProxyL — он либо отдаёт
          # проверку заглушке, либо освобождает порт на несколько секунд.
          say "80 端口已被占用，服务安装后将由 MTProxyL 申请证书"
          say "（Selfmask 占位站点不会被修改，或只会短暂接管几秒）"
          say "邮箱也会由 MTProxyL 询问，可以留空"
          ISSUE_CERT_AFTER_INSTALL="yes"
          # До выпуска панель поднимаем на самоподписанном: без [tls] она
          # слушала бы открытый HTTP, а пароль администратора уходит в первом
          # же запросе. Домен в self_signed_hosts — чтобы MTProxyL знал, на что
          # выпускать, если выпуск придётся повторить.
          TLS_BLOCK="
[tls]
self_signed = true
self_signed_hosts = [\"$TLS_DOMAIN\"]
cert_file = \"$DATA_DIR/certs/panel.crt\"
key_file = \"$DATA_DIR/certs/panel.key\""
        else
          if port80_busy; then
            say "警告：80 端口已被占用，面板无法自行验证域名"
            say "请释放端口、选择方案 1 或 3，或通过 MTProxyL 申请证书："
            say "sudo mtproxyl panel cert $TLS_DOMAIN"
          fi
          TLS_BLOCK="
[tls]
acme_domain = \"$TLS_DOMAIN\"
acme_cache_dir = \"$DATA_DIR/certs\""
        fi
        ;;
      3)
        # Если на сервере уже есть сертификаты Let's Encrypt, показываем их
        # пути как подсказку: иначе на пустой ввод остаётся только "Нужны оба
        # пути" и установка обрывается, хотя всё нужное рядом.
        _cert_default=""
        _key_default=""
        if [ -d /etc/letsencrypt/live ]; then
          _found=$($SUDO sh -c 'ls -1 /etc/letsencrypt/live 2>/dev/null' | grep -v '^README$' | head -1)
          if [ -n "$_found" ]; then
            _cert_default="/etc/letsencrypt/live/$_found/fullchain.pem"
            _key_default="/etc/letsencrypt/live/$_found/privkey.pem"
            say "找到域名证书：$_found"
            printf '  重要：面板以用户 %s 运行，无法读取 /etc/letsencrypt。\n' "$SYSTEM_USER"
            printf '  对此域名更推荐方案 2，它会创建副本并配置续期。\n'
          fi
        fi
        TLS_CERT=$(prompt "证书文件路径" "$_cert_default")
        TLS_KEY=$(prompt "密钥文件路径" "$_key_default")
        [ -n "$TLS_CERT" ] && [ -n "$TLS_KEY" ] || die "必须同时提供两个路径"
        TLS_BLOCK="
[tls]
cert_file = \"$TLS_CERT\"
key_file = \"$TLS_KEY\""
        ;;
      4)
        PANEL_SCHEME="http"
      say "警告：密码和会话 Token 将以明文传输"
        ;;
      *)
        # Кладём в сертификат внешний адрес сервера, иначе браузер ругается ещё
        # и на несовпадение имени, а не только на недоверенность.
        _host_ip=$(hostname -I 2>/dev/null | awk '{print $1}')
        TLS_HOSTS=$(prompt "访问面板时使用的地址或域名" "${_host_ip:-127.0.0.1}")
        TLS_BLOCK="
[tls]
self_signed = true
cert_file = \"$DATA_DIR/certs/panel.crt\"
key_file = \"$DATA_DIR/certs/panel.key\"
self_signed_hosts = [\"$TLS_HOSTS\"]"
        ;;
    esac
    fi

    # Панель делалась под MTProxyL: при его наличии интеграция включается без
    # вопросов. Отключается в конфиге: [mtproxyl] enabled = false.
    MTPROXYL_ENABLED="false"
    if mtproxyl_present; then
      MTPROXYL_ENABLED="true"
      say "检测到 MTProxyL，已启用集成：$MTPROXYL_SCRIPT"
    fi

    say "正在计算密码哈希……"
    # Use printf to pipe password to avoid heredoc indentation issues
    PASS_HASH=$(printf '%s\n' "$ADMIN_PASS" | "$PANEL_BINARY_PATH" hash-password) \
      || die "无法计算密码哈希"

    JWT_SECRET=$(openssl rand -hex 32)

    # Build config with standard paths
    _cfg="listen = \"${PANEL_BIND}:$PANEL_PORT\"
data_dir = \"$DATA_DIR\"

[telemt]
url = \"$TELEMT_URL\""

    if [ -n "$TELEMT_AUTH" ]; then
      _cfg="$_cfg
auth_header = \"$TELEMT_AUTH\""
    fi

    if [ "$MTPROXYL_MODE_DETECTED" = "manager" ]; then
      # Движком владеет MTProxyL и держит его в Docker: systemd-службы нет,
      # а логи надо читать из контейнера, иначе журнал будет пустым.
      _cfg="$_cfg
container_name = \"mtproxyl\""
    else
      _cfg="$_cfg
binary_path = \"$TELEMT_PATH\"
service_name = \"$TELEMT_SERVICE\""
    fi

    _cfg="$_cfg

[panel]
binary_path = \"$PANEL_BINARY_PATH\"
service_name = \"$SERVICE_NAME\"

[mtproxyl]
enabled = $MTPROXYL_ENABLED
script_path = \"$MTPROXYL_SCRIPT\"
install_dir = \"$MTPROXYL_INSTALL_DIR\"
use_sudo = true

[auth]
username = \"$ADMIN_USER\"
password_hash = \"$PASS_HASH\"
jwt_secret = \"$JWT_SECRET\"
session_ttl = \"24h\"${TLS_BLOCK}"

    printf '%s\n' "$_cfg" | write_root "$CONFIG_FILE"
    $SUDO chown "$SYSTEM_USER:$SYSTEM_USER" "$CONFIG_FILE"
    $SUDO chmod 600 "$CONFIG_FILE"
    say "配置已保存：$CONFIG_FILE"
  fi

  install_sudoers_dropin "$TELEMT_PATH" "$TELEMT_SERVICE" "/etc/telemt/telemt.toml"

  if [ "${MTPROXYL_ENABLED:-false}" = "true" ]; then
    install_mtproxyl_sudoers "$MTPROXYL_SCRIPT" "$MTPROXYL_INSTALL_DIR"
  else
    # Drop stale permissions if the integration was turned off.
    $SUDO rm -f "$MTPROXYL_SUDOERS_FILE"
  fi

  # ── Stage 5: Install service ─────────────────────────────────────────────
  say "正在安装 systemd 服务……"
  generate_service | write_root "$SERVICE_FILE"
  $SUDO systemctl daemon-reload
  $SUDO systemctl enable "$SERVICE_NAME"
  # Именно restart: при повторной установке бинарник уже заменён, но старый
  # процесс держит прежний inode, и `start` для него — пустая команда.
  # Панель после этого продолжала показывать старую версию.
  $SUDO systemctl restart "$SERVICE_NAME"
  say "服务 $SERVICE_NAME 已启动并设置为开机自启"

  # Порт 80 занят — выпуск сертификата умеет только MTProxyL (см. выше).
  # Делаем это уже после старта службы: команда сама перепишет [tls] в конфиге
  # панели на выпущенные файлы и перезапустит её.
  if [ "${ISSUE_CERT_AFTER_INSTALL:-}" = "yes" ]; then
    printf '\n'
    say "正在为 $TLS_DOMAIN 申请 Let's Encrypt 证书……"
    if $SUDO "$MTPROXYL_SCRIPT" panel cert "$TLS_DOMAIN"; then
      say "证书已签发并交给面板"
    else
      say "警告：证书申请失败，面板继续使用自签名证书"
      say "稍后可重试：sudo mtproxyl panel cert $TLS_DOMAIN"
    fi
  fi

  # ── Stage 6: Done ───────────────────────────────────────────────────────
  _ip=$(hostname -I 2>/dev/null | awk '{print $1}') || _ip="<server-ip>"
  printf '\n'
  say "安装完成"
  printf '\n'
  # Схема, порт и домен — из конфига, а не из ответов мастера: при
  # переустановке поверх существующего конфига мастер не спрашивал ничего,
  # и переменные вроде PANEL_PORT/TLS_DOMAIN пусты.
  _scheme="http"
  _selfsigned=""
  _panel_port="8080"
  _host="$_ip"
  if [ -f "$CONFIG_FILE" ]; then
    _tls_cert=$($SUDO sh -c "cat '$CONFIG_FILE'" 2>/dev/null | sed -n 's/^[[:space:]]*cert_file[[:space:]]*=[[:space:]]*"\(.*\)".*/\1/p' | head -1)
    _tls_acme=$($SUDO sh -c "cat '$CONFIG_FILE'" 2>/dev/null | sed -n 's/^[[:space:]]*acme_domain[[:space:]]*=[[:space:]]*"\(.*\)".*/\1/p' | head -1)
    _selfsigned=$($SUDO sh -c "cat '$CONFIG_FILE'" 2>/dev/null | sed -n 's/^[[:space:]]*self_signed[[:space:]]*=[[:space:]]*\(true\).*/\1/p' | head -1)
    { [ -n "$_tls_cert" ] || [ -n "$_tls_acme" ]; } && _scheme="https"
    # Сертификат выписан на имя — показываем его, а не IP сервера, иначе адрес
    # в сообщении не совпадает с тем, на что сертификат реально есть.
    # acme_domain знает имя сразу; с готовым файлом (в том числе выпущенным
    # через 'mtproxyl panel cert') имя лежит только в самом сертификате.
    [ -n "$_tls_acme" ] && _host="$_tls_acme"
    if [ -z "$_tls_acme" ] && [ -n "$_tls_cert" ] && command -v openssl >/dev/null 2>&1; then
        _cert_cn=$($SUDO openssl x509 -in "$_tls_cert" -noout -text 2>/dev/null \
            | grep -oE 'DNS:[^,[:space:]]+' | cut -d: -f2 | grep -vFx 'localhost' | head -1)
        [ -n "$_cert_cn" ] && _host="$_cert_cn"
    fi
    _listen=$($SUDO sh -c "cat '$CONFIG_FILE'" 2>/dev/null | sed -n 's/^[[:space:]]*listen[[:space:]]*=[[:space:]]*"\(.*\)".*/\1/p' | head -1)
    _from_listen=$(printf '%s' "$_listen" | sed -n 's/.*:\([0-9]\{1,5\}\)$/\1/p')
    [ -n "$_from_listen" ] && _panel_port="$_from_listen"
    # Привязка к петле меняет и адрес, и смысл предупреждений: снаружи такой
    # панели нет, а незашифрованным соединение выглядит только изнутри машины.
    _bind=$(printf '%s' "$_listen" | sed 's/:[0-9]\{1,5\}$//')
    case "$_bind" in
      127.0.0.1|localhost|::1|"[::1]") _local_only="true"; _host="127.0.0.1" ;;
    esac
  fi
  printf '  面板地址：     %s://%s:%s\n' "$_scheme" "$_host" "$_panel_port"
  if [ "${_local_only:-false}" = "true" ]; then
    printf '                 仅本机可访问，外部不会监听该端口\n'
    printf '\n'
    printf '  在电脑上访问：通过 SSH 转发端口：\n'
    printf '    ssh -L %s:127.0.0.1:%s <用户名>@%s\n' "$_panel_port" "$_panel_port" "$_ip"
    printf '  然后在浏览器中打开 %s://127.0.0.1:%s。\n' "$_scheme" "$_panel_port"
  elif [ "$_selfsigned" = "true" ]; then
    printf '                 浏览器会提示证书不受信任，这是正常现象\n'
  elif [ "$_scheme" = "http" ]; then
    printf '                 未加密：密码和 Token 将以明文传输\n'
  fi
  printf '  系统用户：     %s\n' "$SYSTEM_USER"
  printf '  二进制文件：   %s\n' "$PANEL_BINARY_PATH"
  printf '  配置：         %s\n' "$CONFIG_FILE"
  printf '  数据：         %s\n' "$DATA_DIR"
  printf '  sudo 权限：    %s\n' "$SUDOERS_FILE"
  printf '  服务：         %s\n' "$SERVICE_NAME"
  printf '\n'
  printf '  常用命令：\n'
  printf '    sudo systemctl status  %s\n' "$SERVICE_NAME"
  printf '    sudo systemctl restart %s\n' "$SERVICE_NAME"
  printf '    sudo journalctl -u %s -f\n' "$SERVICE_NAME"
  printf '\n'
}

# ═════════════════════════════════════════════════════════════════════════════
#  UNINSTALL
# ═════════════════════════════════════════════════════════════════════════════
do_uninstall() {
  printf '\n  卸载 MTProxyL-Panel\n\n'

  if [ -f "$SERVICE_FILE" ]; then
    say "正在停止服务……"
    $SUDO systemctl stop "$SERVICE_NAME" 2>/dev/null || true
    $SUDO systemctl disable "$SERVICE_NAME" 2>/dev/null || true
    $SUDO rm -f "$SERVICE_FILE"
    $SUDO systemctl daemon-reload
    say "服务已删除"
  else
    say "未找到服务，跳过"
  fi

  if [ -f "$BIN_DIR/$BINARY_NAME" ]; then
    $SUDO rm -f "$PANEL_BINARY_PATH"
    say "二进制文件已删除"
  else
    say "未找到二进制文件，跳过"
  fi

  if [ -f "$SUDOERS_FILE" ]; then
    $SUDO rm -f "$SUDOERS_FILE"
    say "sudo 权限已删除"
  fi

  # Leaving this behind would keep granting root commands to a user that is
  # about to be removed.
  if [ -f "$MTPROXYL_SUDOERS_FILE" ]; then
    $SUDO rm -f "$MTPROXYL_SUDOERS_FILE"
    say "MTProxyL sudo 权限已删除"
  fi

  printf '\n'
  # При purge эти строки печатать нельзя: конфиг и данные будут удалены
  # следующим же шагом, и «сохранены» противоречит тому, что происходит
  # дальше на экране.
  if [ "${PURGING:-false}" != "true" ]; then
    say "卸载完成"
    say "配置（$CONFIG_DIR）和数据（$DATA_DIR）已保留"
    say "如需连同用户 '$SYSTEM_USER' 一并删除：$0 purge"
    printf '\n'
  fi
}

# ═════════════════════════════════════════════════════════════════════════════
#  PURGE
# ═════════════════════════════════════════════════════════════════════════════
do_purge() {
  PURGING=true
  do_uninstall

  say "正在删除配置和数据……"
  $SUDO rm -rf "$CONFIG_DIR"
  $SUDO rm -rf "$DATA_DIR"

  # Remove system user if no other processes depend on it
  if id "$SYSTEM_USER" >/dev/null 2>&1; then
    say "正在删除用户 '$SYSTEM_USER'……"
    $SUDO userdel "$SYSTEM_USER" 2>/dev/null || true
  fi

  say "完全删除完成——mtproxyl-panel 文件已删除"
  printf '\n'
}

# ── Build from source ────────────────────────────────────────────────────────
# Нужна, пока релиз не выпущен: позволяет собрать панель прямо из ветки
# репозитория и проверить её до публикации тега.
build_from_source() {
  _branch="${1:-main}"

  command -v git >/dev/null 2>&1 \
    || die "从源码构建需要 git。请安装后重试。"

  ensure_temp_dir
  _src="$TEMP_DIR/src"

  say "正在克隆 $REPO（分支：$_branch）……"
  git clone --depth 1 --branch "$_branch" "https://github.com/${REPO}.git" "$_src" \
    || die "克隆失败，请检查分支名称和网络访问。"

  [ -d "$_src/mtproxyl-panel" ] || die "分支 '$_branch' 中不存在 mtproxyl-panel/ 目录"

  # Docker — предпочтительный путь: тулчейн живёт в контейнере и не остаётся
  # на сервере. MTProxyL так же собирает telemt, поэтому Docker обычно уже есть.
  if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    build_in_docker "$_src/mtproxyl-panel" "$_branch"
  elif command -v go >/dev/null 2>&1 && command -v npm >/dev/null 2>&1; then
    build_natively "$_src/mtproxyl-panel" "$_branch"
  else
    say "找不到 Docker，也找不到 Go/Node。"
    say "请选择以下方案之一："
    say "  - 安装 Docker（MTProxyL 可以自动安装），或"
    say "  - 安装 Go 1.25+ 和 Node.js 20+，或"
    say "  - 发布 ${RELEASE_TAG_PREFIX}X.Y.Z 版本并从版本安装"
    die "没有可用的源码构建方式"
  fi
}

build_in_docker() {
  _dir="$1"
  _branch="$2"
  _img="mtproxyl-panel-build:${_branch}"
  # Собираем только стадию с бинарником — рантайм-образ нам не нужен.
  _arch=$(detect_arch)
  case "$_arch" in
    x86_64)  _goarch="amd64" ;;
    aarch64) _goarch="arm64" ;;
    *)       die "构建不支持的架构：$_arch" ;;
  esac

  say "正在 Docker 中构建（需要几分钟）……"
  docker build --target backend \
    --build-arg "TARGETARCH=${_goarch}" \
    --build-arg "VERSION=source-${_branch}" \
    -t "$_img" "$_dir" \
    || die "Docker 构建失败"

  # Бинарник достаём из промежуточного контейнера: запускать его не нужно.
  _cid=$(docker create "$_img") || die "无法创建构建容器"
  docker cp "${_cid}:/app/mtproxyl-panel" "$_dir/mtproxyl-panel" \
    || { docker rm -f "$_cid" >/dev/null 2>&1; die "无法提取二进制文件"; }
  docker rm -f "$_cid" >/dev/null 2>&1 || true
  docker rmi "$_img" >/dev/null 2>&1 || true

  install_binary "$_dir/mtproxyl-panel" "$PANEL_BINARY_PATH"
  say "已安装：$PANEL_BINARY_PATH（从分支 $_branch 在 Docker 中构建）"
}

build_natively() {
  _dir="$1"
  _branch="$2"

  say "正在构建前端（需要几分钟）……"
  ( cd "$_dir/frontend" && npm ci --no-audit --no-fund && npm run build ) \
    || die "前端构建失败"

  say "正在构建二进制文件……"
  # Как в релизном Makefile: статический бинарник со встроенным фронтендом.
  ( cd "$_dir" && CGO_ENABLED=0 go build -ldflags="-s -w -X main.version=source-${_branch}" -o mtproxyl-panel . ) \
    || die "后端构建失败"

  install_binary "$_dir/mtproxyl-panel" "$PANEL_BINARY_PATH"
  say "已安装：$PANEL_BINARY_PATH（从分支 $_branch 构建）"
}


# Только права: перевыпустить sudoers по уже установленному конфигу, не
# трогая бинарник и службу. Нужен после обновления — новая версия панели
# зовёт команды, которых в старом списке разрешений нет.
do_grant() {
  [ -f "$CONFIG_FILE" ] || die "找不到配置 $CONFIG_FILE，面板可能尚未安装"

  TELEMT_PATH=$(toml_value "$CONFIG_FILE" telemt binary_path || true)
  TELEMT_SERVICE=$(toml_value "$CONFIG_FILE" telemt service_name || true)
  [ -n "${TELEMT_PATH:-}" ] || TELEMT_PATH=$(detect_telemt)
  [ -n "${TELEMT_SERVICE:-}" ] || TELEMT_SERVICE="telemt"

  MTPROXYL_ENABLED=$(toml_value "$CONFIG_FILE" mtproxyl enabled || true)
  [ -n "${MTPROXYL_ENABLED:-}" ] || MTPROXYL_ENABLED="false"
  _cfg_script=$(toml_value "$CONFIG_FILE" mtproxyl script_path || true)
  [ -n "${_cfg_script:-}" ] && MTPROXYL_SCRIPT="$_cfg_script"
  _cfg_dir=$(toml_value "$CONFIG_FILE" mtproxyl install_dir || true)
  [ -n "${_cfg_dir:-}" ] && MTPROXYL_INSTALL_DIR="$_cfg_dir"

  install_sudoers_dropin "$TELEMT_PATH" "$TELEMT_SERVICE" "/etc/telemt/telemt.toml"
  if [ "${MTPROXYL_ENABLED:-false}" = "true" ]; then
    install_mtproxyl_sudoers "$MTPROXYL_SCRIPT" "$MTPROXYL_INSTALL_DIR"
  else
    $SUDO rm -f "$MTPROXYL_SUDOERS_FILE"
  fi
  say "sudo 权限已更新"
}

# ═════════════════════════════════════════════════════════════════════════════
#  MAIN
# ═════════════════════════════════════════════════════════════════════════════
_cmd="${1:-install}"
shift 2>/dev/null || true

case "$_cmd" in
  install)    do_install "${1:-}" ;;
  grant)      do_grant ;;
  uninstall)  do_uninstall ;;
  purge)      do_purge ;;
  --help|-h)  usage ;;
  *)          usage; exit 1 ;;
esac
