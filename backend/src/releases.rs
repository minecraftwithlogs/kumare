// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
// Release metadata pinned from Mojang's version_manifest_v2.json.
// (Java major version, manifest SHA-1, options.txt data version)
pub fn metadata(v: &str) -> Option<(u32, &'static str, &'static str)> {
    Some(match v {
        "26.4" => (25, "939140a66838424aa7b3e2e2457bdfba2577f29c", "5136"),
        "26.3" => (25, "8a56e718e635b6285e362744be29149f3402cc6c", "5023"),
        "26.2" => (25, "fee09fdb5a5345b3299abdf8c3bf3510ecbb145a", "4903"),
        "26.1.2" => (25, "b3013c0ca7ee49df3f76426290d178dab9bfd01e", "4790"),
        "26.1.1" => (25, "05196c486796d6c7a7723330b5016529e71e5d0b", "4788"),
        "26.1" => (25, "4607379d733dc2fdf463c113091332f5549dde54", "4786"),
        "1.21.11" => (21, "4d5135cf09ae5cffc9af649d7a5ab24934ebca7b", "4671"),
        "1.21.10" => (21, "880d8898ca486746e727c46b49f596efe63eb62f", "4556"),
        "1.21.9" => (21, "e69b4a13479b9b0bb2710357bca3904d2a0453b4", "4554"),
        "1.21.8" => (21, "80d62686a577c7f19fe0dc2abce2cbcea524d774", "4440"),
        "1.21.7" => (21, "aa544a8f7520fc3b613a39500d5480dfa8518121", "4438"),
        "1.21.6" => (21, "78654646b16b16b56442330be734f9e9b513e584", "4435"),
        "1.21.5" => (21, "cbed808d267492ef7afb8a2576640c9f4ea317db", "4325"),
        "1.21.4" => (21, "a564ad80fc1a102f6a85be5e02489b972abc51f7", "4189"),
        "1.21.3" => (21, "2f218380f28c57d2461009fad1ec2c69c8c50786", "4082"),
        "1.21.2" => (21, "2ab5cd1c5d0fea567c46b75a08a3ea09c526d756", "4080"),
        "1.21.1" => (21, "467f556e32880aa59b8eb2d209e83d96202cf94a", "3955"),
        _ => return None,
    })
}

pub fn bundled(v: &str) -> bool {
    matches!(v, "1.21.9" | "1.21.10" | "1.21.11" | "26.1" | "26.1.1" | "26.1.2" | "26.2" | "26.3")
}

// Installer versions and checksums from files.minecraftforge.net.
pub fn forge(v: &str) -> Option<(&'static str, &'static str)> {
    Some(match v {
        "1.21.1" => ("52.1.22", "7747e17b19d2ec3524b5c47c10ba3e8703377773"),
        "1.21.10" => ("60.1.18", "95051482e9e500fc28a20a22c302e569b44d9d82"),
        "1.21.11" => ("61.2.6", "fb64edda26b4bb58b6d2aac5c874c23f78db17e3"),
        "1.21.3" => ("53.1.16", "85c7016e39cb2d5149f8fc1600c149caf7abb047"),
        "1.21.4" => ("54.1.22", "c445499201106cd56123029315a8e53228ea677b"),
        "1.21.5" => ("55.1.18", "f96f6aac412bb752de40ffeb7289e346c9ef8cd7"),
        "1.21.6" => ("56.0.9", "85c544e401730e643ec96585fcf012422e90dd62"),
        "1.21.7" => ("57.0.3", "ee3f98d48df31ca7462bdbc6d09bc1d23273a45a"),
        "1.21.8" => ("58.1.26", "0b6c40f8a434391511df081bdc9def4451223a83"),
        "1.21.9" => ("59.0.5", "fb3387dce1ef5a71d99fd46653388fc068c46388"),
        "26.1" => ("62.0.9", "c056b14c0f11226a0b6a03ed5e27452310353404"),
        "26.1.1" => ("63.0.2", "e62ae992c27bb98989fbabc70eb627b840bcd168"),
        "26.1.2" => ("64.1.8", "22f324eda3c0252fc322ec1c04ee152a6705ccbe"),
        "26.2" => ("65.1.10", "c2cc966ee031a135d66815a6dbcd57ac1620fcdf"),
        "26.3" => ("66.1.13", "c388121002abbcef5603ff505f298af04082e484"),
        "26.4" => ("67.0.8", "a294978a627da62d5bc939ec24c8943c71003ca2"),
        _ => return None,
    })
}

// Older profile keys keep their original loader. New profiles encode it
// in the directory key, so two loaders never share mods or worlds.
pub fn loader(key: &str) -> &'static str {
    let (kind, v) = key.split_once(':').unwrap_or_default();
    if kind.starts_with("kumare_forge_") { "forge" }
    else if kind.starts_with("kumare_fabric_") { "fabric" }
    else if kind.starts_with("kumare_vanilla_") || kind=="native" { "vanilla" }
    else if kind.starts_with("kumare_bundle_") || (kind.starts_with("kumare") && bundled(v)) { "kumare" }
    else if kind.starts_with("kumare") { "vanilla" }
    else { "legacy" }
}
