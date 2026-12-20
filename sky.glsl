// Atmospheric scattering palette, in linear HDR.
vec3 air(vec3 r){
#ifdef NETHER
    vec3 haze=max(vec3(.036,.022,.029),fogColor*fogColor*1.17+fogColor*.24);
    float ash=field3(r*3.7+vec3(0,-frameTimeCounter*.027,0));
    return haze*(.67+.43*ash-.34*r.y)+vec3(.074,.018,.006)*exp(-abs(r.y+.18)*4.8);
#elif defined END_LAND
    float glow=exp(-abs(r.y)*4.8);
    return mix(vec3(.014,.007,.048),vec3(.185,.083,.273),glow);
#else
    vec3 s=sunDir();
    float day=dayAt(s.y), dusk=duskAt(s.y);
    float h=pow(sat(r.y+.015),.48);
    float mu=sat(dot(s,r)), hot=mu*mu*mu;
    vec3 zenith=mix(vec3(.006,.013,.048)*NIGHT_FILL,vec3(.026,.183,.71),day);
    vec3 horizon=mix(vec3(.095,.162,.284)*NIGHT_FILL,vec3(.69,1.04,1.41),day);
    horizon=mix(horizon,mix(vec3(.64,.29,.32),vec3(2.14,.62,.172),hot),dusk*.94);
    vec3 sky=mix(horizon,zenith,h);
    sky+=vec3(.55,.14,.102)*dusk*exp(-sq((r.y-.16)*5.3))*hot;
    sky+=sunlight(s.y)*day*(.14*pow(mu,7.0)+.54*pow(mu,60.0));
    sky+=vec3(.22,.39,.70)*pow(max(0.0,dot(-s,r)),45.0)*(1.0-day);
    vec3 overcast=mix(vec3(.52,.605,.67),vec3(.152,.208,.29),h)*(.20+.80*day);
    float storm=smoothstep(.18,.95,rainStrength)*(1.0-smoothstep(.0,.29,s.y));
    return mix(sky,overcast,rainStrength*(.90+.10*storm));
#endif
}
float stellar(vec3 r,float scale){
    vec2 p=r.xz/(abs(r.y)+1.0)*scale;
    float k=random2(floor(p));
    vec2 a=fract(p)-.2-.6*vec2(fract(k*374.8),fract(k*198.2));
    return smoothstep(.974,1.0,k)*exp(-dot(a,a)*55.0)*(.85+.15*sin(k*3200.0+frameTimeCounter*1.3));
}
vec3 skyDetail(vec3 r){
    vec3 c=air(r);
#ifdef OVERWORLD
    vec3 s=sunDir();
    float d=dayAt(s.y), dry=1.0-rainStrength;
    float night=(1.0-d)*dry*smoothstep(.02,.29,r.y);
    float horizon=smoothstep(-.042,.024,r.y);
    float rad=length(r-s);
    c+=horizon*dry*sunlight(s.y)*(10.5*(1.0-smoothstep(.036,.040,rad))+1.4*exp(-rad*15.0));
    vec3 m=r+s;
    float phase=float(moonPhase)*.78539816;
    vec3 axis=unit(cross(s,vec3(0,1,.09)));
    float side=dot(axis,m)/.043;
    float light=smoothstep(-.08,.08,sqrt(max(0.0,1.0-dot(m,m)/.001849))*cos(phase)+side*sin(phase));
    float moon=1.0-smoothstep(.042,.045,length(m));
    c+=moon*horizon*dry*vec3(1.28,1.83,2.57)*(.055+.945*light)*(.67+.44*field3(m*123.0));
    if(night>.001){
        float stars=stellar(r,158.0)+stellar(r,303.0)*.35;
        c+=vec3(1.3,1.62,2.1)*stars*night*(1.0-moon);
#ifdef AURORA
        vec2 p=r.xz/(r.y+.18);
        float t=frameTimeCounter*.036;
        float band=p.y+.41*sin(p.x*2.3+t)+.17*sin(p.x*5.1-t)-1.27;
        float veil=exp(-abs(band)*3.1)*(.33+.67*field2(vec2(p.x*24.0+t,p.y*2.0+t)));
        c+=mix(vec3(.012,.44,.286),vec3(.24,.08,.43),sat(.33-band))*veil*night;
#endif
    }
#elif defined END_LAND
    vec3 pole=unit(vec3(-.45,.34,-.86));
    float band=dot(r,unit(vec3(.27,.9,-.25)));
    float mist=field3(r*6.0+frameTimeCounter*.003);
    c+=vec3(.164,.083,.31)*exp(-abs(band+.35*(mist-.5))*6.0)*(.21+field3(r*23.0));
    c+=vec3(1.53,1.26,2.34)*(stellar(r,159.0)+.56*stellar(r,263.0));
    // A tilted ring passes behind the dark limb and in front of the lower hemisphere.
    if(dot(r,pole)>.79){
        vec3 x=unit(cross(pole,vec3(.27,1,0))),y=cross(x,pole);
        vec2 q=vec2(dot(r,x),dot(r,y));
        float rr=length(q), ring=length(q*vec2(1,4.9));
        float z=sqrt(max(0.0,.034225-dot(q,q)));
        vec3 globe=vec3(.011,.006,.032)+vec3(.38,.18,.55)*pow(sat(dot(vec3(q,z)/.185,vec3(.80,.56,-.28))),1.7);
        globe+=vec3(.262,.51,.72)*pow(sat(rr/.185),13.0)*sat(.45+q.x*3.6);
        float disk=1.0-smoothstep(.183,.186,rr);
        c=mix(c,globe,disk);
        float rings=smoothstep(.216,.242,ring)*(1.0-smoothstep(.366,.415,ring));
        rings*=.45+.42*field2(vec2(ring*174.0,4.0))+.13*cos(190.0*ring);
        c+=vec3(.47,.40,.91)*rings*(q.y<0.0?1.0:1.0-disk);
    }
#endif
    return c;
}
