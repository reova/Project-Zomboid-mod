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
 vec4 base=texture(Texture,vUV);if(base.a<.01)discard;
 float value=max(base.r,max(base.g,base.b));
 float radius=length(vLocalPosition.yz);
 float metal=smoothstep(.10,.24,value)*(1.0-smoothstep(.30,.36,radius));
 vec3 rubber=max(base.rgb,vec3(.050,.053,.057));
 float angle=atan(vLocalPosition.y,vLocalPosition.z);
 float grooves=.5+.5*cos(angle*48.0);float fade=1.0-smoothstep(.05,.16,fwidth(angle));
 rubber*=1.0-.11*grooves*fade*smoothstep(.35,.42,radius);
 vec3 colour=mix(rubber,base.rgb*1.12,metal);
 fragColor=vec4(surface(colour,mix(.93,.34,metal),mix(.065,.46,metal)),Alpha);
}
