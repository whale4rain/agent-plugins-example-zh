# 并发：goroutine 与 channel

## 1. goroutine 泄漏

goroutine 泄漏指启动的 goroutine 永不退出，长期运行会累积内存与调度压力。审查时对每个 `go func()` 问三件事：

1. **它在什么条件下退出？**（正常返回、收到 channel 信号、context 取消）
2. **谁负责通知它退出？**
3. **它退出前是否释放持有的资源？**

### 常见泄漏模式

```go
// 泄漏：向无人接收的 channel 发送，永久阻塞
func leak(ch chan int) {
    go func() { ch <- 1 }() // 若无人收，永远卡住
}
```

```go
// 泄漏：goroutine 内部阻塞在 select 上，但没有退出信号
go func() {
    for {
        select {
        case <-ch:   // ch 永不关闭，也没有 ctx
        }
    }
}()
```

### 修复方向

- 用 `context.Context` 或 `done chan struct{}` 提供退出信号。
- `select` 中监听 `ctx.Done()` 或 `done`。
- 发送方避免向可能无人接收的 channel 阻塞发送（用 `select` + `default` 或带缓冲 + 明确关闭语义）。

## 2. context 取消与超时

### 审查要点

- 长任务、网络请求、下游调用是否接收并传递了 `context`。
- `context.WithTimeout` / `WithCancel` 的 `cancel` 是否被 `defer cancel()` 释放（否则定时器泄漏）。
- 子 goroutine 是否真正**响应** ctx（只在 select 里监听才算）。

```go
ctx, cancel := context.WithTimeout(ctx, 5*time.Second)
defer cancel() // 防止 ctx 泄漏定时器

go func() {
    for {
        select {
        case <-ctx.Done():
            return
        case <-in:
        }
    }
}()
```

### 反模式

```go
// 反模式：select 中没有 ctx，超时/取消无法终止这个 goroutine
select {
case <-in:
case <-time.After(5 * time.Second): // time.After 每次调用都会分配定时器
}
```

`time.After` 在循环里反复调用会累积定时器，优先用 `time.NewTimer` 或 `time.NewTicker` 并显式 `Stop`。

## 3. channel 的正确使用

### 关闭责任

- **谁创建 channel，通常由谁负责关闭**；多个发送方时用 `sync.Once` 或由单一 goroutine 关闭。
- 向已关闭的 channel 发送会 panic，从已关闭的 channel 接收得到零值（不 panic）。

```go
// 危险：多个 goroutine 都可能关闭
go func() { close(ch) }()
go func() { close(ch) }() // 第二次 close 会 panic
```

### 缓冲大小

- 无缓冲 channel 是同步点；带缓冲 channel 要能说明容量选择的理由。
- 缓冲过大掩盖背压，过小造成不必要阻塞。

### 死锁检查

- 是否有「A 等 B、B 等 A」的环形等待。
- 是否在持锁状态下向 channel 发送 / 接收，而对方需要拿同一把锁。

### 惯用法

- 用 `for range ch` 遍历直到关闭，代替裸 `select`。
- 用 `ok` 形式判断 channel 是否关闭：`v, ok := <-ch`。
- 用 `sync.WaitGroup` 等待 goroutine 集合完成，并确保 `Add` 在 `go` 之前、`Done` 用 `defer`。
