# HOME.IP 飞牛客户端

飞牛 fnOS 原生应用：定期向部署在 Cloudflare 上的 [HOME.IP](https://github.com/qq634917983/home-ip) 服务端上报本机公网 IP，供 Clash Verge 订阅使用。

服务端从 `CF-Connecting-IP` 读取设备公网 IP，客户端无需（也无法）自行上报 IP，只提交设备名称、MAC 地址与更新时间。纯 bash 实现，无运行时依赖。

## 安装

1. 在飞牛「应用中心」点击「手动安装」，上传 `dist/home-ip-client-<version>.fpk`（GitHub Releases 可下载）。
2. 安装向导填写：

| 字段 | 说明 |
| --- | --- |
| 服务端地址 | HOME.IP 站点地址，例如 `https://home-ip.example.com` |
| 设备名称 | 服务端设备列表中的名称，例如 `fnos` |
| 访问密码 | 与服务端 `password` 环境变量一致 |
| 上报间隔 | 1–999 分钟，默认 5 分钟 |

3. 安装完成后应用中心即可看到运行状态；设备出现在服务端主页后即工作正常。

命令行安装（fnOS 终端）：

```bash
appcenter-cli install-fpk home-ip-client-1.0.0.fpk
```

## 日常使用

- 修改服务端地址、密码或间隔：应用中心 → 应用设置，保存后重启应用。
- 查看上报日志：`/var/apps/home-ip-client/var/info.log`，最近一次上报结果见 `status.json`。
- 卸载时可选择保留或删除运行数据。

## 目录结构

```text
package/            fnpack 应用源码
├── app/server/     守护进程脚本（安装到 TRIM_APPDEST）
├── cmd/            生命周期脚本（main/install/config/upgrade/uninstall）
├── config/         权限与资源声明
├── wizard/         安装、设置、卸载向导
├── manifest        应用元信息
└── ICON.PNG        512x512 图标
scripts/
├── make-icon.py    重新生成图标
└── pack.sh         打包 .fpk
```

## 本地构建

```bash
./scripts/make-icon.py   # 仅在需要更换图标时
./scripts/pack.sh        # 产出 dist/home-ip-client-<version>.fpk
```

`pack.sh` 会自动下载官方 `fnpack`（当前固定版本 1.3.3）到 `tools/`，用 `--nosign` 免签打包。正式上架飞牛应用商店需要飞牛平台签发的开发者证书签名，本地分发不受影响。

## 服务端配合

服务端部署见 [home-ip](https://github.com/qq634917983/home-ip)。订阅地址形如：

```text
https://你的域名/api/subscription?device=fnos&password=你的password
```
