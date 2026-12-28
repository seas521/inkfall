# 资源与组件复用目录

本目录挑出人工核对过、与后续森林/机关任务关系最大的资源。完整路径、像素尺寸、文件大小和调用来源见 [assets.csv](assets.csv)。尺寸是原始文件尺寸；正式场景可能另有统一配准画布与局部裁切。

“直接复用”指复用既有素材/组件及其正确材质和接口，不是丢一张PNG进新场景就算接入成功。

## A. 当前任务应优先采用的组件

| 组件 | 现有能力 | 复用判断 |
|---|---|---|
| `scripts/chapters/cliff_tree_platform.gd` | 独立树体、固定断口、可动枝体、碎枝、厚木面采样碰撞、握点、受载倾转、断裂、吱响与复位 | **最高优先级**。先用现有图集和支点接口验证布局；新造型替换时重测上沿/断口，不照搬旧像素坐标 |
| `scripts/chapters/cliff_swing_rope.gd` | 枝上真实锚点、自由绳段、载荷与摆荡、攀爬、手脚轨迹、抓取过渡、释放惯性、碰撞检查 | **最高优先级**。需接入新场景的角色、支点、表面与状态接口，不重复发明简化假藤蔓 |
| `scripts/demos/c_zone_debug/hood_river_actor.gd` | 当前帽衫男孩、接触对齐、推拉、绳上动作、逐帧表现 | 保持既有身份、比例和动作；与 `ActorPoseState` 配套 |
| `scripts/art/valley_player_focus.gd` | 正式全章玩法覆盖和稳定焦点 | 复用注册方法和空间变换；新主体/动态部件必须登记，不把背景注册进去 |
| `scripts/effects/film_look.gd` | 唯一共用光学处理、区域柔化及生命周期管理 | 沿用主章链路，避免新场景双重处理或绕过Film |
| `scripts/chapters/mine_cached_softness.gd` | 静态分层缓存、预乘alpha、双向柔化及足够绘制余量 | 可复用呈现工具，参数按图层/原生尺寸验收，不能用来掩盖造型和接地错误 |
| `scripts/art/chapter_camera_framing.gd` | 遍历、飞跃/机关整体和接触区的镜头距离意图 | 复用“控制权与倍率分离”的结构；新区域还需同步覆盖、焦点和剔除范围 |

## B. 树木、森林与地表

| 资源路径（相对项目根） | 尺寸 | 用途与限制 |
|---|---|---|
| `assets/art/descent/mine-v4/rooted-trees.png` | 2172×724 | 已有三棵独立树的图集，配 `cliff_tree_platform.gd`；各724宽区域分别实例化，能独立摆放和断枝 |
| `assets/art/descent/mine-v6/fractured-tree-atlas.png` | 2172×724 | 损坏枝形配套图集；碰撞必须从这个实际版本采样，不能套完整树的上沿 |
| `assets/art/c_zone_debug/forest/foreground-trunks-volume-v57.png` | 1536×1024 | 正式开场近镜头巨树两列图集；配 `VOLUME_SHADER` 只取alpha转黑、独立根部锚点，不照原图灰色表面呈现 |
| `assets/art/c_zone_debug/forest/initial-foreground-trunk-v1.png` | 1536×1024 | 近景树素材候选；源中有引用，但不能只凭文件名判定当前开场具体使用它，要查运行赋值 |
| `assets/art/c_zone_debug/forest/forest_optical_giants_v4.png` | 1536×1024 | 正式远/中远树影与局部裁切；远景用途，不能直接当可踩主树并继承雾化根部 |
| `assets/art/c_zone_debug/forest/forest_opening_chiaroscuro_v5.png` | 1672×941 | 开场专门构图；配开场Shader，不是整章随意重复的背景贴图 |
| `assets/art/c_zone_debug/forest/forest-opening-right-tree-v6.png` | 1672×941 | 开场右侧构图配准补充，不能单独当可活动主树 |
| `assets/art/c_zone_debug/forest/forest-route-chiaroscuro-v1.png` | 2172×724 | 线路森林光影底图；需配世界采样、曝光与边界逻辑 |
| `assets/art/c_zone_debug/forest/forest_grass_strip.jpg` | 1280×720 | 正式草片来源，切片沿地形逐列铺设；白底需要正确遮罩/着色器，不是透明整图直接放置 |
| `assets/art/polyfork/forest-v1/scorched-grass-no-soil-v1.png` | 512×512 | 独立无土草丛，正式亮隙处局部使用；配黑色轮廓材质和实际根点 |
| `assets/art/c_zone_debug/forest/forest_fallen_log.jpg` | 1280×720 | 正式倒木；源图上沿已经有 `Scene1.LOG_PROFILE` 对应，复用时连同碰撞/抠像校准 |
| `assets/art/c_zone_debug/forest/forest_boulder_block.jpg` | 1280×720 | 森林大石来源；独立抠像和世界尺度处理 |
| `assets/art/c_zone_debug/forest/forest_bramble.jpg` | 1280×720 | 独立荆棘/危险轮廓；不是随意铺满路径的装饰 |
| `assets/art/hollow-log/seedance-approved-timber-v3.png` | 2816×1584 | 当前低矮木隙/躲藏空间相关素材；与 `rock_crevice_layout/profile/art` 配套，不要仅换图而不保留通道高度和角色低姿态 |
| `assets/art/descent/valley-vegetation-v25/old-buttress-tree.png` | 1024×1536 | 已有有机根树候选；现行调度限定显隐区间，需查实际使用点，不能整章重复投放 |

这些素材已有可用资源，不代表每一张都适合新主树。若现有形体、粗细和枝向无法满足新布局，可以生成新单体素材，但应先复用既有成熟的接地、支点、遮罩和接触实现。

## C. 正式雾湾与上坡：应保留/衔接的资源

路径前缀 `assets/art/fog_bay_static_v90/`：

| 资源 | 原尺寸 | 复用方法 |
|---|---|---|
| `00-distant-atmosphere.png` | 1914×822 | 原始远景；正式章结合 `continuous-valley` 的专用投影，不能另叠不透明一层 |
| `10-water-reflection.png` | 1914×822 | 静态环境水面/反射，不能包含新角色或动态船反射 |
| `20-left-shoal.png` | 1913×822 | 浅滩和入水延续；附加草丛还从中切独立区域，湿土的灰度与透明不应整片压成黑色 |
| `30-right-bank-tree.png` | 1913×822 | 已批准的右岸巨树、粗根与岸体固定构图；新场景接它的后面，应从正式 `RIGHT_PROFILE` 与世界映射衔接 |
| `40-near-foliage.png` | 1913×822 | 近叶原图；正式以独立缓存做前景失焦，不能把原图先糊死再重复柔化 |
| `right-bank-volume-source.png` | 见完整清单 | 材质辅助体积来源，抑制细纹理，不作为替换正式岸坡的整屏图 |

其他正式相关资源：

- `assets/art/fog_bay_route_v94/continuous-valley.png`，1983×793：整合后远景延续来源。
- `assets/art/fog_bay_entry_v97/left-distance.png`，1536×1024：矿洞出口/浅滩侧远景扩展。
- `assets/art/fog_bay_entry_v97/left-foreground.png`，1536×1024：同一区域近前景延续，覆盖/模糊与原层匹配。
- `assets/art/fog_bay_playable_v91/concept-boat.png`，1774×887：按区域分别作为船前/后部，不与背景或角色烘焙；反射来自实时变换。
- `scripts/chapters/fog_bay_v94/approach_grass.gd`、`fog_bay_v101/landing_grass.gd`：按真实地形固定布局的独立草层，可复用其采样/排列思路，不能直接拷贝另一岸的坐标。

## D. 矿洞、机关与道具

| 资源/组件 | 用途与复用限制 |
|---|---|
| `assets/art/descent/mine-pair-v3/` | `environment-registered` 与 cavern-wall、far-gallery、back-supports、structure、foreground、props、restraint 等配准素材；配套 `mine_pair_static_art/parts`，不能各自缩放导致互补蒙版露缝 |
| `mine_pair_parts.gd` / `mine_hemp_rope.gd` | 完整独立吊篮/前沿/内容物、压架、绳/轮与锚点；可以作为拆件和动态呈现的正式范例 |
| `assets/art/polyfork/station-v1/mine-cart-94bd76.glb` | 已有3D矿车，正式由前/后正交视口合成黑剪影；复用组件而非另画一张平车壳 |
| `mine_cart_visual.gd` | 轮相位、车内前后壁遮挡、握持轮廓与实际模型一致 |
| `assets/art/descent/mine-relay-v2/symmetric-cast-impact-weight.png` | 独立摆锤头，支架/轴/绳和动态控制另在代码中 |
| `assets/art/descent/mine-slider-v18/iron-control-box.png` | 独立滑块/把手；电光与火花是单独部件，不烘焙一张发光贴纸 |
| `assets/art/descent/mine-v12/stone-0.png` 至 `stone-3.png` | 256×256独立石块，多形体可参考；是否适合圆滚石需重新核对外形与滚动半径 |
| `assets/art/descent/mine-cart-escape-v1/roof-fragments.png`、`mineral-dust.png` | 矿洞碎片/灰尘来源；动作必须由真实事件驱动，森林不自动继承矿尘效果 |
| `assets/art/descent/mine-v6/rock-mouth-final.png`、`mine-v4/rock-walls.png`、`mine-v1/cliff-ledges-v1.png` | 洞口/岩壁/落点候选，保留对应的真实地形与洞口材质 |

## E. 角色动作与声音

完整动作表见 [actor-clips.csv](actor-clips.csv)。当前库包括 core、grip、climb、rope_swing、rope_climb、rope_climb_up、rope_ladder、low_stance、back_ladder、mine_stairs、搬运等分组。现有摆荡和攀爬素材还配有手/脚跟踪清单；先检查它们，不应因场景重做就重新生成另一名主角。

实际目录帧数与清单加载帧数要分清。`hug_walk` 存在目录额外帧，本次只登记，不擅自删除或重编动作。许多老原型也有相同动作名，不能据名字相似替换当前 `hood_actor_manifest.gd` 的资源。

`assets/audio/level01/` 已有风、雨、树木吱响、草声、脚步、起跳/起身衣料、落地、身体撞击及蝙蝠相关声音。正式森林当前用到的环境风和事件声音有明确触发；可断枝组件自身已绑定 `tree_creak_03.mp3`。

`level01_surface_audio.gd` 是可复用的声音系统来源之一，但不能因为它在项目内就断言整套脚步逻辑已接到当前“完整版”：需查实际实例与 `sync()` 调用。音源出处继续保留 `assets/audio/level01/SOURCES.md`，模型出处保留各 `CREDITS.md`。

## F. 存在但不能直接当新场景答案的资源

1. `assets/art/c_zone_debug/valley-v42/`：有已制作远景和独立中树图集；属于保留的旧谷底路线系统，当前正式雾湾有自己的连续投影。可作为候选，不应自动覆盖新正式区域。
2. `assets/art/descent/mine-pair-v1/` 和其他旧矿室版本：正式当前走v3配准链路；旧目录中的完整画面不是现行动态机关。
3. `assets/art/prototypes/`：历史实验角色和动画，不能替换当前帽衫男孩。
4. 现有目录中带“concept/reference/source”的图：先看调用者、遮罩、裁切与来源。文件名不能单独判定运行用途，也不能把整张带机关的概念图直接当最终交互层。
5. `assets/art/maze-canopy-*` 与本轮迷宫尝试：未通过用户美术验收，索引已明确排除其作为正式基线；连体主树/草皮图不得进入重做的运行时资源。
6. 新生成素材只有放到正确坐标、材质、深度和交互关系中并通过实机验收后，才算可复用成品。
