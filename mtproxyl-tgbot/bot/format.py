"""Тексты сообщений. Разметка HTML: её проще не сломать чужой строкой."""

from __future__ import annotations

import html
from datetime import datetime, timezone
from typing import Any
from urllib.parse import parse_qs, urlsplit

LEVEL_ICON = {"green": "🟢", "yellow": "🟡", "red": "🔴"}


def esc(value: Any) -> str:
    return html.escape(str(value), quote=False)


def human_bytes(num: Any) -> str:
    try:
        value = float(num or 0)
    except (TypeError, ValueError):
        return "0 B"
    for unit in ("B", "KB", "MB", "GB", "TB"):
        if value < 1024 or unit == "ТБ":
            return f"{value:.0f} {unit}" if unit == "Б" else f"{value:.1f} {unit}"
        value /= 1024
    return f"{value:.1f} TB"


def human_duration(seconds: Any) -> str:
    try:
        total = int(seconds or 0)
    except (TypeError, ValueError):
        return "—"
    if total < 60:
        return f"{total} 秒"
    if total < 3600:
        return f"{total // 60} 分钟"
    if total < 86400:
        return f"{total // 3600} 小时 {total % 3600 // 60} 分钟"
    return f"{total // 86400} 天 {total % 86400 // 3600} 小时"


def age_since(iso: str) -> str:
    """Сколько прошло с момента в RFC3339. Пусто — «—»."""
    if not iso:
        return "—"
    try:
        moment = datetime.fromisoformat(iso.replace("Z", "+00:00"))
    except ValueError:
        return "—"
    delta = (datetime.now(timezone.utc) - moment).total_seconds()
    return f"{human_duration(delta)}前"


# ── Экраны ───────────────────────────────────────────────────────────────────

def status_text(st: dict, md: dict) -> str:
    running = st.get("status") == "running"
    icon = "🟢" if running else "🔴"
    mode_name = "Reanimator（重建器）" if md.get("mode") == "reanimator" else "Manager（管理器）"
    web = st.get("web") or {}
    web_only = web.get("proxy_mode") == "web"
    lines = [
        f"<b>MTProxyL v{esc(st.get('version', '?'))}</b> · {esc(mode_name)}",
        "",
        f"{icon} 代理：<b>{'运行中' if running else '已停止'}</b>",
        f"模式：<code>{'仅 WEB' if web_only else 'MTProto + WEB' if web.get('enabled') else 'MTProto'}</code>",
    ]
    if web_only:
        lines.append(f"WEB: <code>{esc(web.get('domain') or '—')}:443</code>")
    else:
        lines.append(f"Порт: <code>{esc(st.get('port', '?'))}</code>")
        lines.append(f"Домен (SNI): <code>{esc(st.get('domain') or '—')}</code>")
    if running:
        lines.append(f"运行时间：{human_duration(st.get('uptime'))}")
    lines.append(f"连接数：{esc(st.get('connections', 0))}")
    lines.append(f"唯一 IP：{esc(st.get('unique_ips', 0))}")
    # traffic_total есть в обоих режимах; in/out — только у менеджера, у цели
    # API направления не разделяет.
    traffic = f"流量：{human_bytes(st.get('traffic_total'))}"
    if st.get("traffic_in") is not None or st.get("traffic_out") is not None:
        traffic += (
            f" (↓ {human_bytes(st.get('traffic_in'))}"
            f" ↑ {human_bytes(st.get('traffic_out'))})"
        )
    lines.append(traffic)
    if md.get("mode") == "reanimator":
        lines.append(f"目标：<code>{esc(md.get('detected_mode') or '未知')}</code>")
    # WEB — отдельный тип прокси на том же порту, но со своим именем.
    if web.get("enabled") and not web_only:
        lines.append(f"WEB Proxy: <code>{esc(web.get('domain') or '—')}</code>"
                     f" ({esc(web.get('carrier') or '')})")
    return "\n".join(lines)


# ── Таблицы ──────────────────────────────────────────────────────────────────
# Telegram не умеет markdown-таблицы, зато умеет моноширинный блок — в нём
# колонки держатся сами. Ширина под узкий экран телефона: длиннее ~34 символов
# строка переносится и таблица рассыпается.

# Ширина колонки считается в символах, а эмодзи занимает две клетки. Поэтому
# в колонке-маркере эмодзи должно быть в каждой строке — иначе строки с ним
# окажутся на клетку шире соседних и таблица поедет.
def _cell(value: str, width: int, right: bool = False) -> str:
    text = str(value)
    if len(text) > width:
        text = text[: width - 1] + "…"
    return text.rjust(width) if right else text.ljust(width)


def _table(header: list[tuple[str, int, bool]], rows: list[list[str]]) -> str:
    """header — (заголовок, ширина, выравнивание вправо)."""
    lines = [" ".join(_cell(title, width, right) for title, width, right in header)]
    lines.append("─" * min(sum(w for _, w, _ in header) + len(header) - 1, 40))
    for row in rows:
        lines.append(" ".join(
            _cell(value, width, right) for value, (_, width, right) in zip(row, header)
        ))
    return "<pre>" + esc("\n".join(lines)) + "</pre>"


def users_page_text(users: list[dict], page: int, per_page: int, note: str = "") -> str:
    total = len(users)
    head = f"{note}\n\n" if note else ""
    if not total:
        return f"{head}<b>用户</b>\n\n目前没有用户，点击下方按钮添加第一个。"
    pages = max(1, (total + per_page - 1) // per_page)
    page = max(0, min(page, pages - 1))
    active = sum(1 for u in users if u.get("enabled"))
    chunk = users[page * per_page:(page + 1) * per_page]

    rows = []
    for user in chunk:
        mark = "🟢" if user.get("enabled", True) else "⛔"
        limits = "".join([
            "с" if user.get("max_conns") else "",
            "а" if user.get("max_ips") else "",
            "к" if user.get("quota_bytes") else "",
            "д" if user.get("expires") else "",
        ])
        rows.append([mark, user.get("label", "?"), human_bytes(user.get("total_bytes")), limits])

    table = _table(
        [("", 1, False), ("名称", 14, False), ("流量", 9, True), ("限", 4, False)],
        rows,
    )
    return (
        f"{head}<b>用户</b> · {total} 个，启用 {active} 个\n"
        f"第 {page + 1}/{pages} 页\n{table}\n"
        "<i>限：连=连接，址=地址，额=配额，期=有效期</i>"
    )


def user_card(user: dict) -> str:
    label = esc(user.get("label", "?"))
    on = user.get("enabled", True)
    lines = [
        f"<b>{label}</b> — {'🟢 已启用' if on else '⛔ 已停用'}",
        "",
        f"流量：{human_bytes(user.get('total_bytes'))}"
        f" (↓ {human_bytes(user.get('total_in'))} ↑ {human_bytes(user.get('total_out'))})",
    ]
    limits = []
    if user.get("max_conns"):
        limits.append(f"连接数 ≤ {user['max_conns']}")
    if user.get("max_ips"):
        limits.append(f"地址数 ≤ {user['max_ips']}")
    if user.get("quota_bytes"):
        limits.append(f"配额 {human_bytes(user['quota_bytes'])}")
    if user.get("expires"):
        limits.append(f"до {esc(user['expires'])}")
    lines.append("限制：" + (", ".join(limits) if limits else "未设置"))
    if user.get("ip_history"):
        lines.append(f"历史地址数：{len(user['ip_history'])}")
    return "\n".join(lines)


def link_text(label: str, tg_links: str | list[str]) -> str:
    """Ссылка кнопкой и она же текстом — второе для копирования вручную.
    Ссылок может быть несколько: с выключенной маскировкой движок принимает и
    dd, и ee. Первая — основная, остальные идут следом подписанными."""
    links = [tg_links] if isinstance(tg_links, str) else list(tg_links)
    parts = [
        f"<b>{esc(label)}</b>",
        "",
        f'👉 <b><a href="{esc(links[0])}">连接</a></b>',
        "",
        f"<code>{esc(web_link(links[0]))}</code>",
    ]
    for extra in links[1:]:
        # Кнопкой тоже: у WEB копия — это tg://webproxy, вручную её не набрать.
        parts += [
            "",
            f"<i>{esc(_link_kind(extra))}</i>",
            f'👉 <a href="{esc(extra)}">连接</a>',
            f"<code>{esc(web_link(extra))}</code>",
        ]
    return "\n".join(parts)


def _link_kind(tg_link: str) -> str:
    """Вид ссылки виден по началу секрета: ee — TLS-маскировка, dd — secure.
    У WEB отдельная схема: там dd означает лишь представление секрета."""
    if _is_webproxy(tg_link):
        return "另一条链接（WEB）"
    secret = parse_qs(urlsplit(tg_link).query).get("secret", [""])[0]
    if secret.startswith("ee"):
        return "另一条链接（ee · TLS）"
    if secret.startswith("dd"):
        return "另一条链接（dd · secure）"
    return "另一条链接"


def _is_webproxy(tg_link: str) -> bool:
    return urlsplit(tg_link).netloc == "webproxy"


def web_link(tg_link: str) -> str:
    """tg://proxy?… → https://t.me/proxy?… — то же самое, но открывается везде.
    У tg://webproxy аналога на t.me нет, поэтому её отдаём как есть: подменённая
    ссылка вела бы в никуда."""
    if _is_webproxy(tg_link):
        return tg_link
    parts = urlsplit(tg_link)
    return f"https://t.me/proxy?{parts.query}" if parts.query else tg_link


def traffic_text(report: dict) -> str:
    users = report.get("users") or []
    rows = sorted(users, key=lambda u: u.get("total") or 0, reverse=True)
    if not rows:
        return "<b>按用户统计流量</b>\n\n暂无数据。"

    shown = rows[:25]
    table = _table(
        [("", 1, False), ("名称", 13, False), ("流量", 9, True), ("连接", 4, True), ("IP", 3, True)],
        [
            [
                "🟢" if u.get("enabled", True) else "⛔",
                u.get("user", "?"),
                human_bytes(u.get("total")),
                str(u.get("connections") or 0),
                str(u.get("unique_ips") or 0),
            ]
            for u in shown
        ],
    )

    total_conns = sum(int(u.get("connections") or 0) for u in rows)
    total_ips = sum(int(u.get("unique_ips") or 0) for u in rows)
    total_bytes = sum(int(u.get("total") or 0) for u in rows)

    lines = ["<b>按用户统计流量</b>", table]
    lines.append(
        f"总计：{human_bytes(total_bytes)} · 连接 {total_conns} · 地址 {total_ips}"
    )
    if len(rows) > len(shown):
        lines.append(f"按流量显示 {len(shown)}/{len(rows)} 个用户。")
    if report.get("directional"):
        # Первой строкой может стоять сборная «удалённые пользователи» — она в
        # пример по направлениям не годится, это не один человек.
        top = next((u for u in shown if not u.get("deleted")), None)
        if top:
            lines.append(
                f"<i>{esc(top.get('user', '?'))}: ↓ {human_bytes(top.get('in'))}"
                f" ↑ {human_bytes(top.get('out'))}</i>"
            )
    else:
        lines.append("<i>目标只提供总量，不区分 ↓/↑。</i>")
    if not report.get("persistent"):
        lines.append("<i>目标重启时会同时清零计数器。</i>")
    return "\n".join(lines)


def availability_text(state: dict, with_probes: bool = False) -> str:
    result = state.get("result") or {}
    target = state.get("target") or {}
    quota = state.get("quota") or {}
    lines = ["<b>俄罗斯可用性</b>", ""]

    error = result.get("error")
    if not result:
        lines.append("尚未进行检查。")
    elif error:
        lines.append(f"⚠️ 暂无最新结果：{esc(error)}")
    else:
        icon = LEVEL_ICON.get(result.get("level", "red"), "🔴")
        lines.append(
            f"{icon} <b>{result.get('percentage', 0):.0f}%</b> — "
            f"{result.get('success_probes', 0)} из {result.get('total_probes', 0)} зондов"
        )
        lines.append(f"检查时间：{age_since(result.get('checked_at', ''))}")

    host = target.get("host") or "未确定"
    sni = target.get("sni")
    lines.append(f"目标：<code>{esc(host)}:{esc(target.get('port', 0))}</code>"
                 + (f" (SNI {esc(sni)})" if sni else ""))
    lines.append(
        f"自动检查：{'每 ' + str(state.get('interval', 15)) + ' 分钟' if state.get('auto_check') else '已停用'}"
        f" · 阈值 {state.get('threshold', 50)}%"
    )
    lines.append(
        f"配额：{quota.get('remaining', 0)}/{quota.get('budget', 0)} 个额度"
        + ("" if quota.get("has_token") else "（无 Token）")
    )

    if with_probes and result.get("probes"):
        probes = sorted(result["probes"], key=lambda p: not p.get("tls_success"))
        lines.append(_table(
            [("", 1, False), ("城市", 13, False), ("网络", 15, False)],
            [
                [
                    "✅" if p.get("tls_success") else "❌",
                    p.get("city") or "?",
                    p.get("network") or "?",
                ]
                for p in probes[:25]
            ],
        ))
        # Причины отказа одинаковы у большинства зондов — списком они бы
        # заняли экран, а сгруппированные читаются одной строкой.
        reasons: dict[str, int] = {}
        for probe in probes:
            if not probe.get("tls_success"):
                reason = (probe.get("error") or "无响应").rstrip(".")
                reasons[reason] = reasons.get(reason, 0) + 1
        if reasons:
            lines.append("<b>失败原因：</b>")
            lines += [
                f"• {esc(reason)} — {count}"
                for reason, count in sorted(reasons.items(), key=lambda kv: -kv[1])
            ]
    return "\n".join(lines)


def settings_text(cfg, manager: bool) -> str:
    notify = cfg.notify
    def flag(key: str) -> str:
        return "已启用" if notify.get(key, True) else "已停用"

    lines = [
        "<b>机器人设置</b>",
        "",
        f"可用性低于阈值：<b>{flag('availability')}</b>"
        f" · 每 {cfg.interval('availability')} 分钟检查",
        f"代理停止/恢复：<b>{flag('proxy')}</b>"
        f" · 每 {cfg.interval('proxy')} 分钟检查",
        f"用户限制：<b>{flag('limits')}</b>"
        f" · 每 {cfg.interval('limits')} 分钟检查",
    ]
    if manager:
        auto = cfg.autobackup
        state = f"{auto.get('time', '05:30')}" if auto.get("enabled") else "已停用"
        lines.append(f"自动备份结果：<b>{flag('backup')}</b>")
        lines.append(f"自动备份：<b>{state}</b>"
                     + (" · 发送文件到聊天" if auto.get("send_file") else " · 不发送文件"))
    lines += ["", f"管理员：{len(cfg.admins)}"]
    return "\n".join(lines)


HELP_TEXT = """<b>MTProxyL — 命令</b>

/menu — 按钮主菜单
/status — 代理状态
/users — 用户列表
/link — 链接和二维码
/traffic — 按用户统计流量
/availability — 俄罗斯可用性
/dc — Telegram 数据中心：RTT、写入器、覆盖率
/check — 立即检查可用性
/start_proxy、/stop_proxy、/restart_proxy — 代理控制
/backup — 创建备份并发送到这里（仅 Manager）
/settings — 通知和定时器
/help — 显示此帮助

以上功能也可以通过按钮使用：/menu。"""


def dc_text(report: dict) -> str:
    """Таблица дата-центров: RTT, писатели, покрытие."""
    if not report.get("available"):
        why = report.get("error") or "暂无数据"
        return f"<b>Telegram 数据中心</b>\n\n{esc(why)}"
    rows = report.get("dcs") or []
    threshold = int(report.get("threshold") or 0)
    table = _table(
        [("", 1, False), ("DC", 6, False), ("RTT", 6, True), ("写入", 7, True), ("覆盖", 5, True)],
        [
            [
                "✅" if d.get("ok") else "⚠️",
                str(d.get("dc")),
                f"{int(d.get('rtt_ms') or 0)} мс",
                f"{int(d.get('alive_writers') or 0)}/{int(d.get('required_writers') or 0)}",
                f"{int(d.get('coverage_pct') or 0)}%",
            ]
            for d in rows
        ],
    )
    coverage = int(report.get("coverage_pct") or 0)
    # Порог 0 — предупреждения выключены: показываем цифры без приговора.
    icon = "🟢" if threshold <= 0 or coverage >= threshold else "🔴"
    limit = "阈值已停用" if threshold <= 0 else f"阈值 {threshold}%"
    return (
        f"<b>Telegram 数据中心</b>\n"
        f"{icon} 覆盖率 {coverage}%，{limit} — 写入器 "
        f"{report.get('alive_writers', 0)}/{report.get('required_writers', 0)}\n{table}\n"
        "<i>写入器：当前存活数/所需数。这是引擎到 Telegram 的连接，不代表代理可用性。</i>"
    )
