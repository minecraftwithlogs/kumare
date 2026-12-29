// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
use super::*;

pub(super) fn component(v:&str, spec:&V, mods:&Path) -> Result<Vec<u8>> {
    let name=s(&spec["file"]);
    let size=spec["size"].as_u64().context("Brak rozmiaru moda.")?;
    let hash=s(&spec["sha512"]);
    ensure!(name.ends_with(".jar") && !name.contains(['/', '\\', ':']) && hash.len()==128, UNKNOWN);
    let cache=root().join("cache");
    let dst=cache.join("kumare").join(v).join(name);
    for path in [&dst, &mods.join(name), &cache.join("mods").join(name)] {
        if pack::checked(path,Some(size),hash,"") { return Ok(fs::read(path)?); }
    }
    report(format!("Pobieram {name}…"));
    let url=if spec.get("modrinth_version").is_some() {pack::via(spec)?} else {s(&spec["url"]).to_owned()};
    let data=fetch(&url,size).with_context(||format!("Nie udało się pobrać {name}."))?;
    ensure!(data.len() as u64==size && digest(&data,128)==hash,"Błąd sumy SHA-512 pliku {name}.");
    write(&dst,&data)?;
    Ok(data)
}
fn menu(v:&str)->Result<Vec<u8>> {
    let rel=format!("ingame/dist/kumare-{v}.jar");
    let path=env::current_exe()?.parent().unwrap().join(&rel);
    fs::read(if path.is_file(){path}else{env::current_dir()?.join(rel)}).context("Brak pliku menu kumare.")
}

pub fn build(v:&str)->Result<Vec<u8>> {
    ensure!(releases::bundled(v),"Brak menu Kumare dla tej wersji.");
    menu(v)
}
pub fn enabled(dir:&Path,kind:&str)->bool {
    !dir.join("mods/kumare.jar.disabled").exists() &&
        (kind=="kumare" || dir.join("mods/kumare.jar").is_file())
}
pub fn install(dir:&Path,v:&str)->Result<()> {
    if !releases::bundled(v) {return Ok(())}
    let mods=dir.join("mods");
    ensure!(!mods.is_symlink(),"Sprawdź katalog modów.");
    fs::create_dir_all(&mods)?;
    let dest=mods.join("kumare.jar");
    let off=mods.join("kumare.jar.disabled");
    ensure!(!off.is_symlink() && !dest.is_symlink() && !(dest.exists()&&off.exists()),"Konflikt plików Kumare.");
    if off.is_file(){return Ok(())}
    let bytes=build(v)?;
    if pack::checked(&dest,Some(bytes.len() as u64),&digest(&bytes,64),""){return Ok(())}
    let old=mods::meta(&dest);
    let combined=old["id"]=="kumare" && old["custom"]["kumare:pack"].is_string();
    ensure!(!dest.exists() || combined || old["id"]=="kumare_launcher","Plik kumare.jar należy do innego moda.");
    let legacy=mods.join("kumare-launcher.jar");
    ensure!(!legacy.is_symlink() && (!legacy.exists() || mods::meta(&legacy)["id"]=="kumare_launcher"),"Konflikt z kumare-launcher.jar.");
    if combined {
        // Keep required APIs for independently installed mods such as LarpClient.
        for file in fs::read_dir(&mods)? {
            let path=file?.path();
            if path==dest || path.is_symlink() || path.extension().is_none_or(|x|x!="jar"){continue}
            if entries(&mods::meta(&path)["depends"]).any(|(id,_)|id.starts_with("fabric-")) {
                store::install(&mods,v,"fabric-api")?; break
            }
        }
        let backup=tempfile::Builder::new().prefix("kumare-backup-").tempdir_in(dir)?.keep();
        fs::copy(&dest,backup.join("kumare.jar"))?;
    }
    if legacy.exists(){
        let backup=tempfile::Builder::new().prefix("kumare-backup-").tempdir_in(dir)?.keep();
        fs::rename(&legacy,backup.join("kumare-launcher.jar"))?;
    }
    write(&dest,bytes)
}
pub fn toggle(dir:&Path,v:&str,on:bool)->Result<String>{
    let dest=dir.join("mods/kumare.jar");
    let off=dir.join("mods/kumare.jar.disabled");
    ensure!(!off.is_symlink() && !dest.is_symlink() && !(dest.exists()&&off.exists()),"Konflikt plików Kumare.");
    if on && off.is_file(){
        ensure!(mods::meta(&off)["id"]=="kumare_launcher","Nieznany plik Kumare.");
        fs::rename(&off,&dest)?;
    }
    install(dir,v)?;
    if !on && dest.is_file(){fs::rename(dest,off)?;}
    Ok(if on {"Włączono Kumare."} else {"Wyłączono Kumare."}.into())
}
