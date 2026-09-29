"""Точка входа службы mtproxyl-tgbot."""

from __future__ import annotations

import asyncio
import logging
import sys

from aiogram import BaseMiddleware, Bot, Dispatcher
from aiogram.client.default import DefaultBotProperties
from aiogram.client.session.aiohttp import AiohttpSession
from aiogram.enums import ParseMode
from aiogram.exceptions import (
    TelegramAPIError,
    TelegramBadRequest,
    TelegramUnauthorizedError,
)
from aiogram.fsm.storage.memory import MemoryStorage
from aiogram.types import BotCommand, CallbackQuery, ErrorEvent, Message, TelegramObject

from . import config, handlers_ops, handlers_users, notify

log = logging.getLogger("mtproxyl-tgbot")

COMMANDS = [
    BotCommand(command="menu", description="主菜单"),
    BotCommand(command="status", description="代理状态"),
    BotCommand(command="users", description="用户"),
    BotCommand(command="link", description="链接和二维码"),
    BotCommand(command="traffic", description="流量"),
    BotCommand(command="availability", description="俄罗斯可用性"),
    BotCommand(command="check", description="立即检查可用性"),
    BotCommand(command="backup", description="备份到聊天"),
    BotCommand(command="settings", description="通知和定时器"),
    BotCommand(command="help", description="全部命令"),
]


class AdminOnly(BaseMiddleware):
    """Список админов читается из конфига на каждом апдейте: добавленный в
    меню MTProxyL получает доступ сразу, без перезапуска службы."""

    async def __call__(self, handler, event: TelegramObject, data: dict):
        user = data.get("event_from_user")
        admins = config.load().admins
        if user is None or user.id not in admins:
            log.warning("отклонён апдейт от %s", getattr(user, "id", "?"))
            if isinstance(event, Message):
                await event.answer("此机器人只服务配置的管理员。")
            elif isinstance(event, CallbackQuery):
                await event.answer("无权访问", show_alert=True)
            return None
        return await handler(event, data)


class CleanChat(BaseMiddleware):
    """В истории должны остаться только уведомления бота, а не переписка с ним.

    Внешняя, а не внутренняя: сообщение надо убрать и тогда, когда обработчика
    для него не нашлось — иначе «20», отправленное мимо диалога, так и висело
    бы в чате. Удаляем после обработки: до неё нельзя, обработчику нужен текст.
    """

    async def __call__(self, handler, event: TelegramObject, data: dict):
        try:
            return await handler(event, data)
        finally:
            user = data.get("event_from_user")
            if isinstance(event, Message) and user is not None \
                    and user.id in config.load().admins:
                try:
                    await event.delete()
                except TelegramBadRequest as exc:
                    # Право удалять входящие в личной переписке есть всегда, но
                    # сообщение могли убрать раньше — и это не повод шуметь.
                    log.debug("не удалось удалить сообщение: %s", exc)


async def on_error(event: ErrorEvent, bot: Bot) -> bool:
    """Последний рубеж: без него сбой в обработчике оставляет человека перед
    экраном «⏳ …» без объяснений."""
    log.exception("необработанный сбой: %s", event.exception)
    chat = None
    update = event.update
    if update.message is not None:
        chat = update.message.chat.id
    elif update.callback_query is not None and update.callback_query.message is not None:
        chat = update.callback_query.message.chat.id
    if chat is not None:
        try:
            # bot приходит аргументом: у ErrorEvent своего bot нет, и обращение
            # к нему роняло сам обработчик ошибок.
            await bot.send_message(
                chat, "⚠️ 操作失败，请重新打开菜单：/menu")
        except TelegramAPIError:
            pass
    return True


async def main() -> int:
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )
    cfg = config.load(force=True)
    if not cfg.token:
        log.error("在 %s 中没有 Token。请配置机器人：mtproxyl tgbot setup", config.CONFIG_PATH)
        return 1
    if not cfg.admins:
        log.error("在 %s 中没有管理员，机器人不会允许任何人进入。"
                  "请配置：mtproxyl tgbot setup", config.CONFIG_PATH)
        return 1

    # Прокси задан — весь разговор с Telegram идёт через него. Схему socks5://
    # умеет не сам aiohttp, а aiohttp-socks; он в requirements, но у бота,
    # обновлённого без пересборки venv, его может не быть — тогда честнее
    # сказать об этом в журнал, чем падать при первом же запросе.
    session = None
    if cfg.proxy:
        try:
            session = AiohttpSession(proxy=cfg.proxy)
            log.info("Telegram через прокси %s", cfg.proxy)
        except Exception as exc:
            log.error("не удалось поднять сессию через прокси %s: %s", cfg.proxy, exc)
            log.error("проверьте, что в venv стоит aiohttp-socks: mtproxyl tgbot update")
            raise
    bot = Bot(cfg.token, default=DefaultBotProperties(parse_mode=ParseMode.HTML), session=session)
    dp = Dispatcher(storage=MemoryStorage())
    dp.message.middleware(AdminOnly())
    dp.callback_query.middleware(AdminOnly())
    dp.message.outer_middleware(CleanChat())
    dp.include_router(handlers_users.router)
    dp.include_router(handlers_ops.router)
    dp.errors.register(on_error)

    try:
        await bot.set_my_commands(COMMANDS)
    except Exception as exc:  # noqa: BLE001 — список команд не стоит падения
        log.warning("не удалось объявить команды: %s", exc)

    watcher = asyncio.create_task(notify.run(bot))
    try:
        # Пропускаем накопленное за время простоя: команды из прошлой недели
        # выполнять поздно, а «перезапусти прокси» — ещё и опасно.
        await bot.delete_webhook(drop_pending_updates=True)
        await dp.start_polling(bot, allowed_updates=dp.resolve_used_update_types())
    except TelegramUnauthorizedError:
        # Самая частая ошибка настройки. Трассировка на неё в журнале только
        # мешает: она не про код.
        log.error("Telegram не принял токен. Задайте заново: mtproxyl tgbot setup")
        return 1
    finally:
        watcher.cancel()
        await asyncio.gather(watcher, return_exceptions=True)
        await bot.session.close()
    return 0


if __name__ == "__main__":
    try:
        sys.exit(asyncio.run(main()))
    except KeyboardInterrupt:
        sys.exit(0)
