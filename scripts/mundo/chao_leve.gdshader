shader_type spatial;
render_mode vertex_lighting, specular_disabled;
#define RARO
const int ABERTO = 64;  // MalhaChunk.ABERTO
const int CANTO = 128;  // Cobertura.CANTO: a neve ou a grama por cima da pedra chega neste canto
#include "res://scripts/mundo/chao_leve.gdshaderinc"
