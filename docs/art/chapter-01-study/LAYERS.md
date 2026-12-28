# 正式第一章：实际分层与空间组织

本文描述核验时的实现事实。参数是该区域的当前设置，不是《地狱边境》的引擎参数，也不是以后每个场景必须照抄的常数。

## 1. 正式入口与控制链

```text
scripts/main.gd：第一章 · 完整版
  scenes/chapters/chapter_01_route.tscn
    scripts/chapters/chapter_01_route.gd
      继承 scripts/demos/c_zone_debug/river_controller.gd
      scene1_act / scene1_ink：正式上方森林
      log_bridge / rope_ladder：临崖与绳梯
      mine_descent_act：树根、藤蔓、洞口、矿洞
      mine_cart_pair_room / mine_cart_relay：井架与矿车机关
      fog_bay_v94/route → chapter_bay：正式雾湾与对岸上坡
```

`chapter_01_route.gd::_physics_process()` 按当前区域的控制权依次分派，不是给每个区域另造一名玩家。`river_controller.gd::_ready()` 创建实际角色物理体、Camera2D、主美术调度、墨色层及同一个角色表现器。角色常规层级为 z=5。场景背景层、地形和前景有各自的深度与坐标空间，不能只凭 z 数字大小判断遮挡。

## 2. 上方森林：远景内部还要有距离

入口：`river_art.gd::_ready()/sync()`、`forest_plates.gd`、`misty_forest.gd`、`forest_opening_v5.gdshader`、`forest_route_v1.gdshader`。

| 层/节点 | 当前素材或方法 | 实际作用 |
|---|---|---|
| `forest_back` | `forest_original_atmosphere.gdshader` | 大尺度空气与林间亮区；不承担角色、地面和交互轮廓 |
| `route_back` | `forest-route-chiaroscuro-v1.png` + 专用 Shader | 沿路线延续的森林光影画面；有自己的采样映射和显隐边界 |
| `opening_back` | `forest_opening_chiaroscuro_v5.png`、`forest-opening-right-tree-v6.png` | 开场专门构图，向后续森林过渡；不是整章重复铺同一张图 |
| `plates_far` | `forest_optical_giants_v4.png` | 远树影，单独视差、柔化、根部雾化 |
| `plates_mid` | 同一源素材的独立实例 | 中远树体；与远层有不同移动、对比和柔化 |
| `plates_near` | `foreground-trunks-volume-v57.png` 的独立图集区域 | 近镜头厚重黑树；独立根点、前景视差和失焦，不能显出灰色树皮 |
| `terrain`、墨色 stage、props | 地形轮廓、独立道具、图像遮罩 | 玩家层实体和接触轮廓 |
| `grass_band` / `grass_art` | 实心草垫与 `forest_grass_strip.jpg` 切片 | 分别负责土边连续性、草叶轮廓；按实际地表铺设 |
| `near_view` / `fore_view` | 分离的离屏图层与双向柔化 | 只处理对应近层，不把角色与地面统一糊掉 |

### 运行状态不能从创建代码推断

开场的运行清单确认：`opening_back`、`route_back`、`forest_back`、`plates_far`、`plates_mid`、`plates_near`、独立草层启用。`opening_middle`、`opening_trees`、`plates_close` 虽然被创建，但当前 `set_fade(0.0)`，不是正在叠加的画面层。

走到森林亮隙机位时，`opening_back` 退出，`plates_far/mid` 在各自的世界位置区间淡出，`route_back` 与空气层继续。`plates_near` 的黑树不会为角色变透明，而是靠位置和构图离开视野。某个 Sprite 在节点树中仍标记 visible，也可能因其输出 SubViewport 停更/输出节点隐藏而不出现在最终画面里。

### 视差与光影不是同一件事

`forest_plates.gd` 建立过 `.16/.32/.50/.82/1.22` 等不同视差层；只有当前启用者才参与画面。开场/路线底图 Shader 另有约 `.55` 的大图采样映射。远景用明暗、尺度、失焦、遮挡、部分消失与视差共同建立距离，不能把这些数值不加区分地贴到新场景。

`forest_opening_v5.gdshader` / `forest_route_v1.gdshader` 在空气亮区调制缓慢雾动，明确保留源画面中的黑色树体；不是把所有像素加上一层灰。它们有自己的 zoom 对应关系和边缘覆盖，不能只改 Camera2D.zoom 而不管离屏画布。

## 3. 主树、草皮与根部各自怎样处理

`forest_plates.gd::VOLUME_SHADER` 的关键事实：近景巨树只读取原图 **alpha 轮廓**，输出统一深色 `silhouette`。源图的树皮亮度不会直接变成可见的灰色纹理。中远景则可以用亮度转遮罩与乘色来融入空气；它们不是相同材质换个透明度。

接地有两道机制：

1. `root_guard` / `_near_tree_land_range()` 在生成位置就检查该段是否有承托地形，避免树长在坑洞和悬空断崖上。
2. `root_ground` 采样 `Scene1.ground_top()`，近树根部另向土内埋入约95个该空间的单位；中远图层也把图底放到可见地面之下。**这不是取 PNG 外接框底边就算落地。**

草层独立于树：`_forest_grass_surface()` 调用 `ground_top()`，`_grass_ok()` 排除坑、水、断崖和倒木，草叶逐列沿坡面变形；根部伸入土下。草丛随机布局固定在世界坐标，镜头运动不重新随机生成。草垫、草叶与角色共享正确的焦点身份，极近的装饰植被则另外失焦。

## 4. 绳梯与悬崖：墨色、远景和可动树是不同系统

- `rope_ladder_art.gd`：绳梯墨色在 1952×1104 的离屏视口绘制，包含336×192的越界绘制余量；输出与相机原点对应，角色/绳梯接触不会因为缓存边缘而消失。
- 绳梯的叠加 fog 层虽然存在，当前 `fog_layer.visible=false`；不能按旧注释额外加一张灰雾罩。
- `mine_descent_art.gd`：山体、后方雾、洞口、草、岩壁、支护、轨道、机关和近前景分别挂节点。雾在岩体之后，实体不是半透明的灰雾面。
- 目标山脊、房屋和远处庭院可作为统一静态画面保持配准；动态火焰仍独立参与共同呈现。此类**不会被调整的远景静态组合**允许合成，不能据此把可改树距的主玩法树烘焙在一起。

### 已有的可断树组件

`cliff_tree_platform.gd` 是重要复用入口：

- `rooted-trees.png` / `fractured-tree-atlas.png` 是源图集，每棵树有独立区域、实例、世界位置和尺寸；共享图集不等于连体场景。
- 树体、固定断口、可动枝杈、次级碎枝分开；局部蒙版沿实际形状切割，不用矩形把旁边的叶团切成悬浮碎片。
- 从正确的完整/损坏图集中采样“足够厚实的木头”上沿，排除细枝和叶团，生成单向碰撞轮廓。
- 枝杈图像、碰撞、`world_top()` 和抓点共用支点及变换。断裂只从已有实体释放，不在 F 按下后凭空生成一根木头。
- `cliff_swing_rope.gd` 有真实树枝锚点、摆荡与尾绳、攀爬时的握点变化和动作手脚跟踪；不是把待机人形吸到绳旁。

## 5. 矿洞：配准的静态分层，独立的动态部件

`mine_pair_static_art.gd` 以 `environment-registered.png` 和结构/前景/支护/远廊蒙版拆角色：后岩壁、后方支撑、远处走廊、可接触结构、近前景和机关。

- 后方互补蒙版在共同采样前预合成，减少边缘插值造成的亮缝。
- 固定几何用 `mine_cached_softness.gd` 双向柔化后缓存一次，保留预乘 alpha；不逐帧重画整座矿洞。
- 可接触结构不加任意镜头相对漂移来“制造视差”。
- `mine_pair_parts.gd` 中吊篮、篮前沿、内容物、滑轮、绳、压架和操作件独立，承装和穿线关系可成立。
- `mine_cart_visual.gd` 用同一矿车模型的前/后视图把乘客夹在车厢中间；轮相位来自位移/半径，而非任意时间循环。
- `mine_relay_art.gd` 分离后岩壁、地面岩、静态轨道、动态摆锤/滑块/警示及前景。灯具位置和摆角驱动对应光源。

“电影化剪影”不等于只能使用位图。正式章已有设计过的几何土层、绳线、3D正交剪影及图像分层混合；禁止的是拿未设计的简单几何占位图冒充最终关卡美术。

## 6. 雾湾：五张配准静态层与独立动态水面

正式调用链：`fog_bay_v94/route.gd` → `chapter_bay.gd` → `fog_bay_playable_v91/controller.gd` → `fog_bay_static_v90/composition.gd`。

| 静态层 | 文件 | 内容 |
|---|---|---|
| 0 | `00-distant-atmosphere.png` | 亮空气与远森林 |
| 10 | `10-water-reflection.png` | 静态水域与环境反射 |
| 20 | `20-left-shoal.png` | 左浅滩、草、入水延续 |
| 30 | `30-right-bank-tree.png` | 高岸、已批准的根部与巨树构图 |
| 40 | `40-near-foliage.png` | 近叶与芦苇原始清晰轮廓，独立光学虚化 |

共同注册画布为1914×822；个别源图宽1913，不是让每层沿自己的原始尺寸漂移，而是统一配准。前景原图保持清晰，柔化在单独的视口与材质完成。

正式章会隐藏旧 `composition.plates[0]`，改用 `continuous-valley.png`、入口远景和原雾湾远景的专用连续投影。角色、船、帆、尾流以及它们的动态反射不烘焙在静态底图里。

`chapter_bay.gd` 的 `CAPTURE_ORIGIN=(-600,-200)`、`CAPTURE_SIZE=(3600,1000)`、`CAPTURE_DENSITY=1.5` 定义水面捕获区域；`live_output` 与反射输出共同使用同一原点和尺寸。扩大/移动场景必须同步覆盖范围，不能只平移一张反射图。

`shore_walk.gd` 和 `approach_grass.gd` 补齐实际路径和分层草丛。近草、行走面草、湿边界、反射和岸体有独立职责；静态岸坡里已有的烘焙草边不代表以后可把所有可编辑草皮与可移动树粘成一张图。

## 7. 正式岸坡的接续基准

以 `chapter_bay.gd::RIGHT_PROFILE`、实际 `ground_y()`、`frame_camera()`、`_present()` 为准：

- 上岸到坡顶经过 `(1298,558)`、`(1340,480)`、`(1360,390)`、`(1370,320)`、`(1510,278)`、`(1640,250)`、`(1800,195)` 等点，不能按截图凭感觉重画一条坡。
- 区域中物理胶囊、角色表现和移动速度采用半尺寸；`_present()` 明确使用 `HOOD_VISUAL_SCALE*.5`，镜头随岸上返回逐渐接近约2倍。主世界映射另有区域坐标变换。
- `route.gd` 使用 `MINE_MAP/EXIT_MAP` 与区域主世界映射，保留区域实例，负责往返、恢复和镜头控制权。
- 交接必须匹配世界脚点、屏幕脚点、人物屏幕尺寸、速度、相机中心/倍率、色彩传输、地形及近前景；不能只读一个固定2倍值就宣称完成。
- 新迷宫入口本轮未验收的接续改动不作为本节的已批准事实；应先依据以上正式源实现验证再提交。

## 8. 全章统一光学与玩法焦点

- `FilmLook.attach()` 保证同一树中的共用 Film，不应每个区域再叠一次。
- `forest_environment_integration.gd` 位于 CanvasLayer 89；显式 `BackBufferCopy` 使后续 Film 读到已合成画面。
- `valley_player_focus.gd` 用共享 World2D 的960×540覆盖视口、`1<<19`标记实际角色/地面/道具。背景画和近镜头装饰不参与这张玩法遮罩。
- 脚步/普通跳跃不会触发反复自动对焦。焦点有宽活动空间、竖向死区和缓动；物件的深度身份不随控制器切换改变。
- `valley_player_light.gd` / 历史 transport 接口仍存在，但 `river_art.sync()` 当前把旧接收光调用关闭；现行 integration Shader 的 `valley_relighting=false`，并移除了上方森林在该通道的阳光补光。不可把旧版本说明误写成当前正在运行。
- 矿灯从实际挂灯的 `light_position()`、摆角、能量和楼板遮挡取值。人物和道具共享光源语义；不通过全屏灰蒙版模拟受光。
- Film 只让真实亮部扩散，黑色区域的颗粒受曝光抑制；近黑处出现爬动灰点要检查线性/HDR链路，而不是给树皮再加材质纹理。
