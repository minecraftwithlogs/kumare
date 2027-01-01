package kumare.mixin;
import kumare.*;
import net.minecraft.client.Minecraft;
import net.minecraft.client.MouseHandler;
import net.minecraft.client.input.MouseButtonInfo;
import net.minecraft.client.gui.screens.TitleScreen;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.*;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(value=MouseHandler.class,remap=false)
abstract class MenuClick {
    @Inject(method="onButton",at=@At("HEAD"))
    private void kumare$wave(long window,MouseButtonInfo info,int action,CallbackInfo ci){
        if(action!=1||info.button()!=0)return;
        var mc=Minecraft.getInstance();
        var page=mc.gui.screen();
        // The title and browser already handle presses in their own coordinates.
        if(mc.level!=null||page==null||page instanceof TitleScreen||Submenus.browser(page)||mc.gui.overlay()!=null)return;
        if(Submenus.current()!=page&&!LarpView.matches(page))return;
        MouseHandler mouse=(MouseHandler)(Object)this;
        var win=mc.getWindow();
        Lake.press(mouse.getScaledXPos(win),mouse.getScaledYPos(win),page.width,page.height);
    }
}
