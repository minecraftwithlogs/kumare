use super::*;

fn needed(v:&str,id:&str)->Vec<&'static str>{
    let mut list=vec![];
    if matches!(id,"sodium"|"sodium-extra"|"cull-fewer-leaves"|"languagereload"|"debugify"|"modmenu"|"opsec"|"appleskin"|"entityculling") {list.push("fabric-api");}
    if matches!(id,"sodium-extra"|"cull-fewer-leaves"){list.push("sodium");}
    if matches!(id,"modmenu"|"appleskin"){list.push("cloth-config");}
    if id=="viafabric" && v=="1.21.11"{list.push("viaversion");}
    if id=="debugify" && PACKS[v]["yet_another_config_lib_v3"].is_object(){list.push("yet_another_config_lib_v3");}
    if id=="modmenu" && PACKS[v]["placeholder-api"].is_object(){list.push("placeholder-api");}
    list
}
pub fn catalog(v:&str)->Vec<V>{
    entries(&PACKS[v]).filter(|(id,_)|id.as_str()!="viaversion").map(|(id,spec)|json!({
        "id":id,"file":spec["file"],"deps":needed(v,id),"size":spec["size"],"source":if id=="opsec"{"GitHub"}else{"Modrinth"}
    })).collect()
}
pub fn install(dir:&Path,v:&str,id:&str)->Result<String>{
    ensure!(PACKS[v][id].is_object() && id!="viaversion","Brak zgodnej wersji tego moda.");
    let mut existing=HashMap::new();
    for f in fs::read_dir(dir)? {
        let path=f?.path();
        if path.is_symlink() || !path.is_file(){continue}
        let name=path.file_name().unwrap().to_string_lossy();
        if !(name.ends_with(".jar")||name.ends_with(".jar.disabled")){continue}
        let meta=mods::meta(&path);
        existing.insert(s(&meta["id"]).to_owned(),name.ends_with(".jar"));
    }
    ensure!(id!="viafabric" || existing.get("viafabricplus")!=Some(&true),"Wyłącz ViaFabricPlus.");
    let work=tempfile::tempdir_in(dir)?;
    let mut pending=Vec::new();
    for part in needed(v,id).into_iter().chain(std::iter::once(id)){
        if let Some(active)=existing.get(part){
            ensure!(*active,"Włącz {part} w zakładce Mody.");continue
        }
        let spec=&PACKS[v][part];
        let name=s(&spec["file"]);
        ensure!(spec.is_object() && !name.contains(['/', '\\']) && name.ends_with(".jar"),"Brak zależności {part}.");
        let dst=dir.join(name);
        ensure!(!dst.exists()&&!dst.is_symlink()&&!dst.with_extension("jar.disabled").exists(),"Konflikt pliku {name}.");
        let data=bundle::component(v,spec,dir)?;
        let tmp=work.path().join(name);
        write(&tmp,data)?;
        ensure!(mods::meta(&tmp)["id"]==part,"Nieprawidłowy identyfikator moda {part}.");
        pending.push((tmp,dst));
    }
    let mut done=Vec::new();
    for (tmp,dst) in pending {
        if let Err(e)=fs::hard_link(&tmp,&dst){
            for file in done {let _=fs::remove_file(file);}
            return Err(e.into())
        }
        done.push(dst);
    }
    Ok(format!("Zainstalowano {id} · {v}"))
}
pub fn search(key:&str,provider:&str,q:&str)->Result<V>{
    let v=key.split_once(':').context(UNKNOWN)?.1;
    let loader=if releases::loader(key)=="forge"{"forge"}else{"fabric"};
    ensure!(q.len()<=200,"Skróć zapytanie.");
    let query=encode(q.trim());
    let mut hits=vec![];
    if provider=="modrinth" {
        let facets=encode(&json!([["project_type:mod"],[format!("versions:{v}")],[format!("categories:{loader}")]]).to_string());
        let url=format!("https://api.modrinth.com/v2/search?limit=30&query={query}&facets={facets}");
        let data:V=serde_json::from_slice(&fetch(&url,2<<20)?)?;
        for m in arr(&data["hits"]){
            let id=s(&m["project_id"]);
            if id.is_empty() || !id.bytes().all(|b|b.is_ascii_alphanumeric()){continue}
            let logo=s(&m["icon_url"]);
            let icon=if logo.starts_with("https://cdn.modrinth.com/") && logo.len()<1024 {logo}else{""};
            hits.push(json!({"icon":icon,"name":m["title"],"about":m["description"],"url":format!("https://modrinth.com/mod/{id}"),"id":id}));
        }
    }
    Ok(json!({"storeResults":hits,"provider":provider,"game":key}))
}
fn release(provider:&str,id:&str,v:&str,loader:&str,metadata:&V)->Result<(String,String,String,u64)>{
    if provider=="modrinth" {
        for version in arr(metadata){
            if version["project_id"]!=id || version["version_type"]!="release"
                || !arr(&version["game_versions"]).contains(&json!(v))
                || !arr(&version["loaders"]).contains(&json!(loader)) {continue}
            for f in arr(&version["files"]){
                let url=s(&f["url"]);
                if f["primary"]==true && url.starts_with(&format!("https://cdn.modrinth.com/data/{id}/versions/")) && s(&f["filename"]).ends_with(".jar") {
                    return Ok((url.into(),s(&f["filename"]).into(),s(&f["hashes"]["sha512"]).into(),f["size"].as_u64().unwrap_or(0)))
                }
            }
        }
    }
    bail!("Brak zgodnego wydania do pobrania. Otwórz stronę projektu.")
}
fn metadata(id:&str,v:&str,loader:&str)->Result<V>{
    ensure!((1..=32).contains(&id.len()) && id.bytes().all(|b|b.is_ascii_alphanumeric()),UNKNOWN);
    let path=format!("https://api.modrinth.com/v2/project/{id}/version?loaders=%5B%22{loader}%22%5D&game_versions=%5B%22{v}%22%5D");
    Ok(serde_json::from_slice(&fetch(&path,4<<20)?)?)
}
fn matching(data:&V,id:&str,v:&str,loader:&str,chosen:&str)->V{
    V::Array(arr(data).iter().filter(|m|{
        let key=s(&m["id"]);
        !key.is_empty() && (chosen.is_empty() || chosen==key)
            && release("modrinth",id,v,loader,&json!([m])).is_ok()
    }).cloned().collect())
}
pub fn versions(key:&str,id:&str)->Result<V>{
    let v=key.split_once(':').context(UNKNOWN)?.1;
    let loader=if releases::loader(key)=="forge"{"forge"}else{"fabric"};
    let data=matching(&metadata(id,v,loader)?,id,v,loader,"");
    let rows:Vec<_>=arr(&data).iter().map(|m|json!({"id":m["id"],"name":m["version_number"],"date":s(&m["date_published"]).get(..10).unwrap_or("")})).collect();
    Ok(json!({"storeVersions":rows,"game":key,"project":id}))
}
pub fn download(dir:&Path,v:&str,kind:&str,provider:&str,id:&str,chosen:&str)->Result<String>{
    ensure!(provider=="modrinth" && !chosen.is_empty(),UNKNOWN);
    let loader=if kind=="forge"{"forge"}else{"fabric"};
    let meta=matching(&metadata(id,v,loader)?,id,v,loader,chosen);
    let (url,name,hash,size)=release(provider,id,v,loader,&meta)?;
    ensure!((1..=128<<20).contains(&size) && hash.len()==128
        && name.len()<220 && !name.starts_with('.') && name.ends_with(".jar")
        && !name.contains(['/', '\\', ':']) && !name.chars().any(char::is_control),"Niepoprawne metadane pliku.");
    report(format!("Pobieram {name}…"));
    let bytes=fetch(&url,size)?;
    ensure!(bytes.len() as u64==size && digest(&bytes,hash.len())==hash,"Niepoprawna suma kontrolna moda.");
    let work=tempfile::tempdir_in(dir)?;
    let tmp=work.path().join(name);
    write(&tmp,bytes)?;
    if kind!="forge"{
        let meta=mods::meta(&tmp);
        if entries(&meta["depends"]).any(|(k,_)|k.starts_with("fabric-")) {
            ensure!(mods::list(dir,true,kind)?.iter().any(|m|m["id"]=="fabric-api" && m["enabled"]==true),"Najpierw zainstaluj Fabric API z Featured.");
        }
    }
    mods::add(dir,v,&json!(uri(&tmp)),kind)
}

#[test]
fn only_matching_releases(){
    let data=json!([{"id":"V1","project_id":"Abc","version_type":"release","game_versions":["26.2"],"loaders":["fabric"],"files":[{"primary":true,"filename":"ok.jar","url":"https://cdn.modrinth.com/data/Abc/versions/v/ok.jar","size":12}]}]);
    assert_eq!(matching(&data,"Abc","26.2","fabric","V1"),data);
    assert_eq!(matching(&data,"Abc","26.2","fabric","V2"),json!([]));
    assert_eq!(matching(&data,"Abc","26.3","fabric","V1"),json!([]));
    assert!(release("modrinth","Abc","26.3","fabric",&data).is_err());
    assert!(release("modrinth","Abc","26.2","forge",&data).is_err());
}
