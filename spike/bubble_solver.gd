class_name BubbleSolver
extends ParticleFluidSolver
## THROWAWAY (bubble spike). The stock PIC/FLIP solver plus one knob: a floor
## on the per-cell density that the pressure projection sees. The stock floor
## is air (0.0012), which exposes the Jacobi and gradient passes to an ~800:1
## density contrast when gas particles sit inside water. A higher floor makes
## gas act as a light liquid in the projection only; the per-particle
## Archimedes term in pflip_advect.glsl still uses the gas's true density.

## Set before setup(). Values <= 0.0012 keep the stock shader.
var density_floor: float = 0.0012

## pflip_compute_cell_density.glsl with MIN_DENSITY substituted. Compiled at
## runtime so the spike needs no imported shader file per floor value.
const CAPPED_SOURCE := """#version 450
layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) restrict buffer Params {
    int grid_width;
    int grid_height;
    float delta_time;
    int extra;
} params;
layout(set = 0, binding = 1, std430) restrict buffer CellMass { float data[]; } cell_mass;
layout(set = 0, binding = 2, std430) restrict buffer DensityCount { uint data[]; } density_count;
layout(set = 0, binding = 3, std430) restrict buffer CellDensity { float data[]; } cell_density;
const float AIR_DENSITY = 0.0012;
const float MIN_DENSITY = %f;
void main() {
    int x = int(gl_GlobalInvocationID.x);
    int y = int(gl_GlobalInvocationID.y);
    int w = params.grid_width;
    int h = params.grid_height;
    if (x >= w || y >= h) return;
    int idx = y * w + x;
    uint count = density_count.data[idx];
    float rho = AIR_DENSITY;
    if (count > 0u) {
        rho = cell_mass.data[idx] / float(count);
    }
    cell_density.data[idx] = max(rho, MIN_DENSITY);
}
"""


func _compile_shaders() -> void:
	super()
	if density_floor <= 0.0012:
		return
	var src := RDShaderSource.new()
	src.source_compute = CAPPED_SOURCE % density_floor
	var spirv := rd.shader_compile_spirv_from_source(src)
	var err := spirv.get_stage_compile_error(RenderingDevice.SHADER_STAGE_COMPUTE)
	if err != "":
		push_error("BubbleSolver: capped cell-density shader failed: " + err)
		return
	rd.free_rid(shader_compute_cell_density)
	shader_compute_cell_density = rd.shader_create_from_spirv(spirv)


func read_particles() -> PackedByteArray:
	## Raw particle records (pos, vel, substance, alive) for every used slot.
	if _particle_count == 0:
		return PackedByteArray()
	return rd.buffer_get_data(buf_particles, 0, _particle_count * PARTICLE_STRIDE)
