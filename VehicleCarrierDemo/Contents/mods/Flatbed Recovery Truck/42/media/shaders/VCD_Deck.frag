#version 330
in vec3 vNormal;
in vec3 vEyePosition;
in vec2 vUV;
out vec4 fragColor;
uniform vec3 AmbientColour,TintColour;
uniform vec3 Light0Direction,Light1Direction,Light2Direction,Light3Direction,Light4Direction;
uniform vec3 Light0Colour,Light1Colour,Light2Colour,Light3Colour,Light4Colour;
vec3 safeUnit(vec3 a){return a/max(length(a),0.0001);}
vec3 directLight(vec3 n,vec3 base,float rough,float spec,vec3 direction,vec3 colour){
 vec3 light=safeUnit(direction);vec3 eye=safeUnit(-vEyePosition);
 float diffuse=max(dot(n,light),0.0);
 float gloss=pow(max(dot(n,safeUnit(light+eye)),0.0),mix(100.0,10.0,rough));
 return colour*(base*diffuse+vec3(gloss*spec)*step(.001,diffuse));
}
vec3 surface(vec3 base,float rough,float spec){
 vec3 n=safeUnit(vNormal);
 // Broad model-space sky fill keeps curved surfaces legible when PZ supplies
 // only ambient daylight. It is modulated by the game's ambient (not emissive).
 vec3 sky=normalize(vec3(.45,.85,.30));
 float shape=.65+.35*max(dot(n,sky),0.0);
 vec3 result=base*AmbientColour*shape;
 result+=AmbientColour*spec*.32*pow(max(dot(n,safeUnit(sky-vEyePosition)),0.0),mix(80.0,8.0,rough));
 result+=directLight(n,base,rough,spec,Light0Direction,Light0Colour);
 result+=directLight(n,base,rough,spec,Light1Direction,Light1Colour);
 result+=directLight(n,base,rough,spec,Light2Direction,Light2Colour);
 result+=directLight(n,base,rough,spec,Light3Direction,Light3Colour);
 result+=directLight(n,base,rough,spec,Light4Direction,Light4Colour);
 return result*TintColour;
}
in vec3 vLocalPosition;
uniform sampler2D Texture;
uniform float Alpha;
void main(){
 vec4 base=texture(Texture,vUV);
 if(base.a<.01)discard;
 if(abs(vLocalPosition.y)<.012 && vNormal.y>.8){
  vec2 grid=vLocalPosition.xz/.18;vec2 cell=floor(grid);vec2 q=fract(grid)-.5;
  float signSlope=mod(cell.x+cell.y,2.0)*2.0-1.0;
  vec2 axis=normalize(vec2(1.0,signSlope));float along=dot(q,axis);float across=dot(q,vec2(-axis.y,axis.x));
  float footprint=max(fwidth(grid.x),fwidth(grid.y));float fade=1.0-smoothstep(.10,.25,footprint);
  float aa=max(.008,footprint*.6);
  float rib=(1.0-smoothstep(.06-aa,.06+aa,abs(across)))*(1.0-smoothstep(.24,.38,abs(along)));
  float edge=(1.0-smoothstep(.024-aa,.024+aa,abs(across-.055)))*(1.0-smoothstep(.24,.38,abs(along)));
  float tracks=1.0-smoothstep(.12,.20,abs(abs(vLocalPosition.x)-.57));
  base.rgb*=1.0+fade*(.18*edge-.10*rib)-.025*tracks;
 }
 fragColor=vec4(surface(base.rgb,.48,.28),Alpha);
}
