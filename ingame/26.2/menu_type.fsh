#version 330
uniform sampler2D Sampler0;
in vec2 texCoord0;
in vec4 vertexColor;
out vec4 fragColor;
void main(){
    vec2 px=fwidth(texCoord0);
    bool logo=texCoord0.x<-.5;
    vec2 uv0=texCoord0+vec2(logo?2.:0.,0.);
    float a=0.;
    for(int y=0;y<4;y++)for(int x=0;x<4;x++){
        vec2 uv=uv0+(vec2(x,y)-1.5)*.25*px;
        a+=texture(Sampler0,uv).a;
    }
    vec3 ink=vertexColor.rgb;
    if(logo){
        float t=dot(round(255.*ink.rg),vec2(8.,1.))/2048.;
        float v=uv0.y+.055*sin(uv0.x*5.+6.283*t);
        float l=1.-(.24+.09*ink.b)*smoothstep(.06,.68,v)+.18*smoothstep(.7,1.,v);
        float glint=abs(uv0.x+.09*v-(t*2.6-.6));
        ink=vec3(l)+vec3(.008,.015,.029)+(.20+.16*ink.b)*(1.-smoothstep(.0,.13,glint));
    }
    fragColor=vec4(ink,a*(vertexColor.a/16.));
}
