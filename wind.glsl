vec3 flutter(vec3 world,float id,float anchor,float light){
    vec3 w=vec3(0);
#ifdef OVERWORLD
    if(id==10002.0||id==10003.0||id==10004.0){
        float t=frameTimeCounter*(1.5+rainStrength);
        float a=sin(dot(world.xz,vec2(.44,.23))+t)+.37*sin(t*2.1+world.z*1.7+world.y*.8);
        float b=cos(world.x*.66-world.z*.73+t*1.38);
        float gain=(id==10002.0?.036:(id==10004.0?.033:.085)*anchor);
        w=vec3(a,b*.23,b*.54)*gain*(1.0+rainStrength)*light*WIND;
    }
#endif
    return w;
}
vec3 warpShadow(vec3 p){
    p.xy/=.22+.78*length(p.xy);
    p.z*=.5;
    return p;
}
