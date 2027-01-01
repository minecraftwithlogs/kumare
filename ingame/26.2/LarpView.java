package kumare;
import net.fabricmc.loader.api.FabricLoader;
import java.net.URI;
public final class LarpView {
    // Avoid parsing mod metadata from disk on the screen/render thread.
    private static final ClassValue<Boolean> screens=new ClassValue<>() {
        @Override protected Boolean computeValue(Class<?> type){
            String name=type.getName();
            if(name.startsWith("com.q5fc72dac0cf1cf02.")||name.startsWith("com.qa5e662eac3764dde."))return true;
            if(name.startsWith("net.minecraft."))return false;
            try{
                var code=type.getProtectionDomain().getCodeSource();
                if(code==null)return false;
                URI source=code.getLocation().toURI();
                var mod=FabricLoader.getInstance().getModContainer("larp-client");
                if(mod.isPresent())for(var path:mod.get().getOrigin().getPaths())
                    if(path.toUri().equals(source))return true;
            }catch(Exception ignored){}
            return false;
        }
    };
    static void prepare(){ screens.get(net.minecraft.client.gui.screens.TitleScreen.class); }
    public static boolean matches(Object screen){return screens.get(screen.getClass());}
}
