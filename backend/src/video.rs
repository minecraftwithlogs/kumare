// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
use super::*;
pub fn options(dir: &Path, v: &str, preset: &str, change: &[V]) -> Result<V> {
    let path = dir.join("options.txt");
    ensure!(
        ! path.is_symlink() && (! path.exists() || path.is_file()),
        "Sprawdź plik options.txt."
    );
    let original = if path.exists() { Some(fs::read_to_string(&path)?) } else { None };
    let mut opts = json!(
        { "version" : releases::metadata(v).context(UNKNOWN)?.2,
        "lang" : "pl_pl" }
    );
    for line in original.as_deref().unwrap_or("").lines() {
        if let Some((k, x)) = line.split_once(':') {
            opts[k] = json!(x);
        }
    }
    if !preset.is_empty() || original.is_none() {
        let fast = preset != "balanced";
        for (k, a, b) in [
            ("graphicsPreset", "\"custom\"", "\"custom\""),
            ("enableVsync", "false", "false"),
            ("maxFps", "260", "260"),
            ("renderDistance", "8", "12"),
            ("simulationDistance", "5", "8"),
            ("particles", "2", "1"),
            ("entityShadows", "false", "false"),
            ("renderClouds", "\"false\"", "\"false\""),
            ("biomeBlendRadius", "0", "2"),
            ("entityDistanceScaling", "0.75", "1.0"),
            ("ao", "false", "true"),
            ("mipmapLevels", "2", "4"),
            ("chunkSectionFadeInTime", "0.0", "0.5"),
            ("improvedTransparency", "false", "false"),
            ("weatherRadius", "3", "8"),
            ("cutoutLeaves", "false", "true"),
            ("prioritizeChunkUpdates", "0", "1"),
            ("inactivityFpsLimit", "\"afk\"", "\"afk\""),
            ("menuBackgroundBlurriness", "0", "3"),
        ] {
            opts[k] = json!(if fast { a } else { b });
        }
    }
    if preset.is_empty() && opts["guiScale"].is_null() {
        opts["guiScale"] = json!("0");
    }
    let mut choices = json!({});
    for (key, min, max, step) in [
        ("guiScale", 0, 12, 1),
        ("renderDistance", 2, 32, 1),
        ("simulationDistance", 5, 32, 1),
        ("maxFps", 10, 260, 10),
        ("particles", 0, 2, 1),
        ("mipmapLevels", 0, 4, 1),
        ("biomeBlendRadius", 0, 7, 1),
    ] {
        choices[key] = json!(
            (min..= max).step_by(step).map(| i | i.to_string()).collect::< Vec < _ >> ()
        );
    }
    choices["entityDistanceScaling"] = json!(
        (2..= 20).map(| i | format!("{:?}", i as f64 / 4.)).collect::< Vec < _ >> ()
    );
    for k in ["enableVsync", "entityShadows", "ao"] {
        choices[k] = json!(["false", "true"]);
    }
    if !change.is_empty() {
        let k = s(&change[0]);
        ensure!(
            change.len() == 2 && arr(& choices[k]).contains(& change[1]),
            "Nieprawidłowa opcja grafiki."
        );
        if k != "guiScale" {
            opts["graphicsPreset"] = json!("\"custom\"");
        }
        opts[k] = change[1].clone();
    }
    if !change.is_empty() || !preset.is_empty() {
        let backup = dir.join("options.before-kumare.txt");
        if let Some(old) = original {
            if !backup.exists() {
                write(&backup, old)?
            }
        }
        write(
            &path,
            entries(&opts).map(|(k, x)| format!("{k}:{}\n", s(x))).collect::<String>(),
        )?
    }
    let mut video = json!({});
    for (k, _) in entries(&choices) {
        video[k] = json!(s(& opts[k]));
    }
    Ok(json!({ "video" : video, "choices" : choices }))
}
