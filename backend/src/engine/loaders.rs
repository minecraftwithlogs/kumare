// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
use super::*;

// Modern, unobfuscated releases use Fabric's empty intermediary artifact.
pub(super) fn intermediary(v: &str) -> Result<PathBuf> {
    let spec = &FABRIC["mapping"][if v.starts_with("26.") { "26.2" } else { v }];
    if !spec.is_null() {
        return install(s(&spec["path"]), spec, None, "");
    }
    ensure!(releases::metadata(v).is_some(), UNKNOWN);
    let rel = format!("net/fabricmc/intermediary/{v}/intermediary-{v}.jar");
    let url = format!("https://maven.fabricmc.net/{rel}");
    let sidecar = root().join(format!("libraries/{rel}.sha1"));
    let cached = fs::read_to_string(&sidecar).unwrap_or_default();
    let valid = |x: &str| x.len()==40 && x.bytes().all(|b| b.is_ascii_hexdigit());
    let hash = if valid(cached.trim()) {
        cached.trim().to_owned()
    } else {
        let bytes = fetch(&format!("{url}.sha1"), 512)?;
        let value = std::str::from_utf8(&bytes)?.split_whitespace().next().unwrap_or("");
        ensure!(valid(value), "Brak sumy kontrolnej mapowań Fabric.");
        value.to_ascii_lowercase()
    };
    let path = install(&format!("libraries/{rel}"), &json!({"url":url,"sha1":hash}), None, "")?;
    if cached.trim()!=hash { write(&sidecar,hash)?; }
    Ok(path)
}

pub(super) struct Forge {
    pub profile: V,
    pub libraries: PathBuf,
    pub jars: Vec<PathBuf>,
}

fn artifact(lib: &V) -> Result<PathBuf> {
    let spec = &lib["downloads"]["artifact"];
    let rel = if let Some(path)=spec["path"].as_str() {
        path.to_owned()
    } else {
        let fields: Vec<_> = s(&lib["name"]).split(':').collect();
        ensure!((3..=4).contains(&fields.len()), "Błędna biblioteka Forge.");
        let suffix = fields.get(3).map_or(String::new(), |x|format!("-{x}"));
        format!("{0}/{1}/{2}/{1}-{2}{suffix}.jar",fields[0].replace('.',"/"),fields[1],fields[2])
    };
    ensure!(rel.ends_with(".jar") && !rel.contains(['\\',':']) &&
        rel.split('/').all(|c| !matches!(c, ""|"."|"..")), "Błędna ścieżka biblioteki Forge.");
    Ok(PathBuf::from(rel))
}

fn jars(profile: &V, libs: &Path) -> Result<Vec<PathBuf>> {
    let mut files=vec![];
    for lib in arr(&profile["libraries"]).iter().filter(|lib|allowed(lib)) {
        let file=libs.join(artifact(lib)?);
        let spec=&lib["downloads"]["artifact"];
        let hash=s(&spec["sha1"]);
        ensure!(file.is_file() && !file.is_symlink() &&
            (hash.is_empty() || file_hash(&file,40).as_deref()==Some(hash)),
            "Brak lub błąd biblioteki Forge: {}",s(&lib["name"]));
        files.push(file);
    }
    ensure!(!files.is_empty(),"Brak bibliotek Forge.");
    Ok(files)
}

pub(super) fn forge(v: &str, major: u32, client: &Path, manifest: &Path) -> Result<Forge> {
    let (version, hash)=releases::forge(v).context("Brak wydania Forge dla tej wersji.")?;
    let id=format!("{v}-{version}");
    report(format!("Sprawdzam Forge {version}…"));
    // The installer only sees a private launcher directory, never the user's
    // official launcher profile, account database or world saves.
    let base=root().join("loaders/forge").join(&id);
    fs::create_dir_all(&base)?;
    let _guard=locked(&base)?;
    let installer=base.join(format!("forge-{id}-installer.jar"));
    if installer.is_symlink() || file_hash(&installer,40).as_deref()!=Some(hash) {
        let url=format!("https://maven.minecraftforge.net/net/minecraftforge/forge/{id}/forge-{id}-installer.jar");
        let bytes=fetch(&url,64 << 20)?;
        ensure!(digest(&bytes,40)==hash,"Nieprawidłowa suma kontrolna instalatora Forge.");
        write(&installer,bytes)?;
    }
    let bytes=Jar::open(&installer).and_then(|j|j.get("version.json",4<<20))
        .context("Brak version.json w instalatorze Forge.")?;
    let profile:V=serde_json::from_slice(&bytes)?;
    ensure!(profile["inheritsFrom"]==v && !s(&profile["mainClass"]).is_empty(),
        "Nieprawidłowa wersja Forge.");
    let libs=base.join("libraries");
    let marker=base.join(".installed");
    if fs::read_to_string(&marker).as_deref().ok()==Some(hash) {
        if let Ok(files)=jars(&profile,&libs) {
            return Ok(Forge{profile,libraries:libs,jars:files});
        }
    }
    report(format!("Instaluję Forge {version}…"));
    let vanilla=base.join("versions").join(v);
    fs::create_dir_all(&vanilla)?;
    for (from,ext) in [(client,"jar"),(manifest,"json")] {
        let to=vanilla.join(format!("{v}.{ext}"));
        ensure!(!to.is_symlink(),"Sprawdź katalog Forge.");
        fs::copy(from,to)?;
    }
    write(&base.join("launcher_profiles.json"),br#"{"profiles":{},"settings":{},"version":3}"#)?;
    let log=File::create(base.join("install.log"))?;
    let mut child=java(major)?.current_dir(&base).arg("-Djava.awt.headless=true")
        .arg("-jar").arg(&installer).arg("--installClient").arg(&base)
        .stdin(Stdio::null()).stdout(log.try_clone()?).stderr(log).spawn()?;
    let start=Instant::now();
    loop {
        if let Some(status)=child.try_wait()? {
            ensure!(status.success(),"Błąd instalacji Forge. Sprawdź {}",base.join("install.log").display());
            break;
        }
        if start.elapsed()>Duration::from_secs(900) {
            let _=child.kill();
            let _=child.wait();
            bail!("Upłynął czas instalacji Forge.");
        }
        thread::sleep(Duration::from_millis(150));
    }
    let files=jars(&profile,&libs)?;
    write(&marker,hash)?;
    Ok(Forge{profile,libraries:libs,jars:files})
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn coordinates() {
        let lib=json!({"name":"net.minecraftforge:forge:1.21.1-52.1.22:universal"});
        assert_eq!(artifact(&lib).unwrap(),Path::new("net/minecraftforge/forge/1.21.1-52.1.22/forge-1.21.1-52.1.22-universal.jar"));
        assert!(artifact(&json!({"downloads":{"artifact":{"path":"../bad.jar"}}})).is_err());
    }
}
