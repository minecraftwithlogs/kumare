// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
// Kumare Windows performance update. All memory calculations use MiB.
#[repr(C)]
#[derive(Default)]
struct MemoryStatus {
    length: u32,
    load: u32,
    total: u64,
    available: u64,
    remaining: [u64; 5],
}
#[link(name = "kernel32")]
extern "system" {
    fn GlobalMemoryStatusEx(status: *mut MemoryStatus) -> i32;
}
pub fn total() -> u64 {
    static TOTAL: std::sync::OnceLock<u64> = std::sync::OnceLock::new();
    *TOTAL.get_or_init(|| {
        let mut m = MemoryStatus {
            length: std::mem::size_of::<MemoryStatus>() as u32,
            ..Default::default()
        };
        // SAFETY: m matches MEMORYSTATUSEX and remains live for the call.
        if unsafe { GlobalMemoryStatusEx(&mut m) } != 0 && m.total > 0 {
            m.total >> 20
        } else {
            8192
        }
    })
}

pub fn auto(total: u64) -> u64 {
    let target = match total {
        0..=4608 => 1536,
        4609..=6656 => 2048,
        6657..=8704 => 3072,
        8705..=12800 => 4096,
        12801..=24576 => 6144,
        _ => 8192,
    };
    target.min((total / 512 * 256).max(512))
}
pub fn heap(gb: u64) -> u64 {
    if gb == 0 { auto(total()) } else { gb * 1024 }
}
pub fn args(mib: u64, java: u32, zgc: bool) -> Vec<String> {
    let mut flags = vec![format!("-Xmx{mib}M"), "-Xms512M".to_string()];
    if zgc && mib >= 8192 && matches!(java, 21 | 25) {
        flags.push("-XX:+UseZGC".into());
        if java == 21 { flags.push("-XX:+ZGenerational".into()); }
        flags.push("-XX:ZUncommitDelay=120".into());
    } else {
        flags.push("-XX:+UseG1GC".into());
    }
    flags
}
#[test]
fn memory_tiers() {
    for (total, expected) in [(3968,1536),(4096,1536),(6144,2048),(7920,3072),(8192,3072),
        (12288,4096),(16312,6144),(32768,8192),(65536,8192)] {
        assert_eq!(auto(total),expected);
    }
    for n in 1024..=131072 {assert!(auto(n)<=n/2);}
    assert_eq!(heap(12),12288);
    assert_eq!(std::mem::size_of::<MemoryStatus>(),64);
}
#[test]
fn collector_policy() {
    for (mb, major, on) in [(8192,21,false),(6144,25,true),(8192,17,true)] {
        assert_eq!(args(mb,major,on)[2],"-XX:+UseG1GC");
    }
    for major in [21,25] {
        let a=args(8192,major,true);
        assert!(a.contains(&"-XX:+UseZGC".into()));
        assert_eq!(a.contains(&"-XX:+ZGenerational".into()),major==21);
        assert!(a.contains(&"-XX:ZUncommitDelay=120".into()));
    }
}
