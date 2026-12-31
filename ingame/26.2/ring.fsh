#version 330
uniform sampler2D Sampler0;
in vec2 texCoord0;
in vec4 vertexColor;
out vec4 fragColor;
void main(){
    float d=length(texCoord0-.5)-.415;
    float glow=exp(-420.*d*d);
    fragColor=vec4(vertexColor.rgb,vertexColor.a*(.78*exp(-15000.*d*d)+.22*glow));
}
