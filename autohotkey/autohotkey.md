# AutoHotKey

> - [AHK] | [AHK v2 中文文档]
> - [使用 AHK 在 VS Code 中根据上下文自动切换输入法状态]
> - [AutoHotKey v2 实现自动切换输入法,添加输入法切换快捷键]

## im-select

| Key        | Map to                      |
| ---------- | --------------------------- |
| `CapsLock` | `Ctrl`                      |
| `Ctrl+[`   | `Esc`                       |
| `Esc`      | `Esc` && switchIME("EN")    |
| `LShift`   | `LShift` && switchIME("ZH") |

## 2. Raycast Navigation binding

| Key      | Map to   | Desc             |
| -------- | -------- | ---------------- |
| `Ctrl+o` | `Ctrl+K` | actions          |
| `Ctrl+h` | `Left`   | navigation left  |
| `Ctrl+j` | `Down`   | navigation down  |
| `Ctrl+k` | `Up`     | navigation up    |
| `Ctrl+l` | `Right`  | navigation right |

## 3. herdr and Rex: switch the IME while a prefix is pending

| Key            | Map to                               |
| -------------- | ------------------------------------ |
| `Ctrl+a`       | switchIME("EN")                      |
| `Ctrl+a` twice | restore the previous IME mode        |
| any other key  | only clear the mirror, IME untouched |

[AHK]: https://www.autohotkey.com/
[AHK v2 中文文档]: https://wyagd001.github.io/v2/docs/
[使用 AHK 在 VS Code 中根据上下文自动切换输入法状态]: https://www.cnblogs.com/yf-zhao/p/16018481.html
[AutoHotKey v2 实现自动切换输入法,添加输入法切换快捷键]: https://www.jianshu.com/p/c1b412c25712
