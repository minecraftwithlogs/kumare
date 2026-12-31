package kumare.mixin;
import kumare.Lake;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.screens.Screen;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(value=Screen.class,priority=1100)
public abstract class LarpBackdrop {
    @Inject(method="extractBackground", at=@At("HEAD"), cancellable=true)
    private void kumare$larpSilk(GuiGraphicsExtractor g,int mx,int my,float delta,CallbackInfo ci){
        Screen current=(Screen)(Object)this;
        if(!kumare.LarpView.matches(current)||Minecraft.getInstance().level!=null)return;
        Lake.silk(g,current.width,current.height,mx,my);
        g.fill(0,0,current.width,current.height,0x35000000);
        ci.cancel();
    }

    @Inject(method="extractPanorama",at=@At("HEAD"),cancellable=true)
    private void kumare$larpPanorama(GuiGraphicsExtractor g,float delta,CallbackInfo ci){
        Screen current=(Screen)(Object)this;
        kumare$larpSilk(g,current.width/2,current.height/2,delta,ci);
    }
}
