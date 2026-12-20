shader_type spatial;
render_mode specular_disabled;
uniform vec3 paint : source_color;
uniform float night;
varying vec3 pos;
varying vec3 face;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=NORMAL;
}
void fragment(){
	float x=abs(face.x)>.5?pos.z:pos.x;
	float floor_id=floor(pos.y/3.3);
	vec2 uv=fract(vec2(x/2.,pos.y/3.3));
	float pane=step(.08,uv.x)*step(uv.x,.92)*step(.24,uv.y)*step(uv.y,.82);
	vec3 sky=mix(vec3(.026,.11,.21),vec3(.11,.33,.52),uv.y);
	ALBEDO=mix(paint,sky,pane);
	if(uv.y<.065) ALBEDO=vec3(.86,.83,.76);
	float lit=step(.53,fract(sin(dot(vec2(floor(x/2.),floor_id),vec2(12.7,43.8)))*437.4));
	EMISSION=vec3(1.,.57,.18)*night*lit*pane;
}
