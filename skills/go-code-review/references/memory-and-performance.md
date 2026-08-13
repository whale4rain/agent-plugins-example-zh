# 内存与性能

## 1. 热路径的内存分配

### 常见分配点

- 循环里的字符串拼接：用 `strings.Builder` 或预分配，而不是 `+=`。
- 循环里反复创建临时 slice / map：预分配容量 `make([]T, 0, n)`。
- 接口装箱 / 闭包逃逸：热路径避免不必要的装箱与闭包捕获。

```go
// 差：每次拼接都可能分配
var s string
for _, v := range items {
    s += v
}

// 好：预分配
var b strings.Builder
b.Grow(estimate)
for _, v := range items {
    b.WriteString(v)
}
```

### 逃逸分析

- 用 `go build -gcflags="-m"` 查看变量是否逃逸到堆。
- 返回局部变量的指针、把变量塞进 `interface{}`、闭包捕获都会被堆分配。

## 2. 大对象与潜在 OOM 点

- 一次性加载大结果集 / 大文件到内存（流式处理替代）。
- 无界缓存 / 无界 channel / 无界队列的累积。
- 大 slice 扩容时的峰值内存（预分配或分批处理）。
- 对超大 `[]byte` 做切片后长期持有引用，导致底层大数组无法被 GC 回收。

```go
// 陷阱：b 切片持有大数组引用
data := loadBig()
part := data[:10] // part 让整个 data 无法回收
```

## 3. 性能定位（pprof）

需要数据支撑时，转交 `go-performance-debug` Skill 或直接使用：

- `pprof` 的 heap profile 看内存增长点。
- `pprof` 的 CPU profile 看热点函数。
- `go test -bench` + `-benchmem` 看分配。

## 4. SQL / Redis 侧的性能

- SQL：避免 N+1（循环里逐条查询）、缺失索引、`SELECT *` 大字段、未分页的列表。
- Redis：避免大 key、无过期时间的 key 累积、频繁的全量 `KEYS`（用 `SCAN`）、缓存穿透 / 击穿 / 雪崩。

## 5. 检查清单

- [ ] 热路径是否有可避免的分配？
- [ ] slice / map 是否预分配容量？
- [ ] 是否一次性加载了过大的数据到内存？
- [ ] 是否存在无界缓存 / 队列 / channel 的累积？
- [ ] 是否长期持有大底层数组的切片引用？
- [ ] 大结果集 / 大文件是否流式处理？
