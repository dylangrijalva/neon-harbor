varying vec2 v_uv;
uniform vec4 u_time; // time, hours, wetness, quality
uniform vec4 u_air; // clouds, reduced flashing, falling rain, backdrop id (0 = composite, 1 = street)
uniform vec4 u_place; // world offset, district (-1 indoors), backdrop flip or composite fog
const vec2 px=vec2(1.0/480.0,1.0/270.0);
const vec3 warm=vec3(1.,.57,.23);
vec3 readAt(vec2 uv){ return texture2D(gm_BaseTexture,clamp(uv,px*.5,1.-px*.5)).rgb; }
float hash(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.005837))));}
float opening(vec2 p,vec4 box){
    vec2 edge=min(p-box.xy,box.zw-p);
    return smoothstep(-2.,3.,min(edge.x,edge.y));
}
// Windows are specified in native, unmirrored plate coordinates. The soft
// transition stays just inside the frame. Keep lamps and signs on the wall
// independent from the light that comes through the glass.
float glazing(vec2 p,float id,float d){
    if(id==1.){
        // Sky is visible on arrival between the upper edges of the roofs.
        // Restrict weather tinting to that sliver, above the shop signs.
        if(d==4.||d==1.) return 0.;
        return 1.-smoothstep(16.,40.,p.y);
    }
    vec2 side=vec2(abs(p.x-240.),p.y);
    if(id==24.)return max(opening(p,vec4(158.,99.,320.,135.)),opening(side,vec4(180.,54.,217.,132.)));
    if(id==27.)return opening(p,vec4(141.,32.,328.,112.));
    if(id==32.)return opening(side,vec4(152.,45.,220.,124.));
    if(id==33.)return opening(p,vec4(163.,9.,317.,59.));
    if(id==34.)return opening(p,vec4(76.,8.,404.,80.));
    if(id==39.||id==43.)return 1.-smoothstep(87.,111.,p.y);
    if(id==42.)return (1.-smoothstep(45.,85.,p.y))*(1.-opening(p,vec4(190.,40.,290.,95.)));
    if(id>=36.&&id<=43.&&id!=40.)return 1.-smoothstep(45.,85.,p.y);
    if(id==44.)return opening(p,vec4(187.,50.,302.,139.)) * smoothstep(32.,37.,distance(p,vec2(240.,36.)));
    if(id==45.)return opening(p,vec4(68.,14.,417.,114.)) * smoothstep(16.,20.,length(vec2(abs(p.x-240.)-86.,p.y-30.)));
    if(id==46.)return opening(p,vec4(132.,42.,368.,107.));
    if(id==47.)return 1.-smoothstep(55.,59.,distance(p,vec2(246.,81.)));
    if(id==48.){
        float machine=opening(p,vec4(281.,124.,331.,155.));
        return opening(p,vec4(199.,67.,337.,139.))*(1.-machine);
    }
    if(id==49.){
        float glass=opening(p,vec4(118.,-5.,362.,146.));
        // The tiered nursery bench and the central plant sit in front
        // of the glazing. Keep the cool sky off the indoor leaves.
        float bench=smoothstep(108.,129.,p.y);
        float herb=(1.-smoothstep(22.,62.,abs(p.x-240.)))*smoothstep(72.,94.,p.y);
        return glass*(1.-max(bench,herb))*smoothstep(19.,25.,distance(p,vec2(240.,39.)));
    }
    if(id==50.)return opening(p,vec4(179.,25.,308.,100.));
    if(id==51.){
        // The brass telescope, its pivot and the two lanterns are indoors.
        float barrel=opening(vec2(p.x,p.y+.34*(p.x-340.)),vec4(309.,88.,372.,106.));
        float mount=opening(p,vec4(333.,100.,356.,128.));
        float glass=opening(p,vec4(196.,31.,404.,120.)) * smoothstep(11.,18.,length(vec2(abs(p.x-309.)-66.,p.y-34.)));
        return glass*(1.-max(barrel,mount));
    }
    return 0.;
}
vec3 skylight(vec3 col,vec2 p,float id,float d,float day,float gold,float cover){
    float aperture=glazing(p,id,d);
    if(aperture<=0.)return col;
    // Preserve the dark mullions and distant silhouettes. Map pink clouds to
    // lavender at dusk, blue-grey in daylight and deep indigo after dark.
    float value=dot(col,vec3(.32,.55,.13));
    float clouds=smoothstep(.16,.52,value);
    float disc=smoothstep(.774,.826,value)*smoothstep(.86,.96,col.r);
    vec3 midnight=vec3(.035,.045,.14)+vec3(.24,.37,.48)*value*value;
    midnight+=vec3(.59,.59,.48)*disc*(1.-cover);
    if(id>=44.||id==27.){
        midnight+=vec3(.012,.034,.071)*clouds;
        // Leave the train's lit windows visible behind the mullions.
        if(id==44.||id==45.||id==46.||id==48.||id==50.||id==51.){
            float bulbs=smoothstep(.25,.45,col.r-col.b)*smoothstep(.66,.86,col.r);
            float waterline=(id==45.||id==51.)?76.:82.;
            midnight=mix(midnight,col,bulbs*smoothstep(waterline-4.,waterline+4.,p.y)*.86);
        }
    }
    // Cool glints over the water and lit cabin windows on the skyline.
    if(id==39.||id==43.){
        vec2 moon=id==39.?vec2(370.,45.):vec2(408.,66.);
        midnight+=vec3(.07,.12,.15)*(1.-smoothstep(8.,45.,distance(p,moon)))*(1.-cover);
        float tower=1.-smoothstep(13.,30.,abs(p.x-(id==39.?301.:240.)));
        midnight=mix(midnight,col,tower*smoothstep(.46,.72,value));
    }
    vec3 noon=vec3(.015,.12,.22)+vec3(.86,.85,.73)*value;
    vec3 sky=mix(midnight,noon,day);
    sky=mix(sky,col,gold);
    sky=mix(sky,vec3(.28,.37,.48)*(.52+day*.72)+sky*.13,cover*.73);
    return mix(col,sky,clouds*aperture);
}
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
        vec2 local=vec2(mix(p.x,479.-p.x,u_place.w),p.y);
        float cover=clamp(clouds+u_air.z*.83,0.,1.);
        col=skylight(col,local,u_air.w,d,daylight,gold,cover);
        if(u_air.w>1.){
            // Reflected skylight in the harbor, on the ropeway deck and on
            // the conservatory tiles fades with the view above the horizon.
            if(u_air.w==39.||u_air.w==43.||u_air.w==49.||u_air.w==41.){
                float floorY=u_air.w==39.?81.:139.;
                float sheen=smoothstep(floorY-15.,floorY+34.,p.y);
                float lamp=smoothstep(.59,.86,dot(col,vec3(.32,.55,.13)));
                if(u_air.w==41.)sheen=smoothstep(55.,160.,p.y);
                if(u_air.w==39.)lamp*=smoothstep(15.,31.,abs(p.x-370.));
                col=mix(col,col*vec3(.47,.64,.94)+vec3(.00,.019,.04),sheen*(1.-lamp*.87)*(1.-daylight)*(1.-gold));
            }
            gl_FragColor=vec4(col,1.);
            return;
        }
        float tide=sin(p.y*1.65+t*2.3+sin(p.x*.065+t))+.6*sin(t*4.+p.y*.6);
        float ripple=hash(vec2(floor(p.x/16.),p.y+floor(t*8.)));
        float water=(d==3.||d==4.||d==5.)?smoothstep(296.,301.,p.y+2.*tide):0.;
        float pool=smoothstep(.0,.45,cos(p.x*.028+p.y*.087)+sin(p.y*.31+p.x*.014)+rain-.75);
        float stone=hash(floor(p/vec2(13.,9.)));
        float strength=wet*pool*(.01+(.19+.14*stone)*rain)+water*.38;
        if(water>0. && u_time.w>.5){
            float foam=step(.88,hash(vec2(floor((p.x+tide*2.)/7.),p.y)));
            col+=vec3(.12,.18,.21)*foam*water*(.6+.4*tide);
        }
        if(d==1. && p.y<65. && u_time.w>1.){
            uv.x+=floor(sin(p.y*.37+t*4.)*.8+.5)*px.x;
            col=readAt(uv);
        }
        if(u_time.w>.5 && strength>.01){
            vec2 ref=vec2(uv.x+floor(tide*2.+ripple*rain*5.-1.)*px.x,(174.-(p.y-174.)*.76-u_place.y+floor(tide+ripple*rain*4.))*px.y);
            // Keep splintered highlights in distinct bands, on whole texels.
            ref=(floor(ref/px)+.5)*px;
            vec3 mirror=skylight(readAt(ref),floor(ref/px)+u_place.xy,1.,d,daylight,gold,cover)*vec3(.78,.77,1.);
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
        float door = 1.-smoothstep(6.,76.,length(vec2(bay, (p.y-175.)*1.28)));
        float poolLight = 0.;
        for(int i=0;i<3;i++){
            float slot=mod(d*2.+float(i)*3.,5.);
            float lampX=float(i)*480.+54.+53.*slot+step(3.,slot)*115.;
            vec2 lamp=vec2(p.x-lampX,(p.y-270.)*1.41);
            poolLight+=1.-smoothstep(10.,86.,length(lamp));
        }
        // Keep the roof in cool ambient light. Compress the brightest fine
        // brickwork behind the actors without filtering the source pixels.
        float eaves=1.-smoothstep(96.,182.,p.y);
        vec3 air=mix(vec3(.19,.18,.33),vec3(.42,.47,.48),daylight);
        col=mix(col,air,(.05+.13*eaves)*(1.-street));
        col *= 1.-.35*recess*smoothstep(15.,38.,bay);
        // The walk between the storefronts and the near parapet catches
        // pools of sun between the high-level trusses. Occlusion deepens
        // toward the ground at the foot of each pillar.
        float sidewall=smoothstep(77.,116.,bay);
        float rafter=mod(p.x-.82*p.y+14.,237.);
        float umbra=1.-smoothstep(4.,20.,abs(rafter-76.));
        col*=1.-.24*sidewall*recess-.19*nightfall*street;
        col*=1.-.17*umbra*street*daylight*(1.-cover);
        float lane=(1.-smoothstep(18.,65.,abs(p.y-235.)))*street;
        // Central's pale platform compensates for the darker covered bays.
        float openSun=(d==6.?0.30:0.77)*daylight*(1.-cover);
        col+=vec3(.064,.052,.024)*lane*openSun;
        if(d==6.)col*=1.-.048*lane*daylight;
        // Keep secondary mortar and road flecks in a tighter value range.
        float luma=dot(col,vec3(.30,.56,.14));
        float paper=1.-smoothstep(.54,.80,luma);
        col=mix(col,air,paper*(.042+.045*street)*daylight);
        vec2 lantern=vec2(bay-25.,(p.y-125.)*1.13);
        col+=vec3(.20,.109,.026)*(1.-smoothstep(3.,34.,length(lantern)))*(.38+.62*nightfall);
        col += vec3(1.,.71,.29)*door*street*(.065+.22*nightfall);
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
    // Stagger two banks of fog in world coordinates. The track remains
    // clear close to the viewer even in the densest weather.
    float bank=.5+.5*sin(p.x*.014+t*.23+sin(p.y*.021-t*.09)*1.9);
    float mist=.5+.5*cos(p.x*.033+p.y*.046+t*.31);
    fog+=u_place.w*outside*(.06*bank+.04*mist)*(1.-uv.y*uv.y);
    col=mix(col,vec3(.48,.62,.74),fog);
    vec2 q=uv-.5;
    col*=1.-.31*dot(q,q);
    gl_FragColor=vec4(col,1.);
}
