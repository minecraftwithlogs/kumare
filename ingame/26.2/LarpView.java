package kumare;
import net.fabricmc.loader.api.FabricLoader;
import java.nio.file.Files;
import com.google.gson.JsonParser;
public final class LarpView {
    private static final java.util.Set<String> packages=new java.util.HashSet<>();
    static {
        packages.add("com.q5fc72dac0cf1cf02");
        packages.add("com.qa5e662eac3764dde");
        FabricLoader.getInstance().getModContainer("larp-client").flatMap(m->m.findPath("fabric.mod.json")).ifPresent(path->{
            try(var file=Files.newBufferedReader(path)){
                var entries=JsonParser.parseReader(file).getAsJsonObject().getAsJsonObject("entrypoints");
                for(var entry:entries.getAsJsonArray("client")){
                    String name=entry.isJsonObject()?entry.getAsJsonObject().get("value").getAsString():entry.getAsString();
                    int cut=name.lastIndexOf('.');
                    if(cut>0)packages.add(name.substring(0,cut));
                }
            }catch(Exception ignored){}
        });
    }
    public static boolean matches(Object screen){
        String name=screen.getClass().getPackageName();
        while(!name.isEmpty()){
            if(packages.contains(name))return true;
            int dot=name.lastIndexOf('.');
            if(dot<0)break;
            name=name.substring(0,dot);
        }
        return false;
    }
}
