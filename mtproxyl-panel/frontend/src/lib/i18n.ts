/**
 * 公开中文分支使用的轻量界面本地化层。
 * 协议值、API 错误详情和用户输入会保留原文，避免静默改写运维数据。
 */
const RU_ZH: Record<string, string> = {
  'Дашборд': '仪表盘',
  'Доступность из России': '俄罗斯可用性',
  'Пользователи': '用户',
  'Телеметрия': '遥测',
  'Безопасность': '安全',
  'Апстримы и DC': '上游与数据中心',
  'Конфигурация': '配置',
  'Обновление': '更新',
  'Логи': '日志',
  'Режим работы': '工作模式',
  'Настройки прокси': '代理设置',
  'Трафик': '流量',
  'Лимитер и защита': '限流与防护',
  'Блокировка стран': '国家封锁',
  'Блокировка IP адресов': 'IP 地址封锁',
  'Telegram через WARP': '通过 WARP 连接 Telegram',
  'Бэкапы': '备份',
  'Маршруты': '路由',
  'Экспертные параметры': '专家参数',
  'Супер эксперт': '超级专家',
  'Обслуживание': '维护',
  'Телеграм-бот': 'Telegram 机器人',
  'Дополнения': '扩展',
  'Ещё': '更多',
  'Светлая тема': '浅色主题',
  'Тёмная тема': '深色主题',
  'Обновить': '刷新',
  'Выйти': '退出',
  'Управление MTProxy': 'MTProxy 管理',
  'Имя пользователя': '用户名',
  'Пароль': '密码',
  'Войти': '登录',
  'Вход…': '登录中…',
  'Не удалось войти': '登录失败',
  'Состояние': '状态',
  'Сохранить': '保存',
  'Сохранить и применить': '保存并应用',
  'Сохранение…': '保存中…',
  'Сохранение...': '保存中…',
  'Отмена': '取消',
  'Продолжить': '继续',
  'Выполнение…': '执行中…',
  'Удалить': '删除',
  'Удаление…': '删除中…',
  'Изменить': '编辑',
  'Создать': '创建',
  'Добавить': '添加',
  'Добавление…': '添加中…',
  'Закрыть': '关闭',
  'Включить': '启用',
  'Выключить': '停用',
  'Включено': '已启用',
  'Выключено': '已停用',
  'ВКЛ': '开',
  'ВЫКЛ': '关',
  'ВКЛЮЧЁН': '已启用',
  'ВЫКЛЮЧЕН': '已停用',
  'Работает': '运行中',
  'Остановлен': '已停止',
  'Не установлен': '未安装',
  'Не найден': '未找到',
  'Неизвестно': '未知',
  'неизвестно': '未知',
  'Готово': '完成',
  'Ошибка': '错误',
  'Доступен': '可用',
  'Частично': '部分可用',
  'Недоступен': '不可用',
  'Доступность': '可用性',
  'Проверка': '检查',
  'Проверить': '检查',
  'Проверка…': '检查中…',
  'Проверить сейчас': '立即检查',
  'Проверки ещё не проводились': '尚未进行检查',
  'Загрузка…': '加载中…',
  'Загрузка': '加载',
  'Ничего не найдено': '未找到内容',
  'Список пуст': '列表为空',
  'Нет данных': '无数据',
  'Время работы': '运行时间',
  'Всего соединений': '连接总数',
  'Ошибочных соединений': '错误连接',
  'Активных IP': '活跃 IP',
  'Всего трафика': '总流量',
  'Информация о системе': '系统信息',
  'Текущая версия': '当前版本',
  'Опубликована': '发布时间',
  'Пользователь': '用户',
  'Соединения': '连接数',
  'Недавние IP': '最近 IP',
  'История IP': 'IP 历史',
  'Квота': '配额',
  'Срок действия': '有效期',
  'Действия': '操作',
  'Поиск пользователей…': '搜索用户…',
  'Пользователи не найдены': '未找到用户',
  'Пользователи не заданы': '尚未配置用户',
  'Создать пользователя': '创建用户',
  'Создание пользователя': '创建用户',
  'Редактирование пользователя': '编辑用户',
  'Скрыть': '隐藏',
  'Показать': '显示',
  'Сбросить': '重置',
  'Сбросить квоту': '重置配额',
  'Сбросить всё': '全部重置',
  'Сброс…': '重置中…',
  'Удаление пользователя': '删除用户',
  'Сброс всех квот': '重置全部配额',
  'Подключение': '连接',
  'Маскировка': '伪装',
  'Нагрузка и протокол': '负载与协议',
  'Служебные порты': '服务端口',
  'Настройки сервера': '服务器设置',
  'Порт': '端口',
  'Адрес IPv4': 'IPv4 地址',
  'Адрес IPv6': 'IPv6 地址',
  'Сеть': '网络',
  'Таймауты (секунды)': '超时（秒）',
  'Движок': '引擎',
  'Бинарник MTProxyL-Telemt (systemd)': 'MTProxyL-Telemt 二进制文件（systemd）',
  'Docker-контейнер': 'Docker 容器',
  'Только WEB': '仅 WEB',
  'Только MTProto': '仅 MTProto',
  'Исходящие маршруты': '出站路由',
  'Самоподписанный': '自签名证书',
  'Источник сайта': '网站来源',
  'Каталог сайта': '网站目录',
  'Сертификат': '证书',
  'Домен': '域名',
  'Режим': '模式',
  'Сайт-заглушка': '占位网站',
  'Телеметрия: ядро': '遥测：核心',
  'Телеметрия: пользователи': '遥测：用户',
  'API только на чтение': 'API 只读',
  'Белый список API': 'API 白名单',
  'Уровень логирования': '日志级别',
  'Последняя проверка': '上次检查',
  'Сохранено': '已保存',
};

export function translate(value: string): string {
  return RU_ZH[value] ?? value;
}

export const locale = 'zh-CN';

function translateNode(root: Node): void {
  const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
  const nodes: Text[] = [];
  let current: Node | null;
  while ((current = walker.nextNode())) nodes.push(current as Text);
  for (const node of nodes) {
    const raw = node.nodeValue ?? '';
    const trimmed = raw.trim();
    const translated = RU_ZH[trimmed];
    if (translated && translated !== trimmed) {
      node.nodeValue = raw.replace(trimmed, translated);
    }
  }
}

/** 翻译延迟渲染的标签和原生控件提示，不修改数据值。 */
export function installDomTranslator(): () => void {
  if (typeof document === 'undefined') return () => undefined;
  translateNode(document.body);
  const attributes = ['title', 'placeholder', 'aria-label'];
  const translateAttributes = (element: Element) => {
    for (const attribute of attributes) {
      const value = element.getAttribute(attribute);
      if (value && RU_ZH[value]) element.setAttribute(attribute, RU_ZH[value]);
    }
  };
  document.querySelectorAll('*').forEach(translateAttributes);
  const observer = new MutationObserver((records) => {
    for (const record of records) {
      if (record.type === 'childList') {
        record.addedNodes.forEach((node) => {
          if (node.nodeType === Node.TEXT_NODE) translateNode(node.parentElement ?? node);
          else if (node.nodeType === Node.ELEMENT_NODE) {
            translateNode(node);
            translateAttributes(node as Element);
            (node as Element).querySelectorAll('*').forEach(translateAttributes);
          }
        });
      } else if (record.type === 'attributes' && record.target instanceof Element) {
        translateAttributes(record.target);
      }
    }
  });
  observer.observe(document.body, { childList: true, subtree: true, attributes: true, attributeFilter: attributes });
  return () => observer.disconnect();
}
