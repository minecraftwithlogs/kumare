import java.io.DataInputStream;
import java.nio.charset.StandardCharsets;
import java.lang.reflect.InvocationTargetException;

// Read session arguments from an anonymous pipe, outside argv and the filesystem.
public final class KumareStart {
    public static void main(String[] args) throws Throwable {
        var input = new DataInputStream(System.in);
        String[] game = new String[input.readInt()];
        for (int i = 0; i < game.length; i++) {
            byte[] data = new byte[input.readInt()];
            input.readFully(data);
            game[i] = new String(data, StandardCharsets.UTF_8);
        }
        try {
            Class.forName(args[0]).getMethod("main", String[].class).invoke(null, (Object) game);
        } catch (InvocationTargetException e) {
            throw e.getCause();
        }
    }
}
