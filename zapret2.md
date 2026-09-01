# Zapret2 MTProto 修复 - 手动安装

服务器绕过 MTProto 代理阻止：`nfqws2` 来自 [zapret2](https://github.com/bol-van/zapret2)
通过 NFQUEUE 拦截代理数据包并应用于第一个客户端数据包
无序 + badsum，以及 SYN+ACK 和空 ACK - TCP 窗口控制。对客户来说没有什么
无需安装，一切都在服务器上完成。

这些说明适用于手动安装。在 MTProxyL 中，从菜单中设置相同的内容
`NFT лимитер, Zapret2 и фиксы` → `Zapret2 MTProto fix`；如果你使用
经理，从那里安装 - 他还监视端口、队列和删除。

> 以下所有参数均以默认值显示。他们被选为
> 工作电路：部分长度 400，SYN+ACK 中的窗口 1400，空 ACK 中的窗口 10，
> 队列 NFQUEUE 200。 **无需更改它们** - 使用其他值、碎片
> ClientHello 停止工作。

下面使用的代理端口是`443`。如果您的代理正在侦听不同的端口，
在配置和 nftables 规则中替换 `443` - 这是唯一依赖的
从您的安装中。

---

## 会发生什么

|什么 |哪里 |
|-----|-----|
|二进制和 Lua 库 | `/opt/mtproxyl-zapret2/` |
|配置 `nfqws2` | `/etc/mtproxyl-zapret2/mtproto.conf` |
| Lua遍历脚本| `/opt/mtproxyl-zapret2/lua/mtproto.lua` |
|规则+启动脚本| `/usr/local/sbin/mtproxyl-zapret2-start.sh` |
|服务 | `mtproxyl-zapret2.service` |
| nftables 表 | `ip MTProtoL` |
|内核选项 | `/etc/sysctl.d/99-mtproxyl-zapret2.conf` |
| TCP 缓冲区优化 | `/etc/sysctl.d/99-mtproxyl-wscale.conf` *（如果需要）* |

---

## 1. 依赖关系

```bash
apt-get update && apt-get install -y nftables curl tar     # Debian/Ubuntu
# dnf install -y nftables curl tar                         # RHEL/Alma/Rocky
```

队列模块是由内核本身加载的，但你可以像这样检查它：

```bash
modprobe nfnetlink_queue
```

---

## 2. 二进制和 Lua 库

```bash
ARCH=linux-x86_64 # 对于 ARM64：linux-arm64
VER=v1.0.3

curl -fsSL -o /tmp/zapret2.tar.gz \
  "https://github.com/bol-van/zapret2/releases/download/${VER}/zapret2-${VER}.tar.gz"

mkdir -p /tmp/zapret2-unpack /opt/mtproxyl-zapret2/bin /opt/mtproxyl-zapret2/lua /etc/mtproxyl-zapret2
tar xzf /tmp/zapret2.tar.gz -C /tmp/zapret2-unpack
ROOT=$(find /tmp/zapret2-unpack -maxdepth 1 -mindepth 1 -type d | head -1)

cp -f "${ROOT}/binaries/${ARCH}/nfqws2" /opt/mtproxyl-zapret2/bin/
chmod +x /opt/mtproxyl-zapret2/bin/nfqws2

# zapret2 本身的 Lua 库（在存档中，它们位于 nfq2/lua 中，较少出现在 lua/ 或 nfq/lua 中）
LUA=$(for d in "${ROOT}/nfq2/lua" "${ROOT}/lua" "${ROOT}/nfq/lua"; do
        ls "$d"/zapret-lib.lua* >/dev/null 2>&1 && echo "$d" && break; done)
cp -f "${LUA}"/zapret-lib.lua*      /opt/mtproxyl-zapret2/lua/
cp -f "${LUA}"/zapret-antidpi.lua*  /opt/mtproxyl-zapret2/lua/

rm -rf /tmp/zapret2.tar.gz /tmp/zapret2-unpack
/opt/mtproxyl-zapret2/bin/nfqws2 --version
```

---

## 3.配置`nfqws2`

`/etc/mtproxyl-zapret2/mtproto.conf`:

```
--qnum 200
--fwmark=0x40000000
--server

--lua-init=@/opt/mtproxyl-zapret2/lua/zapret-lib.lua
--lua-init=@/opt/mtproxyl-zapret2/lua/zapret-antidpi.lua
--lua-init=@/opt/mtproxyl-zapret2/lua/mtproto.lua
--filter-tcp=443
--out-range=a
--in-range=a
--payload-disable=all
--lua-desync=lets_resend
--new
```

这里重要的是：

- `--qnum 200` - NFQUEUE 队列编号，与 nftables 规则中的编号相同。
如果队列200被另一个进程占用(`cat /proc/net/netfilter/nfnetlink_queue`)，
获取一个免费号码并在**此处和规则中进行更改**。
- `--fwmark=0x40000000` — `nfqws2` 标记其自己的数据包的标签，以便
不要重新处理它们。
- `--filter-tcp=443` — 代理端口。列出了多个端口和范围
用逗号分隔：`--filter-tcp=443,8443,9000-9100`。

---

## 4.Lua脚本

`/opt/mtproxyl-zapret2/lua/mtproto.lua`:

```lua
-- Zapret2 MTProto fix
-- 服务器绕过：无序+badsum+窗口控制+iOS fwmark绕过

function lets_resend(ctx, desync)
-- iOS指纹绕过：通过fwmark而不进行处理
    if bitand(desync.dis.tcp.th_flags, TH_SYN + TH_ACK) == TH_SYN then
        if desync.dis.tcp.th_win == 65535 and
           #desync.dis.tcp.options == 8 and
           desync.dis.tcp.options[1].kind == 2 and
           desync.dis.tcp.options[2].kind == 1 and
           desync.dis.tcp.options[3].kind == 3 and
           desync.dis.tcp.options[4].kind == 1 and
           desync.dis.tcp.options[5].kind == 1 and
           desync.dis.tcp.options[6].kind == 8 and
           desync.dis.tcp.options[7].kind == 4 and
           desync.dis.tcp.options[8].kind == 0 then
            instance_cutoff(ctx, nil)
            desync.arg.fwmark = 0x40000
            rawsend_dissect_segmented(desync)
            return VERDICT_DROP
        end
    end

-- SYN+ACK：记住ack并按住窗口
    if bitand(desync.dis.tcp.th_flags, TH_SYN + TH_ACK) == (TH_SYN + TH_ACK) then
        desync.track.lua_state["ack0"] = desync.dis.tcp.th_ack
        desync.dis.tcp.th_win = 1400
        return VERDICT_MODIFY
    end

-- 空ACK：按住窗口，在第一个有效负载后松开
    if direction_check(desync) and bitand(desync.dis.tcp.th_flags, TH_SYN + TH_ACK) == (TH_ACK) then
        local ack0 = desync.track and desync.track.lua_state["ack0"]
        if ack0 and (desync.dis.tcp.th_ack - ack0 >= 1400) then
            instance_cutoff(ctx, true)
            desync.arg.fwmark = 0x40000
            rawsend_dissect_segmented(desync)
            return VERDICT_DROP
        end
        desync.dis.tcp.th_win = 10
        return VERDICT_MODIFY
    end

-- 仅客户端的第一个数据包
    if #desync.dis.payload == 0 or desync.track == nil or desync.track.pos.client.tcp.rseq ~= 1 then
        return VERDICT_PASS
    end

-- 分成3部分，中间有badsum（无序）
    local len = 400
    local first  = string.sub(desync.dis.payload, 1, len)
    local second = string.sub(desync.dis.payload, len + 1, 2 * len)
    local third  = string.sub(desync.dis.payload, 2 * len + 1)
    rawsend_payload_segmented(desync, first)
    rawsend_payload_segmented(desync, third, 2 * len)
    desync.arg["badsum"] = true
    rawsend_payload_segmented(desync, second, len)
    instance_cutoff(ctx, false)
    return VERDICT_DROP
end
```

### 它是如何工作的

**1.客户端 SYN - 指纹验证。** iOS 客户端由一组 TCP 选项识别
SYN 中并通过 `fwmark` 离开而无需干预：它们不需要下面描述的方案。剩下的就按照剧本走下去。

**2. SYN+ACK - 按窗口。** 服务器不是真正的窗口（几十千字节）
声明 `1400` 字节。同时，`ack0` 被记住 - 其编号
然后考虑客户的进展。

**3.客户端分部分发送 ClientHello。** 它不会进入整个声明的窗口。
适合，Linux 内核发送一半的窗口 - 在下面的示例中，700 字节。
这是我们截获的第一个数据包。

**4.我们剪切第一个数据包。** 该部分的长度是 `400`，因此 700 字节分解如下：

|部分|长度 |如何发送 |
|-------|-------|------------------|
| 1 | 400 |按原样，偏移量为 0 |
| 2 | 300 | 300带**校验和位**，偏移量 400 |
| 3 | 0 |空 - 没有剩余数据 (700 < 800) |

它们按照1→3→2的顺序发送，原包被丢弃。对于 DPI 流
损坏部分断裂：不可能从中组装出正确的 ClientHello，
最终接收者只需丢弃损坏的片段即可。

**5.其余的在夹紧窗口中赶上。**然后空 ACK 与 `10` 窗口一起出现，并且
客户端以小部分发送剩余的 ClientHello - 而不是“第三部分”
它的下一个数据包被插入到流中。每个 ACK​​ 上的脚本都很重要
`delta = th_ack − ack0`.

**6。我们释放连接。** 一旦 `delta` 达到 `1400` - 即整个
已公布的卷已确认 - 连接标记为 `fwmark` 并从
处理：更多流量通过队列，无需干预。

一个会话的调试输出示例（地址隐藏）。在提供的脚本中
没有日志记录 - 输出显示调试版本
子序列：

```
LUA: mtproto: SYN win=65535 src=<клиент>:2351 dst=<сервер>:443
LUA: mtproto: SYN fingerprint NOT ios, options_count=5
LUA: mtproto: SYN,ACK seq=2112125609 ack=678852406 -> saved ack0, forcing win 1400 (was 65160)
LUA: mtproto: SPLIT first data-packet, total_len=700
LUA: mtproto:   part1 (send normal)  len=400 hex_head=16 03 01 06 F9 01 00 06 F5 03 03 B3 80 AE 56 14
LUA: mtproto:   part2 (send BADSUM)  len=300 hex_head=F2 F4 4B 8D 69 64 5E 59 80 B4 49 39 41 C5 AF 02
LUA: mtproto:   part3 (send normal)  len=0 hex_head=
LUA: mtproto:   -> part1 sent, offset=0
LUA: mtproto:   -> part3 sent, offset=800
LUA: mtproto:   -> part2 (badsum) sent, offset=400
LUA: mtproto: SPLIT done, original dropped, incoming cutoff for this stream
LUA: mtproto: ACK th_ack=678852806 ack0_type=number ack0=678852406 delta=400 payload_len=0
LUA: mtproto: threshold not reached -> keep win=10 (was 506)
LUA: mtproto: ACK th_ack=678852806 ack0_type=number ack0=678852406 delta=400 payload_len=0
LUA: mtproto: threshold not reached -> keep win=10 (was 528)
LUA: mtproto: ACK th_ack=678853806 ack0_type=number ack0=678852406 delta=1400 payload_len=0
LUA: mtproto: threshold >=1400 REACHED (delta=1400) -> release + fwmark tag
```

从这里您可以看到为什么这些值彼此相关：SYN+ACK 中的窗口指定和
客户端第一个数据包的大小、释放阈值以及该部分的长度决定如何
这个包将会分解。因此，不应单独更改它们。

---

## 5. nftables 规则和启动

规则和守护进程本身存在于一个脚本中：nftables 表在以下情况下重新创建：
每个服务启动，以免依赖于启动顺序。

`/usr/local/sbin/mtproxyl-zapret2-start.sh`:

```bash
#!/bin/bash
set -e

TABLE="MTProtoL"
FWMARK="0x40000000"
PORT="443"
QNUM="200"
CT_MARK="0x00040000"
COMBINED_MARK="0x40040000"
# 只有数据包通过队列传递 - 请参阅下面的说明。
BYPASS_MATCH="tcp flags & (fin | syn | rst | ack) == ack"

# 在 TIME_WAIT 中重用套接字以建立新连接。
sysctl -w net.ipv4.tcp_tw_reuse=1 >/dev/null 2>&1 || true

nft delete table ip "$TABLE" 2>/dev/null || true
nft add table ip "$TABLE"

nft "add chain ip $TABLE predefrag { type filter hook output priority -401; policy accept; }"
nft "add rule ip $TABLE predefrag meta mark $COMBINED_MARK counter accept"
nft "add rule ip $TABLE predefrag meta mark and $FWMARK != 0x00000000 counter notrack"

nft "add chain ip $TABLE output { type route hook output priority mangle; policy accept; }"
nft "add rule ip $TABLE output meta mark and $COMBINED_MARK == $COMBINED_MARK ct mark set $CT_MARK counter accept"

nft "add chain ip $TABLE postrouting { type filter hook postrouting priority srcnat + 1; policy accept; }"
nft "add rule ip $TABLE postrouting $BYPASS_MATCH ct mark $CT_MARK counter accept"
nft "add rule ip $TABLE postrouting meta mark and $FWMARK == 0x00000000 tcp sport $PORT counter queue num $QNUM bypass"

nft "add chain ip $TABLE prerouting { type filter hook prerouting priority mangle; policy accept; }"
nft "add rule ip $TABLE prerouting ct state invalid counter drop"
nft "add rule ip $TABLE prerouting $BYPASS_MATCH ct mark $CT_MARK counter accept"
nft "add rule ip $TABLE prerouting meta mark and $FWMARK == 0x00000000 tcp dport $PORT counter queue num $QNUM bypass"

echo "NFT table $TABLE applied (port=$PORT qnum=$QNUM)"

exec /opt/mtproxyl-zapret2/bin/nfqws2 @/etc/mtproxyl-zapret2/mtproto.conf
```

为了使 `tcp_tw_reuse` 在重新启动后继续存在，请将其放入 sysctl.d 中：

```bash
cat > /etc/sysctl.d/99-mtproxyl-zapret2.conf << 'EOF'
net.ipv4.tcp_tw_reuse = 1
EOF
```

### 为什么队列旁路只捕获 ACK？

卸载基于以下事实：`nfqws2` 已拆卸的连接，
在 conntrack (`ct mark`) 中标记，然后越过队列。但释放
只有数据包可以通过：如果FIN也通过，`nfqws2`不会通过
将看到关闭并在其 conntrack 中保持连接处于活动状态。

在NAT，尤其是CGNAT的背后，这就造成了差距。客户端不选择NAT后面
端口本身：广播从一个小池中获取它并在之后立即重用它
关闭，由 FIN 跟踪。对于 `nfqws2`，新连接如下所示
它仍然认为已建立的连接内的 SYN，以及
根据过时状态进行处理。

因此，两条链中都有 `tcp flags & (fin | syn | rst | ack) == ack`：
只有带有这四个标志之一的数据包才会被队列传递。
确认。 FIN、SYN 和 RST 继续落入 `nfqws2` - 这不会影响流量
影响其单位的连接。

`net.ipv4.tcp_tw_reuse=1` 从核心侧关闭同一个洞：在他的位置
关闭连接时，套接字仍处于 TIME_WAIT 状态，并且在来自新关闭的 SYN 上
tuple 它用 ACK 响应而不是打开新连接。意义
新内核上的默认值是 `2`（仅环回），需要 `1`。

```bash
chmod +x /usr/local/sbin/mtproxyl-zapret2-start.sh
```

`/etc/systemd/system/mtproxyl-zapret2.service`:

```ini
[Unit]
Description=MTProxyL Zapret2 MTProto fix
After=network-online.target nftables.service
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/local/sbin/mtproxyl-zapret2-start.sh
ExecStop=/usr/sbin/nft delete table ip MTProtoL
Restart=on-failure
RestartSec=2
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
```

发射：

```bash
systemctl daemon-reload
systemctl enable --now mtproxyl-zapret2.service
```

---

## 6. 检查

```bash
systemctl status mtproxyl-zapret2.service
nft list table ip MTProtoL # 规则到位，计数器在负载下增长
cat /proc/net/netfilter/nfnetlink_queue # 列表中的队列 200
journalctl -u mtproxyl-zapret2 -n 30 --no-pager
sysctl -n net.ipv4.tcp_tw_reuse # 必须为 1
```

在这两个链中，旁路规则应该如下所示 - 带检查标志，而不是
仅`ct mark`：

```
tcp flags & (fin | syn | rst | ack) == ack ct mark 0x00040000 counter accept
```

值得单独检查 TCP 窗口。空 ACK 中的真实窗口是
`10 × 2^wscale`，其中`wscale`被认为是内核的接收缓冲区大小，它
应保持**小于 1400 字节**：

```bash
sysctl -n net.core.rmem_max net.ipv4.tcp_rmem
```

当缓冲区很大时，`wscale` 增长，当 `2^wscale ≥ 1400` 压垮时
在任何 `win ACK` 下不再可能。这是用缓冲区而不是窗口来处理的：

```bash
cat > /etc/sysctl.d/99-mtproxyl-wscale.conf << 'EOF'
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
net.ipv4.tcp_rmem = 4096 131072 16777216
net.ipv4.tcp_wmem = 4096 131072 16777216
EOF

sysctl --system
```

16 MB 给出 `wscale = 9`，窗口粒度为 512 字节，`win ACK = 2` 为
1024 字节，小于阈值。不要忘记在配置中设置值 `win ACK`
`nfqws2`（步骤 3）。

申请后，请务必仔细检查这些值是否有效。
改变：

```bash
sysctl -n net.core.rmem_max net.ipv4.tcp_rmem
```

如果它们相同，则密钥由在我们之后读取的文件指定。命令
像这样：首先按名称升序排列 `/etc/sysctl.d/*.conf`，在最后 -
`/etc/sysctl.conf`。也就是说，最后一个总是获胜，并且通过重命名
文件位于 `sysctl.d` 中，无法绕过。找到源并从中删除这些行：

```bash
grep -rl 'net.core.rmem_max' /etc/sysctl.conf /etc/sysctl.d /run/sysctl.d \
    /usr/lib/sysctl.d /usr/local/lib/sysctl.d 2>/dev/null
```

在 MTProxyL 中，这是由其自身完成的：`wscale` 检查建议应用
优化，并在应用后比较这些值并命名干扰文件。

### 一个客户端无法连接 - 绕过他的路由器

如果服务器正常并且没有人连接，请查看其一侧：
在家庭路由器（Keenetic、OpenWrt、Padavan）上通常有一个旁路
相同的`nfqws`。它从segment中收集ClientHello来读取SNI，我们
我们故意发送它，并带有损坏的校验和 - 以收集这样的流量
这是不可能的，路由器会自行断开连接。可以使用以下两种方法中的任意一种在**路由器上**进行处理：

- 启动参数 `nfqws` **`--reasm-disable=tls_client_hello`** - 装配
ClientHello 下降；
- 代理屏蔽域（与 SNI FakeTLS 中相同） - **例外**
`nfqws`，则路由器不对其进行干扰。

第二个选项更精确：路由器上的旁路继续为其余部分工作
交通。对您的猜测的快速测试是暂时完全禁用路由器上的旁路。

---

## 7. 删除

```bash
systemctl disable --now mtproxyl-zapret2.service
rm -f /etc/systemd/system/mtproxyl-zapret2.service
rm -f /usr/local/sbin/mtproxyl-zapret2-start.sh
systemctl daemon-reload
nft delete table ip MTProtoL 2>/dev/null || true
rm -rf /opt/mtproxyl-zapret2 /etc/mtproxyl-zapret2
rm -f /etc/sysctl.d/99-mtproxyl-zapret2.conf /etc/sysctl.d/99-mtproxyl-wscale.conf
sysctl -w net.ipv4.tcp_tw_reuse=2 >/dev/null # 内核默认值
sysctl --system >/dev/null # 将缓冲区返回给系统值
```

---

## 应用：带有桥接网络的 Docker 代理

如果代理在 `--network bridge`（而不是 `host`）的容器中运行，则流量高达
它不经过主机的`prerouting`/`postrouting`，而是经过`forward`。
在这种情况下，在步骤 5 的脚本中，将块 `postrouting` 和 `prerouting` 替换为：

```bash
nft "add chain ip $TABLE forward { type filter hook forward priority mangle; policy accept; }"
nft "add rule ip $TABLE forward ct state invalid counter drop"
nft "add rule ip $TABLE forward $BYPASS_MATCH ct mark $CT_MARK counter accept"
nft "add rule ip $TABLE forward meta mark and $FWMARK == 0x00000000 tcp dport $PORT counter queue num $QNUM bypass"
nft "add rule ip $TABLE forward meta mark and $FWMARK == 0x00000000 tcp sport $PORT counter queue num $QNUM bypass"
```

没有基于容器 IP 的过滤器的规则 - 这更可靠：容器的 IP 在以下情况下发生变化
重新创造，规则不必重新施加。在这种情况下，服务需要
Docker 之后启动 - 将 `docker.service` 添加到 `After=` 和 `Wants=` 单元。
