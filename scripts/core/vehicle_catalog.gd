class_name VehicleCatalog
extends RefCounted
## Central registry for all playable vehicle classes (Sports Cars, Supercars, Racing Bikes).

const VEHICLE_PATHS: Array[String] = [
	"res://resources/vehicles/vyrox_gt.tres",
	"res://resources/vehicles/vyrox_apex_x.tres",
	"res://resources/vehicles/vyrox_volt_r.tres",
]

static func get_all_vehicles() -> Array[VehicleData]:
	var list: Array[VehicleData] = []
	for path in VEHICLE_PATHS:
		var res := load(path) as VehicleData
		if res != null:
			list.append(res)
	return list

static func get_vehicle_by_id(vehicle_id: String) -> VehicleData:
	for v in get_all_vehicles():
		if v.id == vehicle_id:
			return v
	var fallback := get_all_vehicles()
	return fallback[0] if not fallback.is_empty() else VehicleData.new()

static func get_class_label(vehicle_class: VehicleData.VehicleClass) -> String:
	match vehicle_class:
		VehicleData.VehicleClass.SPORTS_CAR:
			return "SPORTS CAR"
		VehicleData.VehicleClass.SUPERCAR:
			return "SUPERCAR"
		VehicleData.VehicleClass.RACING_BIKE:
			return "RACING BIKE"
		_:
			return "VEHICLE"
