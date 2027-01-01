// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
package kumare.mixin;

import kumare.Lake;
import kumare.Motion;
import kumare.OptionsLayout;
import kumare.Ui;
import java.util.ArrayList;
import java.util.Comparator;
import net.minecraft.client.gui.components.AbstractSliderButton;
import net.minecraft.client.gui.screens.options.OptionsScreen;
import net.minecraft.client.gui.screens.options.OptionsSubScreen;
import net.minecraft.network.chat.contents.TranslatableContents;
import org.spongepowered.asm.mixin.Unique;
import net.minecraft.client.gui.components.AbstractWidget;
import net.minecraft.client.gui.components.Button;
import net.minecraft.client.gui.screens.ConnectScreen;
import kumare.Submenus;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.screens.Screen;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.*;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(value=Screen.class, remap=false, priority=500)
abstract class MenuBackground {
    @Unique private final ArrayList<AbstractWidget> kumare$controls=new ArrayList<>();
    @Unique private static final Comparator<AbstractWidget> kumare$order=Comparator.comparingInt(AbstractWidget::getY).thenComparingInt(AbstractWidget::getX);
    @Unique private OptionsLayout kumare$layout;
    @Unique private int kumare$lastW,kumare$lastH;
    @Unique private long kumare$opened,kumare$lastFrame;

    @Unique private void kumare$options(Screen page,GuiGraphicsExtractor g){
        var items=kumare$controls;
        items.clear();
        AbstractWidget done=null;
        for(var child:page.children()){
            if(!(child instanceof AbstractWidget b) || !b.visible ||
               !(b instanceof Button || b instanceof AbstractSliderButton))continue;
            if(b.getMessage().getContents() instanceof TranslatableContents t && t.getKey().equals("gui.done"))
                done=b;
            else items.add(b);
        }
        if(items.isEmpty() || done==null)return;
        // A rebuild or resize restores Minecraft's positions. Sort by visual row,
        // since some versions visit the footer before the grid.
        for(int i=1;i<items.size();i++){
            if(kumare$order.compare(items.get(i-1),items.get(i))>0){items.sort(kumare$order);break;}
        }
        if(kumare$layout==null || kumare$lastW!=page.width || kumare$lastH!=page.height ||
           kumare$layout.rows!=(items.size()+1)/2){
            kumare$lastW=page.width;
            kumare$lastH=page.height;
            kumare$layout=new OptionsLayout(page.width,page.height,items.size());
        }
        var box=kumare$layout;
        if(box.row<14 || box.cell<65)return;
        long now=System.nanoTime();
        if(now-kumare$lastFrame>450_000_000L || kumare$opened==0){
            kumare$opened=now;
            kumare.MenuAudio.panel();
        }
        kumare$lastFrame=now;
        double age=(now-kumare$opened)*1e-6;
        int shift=Motion.enabled()?Math.round(Math.min(12,box.top)*(1-Motion.ease(age/270))):0;
        Lake.glass(g,box.left,box.top+shift,box.span,box.high,page.width,page.height);
        int x=box.left+box.pad,cy=box.top+box.pad+box.header/2-box.gap/2+shift;
        int size=Math.min(24,box.header*2/3);
        double enter=Motion.enabled()?Motion.settle(age/430):1;
        Motion.pivot(g,x+size/2,cy,.68+.32*enter,(enter-1)*1.25);
        Ui.icon(g,8,x+size/2,cy,size,kumare.Tide.accent);
        g.pose().popMatrix();
        if(Motion.enabled() && age<640){
            double t=Motion.smooth(age/640);
            Motion.layer(g,Motion.HALO,x+box.cell*1.9*t,cy,box.cell*.55,box.header,.20*Math.sin(Math.PI*t));
        }
        Ui.label(page,g,kumare.English.label(page.getTitle()),x+size+box.gap,cy,size,box.cell,Ui.WHITE,false);
        int word=Math.min(17,box.header/2);
        Ui.label(page,g,"kumare",box.left+box.span-box.pad-Ui.labelWidth(page,"kumare",word),cy,
                 word,box.cell/2,kumare.Transit.tone(0xFFDDDDDD),false);
        for(int i=0;i<items.size();i++){
            int span=i==items.size()-1 && i%2==0?2*box.cell+box.gap:box.cell;
            kumare$placeOption(items.get(i),span,box.row,box.colX(i),box.rowY(i)+shift);
        }
        kumare$placeOption(done,2*box.cell+box.gap,box.row,x,box.rowY(2*box.rows)+shift);
    }

    @Unique private static void kumare$placeOption(AbstractWidget b,int w,int h,int x,int y){
        if(b.getX()!=x || b.getY()!=y || b.getWidth()!=w || b.getHeight()!=h)b.setRectangle(w,h,x,y);
    }

    @Inject(method="extractBackground", at=@At("HEAD"), cancellable=true)
    private void kumare$backdrop(GuiGraphicsExtractor g,int mx,int my,float delta,CallbackInfo ci) {
        Screen page=Submenus.current();
        if ((Object)this!=page) return;
        if(page instanceof ConnectScreen) kumare.Transit.scene(page,g);
        else if(Submenus.transit(page)) kumare.Transit.backdrop(page,g);
        else {
            Lake.silk(g,page.width,page.height,mx,my);
            if(page instanceof OptionsScreen) kumare$options(page,g);
            else if(!Submenus.browser(page)){
                int l=page.width,r=0,t=page.height,b=0;
                for(var child:page.children())if(child instanceof AbstractWidget widget &&
                        widget instanceof Button && widget.visible){
                    if(page instanceof OptionsSubScreen && widget.getY()<page.height-46)continue;
                    l=Math.min(l,widget.getX());
                    r=Math.max(r,widget.getX()+widget.getWidth());
                    t=Math.min(t,widget.getY());
                    b=Math.max(b,widget.getY()+widget.getHeight());
                }
                if(r>l && b>t) Lake.glass(g,l-6,t-5,r-l+12,b-t+10,page.width,page.height);
            }
        }
        ci.cancel();
    }
}
