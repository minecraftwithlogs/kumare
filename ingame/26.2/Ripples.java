package kumare;
import net.minecraft.client.Minecraft;
import net.minecraft.client.renderer.texture.DynamicTexture;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.resources.Identifier;
import static java.lang.Math.*;

final class Ripples {
    private static final int LIMIT=6;
    private static final long LIFE=820_000_000L;
    static final Identifier MAP=Identifier.fromNamespaceAndPath("kumare","clicks");
    private static DynamicTexture map;
    private static final float[] xs=new float[LIMIT],ys=new float[LIMIT];
    private static final long[] birth=new long[LIMIT];
    private static int size,lastW,lastH;
    private static boolean dirty;
    static int active(long now){
        while(size>0 && now-birth[size-1]>=LIFE)size--;
        return size;
    }
    static void add(float x,float y,long now){
        if(active(now)==LIMIT)return;
        for(int i=size;i>0;i--){
            xs[i]=xs[i-1];ys[i]=ys[i-1];birth[i]=birth[i-1];
        }
        xs[0]=clamp(x,0,1);ys[0]=clamp(y,0,1);birth[0]=now;
        size++;dirty=true;
    }
    static int prepare(long now,int w,int h,int ox,int oy,boolean animate){
        if(!animate)size=0;
        if(active(now)==0)return 0;
        if(map==null){
            map=new DynamicTexture("Kumare waves",LIMIT,1,true);
            Minecraft.getInstance().getTextureManager().register(MAP,map);
        }
        if(dirty||w!=lastW||h!=lastH){
            var pixels=map.getPixels();
            for(int i=0;i<size;i++){
                float sx=(xs[i]*w-ox-(w+42)*.5f)/(h+42);
                float sy=(ys[i]*h-oy)/(h+42);
                int x=clamp(round(2048+sx*1024),0,4095);
                int y=clamp(round(sy*1024),0,1023);
                int tick=(int)(birth[i]/1953125L)&1023;
                pixels.setPixelABGR(i,0,x|(y<<12)|(tick<<22));
            }
            map.upload();
            lastW=w;lastH=h;dirty=false;
        }
        return size;
    }
    static void valley(GuiGraphicsExtractor g,int w,int h){
        long now=System.nanoTime();
        if(!Motion.enabled())size=0;
        for(int i=active(now)-1;i>=0;i--){
            float t=(float)(now-birth[i])/LIFE;
            int span=max(1,round((.08f+.9f*t)*h));
            g.blit(Tide.SOFT,Ui.BUTTON,round(xs[i]*w)-span/2,round(ys[i]*h)-span/2,-2f*span,0f,span,span,span,span,
                    round(115*(1-t)*(1-t))<<24|(Tide.accent&0xffffff));
        }
    }
}
