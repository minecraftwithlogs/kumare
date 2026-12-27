use super::*;
pub fn checked(p: &Path, size: Option<u64>, hash: &str, alt: &str) -> bool {
    let Ok(m) = p.symlink_metadata() else { return false };
    if !m.is_file() || m.len() > size.unwrap_or(4 << 20)
        || size.is_some_and(|n| n != m.len())
    {
        return false;
    }
    let Some(d) = file_hash(p, hash.len()) else { return false };
    !d.is_empty() && (d == hash || d == alt)
}
fn removed(dir: &Path, name: &str) -> bool {
    let bin = dir.join("borai-removed");
    let file = bin.join(name);
    !bin.is_symlink() && !file.is_symlink() && file.is_file()
}
fn via(spec: &V) -> Result<String> {
    let id = s(&spec["modrinth_version"]);
    let meta: V = serde_json::from_slice(
        &fetch(&format!("https://api.modrinth.com/v2/version/{id}"), 256 << 10)?,
    )?;
    for file in arr(&meta["files"]) {
        let url = s(&file["url"]);
        if file["primary"] == true && meta["id"] == id
            && meta["project_id"] == "YlKdE5VK"
            && file["hashes"]["sha512"] == spec["sha512"]
            && url
                .starts_with(
                    &format!("https://cdn.modrinth.com/data/YlKdE5VK/versions/{id}/"),
                )
        {
            return Ok(url.into());
        }
    }
    bail!("Nie udało się potwierdzić wydania ViaFabric.")
}
pub fn install(dir: &Path, v: &str, minimal: bool) -> Result<()> {
    report("Sprawdzam mody kumare…");
    let mods = dir.join("mods");
    ensure!(! mods.is_symlink(), "Sprawdź katalog modów kumare.");
    fs::create_dir_all(&mods)?;
    let cache = root().join("cache");
    for (id, spec) in entries(&PACKS[v]) {
        let name = s(&spec["file"]);
        ensure!(
            ! name.contains(['/', '\\', ':']) && name.ends_with(".jar"),
            "Nieprawidłowa ścieżka moda kumare."
        );
        let on = mods.join(name);
        let off = on.with_extension("jar.disabled");
        ensure!(
            ! on.is_symlink() &&! off.is_symlink() &&! (on.exists() && off.exists()),
            "Sprawdź pliki moda {name}"
        );
        if !on.exists() && !off.exists() && id != "fabric-api"
            && (removed(dir, name)
                || (id == "viafabric"
                    && mods::has(&mods, &["viafabric", "viafabricplus"])?))
        {
            continue;
        }
        let target = if id != "fabric-api" && (off.exists() || (minimal && !on.exists()))
        {
            off
        } else {
            on
        };
        let size = spec["size"].as_u64().context("Brak rozmiaru moda.")?;
        let hash = s(&spec["sha512"]);
        if checked(&target, Some(size), hash, "") {
            continue;
        }
        let seed = if id == "viafabric" {
            cache.join("mods")
        } else {
            cache.join("geni").join(v)
        }
            .join(name);
        let data = if checked(&seed, Some(size), hash, "") {
            fs::read(seed)?
        } else {
            let url = if spec.get("modrinth_version").is_some() {
                via(spec).context("Nie udało się potwierdzić wydania ViaFabric.")?
            } else {
                s(&spec["url"]).to_owned()
            };
            ensure!(
                url.starts_with("https://cdn.modrinth.com/data/"),
                "Nieznany adres moda kumare."
            );
            report(format!("Pobieram {name}…"));
            fetch(&url, size)
                .with_context(|| {
                    format!("Nie udało się pobrać {name}. Sprawdź połączenie.")
                })?
        };
        ensure!(
            data.len() as u64 == size && digest(& data, 128) == hash,
            "Błąd sumy SHA-512 pliku {name}"
        );
        write(&target, data)?
    }
    let source = env::current_exe()?
        .parent()
        .unwrap()
        .join(format!("ingame/dist/geni-{v}.jar"));
    let source = if source.is_file() {
        source
    } else {
        std::env::current_dir()?.join(format!("ingame/dist/geni-{v}.jar"))
    };
    let dst = mods.join("geni-launcher.jar");
    ensure!(! dst.is_symlink() && source.is_file(), "Sprawdź pliki moda kumare.");
    let bytes = fs::read(source)?;
    if !checked(&dst, Some(bytes.len() as u64), &digest(&bytes, 40), "") {
        write(&dst, bytes)?
    }
    Ok(())
}
pub fn opsec(dir: &Path, v: &str) -> Result<()> {
    let mods = dir.join("mods");
    if mods.is_symlink()
        || !entries(&PACKS[v])
            .any(|(k, m)| k != "fabric-api" && mods.join(s(&m["file"])).is_file())
    {
        return Ok(());
    }
    let (game, hash) = match v {
        "1.21.11" => {
            (v, "999da53ce2c33e3a9690a63add35c13067b9b2a8a575a08e77209954e1d5fcae")
        }
        "26.1.2" => {
            (
                "26.1-26.1.2",
                "960352a37f4281e7aee72dceaca096388ee47ee907b9d778a9e56ae6c1ea7dba",
            )
        }
        _ => (v, "a80439fa80edc18c317faf44fe8f0d54fef2196a97cca713287fe633a17779a1"),
    };
    let name = format!("opsec-{game}+v1.1.7.1.jar");
    let path = mods.join(&name);
    let off = path.with_extension("jar.disabled");
    if removed(dir, &name) || off.exists() || off.is_symlink() || path.is_symlink() {
        return Ok(());
    }
    if path.exists() {
        ensure!(
            path.is_file() && path.metadata() ?.len() <= 1 << 20 && checked(& path, None,
            hash, ""),
            "Nieprawidłowa suma SHA-256 pliku {name}. Sprawdź plik w katalogu mods."
        );
        return Ok(());
    }
    if mods::has(&mods, &["opsec"])? {
        return Ok(());
    }
    report("Pobieram OpSec 1.1.7.1 z GitHub…");
    let Ok(data) = fetch(
        &format!(
            "https://github.com/aurickk/OpSec/releases/download/V1.1.7.1/{}", encode(&
            name)
        ),
        1 << 20,
    ) else {
        report(
            "Nie udało się pobrać OpSec. Gra uruchomi się bez niego. Ponowię przy następnym starcie.",
        );
        return Ok(());
    };
    ensure!(
        digest(& data, 64) == hash,
        "Błąd sumy SHA-256 pobranego OpSec. Plik został odrzucony."
    );
    write(&path, data)?;
    report("Zainstalowano OpSec 1.1.7.1.");
    Ok(())
}
fn auth_path(dir: &Path) -> PathBuf {
    dir.join("mods/authme-fabric-9.3.0+26.2.jar")
}
pub fn verified(dir: &Path) -> bool {
    let p = auth_path(dir);
    let Ok(hash) = fs::read_to_string(p.with_extension("sha512")) else { return false };
    hash.trim().len() == 128
        && p
            .metadata()
            .is_ok_and(|m| {
                m.len() <= 24 << 20 && checked(&p, Some(m.len()), hash.trim(), "")
            })
}
pub fn authme(dir: &Path) -> Result<()> {
    if verified(dir) {
        return Ok(());
    }
    report("Pobieram Auth Me 9.3.0 dla Fabric 26.2 z Modrinth…");
    let releases: V = serde_json::from_slice(
        &fetch(
            "https://api.modrinth.com/v2/project/yjgIrBjZ/version?loaders=%5B%22fabric%22%5D&game_versions=%5B%2226.2%22%5D",
            1 << 20,
        )?,
    )?;
    for r in arr(&releases) {
        if r["project_id"] != "yjgIrBjZ"
            || s(&r["version_number"]).trim_start_matches('v') != "9.3.0+26.2"
            || r["version_type"] != "release"
            || !arr(&r["loaders"]).contains(&json!("fabric"))
            || !arr(&r["game_versions"]).contains(&json!("26.2"))
        {
            continue;
        }
        for f in arr(&r["files"]) {
            let size = f["size"].as_u64().unwrap_or(0);
            let url = s(&f["url"]);
            if f["primary"] != true || !s(&f["filename"]).ends_with(".jar")
                || !url.starts_with("https://cdn.modrinth.com/data/yjgIrBjZ/versions/")
                || !(1..=24 << 20).contains(&size)
            {
                continue;
            }
            let data = fetch(url, size)?;
            let hash = digest(&data, 128);
            ensure!(
                data.len() as u64 == size && f["hashes"] ["sha512"] == hash,
                "Nieprawidłowa suma kontrolna Auth Me. Spróbuj ponownie."
            );
            let dst = auth_path(dir);
            ensure!(! dir.join("mods").is_symlink(), "Sprawdź katalog modów.");
            fs::create_dir_all(dst.parent().unwrap())?;
            let mut tmp = tempfile::NamedTempFile::new_in(dir)?;
            tmp.write_all(&data)?;
            let m = mods::meta(tmp.path());
            ensure!(
                m["id"] == "authme" && m["version"] == "9.3.0+26.2",
                "Nieprawidłowy mod lub wersja Auth Me."
            );
            tmp.persist(&dst)?;
            write(&dst.with_extension("sha512"), hash)?;
            report("Sprawdzono Auth Me.");
            return Ok(());
        }
    }
    bail!("Brak Auth Me 9.3.0 dla Fabric 26.2 w Modrinth.")
}
