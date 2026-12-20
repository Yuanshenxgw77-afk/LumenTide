#include "/lib/base.glsl"
#include "/lib/shading.glsl"
#include "/lib/waves.glsl"
in vec2 uv, lm;
in vec3 pos, norm;
in vec4 tint;
flat in float id;
uniform sampler2D gtexture;
uniform float alphaTestRef;
uniform vec4 entityColor;
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;
uniform float rainyBiome;
#ifdef TRANSLUCENT
uniform sampler2D depthtex1;
#endif
#ifdef DATA
/* DRAWBUFFERS:02 */
out vec4 outColor1;
#else
/* DRAWBUFFERS:0 */
#endif
out vec4 outColor0;
void main(){
#ifdef EMPTY_SKY
    discard;
#else
    vec4 tex=tint;
#ifndef UNTEXTURED
    tex*=texture(gtexture,uv);
#endif
#ifdef TRANSLUCENT
    // Transparent texels inside regular glass still represent a reflecting surface.
    if(id==10013.0){
        tex.a=max(tex.a,.012);
    }else if(tex.a<max(alphaTestRef,.004))discard;
#else
    if(tex.a<max(alphaTestRef,.004))discard;
#endif
#ifdef ACTOR
    tex.rgb=mix(tex.rgb,entityColor.rgb,entityColor.a);
#endif
    vec3 n=dot(norm,norm)>.01?unit(norm):vec3(0,1,0);
    vec3 world=pos+cameraPosition;
    float dist=length(pos);
    float sky=lm.y,torch=lm.x;
    bool plant=id>=10002.0&&id<=10004.0;
    vec3 albedo=tex.rgb*tex.rgb;
    float mat=0.0;
#ifdef HAND_LIGHT
    float hand=float(max(heldBlockLightValue,heldBlockLightValue2))/15.0;
    torch=max(torch,hand*max(0.0,1.0-dist/13.0));
#endif
    vec3 lamp=vec3(1.72,.82,.32)*torch*torch*(.36+.64*torch);
    vec3 base=vec3(.034,.041,.058)+.23*nightVision;
    vec3 direct=vec3(0.0);
    float sunlit=0.0;
#ifdef OVERWORLD
    float y=sunDir().y;
    float day=dayAt(y);
    vec3 l=unit(toWorld(shadowLightPosition));
    float diff=dot(n,l);
    float wrap=plant?(.40+.60*abs(diff)):max(0.0,diff);
    float visibility=0.0;
    if(wrap>.0&&sky>.025)visibility=shadeAt(pos,plant?l:n,sky);
    sunlit=visibility*smoothstep(.015,.125,abs(y))*smoothstep(.02,.27,sky);
#if CLOUD_STEPS > 6
    if(sunlit>.01&&l.y>.085&&world.y<CLOUD_HEIGHT){
        vec2 high=world.xz+l.xz*((CLOUD_HEIGHT+18.0-world.y)/l.y);
        vec2 drift=vec2(-1.86,.47)*frameTimeCounter;
        float cover=field3(vec3((high.x+drift.x)*.01,18.0*.019,(high.y+drift.y)*.01));
        sunlit*=1.0-.23*smoothstep(.44,.72,cover+CLOUD_COVER-.53)*smoothstep(.085,.23,l.y);
    }
#endif
    vec3 ambient=mix(vec3(.093,.155,.275)*NIGHT_FILL,vec3(.34,.51,.78),day);
    ambient+=duskAt(y)*vec3(.19,.072,.034);
    ambient=mix(ambient,vec3(.32,.405,.5)*(.45+.55*day),rainStrength*.7);
    base+=ambient*(sky*sky*.74+sky*.26)*(.81+.25*n.y);
    base+=vec3(.133,.101,.067)*day*sky*max(0.0,-n.y);
    direct=sunlight(y)*sunlit*wrap;
    if(plant)direct+=sunlight(y)*sunlit*vec3(.39,.48,.16)*pow(max(dot(unit(pos),l),.0),4.0);
#ifdef SOLID_LAND
    if(wetness>.012&&sky>.80&&!plant&&id<10001.0){
        float wet=smoothstep(.81,.99,sky)*wetness*rainyBiome;
        albedo*=1.0-.23*wet;
        if(n.y>.96&&wet>.0){
            vec2 p=world.xz;
            float h=.57*field2(p*.31)+.29*field2(p*.95)+.14*field2(p*3.9);
            float pool=smoothstep(.63,.74,h+wet*PUDDLES*.155)*sat(wet*PUDDLES*1.6);
            mat=pool*.50;
            vec2 slope=vec2(0);
            if(pool>.02&&rainStrength>.02&&dist<28.0)slope=rings(p*1.34)*.123*rainStrength;
            n=unit(n+vec3(slope.x,0,slope.y));
        }
    }
#endif
#elif defined NETHER
    base+=vec3(.27,.115,.071)*(.84+.25*n.y)+.52*fogColor*fogColor;
    base+=vec3(.062,.058,.088)*max(0.0,dot(n,vec3(-.67,.49,.55)));
#else
    base+=vec3(.30,.26,.47)*(.86+.20*n.y);
    direct=vec3(.44,.52,.67)*max(0.0,dot(n,vec3(.54,.78,-.31)));
#endif
    vec3 color=albedo*(base+lamp+direct);
#ifdef SOLID_LAND
    if(id==10005.0)color+=albedo*(1.25+2.75*lum(albedo));
    if(id==10006.0)color+=albedo*2.45;
#endif
#ifdef BLOCKS
    // Reserve 0..128 for ordinary surfaces / puddles and 204..255 for water.
    if(id==10012.0)mat=138.0/255.0;
    if(id==10007.0)mat=145.0/255.0;
    if(id==10009.0)mat=152.0/255.0;
    if(id==10010.0)mat=159.0/255.0;
    if(id==10011.0)mat=166.0/255.0;
    if(id==10015.0)mat=162.0/255.0;
    if(id==10008.0)mat=173.0/255.0;
    if(id==10013.0)mat=180.0/255.0;
    if(id==10014.0)mat=188.0/255.0;
#endif
#ifdef HELD_ITEM
    mat=2.0/255.0;
#endif
#ifdef FULLBRIGHT
    color=albedo*1.96;
#endif
#ifdef UNTEXTURED
    color=albedo;
#endif
#ifdef WEATHER
    color=albedo*(.54+lamp*.28);
    tex.a*=.58;
#endif
#ifdef TRANSLUCENT
    if(id==10001.0){
        vec2 st=gl_FragCoord.xy/vec2(viewWidth,viewHeight);
        float bottom=length(toView(st,texelFetch(depthtex1,ivec2(gl_FragCoord.xy),0).r));
        float column=clamp(bottom-dist,0.0,96.0);
        float deep=1.0-exp(-column*.105);
        vec2 wave=waves(world.xz,dist)*mix(.24,1.0,smoothstep(.025,.48,column));
        if(abs(n.y)>.7)n=unit(vec3(wave.x,1.0,wave.y));
        if(dot(n,pos)>0.0)n=-n;
        mat=.80+.20*sky;
        vec3 sea=mix(vec3(.045,.47,.41),vec3(.009,.126,.208),deep);
        color=sea*(base+direct*.50+lamp*.52);
        tex.a=isEyeInWater==1?.105:mix(.105,.79,deep);
        float foam=0.0;
#ifdef OVERWORLD
        if(day>.01&&column<.36&&n.y>.75&&isEyeInWater==0){
            float edge=smoothstep(.035,.14,column)*(1.0-smoothstep(.14,.36,column));
            foam=edge*smoothstep(.50,.79,field2(world.xz*5.0+frameTimeCounter*.43))*day;
        }
#endif
        color+=foam*(base+direct)*.28;
        tex.a+=foam*.08;
    }
#endif
    outColor0=vec4(color,tex.a);
#ifdef DATA
    outColor1=vec4(encodeN(n),mat,1.0);
#endif
#endif
}
