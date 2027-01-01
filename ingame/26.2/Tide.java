package kumare;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Properties;
import com.mojang.blaze3d.pipeline.RenderPipeline;
import kumare.mixin.GuiPipeline;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.resources.Identifier;
import static java.lang.Math.*;

public final class Tide {
    private static final int[] COLORS={0xabc7ff,0xff99cb,0x85baff,0xc2a0ff,0x75e5c4,0xffbf74,0xff736d,0xbfeb71,0x41dadb,0xe692ff,0xfedd69,0xeeeeee};
    private static final RenderPipeline LIQUID=RenderPipeline.builder(GuiPipeline.kumare$textured())
        .withLocation(Identifier.fromNamespaceAndPath("kumare","pipeline/tide"))
        .withFragmentShader(Identifier.fromNamespaceAndPath("kumare","core/tide")).build();
    private static final Identifier MASK=Ui.texture("fog");
    public static final int rgb,accent,style;
    static final boolean valley;
    static {
        Properties p=new Properties();
        String root=System.getenv("LOCALAPPDATA");
        if(root!=null){
            try(var in=Files.newBufferedReader(Path.of(root,"Kumare","state","menu.ini"))){
                p.load(in);
            }catch(java.io.IOException|IllegalArgumentException ignored){}
        }
        style=clamp(number(p.getProperty("wallpaper"),Integer.getInteger("kumare.wallpaper",0)),0,5);
        valley=Boolean.parseBoolean(p.getProperty("valleyMenu","false"));
        int i=number(p.getProperty("theme"),Integer.getInteger("kumare.theme",0));
        String hex=p.getProperty("customColor","").trim();
        rgb=i==-1&&hex.matches("#[0-9a-fA-F]{6}")?Integer.parseInt(hex.substring(1),16):COLORS[clamp(i,0,COLORS.length-1)];
        double light=(rgb>>16)*.2126+((rgb>>8)&255)*.7152+(rgb&255)*.0722;
        accent=bright(light<156?(156-light)/(255-light):0);
    }
    static int number(String value,int fallback){
        try{return Integer.parseInt(value);}catch(NumberFormatException e){return fallback;}
    }
    static int bright(double f){
        int result=0xff000000;
        for(int i=0;i<24;i+=8){
            int c=(rgb>>i)&255;
            result|=(int)round(c+(255-c)*f)<<i;
        }
        return result;
    }
    static void draw(GuiGraphicsExtractor g,int w,int h,float dx,float dy,boolean animate){
        draw(g,w,h,dx,dy,animate,0);
    }
    static void draw(GuiGraphicsExtractor g,int w,int h,float dx,float dy,boolean animate,int shade){
        long now=System.nanoTime();
        int tick=animate?(int)((now/1953125L)&8191L):0;
        int u=tick&127,v=tick>>7;
        int width=w+42,height=h+42;
        int ox=-21+round(dx*19),oy=-21+round(dy*15);
        int waves=Ripples.prepare(now,w,h,ox,oy,animate);
        g.blit(LIQUID,waves>0?Ripples.MAP:MASK,ox,oy,u*16f*height-width*.5f,(v-.5f)*height,width,height,height,height,((255-style-shade-waves*32)<<24)|rgb);
    }

    static final RenderPipeline SOFT=RenderPipeline.builder(GuiPipeline.kumare$textured())
        .withLocation(Identifier.fromNamespaceAndPath("kumare","pipeline/soft"))
        .withFragmentShader(Identifier.fromNamespaceAndPath("kumare","core/soft")).build();
    public static void plate(GuiGraphicsExtractor g,int x,int y,int w,int h,int color){
        if(w>0&&h>0)g.blit(SOFT,MASK,x,y,0f,0f,w,h,w,h,color);
    }
    public static int tint(int a,int b,float f){
        int c=a&0xff000000;
        for(int i=0;i<24;i+=8)c|=round(((a>>i)&255)*(1-f)+((b>>i)&255)*f)<<i;
        return c;
    }
    public static int surface(boolean active,boolean primary,float k){
        if(!active)return 0x7913171e;
        return primary?tint(accent,-1,.27f*k):tint(0xe5101117,accent,.065f+.14f*k);
    }
}
