# VibrationCC — 控制中心全局振动开关

一个 CCSupport 控制中心模块：点一下切换「设置 → 辅助功能 → 触控 → 振动」的全局开关，即系统里 `_AXSVibrationDisabled()` / `_AXSSetVibrationDisabled()` 那一对私有接口。按钮状态每次都向系统回读，不另存一份插件自己的开关；读不到就如实显示不可用，不假装成功。

> 关闭全局振动也可能一并关掉紧急警报的振动。开启只代表“允许振动”，不会强行打开来电、键盘、通知各自被关掉的触感选项。卸载模块不会恢复系统开关。

## 环境

- iPhone，iOS 17 及以上，RootHide 或 rootless 越狱。
- Control Center 需要 **CCSupport**（`com.opa334.ccsupport >= 1.3.13-2`），仅应用注入而没有 SpringBoard 注入时控制中心不会加载本模块。

## 包信息

- 包名：`dev.gege.vibrationcc`，Sileo 显示名「震动CC」，作者 404。
- 版本：本地构建带 beta（如 `0.1.0-beta2`），正式发布时改为线上版本号。
- 图标：[`Resources/icon-256.png`](Resources/icon-256.png)，包的 `Icon` 字段直接指向本仓库这份文件；`Resources/icon-1024.png` 是设计母版，`Tests/make_icon.m` 可重新生成全部图标。

## 构建

本项目用 Apelin 在设备上直接构建，构建描述是 `apelin-project.json`，而不是 Theos：

- 产品 `module` 是 bundle `VibrationCC`，装到 `/Library/ControlCenter/Bundles/VibrationCC.bundle`。
- `ControlCenterUIKit` 在 iOS SDK 里只有链接桩、没有头文件，因此它的接口声明在 `Sources/ControlCenterUIKit/CCUIToggleModule.h`，链接桩放在 `Frameworks/`，由 `frameworkSearchPaths` 引用。
- `Resources/*.png` 会被拍平到 bundle 根目录，所以两个 `lproj` 里的同名 `.strings` 由 `package.layout` 的 `{path, file}` 装进安装目录。
- 本地构建的版本号带 beta（如 `0.1.0-beta1`）；正式发布时改为线上版本号。

## 结构

```text
Sources/VibrationCC.m             控制中心按钮、回读校验、状态刷新、VoiceOver
Sources/VCCVibrationBackend.m    动态解析全局振动私有 C 接口
Sources/ControlCenterUIKit/      CCUIToggleModule 的接口声明（SDK 无头文件）
Resources/                      模块 Info.plist、中英文本地化、图标
Tests/                          设备上手动编译签名的检查程序与图标生成器
```

## 与上游的差异

- **视图入口**：这版系统的 `CCUIToggleModule` 没有 `-contentViewController`，只有 `-contentViewControllerForContext:`。原实现调用前者会抛 `NSInvalidArgumentException`，表现为控制中心里没有图标、点击无反应；现改为从后者取 `CCUIToggleViewController` 并缓存。
- **图标**：五条对称波形，34pt 设计尺寸、每点 6 像素，控制中心放大时是缩小取样，不会糊；包图标与设置图标同源（`Tests/make_icon.m`、`Tests/make_glyphs.m` 生成）。

## 实机检查

`Tests/` 里的程序需要在设备上手动编译并 `ldid -STool.entitlements` 签名后运行，仅作检查用，不随包分发：

- `check_module.m`：私有接口是否存在、bundle 能否加载、类是否注册。
- `probe_selectors.m`：逐个调用模块的重写方法，看是否抛异常。
- `toggle_check.m`：以当前状态走一遍点击路径（不改变系统设置）。
- `dump_bundle.m`：打印 `CCUIToggleModule` 与其它已装模块的运行时接口。

License: MIT。
