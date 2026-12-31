// Session-only, bounded network metadata. Never forward raw process output.
use super::*;
use std::collections::VecDeque;
use std::sync::{LazyLock,Mutex};

#[derive(Default)]
struct Traffic {
    events: VecDeque<V>,
    down:u64,
    up:u64,
    sequence:u64,
    pid:u32,
}
static HISTORY:LazyLock<Mutex<HashMap<String,Traffic>>>=LazyLock::new(Default::default);

fn event(line:&[u8])->Option<(&str,&str,u16,u64,u64)>{
    let mut fields=std::str::from_utf8(line).ok()?.split_ascii_whitespace();
    if fields.next()? != "KNET1"{return None}
    let kind=fields.next()?;
    if !matches!(kind,"HTTP"|"HTTPS"|"TLS"|"IN"|"OUT"){return None}
    let host=fields.next()?;
    if host.len()>253 || !host.bytes().all(|c|c.is_ascii_alphanumeric()||b"._:%[]-".contains(&c)){return None}
    let port=fields.next()?.parse().ok()?;
    let bytes=fields.next()?.parse().ok()?;
    let count=fields.next()?.parse().ok()?;
    if port==0 || count==0 || fields.next().is_some(){return None}
    Some((kind,host,port,bytes,count))
}
pub fn attach(key:&str,child:&mut Child){
    let Some(pipe)=child.stderr.take() else{return};
    let pid=child.id();
    let key=key.to_owned();
    HISTORY.lock().unwrap().insert(key.clone(),Traffic{pid,..Default::default()});
    thread::spawn(move||{
        let mut reader=std::io::BufReader::new(pipe);
        let mut line=Vec::with_capacity(512);
        let mut discard=false;
        loop {
            line.clear();
            let Ok(n)=reader.by_ref().take(512).read_until(b'\n',&mut line) else{break};
            if n==0{break}
            if !line.ends_with(b"\n"){discard=true;continue}
            if std::mem::take(&mut discard){continue}
            let Some((kind,host,port,bytes,count))=event(&line) else{continue};
            let mut store=HISTORY.lock().unwrap();
            let Some(t)=store.get_mut(&key) else{continue};
            if t.pid!=pid{continue}
            if kind=="IN"{t.down=t.down.saturating_add(bytes)}
            if kind=="OUT"{t.up=t.up.saturating_add(bytes)}
            t.sequence+=1;
            t.events.push_front(json!({"seq":t.sequence,"time":std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap_or_default().as_secs(),"kind":kind,"host":host,"port":port,"bytes":bytes,"count":count}));
            t.events.truncate(300);
        }
    });
}
pub fn reset(key:&str){
    HISTORY.lock().unwrap().remove(key);
}
pub fn delta(key:&str, clear:bool, pid:Option<u64>, cursor:Option<u64>)->V {
    let mut store=HISTORY.lock().unwrap();
    let mut empty=Traffic::default();
    let t=store.get_mut(key).unwrap_or(&mut empty);
    if clear {t.events.clear(); t.down=0; t.up=0; t.sequence+=1;}
    let current=pid==Some(t.pid as u64) && !clear;
    if current && cursor==Some(t.sequence) {
        return json!({"network":{"unchanged":true}});
    }
    let previous=cursor.unwrap_or_default();
    let diff=t.sequence.saturating_sub(previous);
    let incremental=current && cursor.is_some() && diff>0 && diff<=t.events.len() as u64;
    let n=if incremental {diff as usize} else {t.events.len()};
    let events=t.events.iter().take(n).cloned().collect::<Vec<_>>();
    let mut result=json!({"network":{"key":key,"down":t.down,"up":t.up,"pid":t.pid,
        "cursor":t.sequence,"incremental":incremental}});
    drop(store);
    result["network"]["events"]=V::Array(events);
    result
}
#[cfg(test)]
fn read(key:&str,clear:bool)->V{delta(key,clear,None,None)}
#[test]
fn incremental_history(){
    let key="synthetic_test";
    let mut t=Traffic{pid:77,sequence:301,down:99999,..Default::default()};
    for i in (2..=301).rev(){
        t.events.push_back(json!({"seq":i,"time":1800000000,"kind":"IN","host":"localhost","port":25565,"bytes":4096,"count":20}));
    }
    let old=json!({"network":{"key":key,"down":t.down,"up":t.up,"events":t.events}});
    HISTORY.lock().unwrap().insert(key.into(),t);
    let fresh=delta(key,false,Some(77),Some(300));
    let idle=delta(key,false,Some(77),Some(301));
    println!("Payload bytes for 300 entries: old={} new_single={} new_idle={}",old.to_string().len(),fresh.to_string().len(),idle.to_string().len());
    assert_eq!(fresh["network"]["events"].as_array().unwrap().len(),1);
    assert_eq!(idle["network"]["unchanged"],true);
    for args in [(Some(99),Some(300)),(Some(77),Some(0)),(Some(77),Some(600))]{
        let full=delta(key,false,args.0,args.1);
        assert_eq!(full["network"]["events"],old["network"]["events"]);
        assert_eq!(full["network"]["incremental"],false);
    }
    assert_eq!(delta(key,true,Some(77),Some(301))["network"]["events"],json!([]));
    reset(key);
}
#[test]
fn metadata_only(){
    assert_eq!(event(b"KNET1 IN localhost 443 256 4"),Some(("IN","localhost",443,256,4)));
    for line in ["random log","KNET1 HTTP user@host 80 0 1","KNET1 HTTPS site/path 443 0 1","KNET1 IN site 443 0 1 extra"]{
        assert!(event(line.as_bytes()).is_none());
    }
}
#[test]
#[ignore="Requires the test JVM and local HTTP fixture"]
fn java_bridge()->Result<()>{
    let mut child=Command::new(env::var("PROBE_JAVA")?).args(["-Dkumare.network=true","-cp","../swift/Kumare/bootstrap;../stats","KumareStart","Probe"])
        .stdin(Stdio::piped()).stderr(Stdio::piped()).spawn()?;
    attach("fixture",&mut child);
    child.stdin.take().unwrap().write_all(&[0;4])?;
    ensure!(child.wait()?.success(),"probe");
    let v=read("fixture",false);
    assert!(v["network"]["down"].as_u64().unwrap()>0 && v["network"]["up"].as_u64().unwrap()>0);
    assert!(v.to_string().contains("HTTP")&&!v.to_string().contains("private"));
    assert_eq!(read("fixture",true)["network"]["events"],json!([]));
    Ok(())
}
