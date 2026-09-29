"""Пользователи, лимиты, ссылки и QR-коды."""

from __future__ import annotations

import asyncio
import logging
import re
import shutil

from aiogram import F, Router
from aiogram.filters import Command
from aiogram.fsm.context import FSMContext
from aiogram.fsm.state import State, StatesGroup
from aiogram.types import CallbackQuery, Message

from . import cli, keyboards as kb
from .format import esc, human_bytes, link_text, user_card, users_page_text, web_link
from .ui import ack, notice, render, report_error, stale_button

log = logging.getLogger(__name__)
router = Router(name="users")

# Метка идёт в аргумент sudo-правила `secret add [A-Za-z0-9]*`, поэтому набор
# символов ограничен здесь же: иначе отказ придёт из sudo и будет непонятным.
LABEL_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_-]{0,31}$")
DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


class UserForm(StatesGroup):
    add = State()
    rename = State()
    limit = State()


def _page_of(users: list[dict], label: str) -> int:
    for index, user in enumerate(users):
        if user.get("label") == label:
            return index // kb.USERS_PER_PAGE
    return 0


def _find(users: list[dict], label: str) -> dict | None:
    return next((u for u in users if u.get("label") == label), None)


async def _resolve(call: CallbackQuery) -> tuple[str, list[dict]] | None:
    """Метка из кнопки и свежий список. None — кнопка из старого меню."""
    key = call.data.rsplit(":", 1)[-1]
    label = kb.label_for(key)
    if label is None:
        await notice(call, stale_button())
        return None
    return label, await cli.secrets()


# ── Список и карточка ────────────────────────────────────────────────────────

async def show_users(event: Message | CallbackQuery, page: int = 0, note: str = "") -> None:
    users = await cli.secrets()
    await render(event, users_page_text(users, page, kb.USERS_PER_PAGE, note),
                 kb.users_page(users, page, "u"))


async def show_card(event: Message | CallbackQuery, label: str, note: str = "") -> None:
    users = await cli.secrets()
    user = _find(users, label)
    if user is None:
        await show_users(event, 0, "用户已不存在，列表已刷新")
        return
    text = user_card(user)
    if note:
        text = f"{note}\n\n{text}"
    await render(event, text,
                 kb.user_card(kb.key_for(label), bool(user.get("enabled")), _page_of(users, label)))


@router.message(Command("users"))
async def cmd_users(message: Message) -> None:
    try:
        await show_users(message)
    except Exception as exc:
        await report_error(message, exc)


@router.callback_query(F.data.startswith("u:list:"))
async def cb_users_list(call: CallbackQuery, state: FSMContext) -> None:
    await state.clear()
    await ack(call)
    try:
        await show_users(call, int(call.data.split(":")[2]))
    except Exception as exc:
        await report_error(call, exc)


@router.callback_query(F.data.startswith("u:show:"))
async def cb_user_show(call: CallbackQuery, state: FSMContext) -> None:
    await state.clear()
    resolved = await _resolve(call)
    if resolved is None:
        return
    label, _ = resolved
    await ack(call)
    try:
        await show_card(call, label)
    except Exception as exc:
        await report_error(call, exc)


# ── Добавление ───────────────────────────────────────────────────────────────

@router.callback_query(F.data == "u:add")
async def cb_user_add(call: CallbackQuery, state: FSMContext) -> None:
    await ack(call)
    await state.set_state(UserForm.add)
    await render(
        call,
        "<b>新建用户</b>\n\n请发送用户名。\n"
        "只能包含拉丁字母、数字、连字符和下划线，最多 32 个字符。",
        kb.cancel("u:list:0"),
    )


@router.message(UserForm.add, ~F.text.startswith("/"))
async def do_user_add(message: Message, state: FSMContext) -> None:
    label = (message.text or "").strip()
    if not LABEL_RE.match(label):
        await render(
            message,
            "⚠️ 用户名格式不正确：只能包含拉丁字母、数字、连字符和下划线，最多 32 个字符。\n\n"
            "请重新发送。",
            kb.cancel("u:list:0"),
        )
        return
    await state.clear()
    try:
        await cli.secret_add(label)
    except Exception as exc:
        await report_error(message, exc)
        return
    await send_link(message, label, f"✅ 已添加 <b>{esc(label)}</b>")


# ── Включение, переименование, удаление ──────────────────────────────────────

@router.callback_query(F.data.startswith("u:toggle:"))
async def cb_user_toggle(call: CallbackQuery) -> None:
    await ack(call)
    resolved = await _resolve(call)
    if resolved is None:
        return
    label, users = resolved
    user = _find(users, label) or {}
    enable = not user.get("enabled", True)
    await render(call, f"⏳ {'正在启用' if enable else '正在停用'} {esc(label)}…")
    try:
        await cli.secret_toggle(label, enable)
    except Exception as exc:
        await report_error(call, exc)
        await show_card(call, label)
        return
    await show_card(call, label, "✅ 已启用" if enable else "⛔ 已停用")


@router.callback_query(F.data.startswith("u:rename:"))
async def cb_user_rename(call: CallbackQuery, state: FSMContext) -> None:
    resolved = await _resolve(call)
    if resolved is None:
        return
    label, _ = resolved
    await ack(call)
    await state.set_state(UserForm.rename)
    await state.update_data(label=label)
    await render(call, f"<b>重命名 · {esc(label)}</b>\n\n请发送新用户名。",
                 kb.cancel(f"u:show:{kb.key_for(label)}"))


@router.message(UserForm.rename, ~F.text.startswith("/"))
async def do_user_rename(message: Message, state: FSMContext) -> None:
    new = (message.text or "").strip()
    data = await state.get_data()
    old = data.get("label", "")
    if not LABEL_RE.match(new):
        await render(message, "⚠️ 用户名格式不正确：只能包含拉丁字母、数字、连字符和下划线。\n\n"
                              "请重新发送。",
                     kb.cancel(f"u:show:{kb.key_for(old)}"))
        return
    await state.clear()
    try:
        await cli.secret_rename(old, new)
    except Exception as exc:
        await report_error(message, exc)
        return
    await show_card(message, new, f"✅ <b>{esc(old)}</b> → <b>{esc(new)}</b>")


@router.callback_query(F.data.startswith("u:del:"))
async def cb_user_del(call: CallbackQuery) -> None:
    resolved = await _resolve(call)
    if resolved is None:
        return
    label, _ = resolved
    key = kb.key_for(label)
    await ack(call)
    await render(call, f"确定删除 <b>{esc(label)}</b>？\n\n链接将立即失效。",
                 kb.confirm(f"u:delyes:{key}", f"u:show:{key}"))


@router.callback_query(F.data.startswith("u:delyes:"))
async def cb_user_del_yes(call: CallbackQuery) -> None:
    await ack(call)
    resolved = await _resolve(call)
    if resolved is None:
        return
    label, _ = resolved
    await render(call, f"⏳ 正在删除 {esc(label)}…")
    try:
        await cli.secret_remove(label)
    except Exception as exc:
        await report_error(call, exc)
        await show_users(call, 0)
        return
    await show_users(call, 0, f"🗑 已删除 <b>{esc(label)}</b>")


# ── Лимиты ───────────────────────────────────────────────────────────────────

LIMIT_PROMPT = {
    "conns": ("最大并发连接数", "0 表示不限制"),
    "ips": ("最大唯一地址数", "0 表示不限制"),
    "quota": ("流量配额（GB）", "0 表示不限制，也可以使用小数，例如 1.5"),
    "expires": ("结束日期", "格式为 YYYY-MM-DD，输入“无”可取消期限"),
}


async def show_limits(event: Message | CallbackQuery, label: str, note: str = "") -> None:
    users = await cli.secrets()
    user = _find(users, label) or {}
    lines = []
    if note:
        lines += [note, ""]
    lines += [
        f"<b>限制 · {esc(label)}</b>",
        "",
        f"连接数：{user.get('max_conns') or '不限制'}",
        f"地址数：{user.get('max_ips') or '不限制'}",
        f"配额：{human_bytes(user['quota_bytes']) if user.get('quota_bytes') else '不限制'}",
        f"期限：{esc(user.get('expires') or '永久')}",
    ]
    await render(event, "\n".join(lines), kb.limits_menu(kb.key_for(label)))


@router.callback_query(F.data.startswith("u:limits:"))
async def cb_limits(call: CallbackQuery, state: FSMContext) -> None:
    await state.clear()
    resolved = await _resolve(call)
    if resolved is None:
        return
    label, _ = resolved
    await ack(call)
    try:
        await show_limits(call, label)
    except Exception as exc:
        await report_error(call, exc)


@router.callback_query(F.data.startswith("u:lim:"))
async def cb_limit_edit(call: CallbackQuery, state: FSMContext) -> None:
    await ack(call)
    _, _, field, key = call.data.split(":", 3)
    label = kb.label_for(key)
    if label is None:
        await notice(call, stale_button())
        return

    if field == "clear":
        await render(call, "⏳ 正在清除限制…")
        try:
            await cli.secret_limits(label, 0, 0, 0, "")
        except Exception as exc:
            await report_error(call, exc)
            await show_limits(call, label)
            return
        await show_limits(call, label, "✅ 已清除全部限制")
        return

    title, hint = LIMIT_PROMPT[field]
    await state.set_state(UserForm.limit)
    await state.update_data(label=label, field=field)
    await render(call, f"<b>{title}</b>\n用户：{esc(label)}\n\n{hint}\n\n请发送数值。",
                 kb.cancel(f"u:limits:{key}"))


@router.message(UserForm.limit, ~F.text.startswith("/"))
async def do_limit_set(message: Message, state: FSMContext) -> None:
    data = await state.get_data()
    field, label = data.get("field", ""), data.get("label", "")
    value = (message.text or "").strip()
    back = kb.cancel(f"u:limits:{kb.key_for(label)}")

    users = await cli.secrets()
    user = _find(users, label)
    if user is None:
        await state.clear()
        await show_users(message, 0, "用户已不存在，列表已刷新")
        return

    conns = int(user.get("max_conns") or 0)
    ips = int(user.get("max_ips") or 0)
    quota = int(user.get("quota_bytes") or 0)
    expires = str(user.get("expires") or "")

    if field in ("conns", "ips"):
        if not value.isdigit():
            await render(message, "⚠️ 请输入整数，0 表示不限制。\n\n请重新发送。", back)
            return
        if field == "conns":
            conns = int(value)
        else:
            ips = int(value)
    elif field == "quota":
        try:
            gigabytes = float(value.replace(",", "."))
        except ValueError:
            await render(message, "⚠️ 请输入 GB 数值，0 表示不限制。\n\n请重新发送。", back)
            return
        if gigabytes < 0:
            await render(message, "⚠️ 配额不能为负数。\n\n请重新发送。", back)
            return
        quota = int(gigabytes * 1024 ** 3)
    elif field == "expires":
        if value.lower() in ("нет", "-", "0"):
            expires = ""
        elif DATE_RE.match(value):
            expires = value
        else:
            await render(message, "⚠️ 格式必须为 YYYY-MM-DD，或输入“无”。\n\n请重新发送。", back)
            return

    await state.clear()
    try:
        await cli.secret_limits(label, conns, ips, quota, expires)
    except Exception as exc:
        await report_error(message, exc)
        return
    await show_limits(message, label, "✅ 限制已更新")


# ── Ссылки и QR ──────────────────────────────────────────────────────────────

async def make_qr(url: str) -> bytes | None:
    """QR рисует qrencode: тянуть ради картинки Pillow в venv незачем."""
    binary = shutil.which("qrencode")
    if not binary:
        return None
    proc = await asyncio.create_subprocess_exec(
        binary, "-o", "-", "-t", "PNG", "-s", "8", "-m", "2", url,
        stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.DEVNULL,
    )
    out, _ = await proc.communicate()
    return out if proc.returncode == 0 and out else None


async def send_link(event: Message | CallbackQuery, label: str, note: str = "") -> None:
    """Ссылка с QR — такой же экран меню, как остальные: пересылают её из
    чата целиком, а копить их в истории незачем."""
    try:
        tg_links = await cli.secret_links(label)
    except Exception as exc:
        await report_error(event, exc)
        return
    # QR — на первую ссылку: их бывает две (dd и ee), а картинка в экране одна.
    png = await make_qr(web_link(tg_links[0]))
    text = link_text(label, tg_links)
    if note:
        text = f"{note}\n\n{text}"
    await render(event, text, kb.link_card(kb.key_for(label)),
                 photo=png, filename=f"{label}.png")


@router.message(Command("link"))
async def cmd_link(message: Message) -> None:
    parts = (message.text or "").split(maxsplit=1)
    try:
        users = await cli.secrets()
    except Exception as exc:
        await report_error(message, exc)
        return
    if len(parts) == 2 and parts[1].strip():
        label = parts[1].strip()
        if _find(users, label) is None:
            await show_users(message, 0, f"找不到用户 <b>{esc(label)}</b>")
            return
        await send_link(message, label)
        return
    await render(message, "<b>代理链接</b>\n\n请选择用户。",
                 kb.users_page(users, 0, "l"))


@router.callback_query(F.data.startswith("l:list:"))
async def cb_links_list(call: CallbackQuery, state: FSMContext) -> None:
    await state.clear()
    await ack(call)
    try:
        users = await cli.secrets()
    except Exception as exc:
        await report_error(call, exc)
        return
    await render(call, "<b>代理链接</b>\n\n请选择用户。",
                 kb.users_page(users, int(call.data.split(":")[2]), "l"))


@router.callback_query(F.data.startswith("l:get:"))
async def cb_link_get(call: CallbackQuery) -> None:
    key = call.data.rsplit(":", 1)[-1]
    label = kb.label_for(key)
    if label is None:
        await ack(call)
        await notice(call, stale_button())
        return
    await ack(call)
    await send_link(call, label)
