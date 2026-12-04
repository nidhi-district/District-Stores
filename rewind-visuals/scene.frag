precision highp float;
uniform sampler2D uA, uB, uAbg, uBbg;
uniform vec4 uRect;
uniform vec2 uRes, uFocA, uFocB, uPointer;
uniform vec4 uArtA, uArtB; // source centre y, scale, destination y, has clean background
uniform float uF, uTime, uIdle, uRevA, uRevB;
uniform int uMode;
const float PI = 3.14159265;
float h21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float vnoise(vec2 p){
  vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
  return mix(mix(h21(i),h21(i+vec2(1.,0.)),f.x),mix(h21(i+vec2(0.,1.)),h21(i+vec2(1.,1.)),f.x),f.y);
}
float fbm(vec2 p){float s=0.,a=.5;for(int i=0;i<4;i++){s+=a*vnoise(p);p=p*2.02+3.1;a*=.5;}return s;}
float ease(float t){t=clamp(t,0.,1.);return t*t*(3.-2.*t);}
vec3 tex(sampler2D t,vec2 uv){return texture2D(t,clamp(uv,vec2(.0005),vec2(.9995))).rgb;}
// Dark marbled ribbons: the reference's warm metal and cool blue, kept behind the copy.
vec3 backdrop(vec2 uv){
  float time=uTime*.018*uIdle;
  vec2 p=uv+uPointer*.012*uIdle;
  p.x+=.10*sin(p.y*5.4+time)+.035*sin(p.y*11.-time);
  float field=p.x*5.8+p.y*2.2+1.5*fbm(p*2.1+vec2(time,-time*.6));
  float ribbon=pow(.5+.5*sin(field*3.5),12.);
  float halo=pow(.5+.5*sin(field*3.5+.45),4.);
  float cool=.5+.5*sin(field*1.3+1.2);
  vec3 metal=mix(vec3(.34,.075,.025),vec3(.025,.10,.24),cool);
  vec3 col=vec3(.022,.024,.033)+metal*(ribbon*.42+halo*.12);
  // Keep a quiet reading area through the upper half.
  col*=mix(.52,1.,smoothstep(.34,.72,p.y));
  float grain=(h21(floor(uv*uRes*.55)+floor(uTime*5.*uIdle))- .5)*.012;
  return max(col+grain,vec3(0.));
}
vec3 scene(sampler2D full,sampler2D bg,float reveal,vec2 uv,vec4 art){
  vec3 b=backdrop(uv);
  if(art.w<-.5)return b;
  vec2 drift=uPointer*vec2(.006,.004)*uIdle;
  vec2 q=(uv-vec2(.5,art.z)-drift)/art.y+vec2(.5,art.x);
  if(q.x<0.||q.y<0.||q.x>1.||q.y>1.)return b;
  vec3 picture=tex(full,q);
  float mask;
  if(art.w>.5){
    vec3 base=tex(bg,q);
    mask=smoothstep(.035,.16,length(picture-base));
  }else{
    // Older opening plates have no background-only pass; key their dark neutral field.
    float high=max(picture.r,max(picture.g,picture.b));
    float low=min(picture.r,min(picture.g,picture.b));
    mask=smoothstep(.16,.40,high)*smoothstep(.035,.16,high-low)*smoothstep(.28,.40,q.y);
  }
  mask*=smoothstep(.46,.54,uv.y)*(1.-smoothstep(.94,.98,uv.y));
  return mix(b,picture,mask*reveal*.84);
}
vec3 SA(vec2 uv){return scene(uA,uAbg,uRevA,uv,uArtA);}
vec3 SB(vec2 uv){return scene(uB,uBbg,uRevB,uv,uArtB);}
void main(){
  vec2 px=vec2(gl_FragCoord.x,uRes.y-gl_FragCoord.y);
  vec2 uv=(px-uRect.xy)/uRect.zw;
  float f=uF,m=sin(PI*f);
  if(f<.0001){gl_FragColor=vec4(SA(uv),1.);return;}
  vec3 c;
  if(uIdle<.5||uMode==9){
    c=f<.5?SA(uv):SB(uv);
  }else if(uMode==2){
    float d=length((uv-uFocA)*vec2(402./874.,1.));
    float r=ease(f)*1.15;
    c=mix(SB(uv),SA(uv),smoothstep(r-.012,r+.012,d));
    c+=exp(-pow((d-r)*65.,2.))*m*vec3(.20,.12,.28);
  }else if(uMode==3){
    float n=fbm(uv*vec2(2.6,3.6)+4.);
    float t=f*1.3-.15;
    c=mix(SA(uv),SB(uv),smoothstep(n-.035,n+.035,t));
    c+=exp(-pow((t-n)*34.,2.))*m*vec3(.42,.16,.045);
  }else{
    // A single gentle wave wipe, with no drips, bulge, strips or full-screen melt.
    float edge=1.-ease(f)+.025*sin(uv.x*PI*2.+f*3.)*m;
    c=mix(SA(uv),SB(uv),smoothstep(edge-.012,edge+.012,uv.y));
  }
  gl_FragColor=vec4(clamp(c,0.,1.),1.);
}
