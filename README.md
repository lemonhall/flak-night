# FLAK NIGHT / 夜战高炮

Godot 4.7 第一人称 3D 防空炮游戏。夜里守一座空军基地，用双联 / 四联 35mm 和 57mm 高炮把来袭飞机打下来。所有模型、贴图、音效都是运行时/脚本程序化生成，仓库里没有一张外部美术资源。

![主菜单](shots/menu.png)

## 运行

```powershell
# 在项目根目录运行（需要 Godot 4.7+，Forward+ / Vulkan）
godot --path .

# 用编辑器打开
godot --editor --path .
```

Windows 下也可以直接用 Godot 可执行文件：

```powershell
& "C:\path\to\Godot_v4.7-stable_win64.exe" --path .
```

首次运行 Godot 会导入 `textures/` 与 `audio/`（已带 `.import`，正常几秒完成）。项目使用 Forward+，需要 Vulkan 显卡；本机 RTX 2070 在 1080p 高画质下运行流畅。

## 操作

| 输入 | 作用 |
| --- | --- |
| 鼠标 | 转动炮塔 / 俯仰炮管（第一人称，带一点重型炮座的跟随惯性） |
| 左键 | 开火 |
| 右键 | 光学瞄准镜（24° 视场，带密位分划与测距读数） |
| `1` / `2` / `3` | 换炮：双联 35mm / 四联 35mm / 57mm |
| `Q` / `E` | 循环换炮 |
| `TAB` | 切换锁定目标（`Shift+TAB` 反向，锁定框变绿） |
| `R` | 装填 |
| `Shift` | 微调瞄准（灵敏度 ×0.32） |
| `ESC` | 暂停 / 继续 |

## 三门口径

| | 双联 35mm | 四联 35mm | 57mm |
| --- | --- | --- | --- |
| 每管射速 | 520 发/分 | 470 发/分 | 160 发/分 |
| 合计射速 | ~17 发/秒 | ~31 发/秒 | ~2.7 发/秒 |
| 初速 | 1050 m/s | 1020 m/s | 940 m/s |
| 单发伤害 | 34 | 26 | 200 |
| 弹链 | 420 | 760 | 60 |
| 装填 | 4.6 s | 6.8 s | 3.8 s |
| 近炸半径 | 9 m | 8 m | 15 m |
| 定位 | 均衡 | 弹幕覆盖 | 重锤 / 破片 |

热量会累积，打满 100 进入过热，需要等炮管冷却；弹链打空自动装填。光学镜里会显示目标距离，超过 3000 m 标 `OUT OF RANGE`。

## 玩法系统

- **真实弹道**：炮弹有飞行时间与 9.81 m/s² 重力下坠，每一发都做逐帧射线检测；近炸引信在目标附近起爆，破片按距离衰减伤害。
- **提前量**：HUD 青色准星是按当前目标速度、距离和弹道下坠迭代解算的射击提前点；准星与提前点之间有一条很淡的引导线。
- **10 关 = 10 张地图**：不再全是雪夜。每关换天空、时间、地面材质、植被、地标和海岸线：
  
  | 关 | 地图 | 时间 | 地标 |
  | --- | --- | --- | --- |
  | 1 | 雪原前哨 | 夜 | 雪原、探照灯、松林 |
  | 2 | 地中海 | 日 | 海岸、白色村落、棕榈 |
  | 3 | 埃及 | 黄昏 | 沙丘、金字塔 |
  | 4 | 中国山地 | 阴天 | 山谷、宝塔、竹林 |
  | 5 | 日本海岸 | 黎明 | 鸟居、神社、海岸松林 |
  | 6 | 美国平原 | 日 | 风车、谷仓、筒仓 |
  | 7 | 俄罗斯 | 夜 | 冻土、雷达站、白桦 |
  | 8 | 北极光 | 夜 | 冰原、绿色极光天空 |
  | 9 | 太平洋岛屿 | 黄昏 | 火山、丛林、海岸 |
  | 10 | 圣诞夜 | 夜 | 雪村、圣诞树、木屋 |

  地形是运行时生成的高度场（不是一张平面），水面地图有海岸线和浅滩；地面用程序化沙/草/干草/丛林/岩石贴图，远山有独立材质和大气色。
- **10 关 × 10 波**：每关第 5 波是**小 BOSS**（精英喷气机），第 10 波是**大 BOSS**（重轰）；清空一关后进入下一关，第 10 关打完通关。关卡越靠后，敌机 HP、速度和数量越高。
- **关卡节奏**：每波清空 **6 秒**后进下一波，关卡切换 **8 秒**并维修 **+20**；BOSS 出场有顶部名字 + 血条，HUD 左上显示 `STAGE xx WAVE xx/10`。敌机越过防线扣 4，轰炸机投弹扣 10；基地 150 点，每波清空维修 +8，归零失败。
- **波次航线**：开波时炮口自动转向来袭方位，同波飞机从一个大方向、以 **500–650 m 侧向穿越**的航线进入；出机间隔 2.2–3.4 秒，速度 55–75 m/s。
- **看得到的目标**：机体放大到 2 倍、加自发光与柔和识别光晕、夜航灯加大；相机抬到炮管上方，不再被自己的炮管挡视线。`TAB` 可在多个目标间循环锁定。
- **部件破坏**：机翼、尾翼有独立耐久；打断机翼会掉件、翻滚坠毁，尾翼打断会失控。打圣诞老人时可以**逐只点掉 12 只麋鹿**（每只 +200），全灭后雪橇下坠。
- **地面突袭**：每关第 4 / 7 / 9 / 10 波有装甲车从跑道一侧推进到 **75 m** 内，用车载机枪扫射炮位并扣基地；可用高炮平射，`TAB` 也能锁定它们。
- **损伤表现**：命中火花、金属声、杀敌播报；重轰被击落有更大的爆炸与坠落烟迹。
- **夜间写实向场景**：程序化星空 / 月面 / 云层 shader，体积雾，四座扫射探照灯（真实 Spotlight + 可见光柱），雪地 PBR 贴图，SSAO / SSIL / ACES / Bloom / 胶片颗粒与色差后处理。
- **每关一个彩蛋**：10 关各触发一次；出场时**清空空袭、暂停波次**、自动把炮口转过去。第 1 / 5 / 10 关是 **圣诞老人 + Jingle Bells** 钟琴版 BGM（`tools/gen_jingle.py` 合成，15.9 秒循环），可逐只点掉 12 只麋鹿；其余关卡是金色 / 幽灵涂装的特殊机（黄金王牌、幽灵堡垒、白夜之眼等），击落有独立加分。

![战斗](shots/action.png)

## 截图

| | |
| --- | --- |
| ![第一波](shots/start.png) | ![游戏](shots/game.png) |
| ![光学瞄准](shots/optics.png) | ![彩蛋](shots/santa.png) |
| ![打断机翼](shots/wing.png) | ![地面装甲车](shots/ground.png) |
| ![小 BOSS](shots/boss.png) | ![57mm](shots/s57.png) |
| ![地中海](shots/map2.png) | ![埃及](shots/map3.png) |
| ![日本海岸](shots/map5.png) | ![圣诞夜](shots/map10.png) |

## 工程结构

```
flak-night/
  scenes/            main_menu.tscn / game.tscn（根节点只挂脚本）
  scripts/
    autoload/        app.gd（设置/存档/命令行）、sfx.gd（音频池与音乐交叉淡入）
    world/           env_builder.gd（夜空/机场/探照灯/雪）、searchlight.gd
    weapons/         gun_data.gd、gun_models.gd（三套炮的程序化模型）、gunner.gd、shell.gd
    air/             air_models.gd（飞机/雪橇模型）、aircraft.gd（部件破坏/麋鹿）、ground_unit.gd、bomb.gd、waves.gd
    fx/              fx.gd、puff.gd、flash_light.gd、flash_sprite.gd、casing.gd
    ui/              hud.gd、reticle.gd
    util/            mesh_factory.gd（loft/翼型/圆角壳体）、mats.gd
  shaders/           sky / post / optic / beam
  textures/          Python 生成的雪地、混凝土、金属法线、烟、火光、曳光、雪花
  audio/             Python 合成的炮声、爆炸、喷气/螺旋桨循环、风声、Jingle Bells、音乐
  tools/             gen_assets.py（贴图+音频生成）、gen_jingle.py（圣诞铃铛曲）、test_mesh.gd（网格自检）
  shots/             实际运行截图
```

模型全部用 `MeshFactory` 在运行时拼：机身/机翼用截面 loft 与 NACA 近似翼型，炮塔壳体用圆角矩形截面 loft，炮管带后坐套筒、散热环和炮口制退器。没有用任何外部模型或贴图。

## 调试 / 验证参数

```powershell
# 自动瞄准开火 26 秒，打印得分、换炮、圣诞老人击落结果
& $godot --path . -- --autoplay

# 让一架轰炸机飞过基地投弹，24 秒后打印基地血量（验证投弹与扣血）
& $godot --path . -- --bombtest

# 跑一张 1920x1080 截图后退出：menu / start / game / action / optics / santa / ground / wing / s57 / boss / map2 ... map10 / pause / over
& $godot --path . -- --capture=action
& $godot --path . -- --capture=map2

# 单独验证：关卡切换/BOSS/彩蛋；圣诞老人清场与 BGM；装甲车推进
& $godot --path . -- --stagetest
& $godot --path . -- --santatest
& $godot --path . -- --groundtest
```

实测：`--stagetest` 打印小 BOSS 名称与 HP、`_stage_clear` 后进入 `铁幕航线`、下一关彩蛋 `黄金王牌`；`--santatest` 打印 `post mode=true count=1 bells=true`，离场后 `mode=false bells=false`；`--groundtest` 的距离每秒减少约 12 m；`--capture=s57` 截图确认按 `3` 能切到 57mm 并开火。`--autoplay` 能连续击落目标，`--bombtest` 验证投弹扣基地，`--wavetest` 验证波次推进。截图由游戏内 `get_viewport().get_texture()` 直接保存。

## 已知限制

- 本机测试环境的 WASAPI 没有可用输出设备，Godot 回退到 dummy 音频驱动，所以**声音只验证了加载与播放调用，没有实际听感**。音频文件本身是 44.1 kHz / 16-bit 单声道 WAV，正常 Windows 声卡上会通过 `SFX` / `Music` / `Ambience` 总线播放。
- 飞机与炮塔是程序化低多边形，远看成立，贴到 20 m 以内能看出是基本体拼的；这是「无外部美术资源」的取舍。
- 地面装甲车在 75–300 m 上只有十几像素，靠车灯、红色顶灯和命中时的炮位震动/烟尘暴露位置；`TAB` 锁定后框会跟着它。
- 菜单和战斗都按 1920×1080 设计，用 `canvas_items` 拉伸适配其它分辨率。

## 许可

代码与生成资产为本次项目自建；Godot 引擎本体按其 MIT 许可。

---

> **License notice (2026-12-20):** this repository is licensed under the **MIT + NO CLAUDE License (MITNC-1.0)** — see [LICENSE](LICENSE). It supersedes earlier license statements in this README. Third-party components keep their original licenses. Upstream license: https://github.com/the-shop/mitnc
