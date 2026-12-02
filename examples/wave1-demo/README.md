# wave1-demo — a core-only example

> English · [中文](#中文)

This example used to combine external Wave 1 packages. Those packages are not
part of this repository, and the external index leg has been removed, so the
example now uses only the built-in core layer (`String`).

## Running it

```sh
ct build examples/wave1-demo/src/main.ct -o /tmp/wave1-demo
/tmp/wave1-demo
# len=4
# wave
```

The output is fixed and independent of the platform.

## 中文

本样例原先组合外部 Wave 1 包。这些包不属于本仓，外部索引门禁也已移除，
因此样例现在只使用内置核心层（`String`）。

```sh
ct build examples/wave1-demo/src/main.ct -o /tmp/wave1-demo
/tmp/wave1-demo
# len=4
# wave
```

输出固定，与平台无关。
