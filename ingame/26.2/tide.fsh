#version 330

uniform sampler2D Sampler0;
in vec2 texCoord0;
in vec4 vertexColor;
out vec4 fragColor;

float stripLight(float x, float w) {
    return 1.0/(1.0+x*x/(w*w));
}
vec3 molten(vec2 xy, float t, vec3 tint, vec2 eye, vec2 waveSlope,int form){
    vec2 slope;
    float height;
    if(form==0){
            vec2 p=xy*8.15+vec2(.55,-.7);
    vec2 a=vec2(1.37,.78), b=vec2(-.76,1.56);
    float u=dot(p,a)+t, v=dot(p,b)-t;
    float m=dot(p,vec2(.82,-.5))+t;
    float n=dot(p,vec2(.54,.91))-t;
    vec2 q=p+vec2(.55*sin(n)+.26*cos(v),.63*sin(m)+.22*cos(u));
    vec2 dx=vec2(1.,0.)+.55*cos(n)*vec2(.54,.91)-.26*sin(v)*b;
    vec2 dy=vec2(0.,1.)+.63*cos(m)*vec2(.82,-.5)-.22*sin(u)*a;
    vec4 k=vec4(1.56,-.56,2.38,1.17);
    vec4 j=vec4(.71,1.78,-1.47,2.74);
    vec4 phi=q.x*k+q.y*j+vec4(t,-t,2.*t,-2.*t)+vec4(.7,1.8,.4,-.9);
    vec4 amp=vec4(.31,.245,.097,.067);
    height=dot(sin(phi),amp);
    vec4 deriv=cos(phi)*amp;
    slope=dx*dot(k,deriv)+dy*dot(j,deriv);

    slope+=.12*vec2(cos(u),sin(v));

    }else{
        vec2 z=xy-vec2(.115,.0);
        float r=length(z);
        vec2 n=z/max(r,.0001);
        vec2 tangent=vec2(-n.y,n.x);
        if(form==1){
            float a=atan(z.y,z.x+.00001);
            float phi=3.*a+14.*r-2.*t+.85*sin(6.*r-t);
            height=.49*cos(phi)+.16*cos(2.*phi+1.);
            slope=(.75*sin(phi)+.34*sin(2.*phi+1.))*(n+tangent*min(1.7,.22/max(r,.001)));
            slope=slope*smoothstep(.0,.115,r)+.18*n*sin(r*21.+t);
        }else if(form==2){
            float d=length(z*vec2(.86,1.08));
            float phi=d*33.-3.*t+.68*sin(7.*z.x+2.*t)+.56*cos(9.*z.y-t);
            height=.45*cos(phi)+.14*sin(2.*phi);
            slope=(.76*sin(phi)-.31*cos(2.*phi))*n*smoothstep(.0,.09,r)+.16*vec2(cos(8.*z.x+t),sin(6.*z.y-t));
        }else if(form==3){
            float a=6.*z.x+t,b=10.*z.x-2.*t;
            float phi=22.*z.y+4.*z.x+2.55*sin(a)+.9*cos(b)+t;
            height=.55*cos(phi)+.18*cos(2.*phi+t);
            slope=vec2(.19+.7*cos(a)-.41*sin(b),1.)*(.76*sin(phi)+.4*sin(2.*phi+t));
            slope.x+=.26*sin(4.*z.x-5.*z.y+t);
        }else if(form==4){
            float a=atan(z.y,z.x+.00001);
            float petal=6.*a+t+.63*sin(9.*r-t);
            float phi=24.*r+2.2*sin(petal)*smoothstep(0.,.26,r)-2.*t;
            height=.48*cos(phi)+.19*sin(petal);
            slope=(n*(.77*sin(phi)+.12*cos(petal))+tangent*.73*cos(petal)*sin(phi+.5))*smoothstep(.0,.13,r);
        }else{
            vec2 q=vec2(z.x+z.y,z.y-z.x)*13.;
            vec2 f=q+1.06*sin(q.yx*.46+vec2(t,-t))+vec2(t,-2.*t);
            vec2 a=sin(f),b=cos(f);
            height=.58*a.x*a.y;
            slope=.73*vec2(b.x*a.y-a.x*b.y,b.x*a.y+a.x*b.y)+.11*sin(q.yx+t);
        }
    }
    slope+=waveSlope;
    vec3 N=normalize(vec3(-slope,1.));
    vec3 V=normalize(vec3(.18*eye-.09*xy,1.));
    vec3 R=reflect(-V,N);
    float f=1.-clamp(dot(N,V),0.,1.);float F=f*f*f;
    float band=R.y+.28*R.x-.16*R.z-.19+.12*sin(2.*R.x+t);
    float rim=R.z-.19-.31*R.x+.14*height;
    float key=clamp(.65+.45*R.x+.18*height,.1,1.);
    float l=.028+.021*height+.055*F;
    l+=.16*smoothstep(.22,.26,R.z)*stripLight(R.z-.26,.22)*max(.0,R.x);
    l+=key*(.26*stripLight(band,.16)+.58*stripLight(band,.027));
    l+=(.12+.55*max(0.,-R.y))*(.36*stripLight(rim,.23)+.59*stripLight(rim,.042));
    l+=.28*stripLight(R.x+.79-.22*R.y,.08)*smoothstep(-.4,.8,R.z);
    l+=.68*pow(max(0.,dot(R,normalize(vec3(-.44,.68,.59)))),85.);
    l+=.13*max(0.,R.y)*max(0.,R.z);
    vec3 metal=tint/max(.45,max(max(tint.r,tint.g),tint.b));
    vec3 dye=mix(vec3(.46),metal, .84);
    return mix(l*dye*vec3(1.,1.,1.04),vec3(l),smoothstep(.41,1.02,l)*.83);
}


void main(){
    vec2 clockXY=round(texCoord0/vec2(16.,1.));

    float pixel=4.25*abs(dFdy(texCoord0.y));
    vec2 screen=texCoord0-clockXY*vec2(16.,1.);

    float t=(clockXY.x+128.*clockXY.y)*(6.28318530718/8192.);
    int packedStyle=255-int(round(vertexColor.a*255.));
    int count=packedStyle>>5;
    packedStyle&=31;
    vec2 waveSlope=vec2(0.);
    float light=0.;
    for(int i=0;i<count;i++){
        uvec4 bytes=uvec4(round(texelFetch(Sampler0,ivec2(i,0),0)*255.));
        uint bits=bytes.r|(bytes.g<<8u)|(bytes.b<<16u)|(bytes.a<<24u);
        vec2 center=vec2(float(bits&4095u)-2048.,float((bits>>12u)&1023u)-512.)/1024.;
        float life=mod(clockXY.x+128.*clockXY.y-float(bits>>22u),1024.)/419.84;
        vec2 delta=screen-center;
        float r=length(delta);
        float wave=36.*(r-.83*life);
        if(abs(wave)<11. && life<1.){
            float envelope=exp(-.04*wave*wave)*(1.-life);
            waveSlope+=.32*delta/max(r,.001)*sin(wave)*envelope;
            light+=.13*envelope*exp(-.45*wave*wave);
        }
    }
    int style=clamp(packedStyle & 7,0,5);
    float dim=packedStyle>=16?.541:packedStyle>=8?.682:1.;
    if(packedStyle<8){
        vec2 q=screen*vec2(1.34,.94);
        dim=(.105+.73*smoothstep(.018,.40,dot(q,q)))*(1.-.72*smoothstep(.31,.49,abs(screen.y)));
    }
    vec3 fill=vec3(.02353,.0353,.06275)*(packedStyle>=8?.318:0.)*(packedStyle>=16?.792:1.);
    vec3 dye=vertexColor.rgb;
    fragColor=vec4(molten(screen,t,dye,vec2(0.),waveSlope,style)*dim+fill+dye*light,1.);
}
