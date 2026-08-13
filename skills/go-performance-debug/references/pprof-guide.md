# pprof 使用指南

## 1. profile 类型与用途

| 类型 | 回答的问题 | OOM/性能场景 |
| --- | --- | --- |
| `heap` | 内存分配到哪里、谁占得多 | OOM 首选 |
| `goroutine` | 有多少 goroutine、卡在哪 | 泄漏 / 阻塞 |
| `allocs` | 累计分配次数与总量 | 高频分配点 |
| `cpu` | CPU 时间花在哪些函数 | CPU 打满 / 延迟 |
| `block` | 阻塞在锁 / channel 的时间 | 锁竞争 |
| `mutex` | 互斥锁争用 | 锁竞争 |
| `threadcreate` | OS 线程创建来源 | 线程爆炸 |

## 2. 读取 top 输出

```
Showing nodes accounting for 512MB, 80% of 640MB total
      flat  flat%   sum%        cum   cum%
     200MB 31.25% 31.25%      500MB 78.12%  example.com/foo.allocate
```

- `flat`：该函数**自身**直接分配的内存。
- `cum`：该函数**及其调用链**累计分配的内存。
- 定位时优先看 `cum` 大的函数，再沿调用链向下找 `flat` 大的分配点。

## 3. 读取 goroutine 输出

- goroutine 数量异常增长（如几万）通常是泄漏。
- 看每个 goroutine 卡在哪个调用栈：大量卡在 `select` / `chan receive` / `semacquire` 时，找「谁没有发退出信号」。

## 4. 常用交互命令

```bash
go tool pprof http://localhost:6060/debug/pprof/heap

(pprof) top 20          # 前 20 个分配函数
(pprof) list foo        # 看 foo 函数源码逐行分配
(pprof) web             # 生成调用图（需 graphviz）
(pprof) pdf             # 导出 pdf
```

## 5. 采集前提

- 服务需导入 `net/http/pprof` 并暴露端点：

```go
import _ "net/http/pprof"

go func() { http.ListenAndServe("localhost:6060", nil) }()
```

- 生产环境 pprof 端点应受保护（内网 / 认证），不要公网裸奔。

## 6. 验证收益

- 修复前后对比 `allocs` / `heap` profile 的 `flat` 总量。
- 用 `go test -bench -benchmem` 看每次操作分配的 `B/op` 与 `allocs/op` 是否下降。
