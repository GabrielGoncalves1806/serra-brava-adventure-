shader_type spatial;
render_mode cull_disabled, vertex_lighting, specular_disabled, shadows_disabled;
// O mesmo mato, com a luz contada na ponta da folha em vez de em cada pixel, e sem receber sombra.
#include "res://scripts/mundo/relva_corpo.gdshaderinc"
