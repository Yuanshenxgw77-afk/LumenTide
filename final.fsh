#include "/lib/base.glsl"
uniform sampler2D colortex0;
uniform sampler2D colortex1;
in vec2 uv;
out vec4 outColor0;
vec3 getScene(vec2 p){return texture(colortex0,p).rgb;}
vec3 soften(vec2 px){
    vec3 c=getScene(uv);
#ifdef EDGE_AA
    float a=lum(getScene(uv+px*vec2(-1,-1)));
    float b=lum(getScene(uv+px*vec2(1,-1)));
    float d=lum(getScene(uv+px*vec2(-1,1)));
    float e=lum(getScene(uv+px*vec2(1,1)));
    float low=min(min(a,b),min(d,e)),hi=max(max(a,b),max(d,e));
    if(hi-low>max(.045,.19*hi)){
        vec2 grad=vec2(a+b-d-e,d+a-e-b);
        vec2 stepUV=clamp(grad/(min(abs(grad.x),abs(grad.y))+.045*(a+b+d+e)+.008),-3.0,3.0)*px*.31;
        vec3 avg=.5*(getScene(uv+stepUV)+getScene(uv-stepUV));
        if(lum(avg)>=low&&lum(avg)<=hi)c=mix(c,avg,.65);
    }
#endif
    return c;
}
vec3 glow(vec2 v){
    vec3 c=texture(colortex1,uv).rgb*4.0;
    for(int i=0;i<4;i++){
        c+=texture(colortex1,uv+v).rgb*2.0;
        c+=texture(colortex1,uv+v*3.4).rgb;
        v=vec2(-v.y*viewHeight/viewWidth,v.x*viewWidth/viewHeight);
    }
    return c*.0625;
}
void main(){
    vec2 px=1.0/vec2(viewWidth,viewHeight);
    vec3 c=soften(px)+BLOOM*glow(px*vec2(5,2));
    float eye=float(eyeBrightnessSmooth.y)/240.0;
    c*=EXPOSURE*mix(1.16,.93,sat(eye));
    c=mix(vec3(lum(c)),c,SATURATION);
    c=max(c,vec3(.0));
    // Shoulder for bright skies and a gentle lift off black.
    c=(c*(1.85*c+.205))/(c*(1.79*c+.87)+.265);
    c=pow(clamp(c,vec3(.0),vec3(1.0)),vec3(.454545));
    vec2 radial=uv-.5;
    c*=1.0-.17*dot(radial,radial);
    c+=(random2(gl_FragCoord.xy)-.5)/255.0;
    outColor0=vec4(clamp(c,0.0,1.0),1.0);
}
