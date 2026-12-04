extends NavigationRegion3D

# NavMesh has to he updated per door buy and reading the level can be done at the beginning of the game
var level_geometry := NavigationMeshSourceGeometryData3D.new()

# Linked doors all call rebake() in the same frame when they open
# The first call claims the rebuild and the rest return early, so we only bake once per purchase
# Released after the frame wait, so every gate that closed this frame is included in that one bake
var rebake_pending := false

func _ready() -> void:
	add_to_group("nav_region")
	await get_tree().process_frame # Read level geometry after building the level
	NavigationServer3D.parse_source_geometry_data(navigation_mesh, level_geometry, self)
	#print("level has data: ", level_geometry.has_data())
	rebake()

func _on_bake_done():
	NavigationServer3D.region_set_navigation_mesh(get_rid(), navigation_mesh)
	#print("polygons: ", navigation_mesh.get_polygon_count())
	
func rebake() -> void:
	if rebake_pending: return # A rebuild is already queued for this frame
	rebake_pending = true
	
	await get_tree().process_frame # Frame is over, so the next purchase can rebuild again
	rebake_pending = false
	
	var new_geometry := NavigationMeshSourceGeometryData3D.new()
	# New copy from unblocked geometry only adding gates that are still there
	new_geometry.merge(level_geometry) 
	get_tree().call_group("gates", "add_nav_blocker", new_geometry)
	# Bakes Nav Mesh in a background thread
	NavigationServer3D.bake_from_source_geometry_data_async(navigation_mesh, new_geometry, _on_bake_done)
