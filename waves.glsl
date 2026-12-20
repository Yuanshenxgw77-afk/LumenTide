vec2 rings(vec2 p){
    vec2 cell=floor(p),q=fract(p)-.5;
    float seed=random2(cell);
    q+=(vec2(seed,fract(seed*21.2))-.5)*.31;
    float r=length(q);
    float t=fract(frameTimeCounter*1.53+seed*36.0);
    float x=r-.35*t;
    return q/max(r,.01)*sin(x*93.0)*exp(-sq(x*17.0))*(1.0-t)*smoothstep(.0,.08,t);
}
vec2 waves(vec2 p,float dist){
    float t=frameTimeCounter;
    vec2 d=vec2(.0);
    d+=vec2(.067,.024)*sin(dot(p,vec2(1.6,.58))+t*1.6);
    d+=vec2(-.033,.048)*sin(dot(p,vec2(-1.79,2.58))-t*1.9);
    d+=vec2(.019,-.033)*cos(dot(p,vec2(3.8,-6.6))+t*2.54);
    d+=(vec2(field2(p*2.8+t*.7),field2(p*3.6-t*.95))-.5)*.103;
#ifdef OVERWORLD
    if(rainStrength>.02&&dist<33.0)d+=.18*rainStrength*rings(p*1.17);
#endif
    return d*WAVE_SCALE*mix(1.0,.22,smoothstep(8.0,90.0,dist));
}
float lace(vec2 p){
    float t=frameTimeCounter*.7;
    p+=.44*sin(p.yx*1.4+t);
    float x=sin(p.x*3.0+t)+sin(p.y*3.4-t*1.1)+cos((p.x+p.y)*2.5+t*.62);
    return exp(-abs(x)*5.7);
}
