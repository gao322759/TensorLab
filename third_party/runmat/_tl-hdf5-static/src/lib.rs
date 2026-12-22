//! 空壳 crate，只为在嵌套 workspace 里强制 `hdf5-metno` 打开 `static` feature。
//!
//! 见本 crate 的 `Cargo.toml` 注释与 `third_party/runmat/PATCHES.md` 的 P14
//! 「HDF5 复用」条目：cargo 的 feature 是并集语义，只要本包依赖
//! `hdf5-metno = { features = ["static"] }`，同一次构建里 runmat-runtime 拿到的
//! 那份 hdf5-metno 也会带上 `static`，于是 hdf5-metno-sys 走源码构建分支，
//! 不再在 Windows 上做 `<HDF5_DIR>\bin` + PATH 校验（那是 build.rs:580 的 panic 来源）。
//!
//! 这里刻意不写任何逻辑：它不是产品代码，也不应该被其它 crate 依赖。
