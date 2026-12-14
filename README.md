# 反应训练 Reaction Trainer

为 Rokid Glasses 打造的反应速度训练游戏，采用单色绿（monochrome-green）霓虹风格。

## 玩法

- 屏幕中央会随机出现一个大的 ▲ 或 ▼ 箭头。
- 看到箭头后，**尽快**按下对应方向键：
  - `↑`（向前滑动）= 上；`↓`（向后滑动）= 下。
- `Enter` 开始 / 重新开始；`Backspace`（双击）返回 / 退出。

## 计分与规则

- 反应等级：PERFECT(<220ms) / FAST(<320ms) / GOOD(<450ms) / SLOW。
- 得分 = 等级基础分(120/90/60/30) + 连击加成；每命中 8 次升 1 级（出题更快、反应窗口更短）。
- 按错方向或超时：扣 1 条命、连击清零。
- 抢跑（等待时提前按）：连击清零并扣分，不扣命。
- 3 条命，归零结束；显示得分、最高连击、平均反应时间。

## 项目结构

```
reaction-trainer-game/
├── app.json
├── AGENTS.md
└── pages/
    └── game/
        └── game.ink
```

## 技术要点

- Canvas 2D：`wx.createCanvasContext('gameCanvas')` + `requestAnimationFrame` 渲染循环。
- HUD / 覆盖层（开始 / 倒计时 / 结算）用模板 + `setData` 绑定。
- 单色绿霓虹视觉：视差星野、辉光箭头、粒子爆发与冲击波环。
- 无需任何敏感权限。

## 在 AIUI Studio 中使用（本地导入）

1. 打开 AIUI Studio →「新建智能体 → 本地导入（系统目录）」。
2. 选择本文件夹 `reaction-trainer-game`（含 `app.json`、`AGENTS.md`、`pages/`）。
3. 进入「真机调试」补充名称 / 类别 / 意图描述、设置图标并打包 AIX；再在「提审」补充功能介绍 / 开场白 / 更新日志与预览素材后提交。
