#version 330
in vec3 vNormal;
in vec3 vEyePosition;
in vec2 vUV;
in vec3 vLocalPosition;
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
uniform sampler2D Texture0,TextureRust;
uniform float TextureRustA;
uniform vec4 TexturePainColor;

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
void main(){vec4 base=texture(Texture0,vUV);vec4 rust=texture(TextureRust,vUV);
 base.rgb=mix(base.rgb,rust.rgb,rust.a*TextureRustA);
 float value=max(base.r,max(base.g,base.b));
 float paint=smoothstep(.16,.48,value);
 vec3 colour=max(base.rgb,vec3(.035,.038,.042));
 // Amber end lenses on the supplied rooftop light bar, lit by world light.
 float lens=step(2.12,vLocalPosition.y)*step(vLocalPosition.y,2.17)
     *step(2.99,vLocalPosition.z)*step(vLocalPosition.z,3.37)
     *step(.65,abs(vLocalPosition.x))*step(abs(vLocalPosition.x),.80);
 colour=mix(colour,vec3(.84,.39,.045),lens*.82);
 vec3 shaded=surface(colour,mix(.75,.32,paint),mix(.12,.30,paint));
 fragColor=vec4(reflected(shaded,mix(.08,.21,paint)),TexturePainColor.a);}
