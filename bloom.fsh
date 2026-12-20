#include "/lib/base.glsl"
in vec2 uv;
uniform sampler2D colortex0;
/* DRAWBUFFERS:1 */
out vec4 outColor0;
void main(){
    vec3 total=vec3(0.0);
    vec2 px=1.0/vec2(viewWidth,viewHeight);
    for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
        vec3 c=texture(colortex0,uv+vec2(i,j)*px*2.5).rgb;
        total+=c*smoothstep(.52,1.8,lum(c))*float((2-abs(i))*(2-abs(j)));
    }
    outColor0=vec4(total*.0625,1.0);
}
