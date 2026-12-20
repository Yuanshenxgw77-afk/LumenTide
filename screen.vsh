in vec2 vaUV0;
out vec2 uv;
void main(){
    uv=vaUV0;
    gl_Position=vec4(uv*2.0-1.0,0.0,1.0);
}
