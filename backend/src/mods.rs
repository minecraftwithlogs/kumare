use super::*;
fn core(name: &str) -> bool {
    name == "geni-launcher.jar"
        || entries(&PACKS).any(|(_, p)| p["fabric-api"]["file"] == name)
}
fn files(dir: &Path) -> Result<Vec<PathBuf>> {
    let mut paths = Vec::new();
    for item in fs::read_dir(dir)? {
        let item = item?;
        let n = item.file_name();
        let n = n.to_string_lossy();
        if !n.starts_with('.') && (n.ends_with(".jar") || n.ends_with(".jar.disabled"))
            && item.file_type()?.is_file()
        {
            paths.push(item.path())
        }
    }
    paths.sort_by_cached_key(|p| p.to_string_lossy().to_lowercase());
    Ok(paths)
}
fn parse(j: &Jar) -> Option<V> {
    let data = j.get("fabric.mod.json", 131072)?;
    serde_json::from_slice(&data)
        .ok()
        .or_else(|| {
            let mut buf = Vec::new();
            let mut quoted = false;
            let mut escape = false;
            for b in data {
                if quoted && b < 32 {
                    buf.extend_from_slice(format!("\\u{b:04x}").as_bytes())
                } else {
                    buf.push(b)
                }
                if b == b'"' && !escape {
                    quoted = !quoted;
                }
                escape = b == b'\\' && !escape;
            }
            serde_json::from_slice(&buf).ok()
        })
}
pub fn meta(p: &Path) -> V {
    let data = Jar::open(p).and_then(|j| parse(&j)).unwrap_or_default();
    let id = s(&data["id"]);
    if (2..=64).contains(&id.len()) && id.as_bytes()[0].is_ascii_lowercase()
        && id
            .bytes()
            .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || b"_-".contains(&c))
    {
        data
    } else {
        V::Null
    }
}
pub fn has(dir: &Path, ids: &[&str]) -> Result<bool> {
    Ok(files(dir)?.iter().any(|p| ids.contains(&s(&meta(p)["id"]))))
}
pub fn list(dir: &Path, managed: bool) -> Result<Vec<V>> {
    let mut result = vec![];
    for p in files(dir)? {
        let file = p.file_name().unwrap().to_string_lossy();
        let enabled = file.ends_with(".jar");
        if !managed && !enabled {
            continue;
        }
        let mut item = json!(
            { "file" : file, "name" : p.file_stem().unwrap().to_string_lossy(), "version"
            : "" }
        );
        if managed {
            item["enabled"] = json!(enabled);
            item["locked"] = json!(core(& file));
        }
        if let Some(j) = Jar::open(&p) {
            if let Some(m) = parse(&j) {
                let mut name = s(&m["name"]);
                if name.is_empty() {
                    name = s(&m["id"]);
                }
                for (k, x, n) in [
                    ("name", name.trim(), 120),
                    ("version", s(&m["version"]), 80),
                    ("description", s(&m["description"]).trim(), 360),
                ] {
                    if !x.is_empty() {
                        item[k] = json!(x.chars().take(n).collect::< String > ());
                    }
                }
                let icon = &m["icon"];
                let path = icon
                    .as_str()
                    .or_else(|| {
                        ["64", "128", "32", "256"].iter().find_map(|k| icon[*k].as_str())
                    })
                    .unwrap_or("");
                if path.to_lowercase().ends_with(".png") {
                    if let Some(data) = j.get(path, 49152).and_then(|b| png(&b)) {
                        item["icon"] = json!(data);
                    }
                }
            }
        }
        result.push(item)
    }
    result.sort_by_cached_key(|i| s(&i["name"]).to_lowercase());
    Ok(result)
}
fn accepts(rule: &V, version: &str) -> bool {
    if rule.is_array() {
        return arr(rule).iter().any(|r| accepts(r, version));
    }
    fn numbers(v: &str) -> Option<Vec<u64>> {
        v.split('.').map(|x| x.parse().ok()).collect()
    }
    let actual = numbers(version).unwrap();
    s(rule)
        .split_whitespace()
        .all(|part| {
            let op = [">=", "<=", ">", "<", "=", "~"]
                .into_iter()
                .find(|x| part.starts_with(x))
                .unwrap_or("");
            let n = &part[op.len()..];
            let wild = n.strip_suffix(".x").or_else(|| n.strip_suffix(".*"));
            let Some(want) = numbers(wild.unwrap_or(n)) else { return true };
            let a = if wild.is_some() {
                &actual[..actual.len().min(want.len())]
            } else {
                &actual[..]
            };
            let w = &want[..];
            match op {
                ">" => a > w,
                "<" => a < w,
                ">=" => a >= w,
                "<=" => a <= w,
                "~" => actual >= want && actual.starts_with(&w[..w.len().min(2)]),
                _ => a == w,
            }
        })
}
fn active(dir: &Path) -> Result<V> {
    let mut all = json!({});
    for path in files(dir)? {
        if path.extension().is_some_and(|x| x == "jar") {
            let m = meta(&path);
            if !m.is_null() {
                let id = s(&m["id"]).to_owned();
                all[id] = m;
            }
        }
    }
    Ok(all)
}
const BAD: &str = "Wybierz kliencki mod Fabric z plikiem fabric.mod.json.";
fn check(v: &str, m: &V, all: &V) -> Result<()> {
    ensure!(! m.is_null() && m["environment"] != "server", BAD);
    let deps = &m["depends"];
    ensure!(
        m.get("depends").is_none() || deps.is_object(),
        "Niepoprawny opis zależności moda."
    );
    for (k, title, ver, prefix) in [
        ("fabricloader", "Fabric Loader", "0.20.1", "Ten"),
        ("minecraft", "Minecraft", v, "Wybrany"),
    ] {
        let r = &deps[k];
        ensure!(
            accepts(r, ver), "Mod wymaga {title} {}. {prefix} profil ma wersję {ver}.",
            r.as_str().map(str::to_owned).unwrap_or_else(|| r.to_string())
        )
    }
    let id = s(&m["id"]);
    if all["cloth-config"].is_null() {
        ensure!(
            id != "appleskin" || all["modmenu"].is_null(),
            "Włącz Cloth Config przed AppleSkin."
        );
        ensure!(
            id != "modmenu" || all["appleskin"].is_null(),
            "Włącz Cloth Config przed Mod Menu."
        )
    }
    for (other, data) in entries(all) {
        if other != id {
            for (a, b) in [(m, other.as_str()), (data, id)] {
                ensure!(
                    a["breaks"].is_null() || a["breaks"].is_object(),
                    "Niepoprawny opis zależności moda."
                );
                ensure!(a["breaks"] [b] != "*", "Konflikt modów {id} i {other}.")
            }
        }
    }
    let missing = entries(deps)
        .map(|(k, _)| k.as_str())
        .filter(|k| {
            all[*k].is_null()
                && !matches!(* k, "minecraft" | "java" | "fabricloader" | "fabric")
                && !k.starts_with("fabric-")
        })
        .collect::<Vec<_>>();
    ensure!(
        missing.is_empty() ||! arr(& m["jars"]).is_empty(),
        "Najpierw dodaj wymagane mody • {}", missing.join(", ").chars().take(170)
        .collect::< String > ()
    );
    Ok(())
}
pub fn toggle(dir: &Path, v: &str, name: &str) -> Result<String> {
    let bare = name.strip_suffix(".disabled").unwrap_or(name);
    ensure!(
        bare.ends_with(".jar") &&! name.contains(['/', '\\', ':']) &&! name.starts_with('.') &&!
        core(bare), "Tego pliku nie można przełączyć."
    );
    let path = dir.join(name);
    let enable = bare != name;
    ensure!(
        path.is_file() &&! path.is_symlink(), "Nie znaleziono moda. Odśwież listę."
    );
    let dst = if enable { dir.join(bare) } else { dir.join(format!("{name}.disabled")) };
    ensure!(! dst.exists() &&! dst.is_symlink(), "W folderze są dwie kopie moda.");
    let m = meta(&path);
    let id = s(&m["id"]);
    if enable {
        let all = active(dir)?;
        ensure!(all[id].is_null(), "Mod {id} jest już aktywny w tym profilu.");
        check(v, &m, &all)?
    } else if !id.is_empty() {
        ensure!(
            id != "cloth-config" ||! ["modmenu", "appleskin"].iter().all(| k | dir
            .join(s(& PACKS[v] [* k] ["file"])).is_file()),
            "Najpierw wyłącz AppleSkin lub Mod Menu."
        );
        for other in files(dir)? {
            if other != path && other.extension().unwrap() == "jar"
                && meta(&other)["depends"].get(id).is_some()
            {
                bail!(
                    "Najpierw wyłącz {}.", other.file_name().unwrap().to_string_lossy()
                )
            }
        }
    }
    fs::rename(path, dst)?;
    Ok(if enable { "Włączono mod." } else { "Wyłączono mod." }.into())
}
const LOCAL: &str = "Wybierz lokalny plik JAR do 256 MB.";
fn local(uri: &str) -> Result<PathBuf> {
    let x = uri.strip_prefix("file://").context(LOCAL)?;
    let x = x
        .strip_prefix("localhost/")
        .map(|a| format!("/{a}"))
        .unwrap_or_else(|| x.to_string());
    let mut bytes = x.bytes();
    let mut out = vec![];
    while let Some(b) = bytes.next() {
        if b == b'%' {
            let mut num = 0;
            for _ in 0..2 {
                num = num * 16
                    + (bytes.next().context(LOCAL)? as char)
                        .to_digit(16)
                        .context(LOCAL)?;
            }
            out.push(num as u8)
        } else {
            out.push(b)
        }
    }
    let decoded = String::from_utf8(out).context(LOCAL)?;
    let raw = decoded.strip_prefix('/').context(LOCAL)?;
    let b = raw.as_bytes();
    ensure!(b.len() > 3 && b[0].is_ascii_alphabetic() && &b[1..3] == b":/" && !raw[2..].contains(':'), LOCAL);
    let p = PathBuf::from(raw);
    ensure!(
        p.is_absolute() && p.extension().is_some_and(| e | e.eq_ignore_ascii_case("jar"))
        &&! p.file_name().unwrap().as_encoded_bytes().starts_with(b".") &&! p
        .is_symlink() && p.is_file() && p.metadata() ?.len() <= 256 << 20, LOCAL
    );
    Ok(p)
}
pub fn add(dir: &Path, v: &str, uris: &V) -> Result<String> {
    let uris = if uris.is_string() { std::slice::from_ref(uris) } else { arr(uris) };
    ensure!(! uris.is_empty(), LOCAL);
    let mut all = active(dir)?;
    let work = tempfile::tempdir_in(dir)?;
    let mut pending = vec![];
    for u in uris {
        let src = local(s(u))?;
        let name = format!("{}.jar", src.file_stem().unwrap().to_string_lossy());
        ensure!(
            ! core(& name) &&! entries(& PACKS[v]).any(| (_, m) | m["file"] == name),
            "Ten plik należy do paczki kumare."
        );
        let dst = dir.join(&name);
        let temp = work.path().join(&name);
        ensure!(
            ! dst.exists() &&! dst.with_extension("jar.disabled").exists() &&! temp
            .exists(), "Plik już istnieje w profilu."
        );
        let mut input = File::options()
            .read(true)
            .open(src)?
            .take((256 << 20) + 1);
        ensure!(
            std::io::copy(& mut input,& mut File::create_new(& temp) ?) ?<= 256 << 20,
            LOCAL
        );
        let data = meta(&temp);
        ensure!(! data.is_null(), BAD);
        let id = s(&data["id"]).to_string();
        ensure!(all[& id].is_null(), "Mod {id} jest już aktywny w tym profilu.");
        all[&id] = data;
        pending.push((temp, dst, id));
    }
    for (_, _, id) in &pending {
        check(v, &all[id], &all)?
    }
    for (i, (tmp, dst, _)) in pending.iter().enumerate() {
        if let Err(err) = fs::hard_link(tmp, dst) {
            for (a, b, _) in &pending[..i] {
                if platform::same_file(a,b) { let _ = fs::remove_file(b); }
            }
            return Err(err.into());
        }
    }
    Ok(
        format!(
            "Dodano {} • zmiana przy następnym starcie.", if pending.len() == 1 {
            pending[0].2.clone() } else { format!("mody ({})", pending.len()) }
        ),
    )
}
#[test]
fn ranges() {
    assert!(accepts(& json!([">=26.1 <26.3", "1.21.x"]), "26.2"));
    assert!(! accepts(& json!("~1.21.1"), "1.22.1"))
}

#[cfg(windows)]
#[test]
fn windows_drop_uri() -> Result<()> {
    let tmp = tempfile::tempdir()?;
    let p = tmp.path().join("Test żółw #1.jar");
    File::create(&p)?;
    assert_eq!(local(&uri(&p))?.canonicalize()?, p.canonicalize()?);
    assert!(local("file://remote/share/file.jar").is_err());
    Ok(())
}
