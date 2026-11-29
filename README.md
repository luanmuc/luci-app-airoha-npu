# luci-app-airoha-npu

Airoha AN7581 / AN7583 平台（EN7581、AN7583）的 LuCI 状态页。当前分支针对
**Nokia XG-040G-MD**（AN7581DT，纯有线、无 Wi-Fi）做了裁剪与加固，同时保留
上游对 AN7583 的支持。

页面覆盖四块：CPU 频率与超频、NPU 状态、帧转发引擎（Frame Engine）端口与队列、
PPE 硬件流表。

## 功能

### CPU 频率

- 当前频率、硬件实际频率（PLL 回读）、可调最高频率
- 调频策略（governor）切换
- 从 `scaling_available_frequencies` 和 boost 步进中列出可选频率

### 超频

- 直接写 CPU PLL 寄存器，范围 500–1600 MHz（默认上限，可由
  `AIROHA_OC_MAX_MHZ` 覆盖）
- 按 SoC 选择寄存器组：EN7581 与 AN7583 的写保护魔数和 PCW/POSDIV 布局不同
- 写入前先快照 CLK_MUX、BUS_DIV、PCW、POSDIV、CHG、写保护六个寄存器；
  任一步失败或回读不到频率就整体还原，不会把板子留在半切换状态
- 原始值读不到时直接拒绝执行，避免"回滚成 0"把 PLL 清零

### NPU

- 固件路径取自 DTS 的 `firmware-name`，版本号（TLB 格式）从固件二进制提取
- 加载状态、时钟、核数（按 `airoha-npu-wdt` 中断计数）
- 保留内存区域：优先解析 `dmesg`，失败回退 `/proc/iomem`

### 帧转发引擎

- GDM 端口收发计数与丢弃
- CDM 硬件转发比例（CPU 路径 vs 硬件转发）
- PSE 共享缓冲区占用、P0–P9 队列深度与丢弃
- CDM4 / WDMA 队列单独成卡

### PPE 流表

- 前 100 条表项：状态（BND/UNB）、类型（IPv4/IPv6/L2B）、五元组、MAC
- 5 秒自动刷新

### 主题

全部配色取自 LuCI 主题导出的 CSS 变量（`--background-color-high`、
`--text-color-*`、`--on-*-color` 等），带字面量兜底，跟随主题深浅色与配色，
不探测、不覆盖主题变量。

## 依赖

- OpenWrt / ImmortalWrt，LuCI 24.10+
- `@TARGET_airoha`
- busybox 的 `devmem` applet（`CONFIG_BUSYBOX_CONFIG_DEVMEM=y`）——Frame Engine 与超频需要。
  默认配置是关的，没有独立包可装，必须在编译时打开。缺失时页面其余部分正常，只是这两块显示
  `devmem is not available`
- PPE 表需要 `CONFIG_KERNEL_DEBUG_FS`

## 安装

编译进固件：

```sh
git clone https://github.com/luanmuc/luci-app-airoha-npu.git package/luci-app-airoha-npu
make menuconfig   # LuCI -> Applications -> luci-app-airoha-npu
make package/luci-app-airoha-npu/compile V=s
```

手动安装（调试用）：

```sh
scp root/usr/libexec/rpcd/luci.airoha_npu root@router:/usr/libexec/rpcd/
scp root/usr/share/luci/menu.d/luci-app-airoha-npu.json root@router:/usr/share/luci/menu.d/
scp root/usr/share/rpcd/acl.d/luci-app-airoha-npu.json root@router:/usr/share/rpcd/acl.d/
scp htdocs/luci-static/resources/view/airoha_npu/status.js root@router:/www/luci-static/resources/view/airoha_npu/

ssh root@router 'chmod +x /usr/libexec/rpcd/luci.airoha_npu && /etc/init.d/rpcd restart'
```

`luci.airoha_npu` 必须带可执行位，rpcd 只加载可执行脚本；丢了执行位，页面会报
`RPC call to luci.airoha_npu/getStatus failed with error -32000`。

## 数据来源

| 数据 | 来源 | 必需 |
|------|------|------|
| NPU 状态 | `/sys/bus/platform/drivers/airoha-npu/`、`dmesg`、`/proc/device-tree` | 是 |
| CPU 频率 | `/sys/devices/system/cpu/cpufreq/policy0/` | 是 |
| CPU 温度 | `/sys/class/thermal/thermal_zone*/` | 否 |
| PPE 表 | `/sys/kernel/debug/ppe/{entries,bind}` | debugfs |
| 帧转发引擎 | `devmem`，寄存器 `0x1fb50xxx`–`0x1fb53xxx` | devmem |
| 超频 | `devmem`，PLL 寄存器 | devmem |

## RPC 方法

| 方法 | 说明 | 参数 |
|------|------|------|
| `getStatus` | NPU、CPU、温度、PPE 汇总 | — |
| `getPpeEntries` | PPE 流表（前 100 条） | — |
| `getFrameEngine` | PSE / GDM / CDM 计数 | — |
| `setGovernor` | 切换调频策略 | `governor` |
| `setMaxFreq` | 设置最高频率 | `freq`（kHz） |
| `setOverclock` | 直接设置 PLL 频率 | `freq_mhz` |

ACL 只授予上述 ubus 方法，不开放 `/dev/mem` 或 `/sys` 的文件级权限。

## 版本历史

### v1.3.0

- 合并上游 2026-09 的改动：SoC 探测（EN7581/AN7583）、按 SoC 选择 PLL 寄存器、
  超频上下限改由后端返回、boost 步进计入可选频率、ACL 收紧为仅 ubus
- 保留并加固超频回滚：写入前快照六个寄存器，读不到原始值即拒绝执行
- 新增 CPU 温度（多 thermal zone 匹配，按 cpu/soc/core 类型选取）
- 移除 Wi-Fi 相关视图（本设备无无线）
- 中文翻译补全至 67 条，与代码中的字符串逐条对齐

### v1.2.1

- 修正 PSE 端口映射表（P0–P9，补 P9）
- 修正 PPE 表类型字段的尾随空格
- 修正 JSON 输出转义
- `sleep 0.02` 改为 `usleep`，兼顾不同 busybox
- dmesg 解析失败时回退 `/proc/iomem`
- 超频失败回滚

### v1.2.0

- 移除 Wi-Fi 相关功能，适配纯有线设备
- 修正 rpcd 脚本执行位

### v1.1.0

- 独立读取 CPU 温度
- cpufreq 不可用时用 PLL 寄存器回读频率兜底
- 固件路径 fallback

### v1.0.1

- 统一 Frame Engine 架构图
- 新增 NPU、PPE 卡片
- 修正 GDM4 寄存器地址

### v1.0.0

- CPU 频率管理、NPU 监控、Frame Engine 可视化、PPE 流表、深色模式

## 许可

Apache-2.0，见 `LICENSE`。本项目源自同名的上游开源项目，按其许可条款继续分发。
