// Kumare account manager. Public metadata only. Refresh tokens stay in DPAPI.
fn roster() -> V {
    fs::read(state().join("premium.json")).ok().and_then(|b|serde_json::from_slice::<V>(&b).ok()).filter(V::is_object).unwrap_or(json!({}))
}
fn register(r:&str,id:&V)->Result<()> {
    let mut list=roster();
    list[r]=json!({"uuid":id["auth_uuid"],"name":id["auth_player_name"]});
    write(&state().join("premium.json"),list.to_string())
}
fn valid_name(name:&str)->bool {
    (3..=16).contains(&name.len()) && name.bytes().all(|c|c.is_ascii_alphanumeric()||c==b'_')
}
fn offline_id(name:&str)->V {
    use md5::{Digest,Md5};
    let mut digest=Md5::digest(format!("OfflinePlayer:{name}"));
    digest[6]=(digest[6]&15)|48;
    digest[8]=(digest[8]&63)|128;
    let uuid=format!("{digest:x}");
    json!({"auth_player_name":name,"auth_uuid":uuid,"auth_access_token":"0","clientid":"0","auth_xuid":"0","user_type":"legacy"})
}
impl Account {
    fn owner(&self)->&str {s(&self.id["auth_player_name"])}
    fn path(&self)->PathBuf {state().join(format!("offline-{}.json",s(&self.id["auth_uuid"])))}
    fn names(&self)->Vec<String>{
        if self.id.is_null(){return vec![]}
        fs::read(self.path()).ok().and_then(|b|serde_json::from_slice::<Vec<String>>(&b).ok()).unwrap_or_default().into_iter()
           .filter(|n|valid_name(n)&&!self.owner().eq_ignore_ascii_case(n)).collect()
    }
    pub fn accounts(&self)->V {
        let saved=roster();
        let other:Vec<_>=entries(&saved).filter(|(r,a)|r.as_str()!=self.marker && r.len()==32 && r.bytes().all(|b|b.is_ascii_hexdigit()) && a["name"].is_string() && state().join(format!("{r}.dpapi")).is_file())
            .map(|(r,a)|json!({"key":r,"name":a["name"]})).collect();
        json!({"premium":self.owner(),"saved":other,"names":self.names(),"active":self.local})
    }
    pub fn manage(&mut self,action:&str,name:&str)->Result<()> {
        let _guard=vault()?;
        self.validate();
        ensure!(!self.id.is_null(),EXPIRED);
        if action=="premium-use"{self.local.clear();return Ok(())}
        ensure!(valid_name(name),"Użyj 3–16 liter A–Z, cyfr lub podkreśleń.");
        let mut names=self.names();
        match action {
            "offline-add"=>{
                ensure!(!self.owner().eq_ignore_ascii_case(name)&&!names.iter().any(|n|n.eq_ignore_ascii_case(name)),"Ten nick jest już na liście.");
                names.push(name.into());
                write(&self.path(),serde_json::to_vec(&names)?)?;
                self.local=name.into();
            }
            "offline-use"=>{
                ensure!(names.iter().any(|n|n==name),"Brak profilu offline.");
                self.local=name.into();
            }
            "offline-remove"=>{
                names.retain(|n|n!=name);
                write(&self.path(),serde_json::to_vec(&names)?)?;
                if name==self.local {self.local.clear()}
            }
            _=>bail!("Nieznana operacja.")
        }
        Ok(())
    }
    pub fn identity(&self)->Result<V>{
        ensure!(self.seconds()>0 && !self.id.is_null() && (self.marker.is_empty()||self.marker==reference()),EXPIRED);
        if self.local.is_empty(){return Ok(self.id.clone())}
        ensure!(self.names().contains(&self.local),"Brak profilu offline.");
        Ok(offline_id(&self.local))
    }
    pub fn player(&self)->&str {if self.local.is_empty(){self.owner()}else{&self.local}}
    pub fn forget(&self,r:&str)->Result<()>{
        let _guard=vault()?;
        ensure!(r!=reference()&&roster()[r].is_object(),"Wybierz inne konto.");
        delete(r)
    }
}
#[cfg(test)]
mod local_tests{
 use super::*;
 #[test]
 fn lifecycle()->Result<()>{
    let mut a=Account::default();
    assert!(a.manage("offline-add","Steve").is_err());
    assert!(a.identity().is_err());
    let uid=random()?;
    a.id=json!({"auth_player_name":"Owner","auth_uuid":uid,"auth_access_token":"private"});
    a.expiry=now()+600;
    for n in ["ab","Owner","owner","Bad name","../abc","abcdefghijklmnopq"]{assert!(a.manage("offline-add",n).is_err())}
    a.manage("offline-add","Steve")?;
    assert!(a.manage("offline-add","steve").is_err());
    let launch=a.identity()?;
    assert_eq!(launch["auth_uuid"],"5627dd98e6be3c21b8a8e92344183641");
    assert_eq!(launch["auth_access_token"],"0");
    assert!(!a.accounts().to_string().contains("private"));
    a.manage("premium-use","")?;
    assert_eq!(a.identity()?["auth_access_token"],"private");
    a.manage("offline-use","Steve")?;
    a.id["auth_uuid"]=json!("00000000000000000000000000000002");
    assert!(a.identity().is_err());
    a.id["auth_uuid"]=json!(uid);
    a.manage("offline-remove","Steve")?;
    assert_eq!(a.player(),"Owner");
    a.marker=random()?;
    assert!(a.identity().is_err());
    assert!(a.manage("offline-add","Test").is_err());
    a.marker.clear();
    a.expiry=0;
    assert!(a.manage("offline-add","Test").is_err());
    Ok(())
 }
}