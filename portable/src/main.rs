#![windows_subsystem = "windows"]
use std::{env,fs,io::{Read,Seek,SeekFrom,Cursor},process::Command,path::Path};
use anyhow::{Result,Context,ensure};
use sha2::{Sha256,Digest};
#[link(name="user32")]
extern "system" {fn MessageBoxW(hwnd:usize, text:*const u16, title:*const u16, flags:u32)->i32;}
fn wide(s:&str)->Vec<u16>{s.encode_utf16().chain([0]).collect()}
fn ready(p:&Path)->bool{
    ["Kumare.exe","KumareQt.dll","shell.qml","ingame/dist/kumare-26.2.jar","java25/bin/java.exe","java25/bin/keytool.exe","java25/lib/modules",".complete"].iter().all(|n|p.join(n).is_file())
}
fn launch()->Result<()>{
    let mut file=fs::File::open(env::current_exe()?)?;
    file.seek(SeekFrom::End(-40))?;
    let mut hash=[0u8;32];let mut len=[0u8;8];
    file.read_exact(&mut hash)?;file.read_exact(&mut len)?;
    let len=u64::from_le_bytes(len);
    ensure!(len>0 && len<512*1024*1024,"Invalid package");
    let base=std::path::PathBuf::from(env::var_os("LOCALAPPDATA").context("LocalAppData")?).join("KumareDesktop");
    let id=hash.iter().take(10).map(|x|format!("{x:02x}")).collect::<String>();
    let app=base.join(&id);
    if !ready(&app){
        fs::create_dir_all(&base)?;
        let tmp=tempfile::Builder::new().prefix("staging-").tempdir_in(&base)?;
        file.seek(SeekFrom::End(-(len as i64)-40))?;
        let mut bytes=vec![0;len as usize];file.read_exact(&mut bytes)?;
        ensure!(Sha256::digest(&bytes)[..]==hash,"Incomplete file. Download Kumare again.");
        zip::ZipArchive::new(Cursor::new(bytes))?.extract(tmp.path())?;
        fs::write(tmp.path().join(".complete"),&id)?;
        ensure!(ready(tmp.path()),"Missing components");
        if let Err(e)=fs::rename(tmp.path(),&app){
            if !ready(&app){return Err(e.into())}
        }
    }
    let mut cmd=Command::new(app.join("Kumare.exe"));
    cmd.current_dir(&app).env("JAVA_25_HOME",app.join("java25"));
    if env::args_os().nth(1).is_some_and(|s|s=="--check-ui"){
        ensure!(cmd.arg("--check-ui").status()?.success(),"UI test failed");
    }else{cmd.spawn()?;}
    Ok(())
}
fn main(){
    if let Err(e)=launch(){
        let text=wide(&format!("Nie udało się uruchomić Kumare.\n{e:#}"));
        unsafe{MessageBoxW(0,text.as_ptr(),wide("Kumare").as_ptr(),16);}
        std::process::exit(1)
    }
}

