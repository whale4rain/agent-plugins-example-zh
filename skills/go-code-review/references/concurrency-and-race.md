# 并发：data race、mutex、atomic

## 1. data race 识别

data race 是「两个 goroutine 并发访问同一变量，且至少一个是写」且无同步。审查时关注：

- 多个 goroutine 读写同一个 map（Go map 非并发安全，会直接 panic）。
- 共享的 struct 字段、计数器、缓存被并发写。
- `defer` 闭包捕获循环变量（Go 1.22 前的经典 bug）。

```go
// 经典：闭包捕获循环变量（Go 1.22 前是同一个变量）
for _, v := range items {
    go func() {
        process(v) // 旧版本下可能读到别的 v
    }()
}
```

```go
// data race：map 并发写
var m = map[string]int{}
go func() { m["a"] = 1 }()
go func() { m["b"] = 2 }() // 并发写 map，panic
```

### 验证方法

- `go test -race ./...`
- `go build -race` 后运行关键路径。

## 2. mutex 正确使用

### 审查要点

- 临界区是否最小化（锁内不做 IO / 不调用可能再取锁的函数）。
- 是否用 `defer mu.Unlock()` 避免忘记解锁。
- 是否复制了含锁的结构（`sync.Mutex` 复制后锁失效，`go vet copylocks` 能查）。
- 锁的粒度：一把大锁 vs 分段锁 vs `sync.RWMutex`（读多写少场景用 `RWMutex`）。

```go
// 反模式：锁内做 IO，放大锁竞争
mu.Lock()
defer mu.Unlock()
data := queryDB() // 慢操作放锁内
```

### 常见错误

- 忘记在 `return` 前解锁（用 `defer` 避免）。
- 嵌套加锁顺序不一致导致死锁。
- 把 `Mutex` 放在会被拷贝的结构里，或通过值传递。

## 3. atomic 与 channel 的选择

- 简单计数 / 状态标志：优先 `sync/atomic` 或 `atomic.Int64` 等类型化 atomic，避免为一个小计数上锁。
- 需要「通信语义」、需要阻塞等待：用 channel。
- 混合使用时要明确边界，避免 atomic 与 mutex 保护同一份数据的混乱。

```go
var active atomic.Int64
active.Add(1)
defer active.Add(-1)
```

## 4. 同步原语检查清单

- [ ] 共享变量是否有明确的所有者或同步机制？
- [ ] map 是否可能并发写？
- [ ] 是否复制了含锁 / 含 `sync.WaitGroup` / `sync.Once` 的结构？
- [ ] 锁内是否有慢操作或可能反向取锁的调用？
- [ ] 读多写少是否考虑 `RWMutex`？
- [ ] 是否用 `go test -race` 验证过？
