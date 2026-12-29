// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
use super::*;
use std::sync::LazyLock;
pub static PACKS: LazyLock<V> = LazyLock::new(|| {
    serde_json::from_str(include_str!("../kumare.json")).unwrap()
});
pub static FABRIC: LazyLock<V> = LazyLock::new(|| {
    serde_json::from_str(include_str!("../fabric.json")).unwrap()
});
pub fn root() -> PathBuf {
    PathBuf::from(env::var_os("LOCALAPPDATA").expect("LOCALAPPDATA")).join("Kumare")
}
pub fn state() -> PathBuf { root().join("state") }
pub fn instance(key: &str) -> Result<PathBuf> {
    ensure!(valid(key), "Nieobsługiwany profil.");
    let dir = root()
        .join("instances")
        .join(key.trim_start_matches("native:").replace(':', "-"));
    ensure!(! dir.is_symlink(), "Sprawdź katalog profilu.");
    fs::create_dir_all(&dir)?;
    Ok(dir)
}
pub fn lock(path: &Path, wait: bool) -> Result<File> { platform::lock(path, wait) }
pub fn locked(dir: &Path) -> Result<File> {
    lock(&dir.join(".kumare.lock"), false)
}
pub fn write(path: &Path, data: impl AsRef<[u8]>) -> Result<()> {
    let dir = path.parent().unwrap();
    fs::create_dir_all(dir)?;
    let mut f = tempfile::NamedTempFile::new_in(dir)?;
    f.write_all(data.as_ref())?;
    f.persist(path)?;
    Ok(())
}
pub fn random() -> Result<String> {
    let mut bytes = [0u8; 16];
    getrandom::fill(&mut bytes).map_err(|_| anyhow::anyhow!("Brak generatora systemowego."))?;
    Ok(bytes.iter().map(|b| format!("{b:02x}")).collect())
}
pub fn encode(s: &str) -> String {
    s.bytes()
        .map(|b| {
            if b.is_ascii_alphanumeric() || b"-._~".contains(&b) {
                (b as char).to_string()
            } else {
                format!("%{b:02X}")
            }
        })
        .collect()
}
pub fn uri(p: &Path) -> String {
    let path = p.to_string_lossy().replace('\\', "/");
    format!("file:///{}", encode(&path).replace("%2F","/").replacen("%3A",":",1))
}
pub fn read_json(p: &Path) -> Result<V> {
    Ok(serde_json::from_slice(&fs::read(p)?)?)
}
pub fn s(v: &V) -> &str {
    v.as_str().unwrap_or("")
}
pub fn arr(v: &V) -> &[V] {
    v.as_array().map(Vec::as_slice).unwrap_or_default()
}
pub fn entries(v: &V) -> impl Iterator<Item = (&String, &V)> {
    v.as_object().into_iter().flatten()
}
pub fn emit(v: V) {
    println!("{v}");
    let _ = std::io::stdout().flush();
}
pub fn report(t: impl AsRef<str>) {
    emit(json!({ "progress" : t.as_ref() }))
}
pub fn curl(limit: u64, seconds: u32) -> Command {
    let system = PathBuf::from(env::var_os("SystemRoot").unwrap_or_else(|| "C:/Windows".into()));
    let mut c = Command::new(system.join("System32/curl.exe"));
    platform::hide(&mut c);
    c.args([
            "-q",
            "--silent",
            "--globoff",
            "--proto",
            "=https",
            "--max-filesize",
            &limit.to_string(),
            "--max-time",
            &seconds.to_string(),
            "-A",
            "kumare/3.0",
        ])
        .stdin(Stdio::null());
    c
}
pub fn fetch(url: &str, max: u64) -> Result<Vec<u8>> {
    let host = url
        .strip_prefix("https://")
        .and_then(|u| u.split('/').next())
        .unwrap_or("");
    ensure!(
        matches!(host, "piston-meta.mojang.com" | "piston-data.mojang.com" |
        "libraries.minecraft.net" | "resources.download.minecraft.net" |
        "maven.fabricmc.net" | "maven.minecraftforge.net" | "cdn.modrinth.com" | "api.modrinth.com" | "github.com" |
        "release-assets.githubusercontent.com" | "objects.githubusercontent.com"),
        "Nierozpoznany serwer plików gry."
    );
    let mut c = curl(
        max,
        if host.ends_with("github.com") || host.ends_with("githubusercontent.com") {
            12
        } else {
            30
        },
    );
    let out = c.args(["-f", "-w", "%{http_code}", url]).output()?;
    ensure!(
        out.status.success() && out.stdout.len() >= 3,
        "Nie udało się pobrać pliku. Sprawdź połączenie."
    );
    let mut data = out.stdout;
    let status = data.split_off(data.len() - 3);
    if host == "github.com" && status == b"302" {
        let r = curl(max, 12)
            .args(["-o", "NUL", "-w", "%{redirect_url}", url])
            .output()?;
        let target = std::str::from_utf8(&r.stdout)?;
        ensure!(
            target.starts_with("https://release-assets.githubusercontent.com/") || target
            .starts_with("https://objects.githubusercontent.com/"),
            "Nieprawidłowy adres OpSec."
        );
        return fetch(target, max);
    }
    ensure!(
        status == b"200" && data.len() as u64 <= max,
        "Nieprawidłowa odpowiedź serwera."
    );
    Ok(data)
}
