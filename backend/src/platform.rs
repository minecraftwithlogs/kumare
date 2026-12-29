// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
use super::*;
use std::ffi::c_void;
use std::os::windows::{fs::OpenOptionsExt, io::AsRawHandle, process::CommandExt};

type Handle = *mut c_void;
#[repr(C)]
struct Blob { size: u32, bytes: *mut u8 }

#[repr(C)]
#[derive(Default)]
struct FileInfo {
    attributes: u32, created: [u32;2], accessed: [u32;2], modified: [u32;2],
    volume: u32, size_high: u32, size_low: u32, links: u32, index_high: u32, index_low: u32,
}

#[link(name = "kernel32")]
extern "system" {
    fn GetTickCount64() -> u64;
    fn GetLocalTime(time: *mut [u16;8]);
    fn GetCurrentProcess() -> Handle;
    fn DuplicateHandle(src: Handle, original: Handle, dst: Handle, copy: *mut Handle,
                       access: u32, inherit: i32, options: u32) -> i32;
    fn GetFileInformationByHandle(file: Handle, info: *mut FileInfo) -> i32;
    fn LocalFree(ptr: Handle) -> Handle;
}
#[link(name = "crypt32")]
extern "system" {
    fn CryptProtectData(input: *const Blob, description: *const u16, entropy: *const Blob,
        reserved: Handle, prompt: Handle, flags: u32, output: *mut Blob) -> i32;
    fn CryptUnprotectData(input: *const Blob, description: *mut *mut u16, entropy: *const Blob,
        reserved: Handle, prompt: Handle, flags: u32, output: *mut Blob) -> i32;
}

pub fn now() -> u64 { unsafe { GetTickCount64() / 1000 } }
pub fn timestamp() -> String {
    let mut t = [0;8];
    unsafe { GetLocalTime(&mut t) }
    format!("{:02}.{:02}.{}  {:02}:{:02}:{:02}",t[3],t[1],t[0],t[4],t[5],t[6])
}
pub fn hide(c: &mut Command) { c.creation_flags(0x08000000); }
pub fn file_id(file: &File) -> std::io::Result<(u64,u64)> {
    let mut info = FileInfo::default();
    if unsafe { GetFileInformationByHandle(file.as_raw_handle(), &mut info) } == 0 {
        return Err(std::io::Error::last_os_error())
    }
    Ok((info.volume as u64, ((info.index_high as u64)<<32) | info.index_low as u64))
}
pub fn same_file(a:&Path,b:&Path) -> bool {
    if b.is_symlink() { return false; }
    match (File::open(a).and_then(|f| file_id(&f)),File::open(b).and_then(|f| file_id(&f))) {
        (Ok(x),Ok(y)) => x==y, _ => false
    }
}
pub fn busy(path:&Path) -> bool {
    File::open(path).is_err_and(|e| e.raw_os_error()==Some(32))
}
pub fn lock(path:&Path, wait:bool) -> Result<File> {
    ensure!(!path.is_symlink(), "Sprawdź plik blokady.");
    let begin = Instant::now();
    loop {
        match File::options().read(true).write(true).create(true).truncate(false).share_mode(0).open(path) {
            Ok(f) => return Ok(f),
            Err(e) if e.raw_os_error()==Some(32) => {
                if !wait { bail!("Ten profil jest już uruchomiony.") }
                ensure!(begin.elapsed()<Duration::from_secs(45),"Konto jest używane w innym oknie.");
                thread::sleep(Duration::from_millis(80));
            }
            Err(e) => return Err(e.into())
        }
    }
}
pub fn transfer_lock(file:&File, child:&Child) -> Result<()> {
    let mut copy = std::ptr::null_mut();
    // The returned handle belongs to the Java process. Windows releases it on JVM exit.
    if unsafe { DuplicateHandle(GetCurrentProcess(),file.as_raw_handle(),child.as_raw_handle(),
                                &mut copy,0,0,2) } == 0 {
        return Err(std::io::Error::last_os_error().into());
    }
    Ok(())
}
fn protect(bytes:&mut [u8], encrypt:bool) -> Result<Vec<u8>> {
    use std::ptr::{null,null_mut};
    let input = Blob {size:bytes.len().try_into()?,bytes:bytes.as_mut_ptr()};
    let mut output = Blob {size:0,bytes:null_mut()};
    // User-scoped DPAPI, no UI. This matches the previous Windows vault format.
    unsafe {
        let ok = if encrypt {
            CryptProtectData(&input,null(),null(),null_mut(),null_mut(),1,&mut output)
        } else {
            CryptUnprotectData(&input,null_mut(),null(),null_mut(),null_mut(),1,&mut output)
        };
        ensure!(ok != 0 && !output.bytes.is_null(),"Nie można odczytać lub zapisać konta w Windows.");
        let result=std::slice::from_raw_parts(output.bytes,output.size as usize).to_vec();
        LocalFree(output.bytes.cast());
        Ok(result)
    }
}
pub fn secret(action:&str, reference:&str, data:V) -> Result<Option<Vec<u8>>> {
    ensure!(reference.len()==32 && reference.bytes().all(|b|b.is_ascii_hexdigit()),"Nieprawidłowy identyfikator konta.");
    let path=state().join(format!("{reference}.dpapi"));
    ensure!(!path.is_symlink(), "Sprawdź plik konta.");
    match action {
        "store" => write(&path,protect(&mut serde_json::to_vec(&data)?,true)?)?,
        "lookup" if path.exists() => return Ok(Some(protect(&mut fs::read(path)?,false)?)),
        "clear" if path.exists() => fs::remove_file(path)?,
        "lookup"|"clear" => (),
        _ => bail!("Nieznana operacja magazynu kont.")
    }
    Ok(None)
}
#[test]
fn vault_roundtrip() {
    let mut data=b"test-only".to_vec();
    let mut protected=protect(&mut data,true).unwrap();
    assert_ne!(protected,data);
    assert_eq!(protect(&mut protected,false).unwrap(),data);
}

#[test]
fn profile_lock_survives_parent_handle() -> Result<()> {
    let dir = tempfile::tempdir()?;
    let p = dir.path().join(".kumare.lock");
    let file = lock(&p,false)?;
    let shell = PathBuf::from(env::var_os("SystemRoot").context("SystemRoot")?).join("System32/cmd.exe");
    let mut child = Command::new(shell).args(["/d","/q","/c","set /p x="])
        .stdin(Stdio::piped()).stdout(Stdio::null()).spawn()?;
    transfer_lock(&file,&child)?;
    drop(file);
    let held = busy(&p);
    drop(child.stdin.take());
    child.wait()?;
    assert!(held && !busy(&p));
    Ok(())
}
