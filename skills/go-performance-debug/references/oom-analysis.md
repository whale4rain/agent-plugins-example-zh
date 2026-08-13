# OOM 分析方法

## 1. 先区分「OOM 的形态」

| 形态 | 典型信号 | 首要怀疑 |
| --- | --- | --- |
| 内存持续增长直到被杀 | heap 曲线单调上升、GC 后不回落 | 泄漏 / 无界缓存 |
| 突发峰值 | 流量尖峰时分配暴涨 | 大对象一次性加载 / 无预分配 |
| GC 压力大 | GC 频繁、CPU 被 GC 占满 | 高频短命分配 |
| goroutine 爆炸 | goroutine 数量持续上升 | goroutine 泄漏 |

## 2. 泄漏的常见根因

### goroutine 泄漏

- 启动了不退出、或阻塞在无信号的 channel / 锁上的 goroutine。
- 每个泄漏的 goroutine 还持有它栈上的引用，连锁阻止对象回收。

### 引用未释放

- 全局 map / slice 只增不减，作为缓存从不淘汰。
- `time.Ticker` / `time.After` 未 `Stop`，`context` 的 `cancel` 未调用。
- 大 `[]byte` 切片后长期持有小切片引用，底层大数组无法回收。

### 缓存无界

- 用 map 做缓存但没有 TTL / 容量上限 / 淘汰策略。

## 3. 定位步骤

1. `heap` profile：找 `cum` 最大的分配函数。
2. `goroutine` profile：确认是否 goroutine 泄漏。
3. 读源码：沿分配点看对象被谁持有、生命周期多长。
4. 查历史：用 `github` MCP 看近期 commit，定位「哪个改动引入 / 放大」。

## 4. 常见修复

| 根因 | 修复 |
| --- | --- |
| goroutine 泄漏 | 补退出信号（context / done），select 监听取消 |
| 缓存无界 | 加容量上限、TTL、LRU 淘汰 |
| ticker/after 泄漏 | `defer ticker.Stop()`，循环用 `NewTimer` |
| 一次性加载过大 | 流式 / 分批 / 分页处理 |
| 高频分配 | 预分配、`sync.Pool` 复用、减少装箱 |

## 5. 验证

- 压测下观察内存曲线是否**平稳**（不再单调上升）。
- 对比修复前后 `heap` / `allocs` profile。
- 确认 goroutine 数量在压测后回落。
