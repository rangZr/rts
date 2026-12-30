extends SceneTree
func _init():
    print("A ", FileAccess.get_sha256("res://tests/golden/v060_workers.json"))
    print("B ", FileAccess.get_sha256("res://tests/golden/economy_land_workers.json"))
    print("A size ", FileAccess.get_file_as_bytes("res://tests/golden/v060_workers.json").size())
    print("B size ", FileAccess.get_file_as_bytes("res://tests/golden/economy_land_workers.json").size())
    quit()
