// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
package kumare.mixin;

import kumare.BrowserLayout;
import kumare.Motion;
import kumare.MenuAudio;
import kumare.Submenus;
import kumare.Ui;
import kumare.Lake;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.components.AbstractSelectionList;
import net.minecraft.client.gui.components.AbstractWidget;
import net.minecraft.client.gui.components.EditBox;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.client.gui.screens.multiplayer.JoinMultiplayerScreen;
import net.minecraft.client.gui.screens.worldselection.SelectWorldScreen;
import net.minecraft.client.input.MouseButtonEvent;
import net.minecraft.network.chat.Component;
import net.minecraft.network.chat.contents.TranslatableContents;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Unique;

@Mixin(value={JoinMultiplayerScreen.class,SelectWorldScreen.class}, remap=false)
abstract class BrowserScreen extends Screen {
    protected BrowserScreen(Component title) { super(title); }

    @Unique private float kumare$offset;
    @Unique private long kumare$opened,kumare$lastFrame;
    @Unique private BrowserLayout kumare$layout;
    @Unique private int kumare$w, kumare$h, kumare$count, kumare$maxWorlds;

    @Unique private static void kumare$bounds(AbstractWidget b,int w,int h,int x,int y){
        if(b.getX()!=x||b.getY()!=y||b.getWidth()!=w||b.getHeight()!=h)b.setRectangle(w,h,x,y);
    }

    @Unique private void kumare$place(AbstractWidget widget,BrowserLayout layout) {
        if (widget instanceof AbstractSelectionList<?> list) {
            int w=layout.span+16, x=layout.left-8;
            if (list.getX()!=x || list.getY()!=layout.listTop || list.getWidth()!=w ||
                    list.getHeight()!=layout.listHeight)
                list.updateSizeAndPosition(w,layout.listHeight,x,layout.listTop);
            return;
        }
        if (widget instanceof EditBox && layout.worlds) {
            if (widget.getX()!=layout.left || widget.getY()!=layout.top+39 ||
                    widget.getWidth()!=layout.span || widget.getHeight()!=22)
                kumare$bounds(widget,layout.span,22,layout.left,layout.top+39);
            return;
        }
        String key=widget.getMessage().getContents() instanceof TranslatableContents t ? t.getKey() : "";
        if (!layout.worlds && (key.startsWith("opsec.") || widget.getMessage().getString().equalsIgnoreCase("OpSec"))) {
            kumare$bounds(widget,54,22,layout.left+layout.span-126,layout.top+5);
            return;
        }
        if (key.equals("gui.via_button")) {
            kumare$bounds(widget,66,22,layout.left+layout.span-66,layout.top+5);
            return;
        }
        int index=switch (key) {
            case "selectWorld.select","selectWorld.upgrade_and_play","selectServer.select" -> 0;
            case "selectWorld.create","selectServer.direct" -> 1;
            case "selectServer.add" -> 2;
            case "selectWorld.edit","selectServer.edit" -> 3;
            case "selectWorld.delete","selectServer.delete" -> 4;
            case "selectWorld.recreate","selectServer.refresh" -> 5;
            case "gui.back","gui.cancel" -> 6;
            default -> -1;
        };
        if (index<0) return;
        boolean main=index<3;
        int count=main ? (layout.worlds?2:3) : 4;
        int col=main ? index : index-3;
        kumare$bounds(widget,layout.size(col,count),main?26:22,layout.start(col,count),main?layout.actions:layout.tools);
    }

    @Override public void extractRenderState(GuiGraphicsExtractor g,int mx,int my,float delta) {
        if (Submenus.current()!=this) {
            kumare$offset=0;
            super.extractRenderState(g,mx,my,delta);
            return;
        }
        int rows=0;
        for (var child:children()) {
            if (child instanceof AbstractSelectionList<?> list) rows=list.children().size();
        }
        // Filtering worlds must not move the search field under the pointer.
        if (Submenus.worlds(this)) rows=kumare$maxWorlds=Math.max(rows,kumare$maxWorlds);
        if (kumare$layout==null || width!=kumare$w || height!=kumare$h || rows!=kumare$count) {
            kumare$layout=new BrowserLayout(width,height,Submenus.worlds(this),rows);
            kumare$w=width;
            kumare$h=height;
            kumare$count=rows;
        }
        var layout=kumare$layout;
        for (var child:children()) {
            if (child instanceof AbstractWidget widget) kumare$place(widget,layout);
        }
        long now=System.nanoTime();
        if (kumare$opened==0 || now-kumare$lastFrame>450_000_000L) {
            kumare$opened=now;
            MenuAudio.open();
        }
        kumare$lastFrame=now;
        float enter=Motion.enabled() ? Motion.settle((now-kumare$opened)/380_000_000.0) : 1;
        kumare$offset=-Math.min(24,layout.left-2)*(1-enter);
        g.pose().pushMatrix();
        g.pose().translate(kumare$offset,0);
        try {
            Lake.glass(g,layout.left-6,layout.actions-5,layout.span+12,64,width,height);
            if(!layout.worlds){
                int first=layout.left+layout.span;
                for(var child:children())if(child instanceof AbstractWidget button && button.visible
                        && button.getY()==layout.top+5)first=Math.min(first,button.getX());
                if(first<layout.left+layout.span)
                    Lake.glass(g,first-5,layout.top,layout.left+layout.span-first+10,32,width,height);
            }
            int cy=layout.top+16;
            Ui.icon(g,layout.worlds?15:1,layout.left+12,cy,23,kumare.Tide.accent);
            Ui.label(this,g,layout.worlds?"Select World":"Multiplayer",layout.left+31,cy,20,
                     layout.span-(layout.worlds?32:164),Ui.WHITE,false);
            super.extractRenderState(g,(int)Math.floor(mx-kumare$offset),my,delta);
        } finally {
            g.pose().popMatrix();
        }
    }

    // Only the entrance animation shifts input. Minecraft already scaled the event.
    @Unique private MouseButtonEvent kumare$local(MouseButtonEvent click) {
        return kumare$offset==0 ? click : new MouseButtonEvent(click.x()-kumare$offset,click.y(),click.buttonInfo());
    }

    @Override public boolean mouseClicked(MouseButtonEvent click,boolean twice) {
        if(click.button()==com.mojang.blaze3d.platform.InputConstants.MOUSE_BUTTON_LEFT) Lake.press(click.x(),click.y(),width,height);
        return super.mouseClicked(kumare$local(click),twice);
    }

    @Override public boolean mouseReleased(MouseButtonEvent click) {
        return super.mouseReleased(kumare$local(click));
    }

    @Override public boolean mouseDragged(MouseButtonEvent click,double dx,double dy) {
        return super.mouseDragged(kumare$local(click),dx,dy);
    }

    @Override public boolean mouseScrolled(double x,double y,double dx,double dy) {
        return super.mouseScrolled(x-kumare$offset,y,dx,dy);
    }
}
