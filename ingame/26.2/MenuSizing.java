package kumare;
final class MenuSizing {
    static float unit(int width,int height,int scale){
        // Native widget coordinates are in GUI units, not framebuffer pixels.
                int maxScale=Math.max(scale,Math.min(width*scale/320,height*scale/240));
        float room=1f+.18f*(maxScale-scale)/Math.max(1,maxScale-1);
        float fit=Math.min(width/780f,height/690f)/room;
        float preferred=(.57f+.26f*scale)/scale;
        return Math.min(preferred,fit);
    }
}
