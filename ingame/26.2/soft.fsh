#version 330
uniform sampler2D Sampler0;
in vec2 texCoord0;
in vec4 vertexColor;
out vec4 fragColor;
void main(){
    vec2 size=1./max(fwidth(texCoord0),vec2(.00001));
    float radius=min(min(size.x,size.y)*.27,24.);
    vec2 q=abs(texCoord0-.5)*size-size*.5+radius;
    float d=length(max(q,0.))+min(max(q.x,q.y),0.)-radius;
    float coverage=1.-smoothstep(-1.1,.1,d);
    fragColor=vec4(vertexColor.rgb*(1.055-.11*texCoord0.y),vertexColor.a*coverage);
}
