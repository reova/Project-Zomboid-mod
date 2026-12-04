#version 330
layout(location=0) in vec3 vertex;
layout(location=1) in vec3 normal;
layout(location=2) in vec2 uv;
uniform mat4 ModelViewProjection;
uniform mat4 transform;
uniform float targetDepth=0.5;
out vec3 vNormal;
out vec3 vEyePosition;
out vec2 vUV;
out vec3 vLocalPosition;
void main(){
 vUV=uv;
 vLocalPosition=vertex;
 vNormal=mat3(transform)*normal;
 vec4 p=ModelViewProjection*transform*vec4(vertex,1.0);
 vEyePosition=p.xyz-vec3(-.2,.2,.2);
 p.z+=2.0*(targetDepth-0.5);
 gl_Position=p;
}
