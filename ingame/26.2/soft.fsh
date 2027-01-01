#version 330
uniform sampler2D Sampler0;
in vec2 texCoord0;
in vec4 vertexColor;
out vec4 fragColor;
void main(){
    if(texCoord0.x<-.5){
        float d=length(texCoord0+vec2(1.5,-.5))-.415;
        float q=d*d;
        fragColor=vec4(vertexColor.rgb,vertexColor.a*(.78*exp(-15000.*q)+.22*exp(-420.*q)));
        return;
    }
    vec2 size=1./max(fwidth(texCoord0),vec2(.00001));
    float radius=min(min(size.x,size.y)*.27,24.);
    float offset=floor(texCoord0.x+.00001);
    vec2 local=texCoord0;
    if(texCoord0.x>1.5)local.x-=offset;
    vec2 q=abs(local-.5)*size-size*.5+radius;
    float d=length(max(q,0.))+min(max(q.x,q.y),0.)-radius;
    float coverage=1.-smoothstep(-1.1,.1,d);
    vec3 rgb=vertexColor.rgb*(1.055-.11*local.y);
    if(texCoord0.x>1.5){
        float p=(offset-2.)/192.;
        float distanceToLight=local.x+.105*local.y-(p*1.68-.29);
        float shine=exp(-43.*distanceToLight*distanceToLight);
        rgb=mix(rgb,vec3(1.),.14*shine);
    }
    fragColor=vec4(rgb,vertexColor.a*coverage);
}
