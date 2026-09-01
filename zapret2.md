# Zapret2 MTProto fix（中文说明）

Zapret2 在服务器端通过 NFQUEUE 拦截 MTProto 首个数据包，对 ClientHello 进行分片、校验和扰动以及 TCP 窗口控制。客户端无需安装额外软件。

MTProxyL 已在管理菜单中集成安装、启停、规则应用和卸载。手工部署时可参考俄文原始说明 [zapret2.ru.md](zapret2.ru.md)，并将其中的命令、路径、端口和服务名保持不变；这些标识属于运行协议，不应翻译。

常用检查：

```bash
nft list table ip MTProtoL
cat /proc/net/netfilter/nfnetlink_queue
sysctl -n net.ipv4.tcp_tw_reuse
```

生产环境修改前请确认代理端口、NFQUEUE 队列没有被其他服务占用，并保留可回滚的配置备份。
