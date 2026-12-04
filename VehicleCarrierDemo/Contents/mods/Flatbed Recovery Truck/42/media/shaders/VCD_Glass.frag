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
uniform sampler2D TextureRust;
uniform float TextureRustA;
uniform vec4 TexturePainColor;
uniform float Alpha;

uniform sampler2D TextureReflectionA,TextureReflectionB;
uniform vec3 ReflectionParam;
vec3 reflected(vec3 colour,float strength){
 if(ReflectionParam.y+ReflectionParam.z<.001)return colour;
 vec3 ray=reflect(safeUnit(vEyePosition),safeUnit(vNormal));
 float denom=2.0*sqrt(max(.00001,ray.x*ray.x+ray.y*ray.y+(ray.z+1.0)*(ray.z+1.0)));
 vec2 uv=ray.xy/denom+.5;
 vec3 environment=mix(texture(TextureReflectionB,uv).rgb,texture(TextureReflectionA,uv).rgb,ReflectionParam.x);
 float rim=pow(1.0-abs(dot(safeUnit(vNormal),safeUnit(-vEyePosition))),4.0);
 return mix(colour,environment*clamp(AmbientColour*1.5,0.0,1.0)*TintColour,strength*(.25+.75*rim));
}
void main(){vec4 base=vec4(.18,.29,.34,1.0);base.rgb=mix(base.rgb,texture(TextureRust,vUV).rgb,texture(TextureRust,vUV).a*TextureRustA);if(base.a<.01)discard;vec3 n=safeUnit(vNormal);float edge=pow(1.0-abs(dot(n,safeUnit(-vEyePosition))),5.0);vec3 sky=AmbientColour*vec3(.48,.62,.72)*(0.3+0.7*max(n.y,0.0));vec3 colour=mix(surface(base.rgb,.12,.65),sky,.12+.45*edge);fragColor=vec4(reflected(colour,.7),TexturePainColor.a);}
