in vec2 uv;
uniform sampler2D gtexture;
flat in float id;
/* DRAWBUFFERS:0 */
out vec4 outColor0;
void main(){
    if(id==10001.0||texture(gtexture,uv).a<.35)discard;
    outColor0=vec4(1);
}
