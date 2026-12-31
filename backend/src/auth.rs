// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
use super::*;
const OAUTH: &str = "https://login.microsoftonline.com/consumers/oauth2/v2.0/";
const MC: &str = "https://api.minecraftservices.com/";
const PUBLIC: &str = "4a07b708-b86d-4365-a55f-f4f23ecb85ab";
const AGAIN: &str = "Microsoft wymaga ponownego logowania. Pobierz nowy kod.";
pub const EXPIRED: &str = "Sesja wygasła. Zaloguj się ponownie kodem Microsoft.";
use crate::platform::{now,secret};
pub fn reference() -> String {
    let x = fs::read_to_string(state().join("account.ref")).unwrap_or_default();
    let r = x.trim();
    if r.len() == 32
        && r.bytes().all(|b| b.is_ascii_hexdigit() && !b.is_ascii_uppercase())
    {
        r.into()
    } else {
        String::new()
    }
}
fn vault() -> Result<File> {
    fs::create_dir_all(state())?;
    lock(&state().join("account.lock"), true)
}
fn put(r: &str, client: &str, token: &str) -> Result<()> {
    secret("store", r, json!({ "client" : client, "refresh" : token }))?;
    Ok(())
}
fn remember(client:&str,token:&str,id:&V)->Result<String>{
    let _guard=vault()?;
    let list=roster();
    let same=entries(&list).find(|(_,a)|a["uuid"]==id["auth_uuid"]).map(|(r,_)|r.clone());
    let r=same.clone().unwrap_or(random()?);
    put(&r,client,token)?;
    if let Err(e)=register(&r,id).and_then(|_|write(&state().join("account.ref"),&r)){
        if same.is_none(){let _=secret("clear",&r,V::Null);}
        return Err(e);
    }
    Ok(r)
}
fn delete(r: &str) -> Result<()> {
    if secret("lookup", r, V::Null)?.is_some() {
        secret("clear", r, V::Null)?;
        ensure!(
            secret("lookup", r, V::Null) ?.is_none(),
            "Nie udało się usunąć zapisanego konta."
        )
    }
    if reference()==r {fs::remove_file(state().join("account.ref"))?;}
    let mut list=roster();
    list.as_object_mut().unwrap().remove(r);
    write(&state().join("premium.json"),list.to_string())
}
fn uuid(x: &str) -> Result<String> {
    let x = x
        .trim()
        .trim_start_matches("urn:uuid:")
        .trim_matches(['{', '}'])
        .replace('-', "")
        .to_lowercase();
    ensure!(
        x.len() == 32 && x.bytes().all(| b | b.is_ascii_hexdigit()),
        "Nieprawidłowy identyfikator aplikacji. Wybierz mcauth3 lub podaj własny UUID."
    );
    Ok(format!("{}-{}-{}-{}-{}",& x[..8],& x[8..12],& x[12..16],& x[16..20],& x[20..]))
}
fn request(url: &str, data: V, bearer: &str) -> Result<V> {
    let host = url.split('/').nth(2).unwrap_or("");
    let mut cfg = String::new();
    if !bearer.is_empty() {
        ensure!(! bearer.contains(['\r','\n','"','\\']), "Nieprawidłowy token.");
        cfg.push_str(&format!("header = \"Authorization: Bearer {bearer}\"\n"))
    }
    if !data.is_null() {
        let body = if url.starts_with(OAUTH) {
            entries(&data)
                .map(|(k, x)| format!("{k}={}", encode(s(x))))
                .collect::<Vec<_>>()
                .join("&")
        } else {
            cfg.push_str("header = \"Content-Type: application/json\"\n");
            data.to_string()
        };
        cfg.push_str(&format!("data-raw = {}\n", json!(body)))
    }
    let mut p = curl(4 << 20, 20)
        .args([
            "-H",
            "Accept: application/json",
            "-w",
            "%{http_code}",
            url,
            "--config",
            "-",
        ])
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::null())
        .spawn()?;
    p.stdin.take().unwrap().write_all(cfg.as_bytes())?;
    let out = p.wait_with_output()?;
    ensure!(
        out.status.success() && out.stdout.len() >= 3,
        "Brak połączenia z {host}. Sprawdź internet i spróbuj ponownie."
    );
    let (body, code) = out.stdout.split_at(out.stdout.len() - 3);
    let status = std::str::from_utf8(code)?;
    let reply: V = serde_json::from_slice(body).unwrap_or_default();
    if status == "200" && reply.is_object() {
        return Ok(reply);
    }
    if status == "400" && url.ends_with("/token") {
        let e = s(&reply["error"]);
        if data["grant_type"] == "refresh_token" {
            if matches!(
                e, "invalid_grant" | "interaction_required" | "consent_required" |
                "login_required"
            ) {
                bail!(AGAIN)
            }
            bail!("Microsoft nie odnowił sesji. Spróbuj ponownie później.")
        }
        if matches!(e, "authorization_pending" | "slow_down") {
            return Ok(reply);
        }
        bail!("Kod wygasł lub logowanie zostało odrzucone. Pobierz nowy kod.")
    }
    if status == "404" && url.ends_with("/profile") {
        bail!("Na tym koncie nie znaleziono profilu Minecraft Java.")
    }
    if status == "403" && url.ends_with("login_with_xbox") {
        bail!(
            "Minecraft odrzucił aplikację (403). Sprawdź dostęp do Java Edition lub użyj własnego zatwierdzonego ID."
        )
    }
    if matches!(status, "400" | "401" | "403") && url.ends_with("devicecode") {
        bail!(
            "Microsoft odrzucił aplikację. Sprawdź jej ID i ustawienia logowania kodem."
        )
    }
    bail!("Błąd logowania w {host} (HTTP {status}).")
}
fn appearance(p: &V) -> V {
    let re = Regex::new(
            r"^https?://textures\.minecraft\.net/texture/[a-fA-F0-9]{32,64}$",
        )
        .unwrap();
    let mut capes = vec![];
    let mut skin = String::new();
    let mut slim = false;
    for e in arr(&p["capes"]) {
        let url = s(&e["url"]);
        if re.is_match(url) {
            capes
                .push(
                    json!(
                        { "url" : url.replace("http:", "https:"), "active" : e["state"]
                        == "ACTIVE", "name" : s(& e["alias"]).trim().chars().take(48)
                        .collect::< String > () }
                    ),
                )
        }
    }
    capes.sort_by_key(|c| c["active"] != true);
    for e in arr(&p["skins"]) {
        let url = s(&e["url"]);
        if re.is_match(url) && e["state"] == "ACTIVE" {
            skin = url.replace("http:", "https:");
            slim = e["variant"] == "SLIM";
            break;
        }
    }
    if arr(&p["skins"]).is_empty() {
        if let Ok(id) = u128::from_str_radix(&s(&p["id"]).replace('-', ""), 16) {
            let i = ((id ^ (id >> 32) ^ (id >> 64) ^ (id >> 96)) as i32).rem_euclid(18)
                as usize;
            slim = i < 9;
            let model = if slim { "slim" } else { "wide" };
            let name = [
                "alex",
                "ari",
                "efe",
                "kai",
                "makena",
                "noor",
                "steve",
                "sunny",
                "zuri",
            ][i % 9];
            for v in ["1.21.11", "26.1.2", "26.2"] {
                if let Some(image) = Jar::open(
                        &root().join(format!("versions/{v}/{v}.jar")),
                    )
                    .and_then(|j| {
                        j
                            .get(
                                &format!(
                                    "assets/minecraft/textures/entity/player/{model}/{name}.png"
                                ),
                                65536,
                            )
                    })
                    .and_then(|b| png(&b))
                {
                    skin = image;
                    break;
                }
            }
        }
    }
    json!({ "skin" : skin, "slim" : slim, "capes" : capes })
}
#[derive(Default)]
pub struct Account {
    pub id: V,
    expiry: u64,
    marker: String,
    local: String,
}
impl Account {
    pub fn seconds(&self) -> u64 {
        self.expiry.saturating_sub(now())
    }
    pub fn validate(&mut self) {
        if self.seconds() == 0 || (!self.marker.is_empty() && self.marker != reference())
        {
            *self = Self::default();
        }
    }
    pub fn logout(&mut self) -> Result<()> {
        let _guard = vault()?;
        let r = reference();
        ensure!(self.marker.is_empty() || self.marker==r,EXPIRED);
        if !r.is_empty() && (self.id.is_null()||self.marker==r) {
            delete(&r)?
        }
        *self = Self::default();
        Ok(())
    }
    pub fn reload(&mut self) -> Result<()> {
        ensure!(! self.id.is_null(), EXPIRED);
        let p = request(
            &format!("{MC}minecraft/profile"),
            V::Null,
            s(&self.id["auth_access_token"]),
        )?;
        ensure!(
            uuid(s(& p["id"])) ?.replace('-', "") == self.id["auth_uuid"],
            "Nie udało się odnowić sesji. Spróbuj ponownie."
        );
        self.id["appearance"] = appearance(&p);
        if !s(&p["name"]).trim().is_empty() {
            self.id["auth_player_name"] = p["name"].clone();
        }
        Ok(())
    }
    fn minecraft(client: &str, token: &V) -> Result<Self> {
        let access = s(&token["access_token"]);
        ensure!(
            ! access.is_empty(),
            "Nie udało się odnowić sesji Microsoft. Spróbuj ponownie."
        );
        let xbox = request(
            "https://user.auth.xboxlive.com/user/authenticate",
            json!(
                { "Properties" : { "AuthMethod" : "RPS", "SiteName" :
                "user.auth.xboxlive.com", "RpsTicket" : format!("d={access}") },
                "RelyingParty" : "http://auth.xboxlive.com", "TokenType" : "JWT" }
            ),
            "",
        )?;
        let xsts = request(
            "https://xsts.auth.xboxlive.com/xsts/authorize",
            json!(
                { "Properties" : { "SandboxId" : "RETAIL", "UserTokens" : [xbox["Token"]]
                }, "RelyingParty" : "rp://api.minecraftservices.com/", "TokenType" :
                "JWT" }
            ),
            "",
        )?;
        let claim = &xsts["DisplayClaims"]["xui"][0];
        let ticket = format!("XBL3.0 x={};{}", s(& claim["uhs"]), s(& xsts["Token"]));
        let mc = request(
            &format!("{MC}authentication/login_with_xbox"),
            json!({ "identityToken" : ticket }),
            "",
        )?;
        let key = s(&mc["access_token"]);
        ensure!(! key.is_empty(), "Logowanie Microsoft nie powiodło się.");
        ensure!(
            ! arr(& request(& format!("{MC}entitlements/mcstore"), V::Null, key) ?
            ["items"]).is_empty(),
            "To konto nie ma aktywnego dostępu do Minecraft Java."
        );
        let p = request(&format!("{MC}minecraft/profile"), V::Null, key)?;
        let ttl = mc["expires_in"].as_u64().unwrap_or(0);
        ensure!(
            ttl > 60 && ttl < 31536000,
            "Minecraft zwrócił zbyt krótki czas sesji. Spróbuj ponownie później."
        );
        let xid = &claim["xid"];
        let xid = if xid.is_number() { xid.to_string() } else { s(xid).into() };
        let id = json!(
            { "auth_access_token" : key, "clientid" : client, "auth_player_name" :
            p["name"], "auth_uuid" : uuid(s(& p["id"])) ?.replace('-', ""), "auth_xuid" :
            xid, "appearance" : appearance(& p) }
        );
        Ok(Self {
            id,
            expiry: now() + ttl - 60,
            marker: String::new(),local:String::new(),
        })
    }
    pub fn restore(&mut self) -> Result<()> {
        self.switch("")
    }
    pub fn switch(&mut self,selected:&str)->Result<()> {
        report("Odnawiam sesję Microsoft…");
        let guard = vault()?;
        let previous=reference();
        let r=if selected.is_empty(){previous.clone()}else{
            ensure!(roster()[selected].is_object(),"Brak zapisanego konta.");
            selected.to_owned()
        };
        ensure!(! r.is_empty(), "Zaloguj się kodem Microsoft.");
        let Some(bytes) = secret("lookup", &r, V::Null)? else {
            delete(&r)?;
            bail!("Brak zapisanego konta. Zaloguj się ponownie kodem.")
        };
        let saved: V = serde_json::from_slice(&bytes).unwrap_or_default();
        let old = s(&saved["refresh"]);
        let client = uuid(s(&saved["client"]))
            .ok()
            .filter(|_| !old.is_empty())
            .context(
                "Nieprawidłowy wpis w magazynie kluczy. Usuń konto i zaloguj się ponownie.",
            )?;
        let token = match request(
            &format!("{OAUTH}token"),
            json!(
                { "client_id" : client, "grant_type" : "refresh_token", "refresh_token" :
                old }
            ),
            "",
        ) {
            Ok(t) => t,
            Err(e) => {
                if e.to_string() == AGAIN {
                    delete(&r)?
                }
                return Err(e);
            }
        };
        let rotated = s(&token["refresh_token"]);
        if !rotated.is_empty() && rotated != old {
            put(&r, &client, rotated)?
        }

        let mut account = Self::minecraft(&client, &token)?;
        register(&r,&account.id)?;
        if previous!=r {write(&state().join("account.ref"),&r)?;}
        if selected.is_empty() && account.id["auth_uuid"]==self.id["auth_uuid"] && account.names().contains(&self.local){account.local=self.local.clone();}
        drop(guard);
        account.marker = r;
        *self = account;
        Ok(())
    }
    pub fn login(&mut self, client: &mut String, save: bool) -> Result<(String, bool)> {

        if !client.is_empty() {
            *client = uuid(client)?;
        }
        let app = if client.is_empty() { PUBLIC } else { client.as_str() };
        report("Pobieram jednorazowy kod od Microsoft…");
        let d = request(
            &format!("{OAUTH}devicecode"),
            json!(
                { "client_id" : app, "scope" : if save { "XboxLive.signin offline_access"
                } else { "XboxLive.signin" } }
            ),
            "",
        )?;
        let code = s(&d["user_code"]);
        ensure!(
            (4..= 24).contains(& code.len()) && code.bytes().all(| b | b
            .is_ascii_alphanumeric() || b == b'-'),
            "Microsoft zwrócił nieprawidłowy kod."
        );
        let uri = d["verification_uri"]
            .as_str()
            .unwrap_or("https://www.microsoft.com/devicelogin")
            .trim_end_matches('/');
        ensure!(
            matches!(uri, "https://www.microsoft.com/link" |
            "https://www.microsoft.com/devicelogin" | "https://microsoft.com/link" |
            "https://microsoft.com/devicelogin" | "https://aka.ms/devicelogin"),
            "Nie rozpoznano adresu logowania Microsoft. Spróbuj ponownie."
        );
        let ttl = d["expires_in"].as_u64().unwrap_or(0).min(1200);
        let mut interval = d["interval"].as_u64().unwrap_or(5).max(2);
        let end = now() + ttl;
        ensure!(ttl > interval, "Kod wygasł. Pobierz nowy kod.");
        emit(
            json!(
                { "code" : code, "verificationUri" : uri, "expiresIn" : ttl, "progress" :
                "Wpisz kod tylko na stronie Microsoft. Nie udostępniaj go innym." }
            ),
        );
        let token = loop {
            ensure!(now() + interval < end, "Kod wygasł. Pobierz nowy kod.");
            thread::sleep(Duration::from_secs(interval));
            ensure!(now() < end, "Kod wygasł. Pobierz nowy kod.");
            let t = request(
                &format!("{OAUTH}token"),
                json!(
                    { "client_id" : app, "device_code" : d["device_code"], "grant_type" :
                    "urn:ietf:params:oauth:grant-type:device_code" }
                ),
                "",
            )?;
            if t["access_token"].is_string() {
                break t;
            }
            match s(&t["error"]) {
                "slow_down" => interval += 5,
                "authorization_pending" => {}
                _ => bail!("Logowanie Microsoft nie powiodło się."),
            }
        };
        emit(
            json!(
                { "progress" : "Sprawdzam konto Xbox i dostęp do Minecraft Java…",
                "code" : "" }
            ),
        );
        *self = Self::minecraft(app, &token)?;
        let mut msg = format!("Zalogowano jako {}", s(& self.id["auth_player_name"]));
        let refresh = s(&token["refresh_token"]);
        if (!save||refresh.is_empty()) && !reference().is_empty(){
            let _guard=vault()?;
            if !reference().is_empty(){fs::remove_file(state().join("account.ref"))?;}
        }
        if save {
            if refresh.is_empty() {
                msg.push_str(". Microsoft nie udostępnił automatycznego odnawiania.")
            } else {
                match remember(app, refresh,&self.id) {
                    Ok(r) => self.marker = r,
                    Err(_) => {
                        msg.push_str(
                            ". Nie zapisano konta. Sprawdź systemowy magazyn kluczy.",
                        );
                        return Ok((msg, true));
                    }
                }
            }
        }
        Ok((msg, false))
    }
}

include!("accounts.rs");
