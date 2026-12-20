# 澄潮 · LumenTide

**Minecraft Java Edition · OptiFine | [下载光影包 / Download v1.2](https://github.com/Yuanshenxgw77-afk/LumenTide/raw/refs/heads/main/LumenTide-1.2-OptiFine.zip) · [MIT](LICENSE)**

澄潮是一套以水面、冰面和天空为重点的光影包。水波会打散灯光倒影，冰面保留清晰的轮廓，雨后地面会出现带涟漪的积水。三个画质档都提供中英文设置。

![澄潮的月夜、云层与水面灯光倒影](moonlight.png)

*预览由着色器在独立 OpenGL 测试场景中渲染，使用简化模型。游戏中的材质和光照可能有所不同。*

## 安装

1. 启动装有对应版本 [OptiFine](https://optifine.net/downloads) 的 Minecraft Java 版。
2. 下载上方的 **LumenTide-1.2-OptiFine.zip**。GitHub 的「Code → Download ZIP」包含源代码，无法直接作为光影包载入。
3. 进入「选项 → 视频设置 → 光影 → 光影文件夹」，把下载的光影包原样放进去，无需解压。
4. 返回游戏，选择 LumenTide。建议先试「潮汐」，帧率不足时切换到「轻风」。

**Quick install** · Download the named OptiFine ZIP above. In Minecraft Java Edition, open **Options → Video Settings → Shaders → Shaders Folder**. Copy in the ZIP without unpacking it, then select LumenTide.

## 画质与反射

| 预设 | 阴影分辨率 | 体积云采样 | 屏幕空间反射步数 |
| --- | ---: | ---: | ---: |
| 轻风 / Breeze | 1024 | 6 | 8 |
| 潮汐 / Tide | 1536 | 12 | 16 |
| 映月 / Moonrise | 3072 | 24 | 32 |

![1.2 版本的冰面反射测试](ice.png)

在「水体与反射」里，可分别调整冰、金属与宝石、玻璃的反射强度。冰、浮冰、蓝冰和霜冰默认正面反射为 82%，可调范围为 70% 至 100%。越贴近冰面观察，反射越强。1.2 也为紫水晶块和紫水晶母岩增加了单独的材质映射。

主世界有体积云、光束、极光、水下焦散和植被摆动。下界使用独立的雾色和余烬，末地有星云和带环行星。

## 从源码构建

构建只依赖 Python 标准库，已用 Python 3.12 测试。在仓库根目录运行以下命令。

```sh
python build.py
```

生成的安装包位于 `build/LumenTide-1.2-OptiFine.zip`。修改源码后请重新构建。公开包的 SHA-256 为 `168d9c47974eeb102048520f9bbb454af01ed59994c7bc94a11d61af786dd0ed`。

| 想修改的效果 | 源文件 |
| --- | --- |
| 方块分类和表面光照 | [block.properties](block.properties) · [surface.fsh](surface.fsh) |
| 水波、倒影、冰和玻璃 | [waves.glsl](waves.glsl) · [optics.glsl](optics.glsl) · [composite.fsh](composite.fsh) |
| 云海和星空 | [clouds.fsh](clouds.fsh) · [sky.glsl](sky.glsl) |
| 预设与菜单 | [settings.glsl](settings.glsl) · [shaders.properties](shaders.properties) |

## 测试与已知限制

可选测试需要支持 OpenGL 3.3 核心模式的图形环境。建议在 Python 虚拟环境中运行。

```sh
python -m pip install -r requirements.txt
python test.py
python render.py TIDE
```

`test.py` 会在三个预设下编译和链接各 69 组程序。`render.py` 会将独立测试场景输出到 `build/`，也可传入 `BREEZE` 或 `CINEMA`。

屏幕空间反射无法还原画面外或被遮挡的物体，缺失区域使用天空和环境色补足。积水依赖群系与天光估算。独立测试无法覆盖所有客户端、显卡驱动、资源包和模组组合。

如遇问题，请在 [Issues](https://github.com/Yuanshenxgw77-afk/LumenTide/issues) 中附上 Minecraft 和 OptiFine 版本、显卡型号、画质档、复现步骤及截图。分享日志前请移除个人信息。

## 许可

本项目采用 [MIT 许可证](LICENSE)。这是独立社区项目，与 Mojang、Microsoft 和 OptiFine 官方无隶属关系。仓库不包含游戏客户端、原版材质或 OptiFine 程序。
