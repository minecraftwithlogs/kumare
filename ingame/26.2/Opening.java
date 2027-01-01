// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
// Modified intro: show the loaded client combination.
package kumare;
import net.fabricmc.loader.api.FabricLoader;
import net.minecraft.client.renderer.RenderPipelines;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.resources.Identifier;
import static java.lang.Math.*;
import static kumare.Ui.*;

public final class Opening {
    private static boolean larp(String name){
        String key=name.replaceAll("[ _.-]","");
        return key.equalsIgnoreCase("larpclient")||key.equalsIgnoreCase("larp");
    }
    private static final boolean DUO=FabricLoader.getInstance().getAllMods().stream()
        .map(mod->mod.getMetadata()).anyMatch(m->larp(m.getId())||larp(m.getName()));
    private static final Identifier MARK=texture(DUO?"intro_duo":"intro_solo");
    private Opening(){}
    public static void draw(Screen screen,GuiGraphicsExtractor g,Intro intro,int w,int h,boolean animate){
        float fade=intro.eye();
        if(fade<=0||w<1||h<1)return;
        float start=animate?(float)min(1,intro.time()/.45):1;
        float a=start*start*(3-2*start);
        float zoom=min(w/1536f,h/900f)*(.96f+.04f*a);
        int width=DUO?640:384;
        g.pose().pushMatrix();
        g.pose().translate(w*.5f,h*.5f).scale(zoom,zoom);
        g.blit(RenderPipelines.GUI_TEXTURED,MARK,-width/2,-64,0f,0f,width,128,width,128,0xffffffff);
        g.pose().popMatrix();
        if(fade*a<1)g.fill(0,0,w,h,round(255*(1-fade*a))<<24);
    }
}
