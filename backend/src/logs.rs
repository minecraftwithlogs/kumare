// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
use super::*;

use std::io::{Seek, SeekFrom};
const WINDOW: u64 = 128 * 1024;
#[derive(Default)]
struct Tail {
    identity: Option<(u64, u64)>,
    offset: u64,
    marker: Vec<u8>,
    partial: Vec<u8>,
}
impl Tail {
    fn poll(&mut self, path: &Path) -> std::io::Result<Option<V>> {
        if path.parent().unwrap().is_symlink() {
            return Err(std::io::ErrorKind::PermissionDenied.into());
        }
        if path.is_symlink() { return Err(std::io::ErrorKind::PermissionDenied.into()); }
        let mut f = File::open(path)?;
        let meta = f.metadata()?;
        if !meta.is_file() {
            return Err(std::io::ErrorKind::InvalidData.into());
        }
        let id = Some(platform::file_id(&f)?);
        let mut reset = id != self.identity || meta.len() < self.offset
            || meta.len() - self.offset > WINDOW;
        if !reset && !self.marker.is_empty() {
            f.seek(SeekFrom::Start(self.offset - self.marker.len() as u64))?;
            let mut b = [0; 32];
            let n = self.marker.len();
            reset = f.read_exact(&mut b[..n]).is_err() || b[..n] != self.marker;
        }
        if reset {
            self.partial.clear();
            self.offset = meta.len().saturating_sub(WINDOW);
        }
        f.seek(SeekFrom::Start(self.offset))?;
        if !reset && meta.len() == self.offset { return Ok(None); }
        let mut data = Vec::with_capacity(meta.len().saturating_sub(self.offset).min(WINDOW) as usize);
        f.take(WINDOW).read_to_end(&mut data)?;
        if data.is_empty() && !reset {
            return Ok(None);
        }
        self.identity = id;
        self.marker.clear();
        self.marker.extend_from_slice(&data[data.len().saturating_sub(32)..]);
        let skip = reset && self.offset > 0;
        self.offset += data.len() as u64;
        let start = if skip {
            data.iter().position(|b| *b == 10).map_or(data.len(), |i| i + 1)
        } else {
            0
        };
        self.partial.extend_from_slice(&data[start..]);
        let mut rows = self.partial.split(|b| *b == 10).rev();
        let last = rows.next().unwrap();
        let tail_start = self.partial.len() - last.len();
        let mut lines = rows.take(500).map(clean).collect::<Vec<_>>();
        lines.reverse();
        let tail_len = (self.partial.len()-tail_start).min(8192);
        self.partial.copy_within(tail_start..tail_start+tail_len,0);
        self.partial.truncate(tail_len);
        Ok(Some(json!({ "reset" : reset, "state" : "ready", "lines" : lines })))
    }
}
fn clean(row: &[u8]) -> String {
    use std::sync::LazyLock;
    static ANSI: LazyLock<Regex> = LazyLock::new(|| {
        Regex::new(r"\x1b\[[0-9;]*[a-zA-Z]").unwrap()
    });
    static SECRET: LazyLock<Regex> = LazyLock::new(|| {
        Regex::new(
                r#"(?i)(\b(?:access[_-]?token|refresh[_-]?token|client[_-]?secret|authorization|password)\b["']?[\s:=]+(?:Bearer\s+)?["']?)[^\s"',}]+"#,
            )
            .unwrap()
    });
    let text = String::from_utf8_lossy(&row[..row.len().min(8192)]);
    let stripped = ANSI.replace_all(text.trim_end_matches('\r'), "");
    match SECRET.replace_all(&stripped, "$1[redacted]") {
        std::borrow::Cow::Owned(s) => s,
        std::borrow::Cow::Borrowed(_) => stripped.into_owned(),
    }
}
pub fn follow(key: &str) -> Result<()> {
    ensure!(key.starts_with("kumare") && valid(key), "Nieobsługiwany profil.");
    let p = instance(key)?.join("logs/latest.log");
    let mut tail = Tail::default();
    let mut state = "";
    loop {
        match tail.poll(&p) {
            Ok(event) => {
                state = "ready";
                if let Some(v) = event {
                    emit(v)
                }
            }
            Err(e) => {
                let next = if e.kind() == std::io::ErrorKind::NotFound {
                    "waiting"
                } else {
                    "error"
                };
                if next != state {
                    state = next;
                    tail = Tail::default();
                    emit(json!({ "reset" : true, "state" : state, "lines" : [] }))
                }
            }
        }
        thread::sleep(Duration::from_millis(400))
    }
}
#[test]
fn incremental_log() -> Result<()> {
    let dir = tempfile::tempdir()?;
    let path = dir.path().join("latest.log");
    fs::write(&path, "first\npass")?;
    let mut tail = Tail::default();
    assert_eq!(tail.poll(&path)?.unwrap()["lines"], json!(["first"]));
    assert!(tail.poll(&path)?.is_none());
    fs::write(&path, "first\npassword=hidden\n")?;
    assert_eq!(tail.poll(&path)?.unwrap()["lines"], json!(["password=[redacted]"]));
    fs::write(&path, "new\n")?;
    assert_eq!(tail.poll(&path)?.unwrap()["lines"], json!(["new"]));
    Ok(())
}
#[test]
fn secrets() {
    assert_eq!(
        clean(b"\x1b[31mAuthorization: Bearer abc.xyz password=xyz\r"),
        "Authorization: Bearer [redacted] password=[redacted]"
    )
}
