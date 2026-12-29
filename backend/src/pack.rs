// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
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
pub fn via(spec: &V) -> Result<String> {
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
