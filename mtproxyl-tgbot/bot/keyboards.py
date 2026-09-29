"""Инлайн-клавиатуры.

Метка пользователя в callback_data не помещается надёжно: Telegram отводит
на неё 64 байта, а метка бывает длинной и в кириллице. Поэтому метки живут в
реестре, а в кнопку идёт короткий ключ. Реестр в памяти: после перезапуска
бота старые кнопки перестают работать, и обработчик честно просит открыть
меню заново — это лучше, чем действие не над тем пользователем.
"""

from __future__ import annotations

import hashlib

from aiogram.types import InlineKeyboardButton, InlineKeyboardMarkup
from aiogram.utils.keyboard import InlineKeyboardBuilder

USERS_PER_PAGE = 8

_labels: dict[str, str] = {}


def key_for(label: str) -> str:
    key = hashlib.blake2s(label.encode("utf-8"), digest_size=6).hexdigest()
    _labels[key] = label
    return key


def label_for(key: str) -> str | None:
    return _labels.get(key)


def main_menu(manager: bool) -> InlineKeyboardMarkup:
    kb = InlineKeyboardBuilder()
    kb.button(text="ℹ️ 状态", callback_data="m:status")
    kb.button(text="🚦 代理", callback_data="m:proxy")
    kb.button(text="👥 用户", callback_data="u:list:0")
    kb.button(text="🔗 链接", callback_data="l:list:0")
    kb.button(text="📊 流量", callback_data="m:traffic")
    kb.button(text="🌐 可用性", callback_data="a:show")
    kb.button(text="🌍 数据中心", callback_data="dc:show")
    if manager:
        kb.button(text="💾 备份", callback_data="b:show")
    kb.button(text="⚙️ 设置", callback_data="s:show")
    kb.adjust(2, 2, 2, 2, 2)
    return kb.as_markup()


def back_only(target: str = "m:root") -> InlineKeyboardMarkup:
    return InlineKeyboardMarkup(
        inline_keyboard=[[InlineKeyboardButton(text="⬅️ 菜单", callback_data=target)]]
    )


# Диалоги живут в том же сообщении, что и меню, поэтому у каждого вопроса
# должна быть кнопка выхода: иначе из него не выбраться, не написав команду.
def cancel(target: str = "m:root") -> InlineKeyboardMarkup:
    return InlineKeyboardMarkup(
        inline_keyboard=[[InlineKeyboardButton(text="取消", callback_data=target)]]
    )


def proxy_menu(running: bool) -> InlineKeyboardMarkup:
    kb = InlineKeyboardBuilder()
    if running:
        kb.button(text="🔄 重启", callback_data="px:restart")
        kb.button(text="⏹ 停止", callback_data="px:stop")
    else:
        kb.button(text="▶️ 启动", callback_data="px:start")
    kb.button(text="🔃 刷新", callback_data="m:proxy")
    kb.button(text="⬅️ 菜单", callback_data="m:root")
    kb.adjust(2, 1, 1)
    return kb.as_markup()


def users_page(users: list[dict], page: int, action: str = "u") -> InlineKeyboardMarkup:
    """action: u — карточка пользователя, l — сразу ссылка."""
    kb = InlineKeyboardBuilder()
    pages = max(1, (len(users) + USERS_PER_PAGE - 1) // USERS_PER_PAGE)
    page = max(0, min(page, pages - 1))
    chunk = users[page * USERS_PER_PAGE:(page + 1) * USERS_PER_PAGE]

    for user in chunk:
        label = user.get("label", "?")
        mark = "" if user.get("enabled", True) else "⛔ "
        verb = "show" if action == "u" else "get"
        kb.button(text=f"{mark}{label}", callback_data=f"{action}:{verb}:{key_for(label)}")
    kb.adjust(2)

    nav = InlineKeyboardBuilder()
    if pages > 1:
        nav.button(text="◀️", callback_data=f"{action}:list:{(page - 1) % pages}")
        nav.button(text=f"{page + 1}/{pages}", callback_data="noop")
        nav.button(text="▶️", callback_data=f"{action}:list:{(page + 1) % pages}")
        nav.adjust(3)
    kb.attach(nav)

    tail = InlineKeyboardBuilder()
    if action == "u":
        tail.button(text="➕ 添加", callback_data="u:add")
    tail.button(text="⬅️ 菜单", callback_data="m:root")
    tail.adjust(2 if action == "u" else 1)
    kb.attach(tail)
    return kb.as_markup()


def user_card(key: str, enabled: bool, page: int) -> InlineKeyboardMarkup:
    kb = InlineKeyboardBuilder()
    kb.button(text="🔗 链接和二维码", callback_data=f"l:get:{key}")
    kb.button(text="⛔ 停用" if enabled else "✅ 启用", callback_data=f"u:toggle:{key}")
    kb.button(text="✏️ 重命名", callback_data=f"u:rename:{key}")
    kb.button(text="🎚 限制", callback_data=f"u:limits:{key}")
    kb.button(text="🗑 删除", callback_data=f"u:del:{key}")
    kb.button(text="⬅️ 返回列表", callback_data=f"u:list:{page}")
    kb.adjust(2, 2, 1, 1)
    return kb.as_markup()


def confirm(yes: str, no: str) -> InlineKeyboardMarkup:
    kb = InlineKeyboardBuilder()
    kb.button(text="✅ 确认删除", callback_data=yes)
    kb.button(text="取消", callback_data=no)
    kb.adjust(2)
    return kb.as_markup()


def limits_menu(key: str) -> InlineKeyboardMarkup:
    kb = InlineKeyboardBuilder()
    kb.button(text="连接数", callback_data=f"u:lim:conns:{key}")
    kb.button(text="地址数", callback_data=f"u:lim:ips:{key}")
    kb.button(text="流量配额", callback_data=f"u:lim:quota:{key}")
    kb.button(text="有效期", callback_data=f"u:lim:expires:{key}")
    kb.button(text="清除全部", callback_data=f"u:lim:clear:{key}")
    kb.button(text="⬅️ 返回", callback_data=f"u:show:{key}")
    kb.adjust(2, 2, 1, 1)
    return kb.as_markup()


def link_card(key: str) -> InlineKeyboardMarkup:
    kb = InlineKeyboardBuilder()
    kb.button(text="👤 用户", callback_data=f"u:show:{key}")
    kb.button(text="⬅️ 返回列表", callback_data="l:list:0")
    kb.adjust(2)
    return kb.as_markup()


def availability_menu(auto_on: bool) -> InlineKeyboardMarkup:
    kb = InlineKeyboardBuilder()
    kb.button(text="🔍 立即检查", callback_data="a:check")
    kb.button(text="📋 查看探针", callback_data="a:probes")
    kb.button(text="⏸ 停用自动检查" if auto_on else "▶️ 启用自动检查", callback_data="a:auto")
    kb.button(text="⏱ 周期", callback_data="a:interval")
    kb.button(text="📉 阈值", callback_data="a:threshold")
    kb.button(text="⬅️ 菜单", callback_data="m:root")
    kb.adjust(2, 2, 1, 1)
    return kb.as_markup()


def backups_menu() -> InlineKeyboardMarkup:
    kb = InlineKeyboardBuilder()
    kb.button(text="💾 创建并发送", callback_data="b:make")
    kb.button(text="🕗 自动备份", callback_data="b:auto")
    kb.button(text="⬅️ 菜单", callback_data="m:root")
    kb.adjust(1, 1, 1)
    return kb.as_markup()


def settings_menu(cfg, manager: bool) -> InlineKeyboardMarkup:
    kb = InlineKeyboardBuilder()
    for key, title in (
        ("availability", "可用性"),
        ("proxy", "代理"),
        ("limits", "限制"),
    ):
        mark = "🔔" if cfg.notify.get(key, True) else "🔕"
        kb.button(text=f"{mark} {title}", callback_data=f"s:toggle:{key}")
    if manager:
        mark = "🔔" if cfg.notify.get("backup", True) else "🔕"
        kb.button(text=f"{mark} 备份", callback_data="s:toggle:backup")
    kb.button(text="⏱ 检查周期", callback_data="s:intervals")
    kb.button(text="⬅️ 菜单", callback_data="m:root")
    kb.adjust(2, 2, 1, 1)
    return kb.as_markup()


def intervals_menu(cfg) -> InlineKeyboardMarkup:
    kb = InlineKeyboardBuilder()
    kb.button(text=f"可用性：{cfg.interval('availability')} 分钟", callback_data="s:int:availability")
    kb.button(text=f"代理：{cfg.interval('proxy')} 分钟", callback_data="s:int:proxy")
    kb.button(text=f"限制：{cfg.interval('limits')} 分钟", callback_data="s:int:limits")
    kb.button(text="⬅️ 返回", callback_data="s:show")
    kb.adjust(1, 1, 1, 1)
    return kb.as_markup()


def autobackup_menu(cfg) -> InlineKeyboardMarkup:
    auto = cfg.autobackup
    kb = InlineKeyboardBuilder()
    kb.button(
        text="⏸ 停用" if auto.get("enabled") else "▶️ 启用",
        callback_data="b:auto:toggle",
    )
    kb.button(text=f"🕗 时间：{auto.get('time', '05:30')}", callback_data="b:auto:time")
    kb.button(
        text="📎 发送文件：是" if auto.get("send_file", True) else "📎 发送文件：否",
        callback_data="b:auto:file",
    )
    kb.button(text="⬅️ 返回", callback_data="b:show")
    kb.adjust(1, 1, 1, 1)
    return kb.as_markup()
