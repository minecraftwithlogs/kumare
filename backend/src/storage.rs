// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
use super::*;
use base64::{Engine as _, engine::general_purpose::STANDARD};
use sha2::Digest;
use std::cell::RefCell;

fn hash<D: Digest + Default>(mut reader: impl Read) -> std::io::Result<String> {
    let mut buffer = [0u8;65536];
    let mut state = D::default();
    loop {
        let n = reader.read(&mut buffer)?;
        if n == 0 { break; }
        state.update(&buffer[..n]);
    }
    let bytes = state.finalize();
    Ok(bytes.iter().map(|b|format!("{b:02x}")).collect())
}
fn calculate(reader: impl Read, length:usize) -> Option<String> {
    match length {
        40 => hash::<sha1::Sha1>(reader).ok(),
        64 => hash::<sha2::Sha256>(reader).ok(),
        128 => hash::<sha2::Sha512>(reader).ok(),
        _ => None
    }
}
pub fn digest(data:&[u8],length:usize)->String { calculate(data,length).unwrap_or_default() }
pub fn file_hash(path:&Path,length:usize)->Option<String> {
    if path.is_symlink() || !path.is_file() { return None }
    calculate(File::open(path).ok()?,length)
}
pub fn png(data:&[u8])->Option<String> {
    if data.len()<25 || data.len()>65536 || !data.starts_with(b"\x89PNG\r\n\x1a\n\0\0\0\rIHDR") {return None}
    for i in [16,20] {
        let dimension=u32::from_be_bytes(data[i..i+4].try_into().ok()?);
        if !(1..=512).contains(&dimension) {return None}
    }
    Some(format!("data:image/png;base64,{}",STANDARD.encode(data)))
}
pub struct Jar(RefCell<zip::ZipArchive<File>>);
impl Jar {
    pub fn open(path:&Path)->Option<Self> {
        if path.is_symlink() || !path.is_file() {return None}
        Some(Self(RefCell::new(zip::ZipArchive::new(File::open(path).ok()?).ok()?)))
    }
    pub fn get(&self,key:&str,max:usize)->Option<Vec<u8>> {
        let mut archive=self.0.borrow_mut();
        let f=archive.by_name(key).ok()?;
        if f.size()>max as u64 || !matches!(f.compression(),zip::CompressionMethod::Stored | zip::CompressionMethod::Deflated) {return None}
        let mut bytes=Vec::with_capacity(f.size() as usize);
        f.take(max as u64+1).read_to_end(&mut bytes).ok()?;
        (bytes.len()<=max).then_some(bytes)
    }
}

#[test]
fn bundled_metadata() {
    for version in ["1.21.9", "1.21.10", "1.21.11", "26.1", "26.1.1", "26.1.2", "26.2", "26.3"] {
        let path = Path::new(env!("CARGO_MANIFEST_DIR")).join(format!("../ui/ingame/dist/kumare-{version}.jar"));
        let jar = Jar::open(&path).expect("bundled Fabric mod");
        let body = jar.get("fabric.mod.json",131072).expect("Fabric metadata");
        let meta: V = serde_json::from_slice(&body).unwrap();
        assert_eq!(meta["id"], "kumare_launcher");
        assert_eq!(meta["version"], format!("2.19.1+{version}"));
        assert!(jar.get("fabric.mod.json",2).is_none());
    }
}
