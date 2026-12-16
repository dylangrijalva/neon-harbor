varying vec2 v_uv;
uniform vec4 u_time; // time, hours, wetness, quality
uniform vec4 u_air; // cloud cover, reduced flashing, falling rain, reflection pass
uniform vec4 u_place; // world offset, district (-1 indoors), fog
const vec2 px=vec2(1.0/480.0,1.0/270.0);
const vec3 warm=vec3(1.,.57,.23);
vec3 readAt(vec2 uv){ return texture2D(gm_BaseTexture,clamp(uv,px*.5,1.-px*.5)).rgb; }
float hash(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.005837))));}
void main(){
    vec2 uv=v_uv;
    vec2 p=floor(uv/px)+u_place.xy;
    float t=u_time.x;
    float hour=u_time.y;
    float rain=u_time.z;
    float d=u_place.z;
    float daylight=smoothstep(-.36,.42,-cos(hour*.261799));
    float dusk=pow(max(0.,1.-abs(hour-17.9)*.34),2.);
    float sun=pow(max(0.,1.-abs(hour-6.5)*.38),2.);
    float gold=sun+dusk;
    float outside=step(0.,d);
    if(d==4.)daylight=.04;
    float clouds=clamp(u_air.x,0.,1.)*outside;
    float wet=smoothstep(192.,210.,p.y)*outside;
    vec3 col=readAt(uv);
    if(u_air.w>.5) {
        float tide=sin(p.y*1.65+t*2.3+sin(p.x*.065+t))+.6*sin(t*4.+p.y*.6);
        float ripple=hash(vec2(floor(p.x/16.),p.y+floor(t*8.)));
        float water=(d==3.||d==4.||d==5.)?smoothstep(283.,293.,p.y+2.*tide):0.;
        float pool=smoothstep(.0,.45,cos(p.x*.028+p.y*.087)+sin(p.y*.31+p.x*.014)+rain-.75);
        float strength=wet*pool*(.015+.23*rain)+water*.37;
        if(d==1. && p.y<90. && u_time.w>1.)uv.x+=floor(sin(p.y*.37+t*4.)*.8+.5)*px.x;
        col=readAt(uv);
        if(strength>.01){
            vec2 ref=vec2(uv.x+floor(tide*2.+ripple*rain*5.-1.)*px.x,(174.-(p.y-174.)*.76-u_place.y+floor(tide+ripple*rain*4.))*px.y);
            vec3 mirror=readAt(ref)*vec3(.78,.77,1.);
            col=mix(col,mirror,strength);
            col+=vec3(.07,.24,.27)*strength*step(.8,ripple);
        }
        if(u_air.z>.03 && wet>0. && u_time.w>1.) {
            vec2 wetTile=vec2(38.,18.);
            vec2 cell=floor(p/wetTile);
            vec2 dr=(fract(p/wetTile)-.5)*vec2(38.,31.);
            float age=fract(t*1.7+hash(cell));
            float band=abs(length(dr)-age*9.);
            float strike=step(hash(cell+floor(t*.9)),u_air.z)*step(band,1.);
            col+=vec3(.21,.29,.34)*strike*(1.-age)*pool*wet;
        }
        // Light on the ground widens away from a doorway. Lamps are set
        // back from the near parapet. Keep both anchored to world space.
        float bay = abs(mod(p.x,240.)-120.);
        float recess = 1.-smoothstep(0.,10.,abs(p.y-174.));
        float street = smoothstep(171.,180.,p.y);
        float nightfall = 1.-daylight;
        float door = 1.-smoothstep(6.,58.,length(vec2(bay, (p.y-175.)*1.28)));
        vec2 lamp = vec2(mod(p.x+180.,480.)-240., (p.y-270.)*1.41);
        float poolLight = 1.-smoothstep(10.,86.,length(lamp));
        col *= 1.-.35*recess*smoothstep(15.,38.,bay);
        col *= 1.-.19*nightfall*street;
        col += vec3(1.,.71,.29)*door*street*(.08+.26*nightfall);
        col += vec3(1.,.61,.21)*poolLight*(.035+.43*nightfall);
        gl_FragColor=vec4(col,1.);
        return;
    }
    float light=smoothstep(.54,.98,max(col.r,max(col.g,col.b)));
    // Localized window and sign illumination follows the electrical grid.
    // Keep bright reflected streaks from bleaching the street at noon.
    float signWave=.94+.06*sin(3.*t+floor(p.x/65.))-.18*step(.977,sin(t*9.2+floor(p.x/48.)));
    signWave=mix(signWave,1.,u_air.y);
    vec3 night=vec3(.83,.84,.98);
    vec3 tint=mix(night,vec3(1.03,1.07,1.01),daylight)+gold*vec3(.14,.045,-.04);
    col*=mix(vec3(.97,.94,1.),tint,outside);
    // Cool skylight fills occluded daylight shadows. Lamps retain amber
    // cores at night without lifting every lit window to paper white.
    col+=mix(vec3(.036,.033,.051),vec3(.084,.11,.115),daylight)*outside*(1.-light);
    col=mix(col, vec3(dot(col,vec3(.30,.55,.15))), .14*daylight*outside);
    col*=1.-.09*light*daylight*outside;
    // Keep deep plum contours and open the midtones without a grey veil.
    col+=outside*(col-vec3(.37))*.105;
    // Skylight falls away in the evening. Preserve the warm local lights
    // around counters and desks on both floors.
    if (outside<.5) {
        float ambient=(1.-daylight)*(1.-light);
        col*=mix(vec3(1.),vec3(.74,.78,.94),ambient);
        col+=warm*light*(.055+.10*ambient);
    }
    col=mix(col,col*vec3(.79,.85,.98),.34*wet*(1.-rain));
    // Cloud cover softens direct sun while the warm shop windows stay legible.
    vec3 overcast=col*vec3(.78,.84,.98)+vec3(.028,.049,.061);
    col=mix(col,overcast,clouds*(1.-.61*light));
    col+=light*col*(1.-daylight+.27*clouds)*signWave*.24*outside;
    if(u_time.w>1.){
        vec3 bloom=readAt(uv+px*vec2(2.,0.))+readAt(uv-px*vec2(2.,0.))
                  +readAt(uv+px*vec2(0.,2.))+readAt(uv-px*vec2(0.,2.));
        col+=max(bloom*.25-.49,vec3(0.))*.20;

    }
    float shafts=pow(max(0.,cos((p.x+.34*p.y)*.055+sin(t*.3)*.4)),10.)*(1.-uv.y);
    col+=warm*shafts*(.024+.08*gold)*outside*(1.-clouds);
    float fog=(u_place.w*.31+(d==4.?.16:.018))*(1.-uv.y)*outside;
    col=mix(col,vec3(.48,.62,.74),fog);
    vec2 q=uv-.5;
    col*=1.-.31*dot(q,q);
    gl_FragColor=vec4(col,1.);
}
