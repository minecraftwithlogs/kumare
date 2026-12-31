// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
package kumare.mixin;

import kumare.Submenus;
import kumare.Motion;
import net.minecraft.client.gui.screens.options.OptionsScreen;
import org.spongepowered.asm.mixin.Unique;
import kumare.Ui;
import kumare.English;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.components.AbstractSliderButton;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.*;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(value=AbstractSliderButton.class,remap=false,priority=500)
abstract class MenuSlider {
    @Shadow protected double value;
    @Unique private long kumare$last,kumare$changed;
    @Unique private int kumare$step=-1;
    @Unique private float kumare$light;

    @Inject(method="extractWidgetRenderState",at=@At("HEAD"),cancellable=true)
    private void kumare$slider(GuiGraphicsExtractor g,int mx,int my,float delta,CallbackInfo ci){
        var page=Submenus.current();
        if(page==null)return;
        var b=(AbstractSliderButton)(Object)this;
        int x=b.getX(), y=b.getY(), w=b.getWidth(), h=b.getHeight();
        if(w<40||h<14)return;
        boolean hot=b.active&&(b.isMouseOver(mx,my)||b.isFocused());
        long now=System.nanoTime();
        boolean moving=Motion.enabled();
        double fraction=Math.clamp(value,0,1);
        int step=(int)Math.round(fraction*24);
        if(hot && kumare$step>=0 && step!=kumare$step){
            kumare.MenuAudio.step(fraction);
            kumare$changed=now;
        }
        kumare$step=step;
        kumare$light=moving?Motion.follow(kumare$light,hot?1:0,18,Math.min(.1,(now-kumare$last)*1e-9)):hot?1:0;
        kumare$last=now;
        double pulse=moving && kumare$changed!=0?1-Motion.ease((now-kumare$changed)/190_000_000.):0;
        if(page instanceof OptionsScreen && h>=18){
            kumare.Tide.plate(g,x,y,w,h,Motion.alpha(.10+.11*kumare$light));
            int pad=Math.max(7,h/3),track=w-pad*2,cy=y+h-Math.max(4,h/4);
            int amount=(int)Math.round(Math.clamp(value,0,1)*track);
            int knob=(int)Math.round(Math.min(10,h*.25f)+kumare$light*2+2*pulse);
            Ui.label(page,g,English.label(b.getMessage()),x+pad,y+h/3,Math.min(14,h*.43f),track,Ui.WHITE,false);
            kumare.Tide.plate(g,x+pad,cy-1,track,2,0x44FFFFFF);
            if(amount>0)kumare.Tide.plate(g,x+pad,cy-1,amount,2,kumare.Tide.accent);
            Motion.layer(g,Motion.HALO,x+pad+amount,cy,knob*3,knob*3,.32*kumare$light+.34*pulse);
            kumare.Tide.plate(g,x+pad+amount-knob/2,cy-knob/2,knob,knob,kumare.Tide.accent);
            ci.cancel();
            return;
        }
        kumare.Tide.plate(g,x,y,w,h,hot?0x38FFFFFF:0x19FFFFFF);
        int amount=(int)Math.round(Math.clamp(value,0,1)*w);
        if(amount>0)kumare.Tide.plate(g,x,y,amount,h,kumare.Tide.tint(0xff171821,kumare.Tide.accent,hot?.49f:.32f));
        if(kumare$light>.01){
            int thumb=x+Math.clamp(amount,4,w-4);
            Motion.layer(g,Motion.HALO,thumb,y+h*.5,h*1.6,h,.22*kumare$light+.28*pulse);
            kumare.Tide.plate(g,thumb-1,y+h-4,3,2,Motion.alpha(kumare$light));
        }
        Ui.label(page,g,English.label(b.getMessage()),x+w/2,y+h/2,Math.min(11,h/2f),w-10,b.active?Ui.WHITE:0xFFAAAAAA,true);
        ci.cancel();
    }
}
