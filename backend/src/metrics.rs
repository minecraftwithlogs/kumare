// Kumare desktop system monitor. Samples only on demand.
use super::*;
use windows_sys::Win32::{
    Foundation::FILETIME,
    NetworkManagement::{IpHelper::*,Ndis::IfOperStatusUp},
    System::{Performance::*,Threading::GetSystemTimes,SystemInformation::*}
};
use std::ptr::null_mut;

struct Gpu(PDH_HQUERY,PDH_HCOUNTER,Vec<u64>);
impl Drop for Gpu {
 fn drop(&mut self){unsafe{PdhCloseQuery(self.0);}}
}
impl Gpu {
 fn open()->Option<Self>{
    let mut gpu=Self(null_mut(),null_mut(),Vec::new());
    let path:Vec<_>=r"\GPU Engine(*)\Utilization Percentage".encode_utf16().chain([0]).collect();
    unsafe {
        if PdhOpenQueryW(std::ptr::null(),0,&mut gpu.0)!=0{return None}
        if PdhAddEnglishCounterW(gpu.0,path.as_ptr(),0,&mut gpu.1)!=0{return None}
    }
    Some(gpu)
 }
 fn sample(&mut self)->Option<f64>{
    let (mut bytes,mut count)=(0,0);
    // PDH returns an array and its UTF-16 instance names in one aligned buffer.
    unsafe{
        if PdhCollectQueryData(self.0)!=0{return None}
        if PdhGetFormattedCounterArrayW(self.1,PDH_FMT_DOUBLE,&mut bytes,&mut count,null_mut())!=PDH_MORE_DATA || bytes>32*1024*1024{return None}
        let buf=&mut self.2;
        buf.resize((bytes as usize).div_ceil(8),0);
        let ptr=buf.as_mut_ptr().cast::<PDH_FMT_COUNTERVALUE_ITEM_W>();
        if PdhGetFormattedCounterArrayW(self.1,PDH_FMT_DOUBLE,&mut bytes,&mut count,ptr)!=0 || count as usize*size_of::<PDH_FMT_COUNTERVALUE_ITEM_W>()>buf.len()*8{return None}
        let mut engines=HashMap::new();
        for row in std::slice::from_raw_parts(ptr,count as usize){
            if row.FmtValue.CStatus>1 || row.szName.is_null(){continue}
            let mut n=0;
            while n<512 && *row.szName.add(n)!=0 {n+=1;}
            let key=std::slice::from_raw_parts(row.szName,n);
            let value=row.FmtValue.Anonymous.doubleValue;
            const LUID:[u16;6]=[95,108,117,105,100,95];
            let engine=key.windows(6).position(|w|w==LUID).map_or(key,|i|&key[i+6..]);
            if value.is_finite(){
                *engines.entry(engine).or_insert(0.0)+=value;
            }
        }
        engines.into_values().reduce(f64::max).map(|v|v.clamp(0.,100.))
    }
 }
}
type Traffic=HashMap<u64,(u64,u64)>;
fn traffic()->Traffic{
    let mut data=Traffic::new();
    let mut fallback=Traffic::new();
    let mut table=null_mut();
    unsafe {
        if GetIfTable2(&mut table)!=0{return data}
        let rows=std::slice::from_raw_parts(std::ptr::addr_of!((*table).Table).cast::<MIB_IF_ROW2>(),(*table).NumEntries as usize);
        for row in rows{
            if row.OperStatus!=IfOperStatusUp || row.Type==24 || row.Type==131{continue}
            let dest=if row.InterfaceAndOperStatusFlags._bitfield&1!=0 {&mut data}else{&mut fallback};
            dest.insert(row.InterfaceLuid.Value,(row.InOctets,row.OutOctets));
        }
        FreeMibTable(table.cast());
    }
    if data.is_empty(){fallback}else{data}
}
fn rates(old:&Traffic,new:&Traffic,seconds:f64)->Option<(f64,f64)>{
    if !(0.1..=5.).contains(&seconds){return None}
    let mut rates=None;
    for (key,(rx,tx)) in new{
        if let Some((a,b))=old.get(key){
            let (down,up)=rates.get_or_insert((0.,0.));
            *down+=rx.saturating_sub(*a) as f64/seconds;
            *up+=tx.saturating_sub(*b) as f64/seconds;
        }
    }
    rates
}
fn cpu()->Option<(u64,u64)>{
    let (mut i,mut k,mut u)=(FILETIME::default(),FILETIME::default(),FILETIME::default());
    let ticks=|x:FILETIME| ((x.dwHighDateTime as u64)<<32)|x.dwLowDateTime as u64;
    (unsafe{GetSystemTimes(&mut i,&mut k,&mut u)}!=0).then(|| (ticks(i),ticks(k)+ticks(u)))
}
#[derive(Default)]
pub struct Monitor{
    gpu:Option<Option<Gpu>>,last:Option<Instant>,cpu:Option<(u64,u64)>,net:Traffic
}
impl Monitor{
 pub fn read(&mut self)->V{
    let now=Instant::now();
    let dt=self.last.replace(now).map_or(0.,|t|now.duration_since(t).as_secs_f64());
    let current=cpu();
    let load=current.zip(self.cpu).and_then(|((i,t),(oi,ot))|{
        (t>ot&&dt<=5.).then(||(100.-100.*i.saturating_sub(oi) as f64/(t-ot) as f64).clamp(0.,100.))
    });
    self.cpu=current;
    let net=traffic();
    let speed=rates(&self.net,&net,dt);
    self.net=net;
    let mut m=MEMORYSTATUSEX{dwLength:size_of::<MEMORYSTATUSEX>() as u32,..Default::default()};
    let mem=(unsafe{GlobalMemoryStatusEx(&mut m)}!=0).then_some(m.dwMemoryLoad);
    let gpu=self.gpu.get_or_insert_with(Gpu::open).as_mut().and_then(Gpu::sample).filter(|_|dt<=5.);
    json!({"metrics":{"cpu":load,"gpu":gpu,"ram":mem,"used":m.ullTotalPhys.saturating_sub(m.ullAvailPhys)>>20,"total":m.ullTotalPhys>>20,"down":speed.map(|p|p.0),"up":speed.map(|p|p.1)}})
 }
}
#[test]
fn throughput(){
 let a=Traffic::from([(1,(10,100)),(2,(100,11))]);
 let b=Traffic::from([(1,(30,1)),(2,(110,15)),(3,(500,100))]);
 assert_eq!(rates(&a,&b,2.),Some((15.,2.)));
 assert_eq!(rates(&a,&b,8.),None);
 assert_eq!(rates(&Traffic::new(),&b,1.),None);
}