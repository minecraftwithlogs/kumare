// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
package kumare.mixin;

import kumare.Motion;
import net.minecraft.client.gui.screens.options.OptionsScreen;
import net.minecraft.client.gui.screens.options.OptionsSubScreen;
import net.minecraft.client.gui.screens.ConnectScreen;
import kumare.MenuAudio;
import net.minecraft.network.chat.contents.TranslatableContents;
import kumare.Submenus;
import org.spongepowered.asm.mixin.Unique;
import kumare.Ui;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.components.Button;
import net.minecraft.client.gui.components.CycleButton;
import net.minecraft.client.gui.components.ImageButton;
import net.minecraft.client.gui.components.AbstractWidget;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.*;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(value={Button.Plain.class,ImageButton.class,CycleButton.class}, remap=false, priority=500)
abstract class MenuButton {
    @Unique private long kumare$previous,kumare$entered;
    @Unique private float kumare$hover;
    @Unique private long kumare$changed,kumare$born;
    @Unique private String kumare$choice;
    @Unique private boolean kumare$hot;

    @Inject(method="extractContents", at=@At("HEAD"), cancellable=true)
    private void kumare$button(GuiGraphicsExtractor g, int mx, int my, float delta, CallbackInfo ci) {
        var page=Submenus.current();
        if (page==null) return;
        var b=(AbstractWidget)(Object)this;
        // Keep Cancel in the keyboard focus order even when hidden.
        if(page instanceof ConnectScreen && my<page.height-52 && !b.isFocused()){
            ci.cancel();
            return;
        }
        int x=b.getX(), y=b.getY(), w=b.getWidth(), h=b.getHeight();
        String key=b.getMessage().getContents() instanceof TranslatableContents t ? t.getKey() : "";
        boolean via=key.equals("gui.via_button") || b.getMessage().getString().equals("VIA");
        if (b instanceof ImageButton && !via) return;
        if (b.getMessage().getString().isBlank()) return;
        if ((w<38 && !via) || w<16 || h<14) return;
        boolean options=page instanceof OptionsScreen;
        boolean finish=(options || page instanceof OptionsSubScreen) && key.equals("gui.done");
        boolean primary=finish || key.equals("selectWorld.select") || key.equals("selectServer.select")
                     || key.equals("selectWorld.upgrade_and_play") || key.equals("selectWorld.create") && !Submenus.browser(page);
        if (Submenus.browser(page) && (key.equals("selectWorld.create") || key.equals("selectServer.add"))) {
            primary=true;
            for (var widget:page.children()) {
                if (widget instanceof AbstractWidget other && other.active &&
                    other.getMessage().getContents() instanceof TranslatableContents message &&
                    (message.getKey().equals("selectWorld.select") || message.getKey().equals("selectWorld.upgrade_and_play") ||
                     message.getKey().equals("selectServer.select"))) primary=false;
            }
        }
        boolean hot=b.active && (b.isMouseOver(mx,my) || b.isFocused());
        long now=System.nanoTime();
        if(kumare$born==0)kumare$born=now;
        if(b instanceof CycleButton<?>){
            String current=b.getMessage().getString();
            if(hot && kumare$choice!=null && !current.equals(kumare$choice)){
                kumare$changed=now;
                MenuAudio.toggle();
            }
            kumare$choice=current;
        }
        double dt=Math.min(.1,(now-kumare$previous)*1e-9);
        if (hot && !kumare$hot) {
            kumare$entered=now;
            if (kumare$previous!=0) MenuAudio.hover();
        }
        kumare$hot=hot;
        kumare$previous=now;
        kumare$hover=Motion.enabled() ? Motion.follow(kumare$hover,hot?1:0,18,dt) : hot?1:0;
        float k=kumare$hover;
        if(page instanceof kumare.ModManager && b.active){
            String action=b.getMessage().getString();
            primary=action.equals("Back") || action.equals("Confirm removal");
        }
        float lift=Motion.enabled()?k:0;
        double delay=options?Math.min(.135,.12*y/Math.max(1,page.height)+(x>page.width/2?.017:0)):0;
        double reveal=Motion.enabled()?Motion.settle(((now-kumare$born)*1e-9-delay)/.26):1;
        double pulse=Motion.enabled() && kumare$changed!=0?1-Motion.ease((now-kumare$changed)/260_000_000.):0;
        Motion.pivot(g,x+w*.5,y+h*.5,(.945+.055*reveal)*(1+lift*Math.min(.024,3.0/w)-.04*pulse),0);
        g.pose().translate(0,-.7f*lift);
        kumare.Tide.plate(g,x,y,w,h,kumare.Tide.surface(b.active,primary,k));
        if(pulse>0)kumare.Tide.plate(g,x,y,w,h,Motion.alpha(.22*pulse));
        if(hot && lift>0){
            float sweep=Motion.smooth((now-kumare$entered)/420_000_000.);
            if(sweep<1) Motion.layer(g,Motion.HALO,x+w*(.14+.72*sweep),y+h*.5,
                .45*w,h,.28*Math.sin(Math.PI*sweep));
        }
        int color=!b.active ? 0xFF929292 : primary ? 0xFF101010 : Motion.gray(231+24*k);
        String name=via && w>=64 ? "ViaVersion" : kumare.English.label(b.getMessage());
        if(options && !finish){
            int symbol=switch(key){
                case "options.skinCustomisation" -> 0;
                case "options.sounds" -> 24;
                case "options.video" -> 25;
                case "options.controls" -> 26;
                case "options.language" -> 6;
                case "options.chat" -> 27;
                case "options.resourcepack" -> 13;
                case "options.accessibility" -> 7;
                case "options.telemetry" -> 28;
                case "options.credits_and_attribution" -> 12;
                case "options.online" -> 15;
                default -> 31;
            };
            int side=Math.min(21,h*3/5), inset=Math.max(6,h/3);
            int start=inset+side+Math.max(4,h/5);
            int end=inset+side;
            double bounce=lift*Math.sin(Math.PI*Motion.smooth((now-kumare$entered)/360_000_000.));
            Motion.pivot(g,x+inset+side/2,y+h/2,1+.11*lift+.10*bounce,(symbol==24?.20:-.16)*bounce);
            Ui.icon(g,symbol,x+inset+side/2,y+h/2,side,color);
            g.pose().popMatrix();
            if(b.active)Ui.icon(g,29,x+w-inset-side/2+Math.round(k*2),y+h/2,side,Motion.alpha(.52+.48*k));
            Ui.label(page,g,name.replaceFirst("(?:[.]{3}|…)$",""),x+start,y+h/2,Math.min(15,h*.48f),w-start-end,color,false);
            if(hot && lift>0)Motion.layer(g,Motion.HALO,Math.clamp(mx,x+side,x+w-side),y+h*.5,side*4,h,.15*k);
        }else{
            Ui.label(page,g,name,x+w/2,y+h/2,finish?Math.min(16,h*.52f):Math.min(11,h/2f),w-10,color,true);
        }
        g.pose().popMatrix();
        ci.cancel();
    }
}
