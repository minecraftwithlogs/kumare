import java.io.DataInputStream;
import java.nio.charset.StandardCharsets;
import java.lang.reflect.InvocationTargetException;

// Read session arguments from an anonymous pipe, outside argv and the filesystem.
import java.net.*;
public final class KumareStart extends ProxySelector {
    private static final java.io.PrintStream events=System.err;
    private static final java.util.regex.Pattern hostPattern=java.util.regex.Pattern.compile("[A-Za-z0-9._:%\\[\\]-]{1,253}");
    private final ProxySelector delegate;
    private KumareStart(ProxySelector delegate){this.delegate=delegate;}
    private static void send(String kind,String host,int port,long bytes,long count){
        if(host==null || !hostPattern.matcher(host).matches() || port<1 || port>65535)return;
        events.println("KNET1 "+kind+" "+host+" "+port+" "+bytes+" "+count);
    }
    @Override public java.util.List<Proxy> select(URI uri){
        var result=delegate.select(uri);
        if(uri!=null && ("http".equalsIgnoreCase(uri.getScheme()) || "https".equalsIgnoreCase(uri.getScheme()))){
            boolean tls="https".equalsIgnoreCase(uri.getScheme());
            send(tls?"HTTPS":"HTTP",uri.getHost(),uri.getPort()>0?uri.getPort():(tls?443:80),0,1);
        }
        return result;
    }
    @Override public void connectFailed(URI uri,SocketAddress addr,java.io.IOException error){
        delegate.connectFailed(uri,addr,error);
    }
    private static void stream(){
        try(var stream=new jdk.jfr.consumer.RecordingStream()){
            var buffers=new java.util.HashMap<String,java.util.HashMap<Integer,long[]>>();
            stream.setReuse(true);
            stream.setMaxAge(java.time.Duration.ofSeconds(6));
            stream.setMaxSize(16777216);
            for(String type:new String[]{"jdk.SocketRead","jdk.SocketWrite"}){
                boolean read=type.endsWith("Read");
                stream.enable(type).withoutStackTrace().withThreshold(java.time.Duration.ZERO);
                stream.onEvent(type,e->{
                    long n=e.getLong(read?"bytesRead":"bytesWritten");
                    if(n<=0)return;
                    String host=e.getString("host");
                    if(host==null||host.isBlank())host=e.getString("address");
                    if(host==null)return;
                    var ports=buffers.get(host);
                    if(ports==null){
                        if(buffers.size()>=512 || !hostPattern.matcher(host).matches())return;
                        ports=new java.util.HashMap<>();
                        buffers.put(host,ports);
                    }
                    int port=e.getInt("port");
                    var sums=ports.computeIfAbsent(port,k->new long[4]);
                    int offset=read?0:2;
                    sums[offset]+=n;sums[offset+1]++;
                });
            }
            stream.enable("jdk.TLSHandshake").withoutStackTrace();
            stream.onEvent("jdk.TLSHandshake",e->send("TLS",e.getString("peerHost"),e.getInt("peerPort"),0,1));
            stream.onFlush(()->{
                buffers.forEach((host,ports)->ports.forEach((port,sums)->{
                    if(sums[1]>0)send("IN",host,port,sums[0],sums[1]);
                    if(sums[3]>0)send("OUT",host,port,sums[2],sums[3]);
                }));
                buffers.clear();
                if(events.checkError())stream.close();
            });
            stream.start();
        }catch(Exception|LinkageError ignored){}
    }
    private static void monitor(){
        try{
            var old=ProxySelector.getDefault();
            if(old!=null)ProxySelector.setDefault(new KumareStart(old));
            var worker=new Thread(KumareStart::stream,"Kumare network metrics");
            worker.setDaemon(true);
            worker.setPriority(Thread.NORM_PRIORITY-1);
            worker.start();
        }catch(Exception|LinkageError ignored){}
    }

    public static void main(String[] args) throws Throwable {
        var input = new DataInputStream(System.in);
        String[] game = new String[input.readInt()];
        for (int i = 0; i < game.length; i++) {
            byte[] data = new byte[input.readInt()];
            input.readFully(data);
            game[i] = new String(data, StandardCharsets.UTF_8);
        }
        try {
            if(Boolean.getBoolean("kumare.network"))monitor();
            Class.forName(args[0]).getMethod("main", String[].class).invoke(null, (Object) game);
        } catch (InvocationTargetException e) {
            throw e.getCause();
        }
    }
}
