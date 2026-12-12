class_name RegionManifest
extends Resource

## Paths to the auto-generated .scn chunks for this region
@export var chunk_paths: PackedStringArray = []
## Matching 3D world-space center points for camera-distance sorting
@export var chunk_centers: PackedVector3Array = []
## Optional priority chunks (e.g. entrance shell / colliders) loaded before distance-sorted chunks
@export var priority_chunk_paths: PackedStringArray = []
