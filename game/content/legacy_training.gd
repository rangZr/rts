@tool
extends RefCounted
## Prices serialized by the TIDE4 short orders. These are contracts, not troop stats.
## Retire when the last TIDE4 peer and recording have migrated.
const TERMS = {
	"sword":{"cost":[5,0,0,4],"age":1,"required_building":"camp","supply":1,"train_time":4},
	"bow":{"cost":[5,2,0,4],"age":1,"required_building":"camp","supply":1,"train_time":4},
	"spear":{"cost":[6,0,2,4],"age":1,"required_building":"camp","supply":1,"train_time":4},
	"monk":{"cost":[8,0,2,5],"age":2,"required_building":"school","supply":1,"train_time":4},
	"mage":{"cost":[9,0,4,5],"age":2,"required_building":"school","supply":2,"train_time":4},
	"raider":{"cost":[7,0,1,4],"age":2,"required_building":"camp","supply":1,"train_time":4}
}
