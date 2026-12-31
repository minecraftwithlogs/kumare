// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
package kumare;

import com.mojang.blaze3d.pipeline.RenderPipeline;
import kumare.mixin.GuiPipeline;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.resources.Identifier;
import static java.lang.Math.*;
import static kumare.Motion.*;
import static kumare.Ui.*;

public final class Lake {
    private static final Identifier FOG=texture("fog"), MOON=texture("moon"), SHAFT=texture("shaft");
    private static final Identifier FLOCK=texture("flock"), RIPPLE=texture("ripple");
    private static final Identifier CLOUDS=texture("clouds");
    public static final RenderPipeline THUMBNAIL=shader("core/thumbnail");
    private static final RenderPipeline LAKE=shader("core/lake"), CLOUD=shader("core/cloud");
    private static final RenderPipeline FLIGHT=shader("core/flight"), MIST=shader("core/mist");
    private static final int SILVER=0xDEDEDE, GLOW=0xE8E8E8;

    private static final RenderPipeline SILK=shader("core/silk");
    private static long lastFrame, impactAt;
    private static float pointerX=.5f,pointerY=.5f;
    private static final long WAVE_NS=720_000_000L;

    public static void press(double x,double y,int w,int h){
        if(w<=0 || h<=0)return;
        MenuAudio.ripple();
        if(!enabled())return;
        impactAt=System.nanoTime();
        pointerX=clamp((float)x/w,0,1);
        pointerY=clamp((float)y/h,0,1);
    }

    // Negative UV tiles encode the filtered pointer. Hold the wave origin
    // through screen changes so a click continues into the next menu.
    public static void silk(GuiGraphicsExtractor g,int w,int h,int mx,int my) {
        long now=System.nanoTime();
        double dt=clamp((now-lastFrame)*1e-9,0,.05);
        lastFrame=now;
        boolean moving=enabled();
        float age=moving && impactAt!=0 ? clamp((float)(now-impactAt)/WAVE_NS,0,1) : 1;
        if(!moving){
            pointerX=pointerY=.5f;
            impactAt=0;
        }else if(age>=1 && mx>=0 && my>=0 && w>0 && h>0){
            pointerX=follow(pointerX,clamp((float)mx/w,0,1),7,dt);
            pointerY=follow(pointerY,clamp((float)my/h,0,1),7,dt);
        }
        if(w<=0||h<=0)return;
        float dx=pointerX-.5f,dy=pointerY-.5f;
        if(!Tide.valley)Tide.draw(g,w,h,dx,dy,moving);
        else {
            int vw=max(w+42,round(h*1.78f)+42),vh=round(vw/1.777f);
            Ui.image(g,Ui.texture("valley"),round((w-vw)*.78f+dx*19),(h-vh)/3+round(dy*15),vw,vh,0xffdddddf);
        }
        g.fill(0,0,w,h,0x51060910);
        if(age<1){
            int span=round((.08f+.73f*age)*h);
            int cx=round(pointerX*w),cy=round(pointerY*h);
            g.blit(Tide.RING,FOG,cx-span/2,cy-span/2,0f,0f,span,span,span,span,
                (round(108*(1-age)*(1-age))<<24)|(Tide.accent&0xffffff));
        }
    }

    private static int phase() {
        int tick=enabled() ? (int)((long)(System.nanoTime()*5.12e-7)&8191) : 0;
        // 13 bits at 512 steps per second leave three bits for the palette.
        return (Transit.THEME<<21) | (tick<<8) | Transit.WALL;
    }

    // Integer UVs locate the group on the wallpaper, fractional UVs define
    // its rounded rectangle. Alpha carries its height relative to the window.
    public static void glass(GuiGraphicsExtractor g,int x,int y,int w,int h,int viewW,int viewH) {
        if(w<=0 || h<=0 || viewH<=0)return;
        Tide.plate(g,x,y,w,h,Tide.tint(0xd007090e,Tide.accent,.035f));
    }

    private static RenderPipeline shader(String name) {
        return RenderPipeline.builder(GuiPipeline.kumare$textured())
            .withLocation(Identifier.fromNamespaceAndPath("kumare","pipeline/"+name))
            .withFragmentShader(Identifier.fromNamespaceAndPath("kumare",name)).build();
    }

    private static final int SHORE=227;
    public static final Lake SCENE=new Lake();
    private long previous;
    private float unit, originX, originY;
    private static final int W=670, H=377;
    private final double[] started={-10,-10,-10,-10}, dropX=new double[4], dropY=new double[4];
    private int next;
    private float lookX,lookY;
    private double time;

    // One simulation for the world list and server list. Time away from
    // these screens must not skip the whole scene or restart a flock in flight.
    public void backdrop(GuiGraphicsExtractor g,int w,int h,int mx,int my) {
        long now=System.nanoTime();
        double dt=enabled() && previous!=0 ? min(.1,(now-previous)*1e-9) : 0;
        previous=now;
        unit=max(w/(float)W,h/(float)H);
        originX=(w-W*unit)*.5f;
        originY=(h-H*unit)*.5f;
        g.pose().pushMatrix();
        g.pose().translate(originX,originY).scale(unit,unit);
        g.pose().translate(0,-24);
        draw(g,HERO,0,W,time+dt,dt,(mx-originX)/unit,(my-originY)/unit+24);
        g.pose().popMatrix();
    }

    public void touch(double px,double py) {
        if(unit<=0 || !enabled()) return;
        double x=(px-originX)/unit, y=(py-originY)/unit+24;
        if (WATER==0 || x<2 || x>W-2 || y<SHORE || y>392) return;
        MenuAudio.splash();
        started[next]=time;
        dropX[next]=x/W;
        dropY[next]=y;
        next=(next+1)%started.length;
    }

    private final double[] wakeX=new double[8], wakeY=new double[8], wakeTime=new double[8];
    private int wakeIndex;
    private float lastX, lastY;
    private double lastWake;

    // A quick brush across the lake leaves a short line of silent capillary waves.
    private void wake(GuiGraphicsExtractor g,float mx,float my,double dt) {
        if (WATER==0 || !enabled()) return;
        double distance=hypot(mx-lastX,my-lastY);
        if (dt>0 && my>SHORE+2 && my<393 && time-lastWake>.068 && distance>6) {
            lastX=mx;
            lastY=my;
            lastWake=time;
            if (distance<100) {
                wakeTime[wakeIndex]=time;
                wakeX[wakeIndex]=mx;
                wakeY[wakeIndex]=my;
                wakeIndex=(wakeIndex+1)%wakeX.length;
            }
        }
        for (int i=0;i<wakeTime.length;i++) {
            double age=time-wakeTime[i];
            if (wakeTime[i]==0 || age<0 || age>.72) continue;
            double size=3+31*ease(age/.82);
            layer(g,RIPPLE,wakeX[i],wakeY[i],size,size*(.12+.001*(wakeY[i]-SHORE)),.37*pow(1-age/.72,2));
        }
    }

    public void draw(GuiGraphicsExtractor g, Identifier hero, int x, int span, double t, double dt, float mx, float my) {
        time=t;
        lookX=follow(lookX,clamp((mx-x)/span-.5f,-.5f,.5f),2.7,dt);
        lookY=follow(lookY,clamp((my-210)/377f,-.5f,.5f),2.7,dt);
        double wave=t*WATER;
        // Keep the distant light source fixed. Only the near mist and insects
        // follow the viewpoint. The passing cloud also dims the reflection.
        double sky=x+span*.715, cy=101;
        double drift=sin(.082*t-.54);
        double light=Motion.MIST ? transmission(.5-191*drift/420) : 1;
        // The quad's normalized RGB carries a 16-bit phase and cloud transmission.
        // Keep alpha opaque so batching and alpha culling see an ordinary GUI quad.
        int tick=(int)(wave*512)&65535;
        int data=0xFF000000 | (tick<<8) | (int)round(255*light);
        g.blit(LAKE,hero,x,24,0f,0f,span,377,span,377,data);
        for(int i=0;i<started.length;i++) {
            double age=t-started[i];
            if(age>0 && age<2.26) wavefront(g,hero,x,span,dropX[i],dropY[i],age,data);
        }
        wake(g,mx,my,dt);
        atmosphere(g,x,span,sky,cy,drift,light);
        birds(g,x,span,tick);
        if(SPECKS) fireflies(g,x,span,wave,mx,my,dt);
        for(int i=0;i<started.length;i++) {
            double age=t-started[i];
            if(age>=0 && age<=.88) impact(g,x+span*dropX[i],dropY[i],age);
        }
    }

    // Redraw only the disturbed patch. The integer part of each UV gives the
    // impact centre in scene pixels, the fractional part samples the panorama.
    // The alpha byte encodes the wave's age (255 is the undisturbed pass).
    private static void wavefront(GuiGraphicsExtractor g,Identifier hero,int x,int span,
                                  double u,double y,double age,int data) {
        int cx=(int)round(u*span), cy=(int)round(y)-24;
        double depth=clamp((y-SHORE)/167,0,1);
        int rx=(int)ceil((28+38*depth)*age/(1+.24*age))+10;
        int ry=(int)ceil(rx*(.105+.205*depth))+2;
        int left=max(0,cx-rx), top=max(SHORE-24,cy-ry);
        int w=min(span,cx+rx)-left, h=min(377,cy+ry)-top;
        int life=1+(int)round(age*253/2.26);
        g.blit(LAKE,hero,x+left,24+top,cx*span+left,cy*377+top,w,h,span,377,
               (data&0xFFFFFF) | (life<<24));
    }

    // Express the moon in the moving cloud's local UV space. The fragment
    // shader traces the light through the density map towards this point.
    private static void cloud(GuiGraphicsExtractor g,double cx,double cy,int w,int h,
                              double moonX,double moonY,double transmission,double opacity) {
        int u=(int)round(255*clamp(.5+(moonX-cx)/w,0,1));
        int v=(int)round(255*clamp(.5+(moonY-cy)/h,0,1));
        int data=(alpha(opacity)&0xFF000000) | (u<<16) | (v<<8) | (int)round(255*transmission);
        g.pose().pushMatrix();
        g.pose().translate((float)(cx-w*.5),(float)(cy-h*.5));
        g.blit(CLOUD,CLOUDS,0,0,0f,0f,w,h,w,h,data);
        g.pose().popMatrix();
    }

    private static double transmission(double u) {
        float[] profile=CloudProfile.LIGHT;
        double index=clamp(u,0,1)*(profile.length-1);
        int i=min(profile.length-2,(int)index);
        return profile[i]+(profile[i+1]-profile[i])*(index-i);
    }

    private void haze(GuiGraphicsExtractor g,double cx,double cy,double w,double h,double opacity,int seed) {
        int phase=(int)(time*512+seed*9709)&65535;
        int data=(alpha(opacity)&0xFF000000) | (phase<<8);
        g.pose().pushMatrix();
        g.pose().translate((float)cx,(float)cy).scale((float)w/128,(float)h/128);
        g.blit(MIST,FOG,-64,-64,0f,0f,128,128,128,128,data);
        g.pose().popMatrix();
    }

    private void atmosphere(GuiGraphicsExtractor g,int x,int span,double sky,double cy,double drift,double light) {
        double t=time;
        if(Motion.MIST) {
            layer(g,CLOUDS,x+span*.31+46*sin(t*.06),73,span*.71,129,.19,SILVER);
            cloud(g,sky+53*sin(.055*t),cy-5,510,170,sky,cy,light,.73);
        }
        layer(g,HALO,sky,cy,218,191,.24*light,SILVER);
        layer(g,HALO,sky,cy,88,88,.59*light,0xEAEAEA);
        layer(g,SHAFT,sky-9+2*sin(.16*t),cy+57,285,122,.17*light,SILVER);
        layer(g,MOON,sky,cy,27,27,.99,0xFDFDFD);
        layer(g,HALO,sky,cy,52,52,.57*light,0xF6F6F6);
        if(!Motion.MIST) return;
        cloud(g,sky+191*drift,cy+12,420,140,sky,cy,light,.57);
        haze(g,sky+26+127*drift,cy+20,331,41,.16,7);
        // Low haze behind the trees moves slower than the wisps over the lake.
        for(int i=0;i<3;i++) {
            double cx=x+span*(.16+.34*i)+24*sin(.095*t+2*i)+lookX*3;
            haze(g,cx,193+4*cos(.18*t+i*3),span*.54,47,.103,i);
            haze(g,cx+30*sin(.13*t+1.6*i)+lookX*8,217+2*i+lookY*3,span*.41,22+i*3,.14,i+3);
        }
        haze(g,sky+32*sin(t*.09),SHORE,span*.78,34,.095*light,8);
        haze(g,x+span*.31+57*sin(.113*t)+lookX*14,237+lookY*4,span*.64,23,.09,9);
    }

    // Delay along the route, height offset, apparent span, viewing angle.
    // The distant group crosses between the faster, closer passes.
    private static final double[][] FLOCKMATES={
        {0,0,31,1}, {.58,-15,25,2}, {.97,11,34,0}, {1.64,-5,26,1}, {2.16,-21,23,2},
        {0,0,15,2}, {.70,8,17,1}, {1.48,-4,14,2}, {1.89,10,16,1}
    };

    private void birds(GuiGraphicsExtractor g,int x,int span,int tick) {
        for(int i=FLOCKMATES.length-1;i>=0;i--) {
            double[] bird=FLOCKMATES[i];
            boolean far=i>=5;
            double period=far?24.3:18.8;
            double elapsed=(time+(far?17.9:4.85)-bird[0])%period;
            double track=elapsed/(far?16.8:11.2);
            if(track>1) continue;
            // Project a receding or approaching flight path. Speed and apparent
            // size change together. Entry and exit are outside the visible sky.
            double distance=far?.94+.24*track:1.28-.36*track;
            double progress=track*(far?1.18:.92)/distance;
            double px=x+span*(1.14*progress-.07)+3*sin(time*.83+i*3.1);
            double size=bird[2]/distance;
            double bend=TAU*progress+.21*sin(time*.59+i);
            double course=far ? 86+17*sin(bend+.38) : 113-23*sin(PI*progress)+7*cos(2*bend);
            double py=course+bird[1]+3.1*sin(.91*time+i*1.72)+1.4*sin(time*1.57+i);

            // Finish a whole number of beats, then glide. The first and last
            // cycles in the atlas blend the wing joints into the resting pose.
            int beats=3+(i*7)%4;
            double tempo=2.34+.16*((i*3)%5);
            double clock=(time*tempo+i*2.39+.10*sin(time*1.21+i))%(beats+3.1+.44*(i%3));
            int cycle=(int)clock;
            int frame=0;
            if(cycle<beats) {
                int sequence=cycle==0?0:cycle==beats-1?2:1;
                frame=sequence*32+(int)((clock-cycle)*32);
                py+=.032*size*sin(TAU*clock-.25)*smooth(clock*3)*smooth((beats-clock)*3);
            }
            int index=96*(int)bird[3]+frame;
            double bank=.16*sin(bend+.65)+.08*sin(.99*time+i*3.2);
            double light=exp(-pow((px-x-span*.715)/66,2)-pow((py-101)/53,2));
            double opacity=(far?.49:.81)+.15*light;
            bird(g,index,px,py,size,bank,alpha(opacity));
            if(!far) {
                int reflection=(alpha(.18+.21*light)&0xFF000000) | tick;
                bird(g,index,px,2*SHORE-py,size,-bank,reflection);
            }
        }
    }

    private static void bird(GuiGraphicsExtractor g,int index,double x,double y,double size,double bank,int data) {
        g.pose().pushMatrix();
        g.pose().translate((float)x,(float)y).rotate((float)bank);
        g.pose().scale((float)size/80,(float)size/80);
        g.blit(FLIGHT,FLOCK,-40,-40,(index%16)*80f,(index/16)*80f,80,80,1280,1440,data);
        g.pose().popMatrix();
    }

    private final float[] driftX=new float[33], driftY=new float[33];
    private void fireflies(GuiGraphicsExtractor g,int x,int span,double wave,float mx,float my,double dt) {
        for(int i=0;i<driftX.length;i++) {
            double depth=.15+.85*((i*23)%37)/37.0;
            double p=time*(.48+.034*(i%7))+i*3.89+.31*sin(.91*time+i);
            double gust=sin(.37*time+depth*4)+.44*sin(.83*time+i*3.5);
            double xx=x+span*(.055+.89*((i*43)%97)/97.0)+depth*(13*sin(p)+5*cos(2.4*p)+7*gust+lookX*17);
            double waterline=SHORE+depth*depth*66+4*sin(1.71*p);
            double altitude=max(3,10+53*(.5+.5*cos(i*4.9))+9*sin(1.34*p)+3*cos(2.77*p));
            double yy=waterline-altitude+depth*lookY*9;
            double dx=xx-mx, dy=yy-my;
            float push=1-smooth(hypot(dx,dy)/57);
            driftX[i]=follow(driftX[i],(float)dx*push*1.6f,5,dt);
            driftY[i]=follow(driftY[i],(float)dy*push*1.6f,5,dt);
            xx+=driftX[i];
            yy+=driftY[i];
            // A quick rise and a longer afterglow, occasionally a second flash.
            double phase=(time*(.21+.027*(i%6))+i*.618+.04*sin(p*2.7))%1;
            double pulse=smooth(phase*9)*(1-smooth((phase-.12)*2.65));
            if(i%3==0) pulse+=.57*smooth((phase-.49)*13)*(1-smooth((phase-.57)*4.4));
            double bright=pulse*(.40+.60*depth)*(.86+.14*sin(time*.78+i));
            if(bright<.025) continue;
            double size=1+depth*1.25;
            layer(g,HALO,xx,yy,11*size,11*size,.44*bright,GLOW);
            layer(g,HALO,xx,yy,1.8*size,1.55*size,bright,0xFFFFFF);
            double reflected=2*waterline-yy;
            double bounce=bright*(1-smooth((altitude-19)/43));
            for(int j=0;j<4 && bounce>.025;j++) {
                double flicker=sin(3*wave+i+j*2+.7*cos(wave*2.3+j));
                double offset=(j-1.5)*(1.2+1.3*depth);
                layer(g,HALO,xx+flicker*(1+depth),reflected+offset,
                      (5+3*j)*(1+.22*flicker),1.6,bounce*(.25+.17*flicker),GLOW);
            }
        }
    }

    private static void impact(GuiGraphicsExtractor g,double x,double y,double age) {
        double depth=clamp((y-SHORE)/167,0,1);
        double perspective=.105+.205*depth;
        double speed=28+38*depth;
        layer(g,HALO,x,y,18+age*18,5,exp(-8*age)*.85);
        for(int j=0;j<11;j++) {
            double angle=j*2.4;
            double vx=cos(angle)*speed*(.45+.31*sin(j*7.9));
            double vz=sin(angle)*speed*.57*perspective;
            double vy=(.56+.44*depth)*(104+43*sin(j*4.71+.1));
            double height=age*(vy-183*age);
            if(height>0) {
                double xx=x+vx*age, yy=y+vz*age;
                layer(g,HALO,xx,yy-height,2.1,2.2+abs(vy-366*age)*.021,.98);
                layer(g,HALO,xx,yy+height,4,1.5,.23);
            } else {
                double since=age-vy/183;
                if(since<.24) {
                    double w=since*speed;
                    layer(g,RIPPLE,x+vx*vy/183,y+vz*vy/183,w,w*perspective,.58*(1-since/.24));
                }
            }
        }
    }
}
