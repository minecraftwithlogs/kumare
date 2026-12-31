#version 330

uniform sampler2D Sampler0;
in vec2 texCoord0;
in vec4 vertexColor;
out vec4 fragColor;

mat2 turn(float a) {
    float c=cos(a), s=sin(a);
    return mat2(c,s,-s,c);
}

// Reflections of two strip lights on a slowly folding surface.
vec2 folds(vec2 p, float t) {
    p += .43*sin(p.yx*1.83 + vec2(t,-t));
    p += .19*cos(turn(.74)*p*3.14 - 2.0*t);
    p += .075*sin(turn(-.64)*p*5.7 + vec2(3.0*t,t));
    return p;
}

// Height and reflection coordinates shared by the wallpaper and frosted panels.
vec3 relief(vec2 p,float t,int variant) {
    if (variant==0) {
        vec2 q=folds(p,t);
        return vec3(sin(q.x*3.6+sin(q.y*3.1+t))+.66*cos(q.y*4.6-q.x*1.5-t),
                    q.y*3.7+q.x*2.7+t,q.x*5.-t);
    }
    if (variant==1) {
        // Long, overlapping satin waves.
        float y=p.y+.52*sin(1.14*p.x+t+.48*p.y)+.17*cos(2.1*p.x-2.*t);
        float a=5.1*y+.48*sin(3.*y+t);
        return vec3(sin(a)+.32*sin(a*2.+p.x),a*.54+p.x+t,2.*p.x-y);
    }
    if (variant==2) {
        // Spiral ribbons with a smooth core.
        vec2 q=p-vec2(.42,.23);
        float r=length(q);
        q=turn(2.45*log(1.+r*r)+.24*sin(t))*q;
        float a=atan(q.y,q.x+.00001);
        return vec3(mix(-1.,sin(4.*a+t)+.28*cos(8.*a-r+2.*t),smoothstep(.0,.48,r)),
                    3.*a+r+t,5.*a-2.*r);
    }
    if (variant==3) {
        // Rounded drops on a gently distorted lattice.
        vec2 q=p+.18*sin(1.9*p.yx+vec2(t,-t));
        float a=3.35*q.x+.52*sin(2.*q.y+t);
        float b=3.35*q.y+.38*cos(q.x-t);
        return vec3(.91*(cos(a)+cos(b))-.43,a+b+.7*sin(t),a-b);
    }
    if (variant==4) {
        // Pleats flare out from below the edge of the frame.
        vec2 q=p+vec2(1.45,3.8);
        float a=atan(q.x,q.y);
        float f=27.*a+1.5*sin(1.46*length(q)+t+3.*a);
        return vec3(sin(f)+.38*sin(2.*f+.5*sin(t)),f*.47+length(q),f+t);
    }
    // Nested contours of a softly squared, tilted basin.
    vec2 q=p+vec2(.35,-.18);
    q+=.18*sin(1.7*q.yx+vec2(t,-t));
    vec2 d=q*q;
    float r=sqrt(length(d));
    return vec3(cos(7.7*r+.7*sin(t))+.21*sin(q.x*3.+t),
                2.4*q.x-1.6*q.y+t,3.*r+q.y);
}

float metal(vec2 p,float t,float pixel,int variant) {
    vec3 surface=relief(p,t,variant);
    float h=surface.x;
    float rim=abs(h-.24);
    float light=.48+.45*sin(surface.y);
    float body=.026+.11*smoothstep(-.8,1.1,h)+.09*exp(-3.0*abs(h+.72));
    // Widen subpixel reflections and preserve their integrated brightness.
    float width=sqrt(.0009+pixel*pixel*25.);
    float glow=.34*exp(-6.0*rim)+(.018/width)*exp(-rim/width);
    float seam=(.008/width)*exp(-abs(h+.42)/width)*(.5+.5*cos(surface.z));
    return body+light*glow+seam;
}

// All paths close at 2*pi. The reference phase matches the still thumbnails.
vec2 flow(vec2 p,float t,int variant) {
    float a=t-.29452431;
    if(variant==0) {
        p+=.085*vec2(sin(a),sin(2.*a));
        p+=.05*sin(a)*sin(5.*p.yx+2.*a);
    } else if(variant==1) {
        p.y+=.105*(sin(3.2*p.x-2.*a)-sin(3.2*p.x));
        p.x+=.16*sin(a+1.4*p.y)*sin(a);
    } else if(variant==2) {
        vec2 center=vec2(.10,.055);
        vec2 q=p-center;
        p=center+turn(-a+.26*sin(2.*a-3.*length(q))*sin(a))*q;
    } else if(variant==3) {
        // The drops drift past each other and gently stretch.
        p+=.096*vec2(sin(2.*a+2.7*p.y)-sin(2.7*p.y),sin(a));
        p.y+=.058*sin(3.*a)*cos(5.*p.x+a);
    } else if(variant==4) {
        p.x+=.13*sin(2.*a)*(.78+.46*p.y);
        p.y+=.095*sin(4.*p.x+2.*a)*sin(a);
    } else {
        float r=length(p);
        p=turn(.32*sin(a))*p*(1.+.14*sin(2.*a-4.*r)*sin(a));
    }
    return p;
}

float movingLight(vec2 p,float t) {
    float x=dot(p,vec2(.84,.52))-.86*sin(2.*t);
    return 1.+.54*exp(-23.*x*x);
}

// Soft lighting under the glass. Blur the broad reflections separately from
// the sharp specular lines so the menu remains legible at all GUI scales.
float diffuse(vec2 p,float t,int variant) {
    return .5+.26*relief(p,t,variant).x;
}
float frost(vec2 p,float t,int variant){
    vec2 k=vec2(.24,.0);
    float v=.32*diffuse(p,t,variant);
    v+=.17*(diffuse(p+k,t,variant)+diffuse(p-k,t,variant)+
            diffuse(p+k.yx,t,variant)+diffuse(p-k.yx,t,variant));
    return .047+.20*v;
}

// A deforming height field, analytic slope and procedural studio reflections.
float stripLight(float x, float w) {
    return 1.0/(1.0+x*x/(w*w));
}
vec3 molten(vec2 xy, float t, vec3 tint, vec2 eye, vec2 impact, float life){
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
    float height=dot(sin(phi),amp);
    vec4 deriv=cos(phi)*amp;
    vec2 slope=dx*dot(k,deriv)+dy*dot(j,deriv);
    vec2 delta=xy-impact;
    float r=length(delta);
    float wave=36.*(r-.83*life);
    slope+=.32*delta/max(r,.001)*sin(wave)*exp(-.04*wave*wave)*(1.-life);
    slope+=.12*vec2(cos(u),sin(v));
    vec3 N=normalize(vec3(-slope,1.));
    vec3 V=normalize(vec3(.18*eye-.09*xy,1.));
    vec3 R=reflect(-V,N);
    float F=pow(1.-clamp(dot(N,V),0.,1.),3.);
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
    int style=clamp(255-int(round(vertexColor.a*255.)),0,5);
    vec3 dye=vertexColor.rgb;
    if(style==0){
        fragColor=vec4(molten(screen,t,dye,vec2(0.),vec2(0.),1.),1.);
        return;
    }
    dye=mix(vec3(.44),dye,.8);
    const float angles[6]=float[6](-.628,.19,0.,.42,-.08,.48);
    vec2 p=screen;
    float crest=0.,aura=0.;
    float a=angles[style]+.16*sin(t);
    vec2 field=flow(turn(a)*p,t,style);
    float band=field.y+.12*sin(2.0*t);
    float gradient=.5+.5*cos(band*(3.+float(style))+float(style)*1.64);
    p=field*4.25+vec2(0.,.28*cos(t));
    float v=metal(p,t,pixel,style)*(.67+.48*gradient)*movingLight(screen,t);
    float edgeFade=smoothstep(.04,.48,length(screen*vec2(1.48,1.05)));
    float reflection=.5+.5*cos(t*2.+4.*screen.x-2.*screen.y);
    v=v*(.48+.65*edgeFade)+.035*edgeFade*reflection;
    v+=.075*smoothstep(.22,.62,v)*reflection;
    // Sparse points of light, one bounded candidate per cell. The orbit
    // stays inside each cell and closes exactly when the phase wraps.
    vec2 grid=screen*8.;
    vec2 cell=floor(grid);
    vec3 hash=fract(vec3(cell.xyx)*vec3(.1031,.1030,.0973));
    hash+=dot(hash,hash.yzx+33.33);
    vec2 seed=fract((hash.xx+hash.yz)*hash.zy);
    vec2 orbit=vec2(sin(t+seed.x*6.283),cos(2.*t+seed.y*6.283));
    vec2 dust=fract(grid)-(.18+.64*seed+.12*orbit);
    float d2=dot(dust,dust);
    float glint=smoothstep(.35,1.,sin(3.*t+seed.y*31.));
    float size=max(.009,pixel*1.65);
    v+=(.052+.27*glint)*(.78*exp(-d2/(size*size))+.14*exp(-210.*d2));
    v+=.22*crest+aura;
    v*=1.0-.32*min(dot(screen,screen),1.);
    float grain=fract(52.982*fract(dot(floor(gl_FragCoord.xy),vec2(.06711,.005837))));
    v+=.004*texture(Sampler0,screen*.5+.5).r;
    vec3 lit=mix(dye*dye,dye,smoothstep(.03,.58,v))*v;
    lit+=.065*dye*(1.-min(dye.r,min(dye.g,dye.b)));
    fragColor=vec4(lit+(grain-.5)/255.,1.);
}
