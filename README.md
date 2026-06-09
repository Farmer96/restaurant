# Midnight Kitchen Prototype

一个基于 `Godot 4` 的做饭经营原型，当前版本聚焦最小闭环：

- 顾客进店并随机点单
- 玩家按按钮制作料理
- 上菜获取金币和声望
- 顾客会随制作次数降低耐心
- 当天订单全部结束后可进入下一天

## 运行方式

1. 用 `Godot 4.2+` 打开 `c:\go\idea`
2. 导入项目后直接运行主场景

## 当前文件

- `project.godot`: 项目配置与 Autoload
- `scenes/restaurant.tscn`: 主营业场景
- `scripts/game_state.gd`: 全局数据、库存和菜谱
- `scripts/restaurant.gd`: 顾客、订单、做菜、上菜、日结逻辑

## 下一步建议

- 把食材英文 key 替换成正式显示名和图标
- 为顾客加入口味偏好与额外加分
- 增加采购、菜单配置、店铺升级
- 把纯 UI 原型替换成 2D 场景和角色移动
