# 错误处理与 panic/recover

## 1. error 是否被吞掉

审查所有 error 的接收路径，重点找「静默失败」：

```go
_ = doSomething()      // 明确丢弃
result, _ := doIt()    // 忽略 error
defer file.Close()     // Close 的 error 被忽略
```

- `defer` 中的 `Close()`、`Rollback()`、`Flush()` 的 error 要显式处理或记录。
- 循环 / 后台 goroutine 里的 error 必须被记录或上报，不能凭空消失。

## 2. error 包装

- 用 `fmt.Errorf("...: %w", err)` 包装以保留错误链，便于 `errors.Is` / `errors.As` 判断。
- 不要用 `%v` 丢掉原始错误。
- 自定义错误类型需实现 `Unwrap()` 才能参与 `errors.Is/As` 链。

```go
if err != nil {
    return fmt.Errorf("load config %s: %w", path, err)
}
```

## 3. 判断错误类型

- 用 `errors.Is(err, sql.ErrNoRows)`、`errors.As`，而不是字符串比较或 `==` 直接比较动态错误。
- sentinel error 用 `errors.New` 定义的包级变量 + `errors.Is`。

## 4. panic 与 recover

### 何时可以 panic

- 程序无法继续的不可恢复状态、编程错误（如 `regexp.MustCompile` 的静态正则）。
- 库边界：对外 API 不应向调用者传播 panic。

### recover 的正确姿势

- `recover` 只在 **defer 函数里**有效，且要判断返回的 `nil`。
- 不要「吞掉 panic 当没事」——要么记录后重新 panic，要么转换为 error 返回。

```go
defer func() {
    if r := recover(); r != nil {
        log.Errorf("panic: %v\n%s", r, debug.Stack())
        // 可选：重新 panic 或转为 error
    }
}()
```

## 5. 资源释放

- 文件、HTTP body、`sql.Rows`、`sql.Stmt`、channel、锁都要在退出路径释放。
- 用 `defer` 保证；注意 `defer` 在循环里会累积，大批量资源在循环内要显式 `Close`。

```go
rows, err := db.QueryContext(ctx, q)
if err != nil {
    return err
}
defer rows.Close() // 必须在 err 检查之后 defer，否则 rows 为 nil
```

## 6. 检查清单

- [ ] 是否有被忽略的 error（`_ =`、`_, _`、defer Close）？
- [ ] error 是否用 `%w` 包装、是否保留错误链？
- [ ] 是否用 `errors.Is/As` 而非字符串/`==` 判断？
- [ ] `recover` 是否只在 defer 内、是否处理了 nil、是否吞掉异常？
- [ ] 资源是否在所有退出路径都被释放？
