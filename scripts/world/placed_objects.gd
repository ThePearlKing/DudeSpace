class_name PlacedObjects
## What each placeable item id turns into once it is standing in the world.

static func make(id: String) -> Node3D:
	match id:
		"tv": return TVSet.TV.new()
		"tvbig":
			var tvb := TVSet.TV.new()
			tvb.big = true
			return tvb
		"camtv": return TVSet.SpyCam.new()
		"chest": return Chest.new()
		"spawnbeacon": return SpawnBeacon.new()
		"furnace": return Furnace.new()
		"coinifier": return Coinifier.new()
		"autominer": return AutoMiner.new()
		"autominer2": return AutoMiner.new().setup(2)
		"autominer3": return AutoMiner.new().setup(3)
		"crusher": return Factory.Crusher.new()
		"benchlab": return Factory.BenchLab.new()
		"ultimabatt": return EMachines.UltimaBattery.new()
		"chemlab": return Factory.Processor.new().setup("chem", 1)
		"chemlab2": return Factory.Processor.new().setup("chem", 2)
		"chemlab3": return Factory.Processor.new().setup("chem", 3)
		"electrolyser": return Factory.Processor.new().setup("electro", 1)
		"electrolyser2": return Factory.Processor.new().setup("electro", 2)
		"separator": return Factory.Processor.new().setup("sep", 1)
		"separator2": return Factory.Processor.new().setup("sep", 2)
		"cryoplant": return Factory.Processor.new().setup("cryo", 1)
		"cryoplant2": return Factory.Processor.new().setup("cryo", 2)
		"voidsiphon": return Factory.Processor.new().setup("void", 3)
		"growthvat": return Factory.Processor.new().setup("vat", 3)
		"arcade": return ArcadeMachine.new()
		"discmaker": return DiscMaker.new()
		"alloyfurn": return Factory.AlloyFurnace.new().setup(1)
		"alloyfurn2": return Factory.AlloyFurnace.new().setup(2)
		"alloyfurn3": return Factory.AlloyFurnace.new().setup(3)
		"generator": return EMachines.Generator.new()
		"coaldrill": return EMachines.CoalDrill.new()
		"bioreactor": return EMachines.Bioreactor.new()
		"rtg": return EMachines.RTG.new()
		"netanalyser": return EMachines.NetworkAnalyser.new()
		"creativegen": return EMachines.CreativeGen.new()
		"prisreactor": return EMachines.PrismReactor.new()
		"teleporter": return EMachines.Teleporter.new()
		"extender": return EMachines.Extender.new()
		"itemdrop": return ItemDrop.new()
		"waypoint": return Waypoint.new()
		"capacitor": return EMachines.Capacitor.new()
		"efurnace": return EMachines.EFurnace.new()
		"eseller": return EMachines.ESeller.new()
		"atm": return ATM.new()
		"ecomputer": return Computers.EComputer.new()
		"scomputer": return Computers.SorterComputer.new()
		"ultracap": return EMachines.UltraCapacitor.new()
		"elight": return EMachines.ELight.new()
		"switch": return EMachines.Switch.new()
		"lightbox": return EMachines.LightBox.new()
		"bench":
			var bn := Bench.new()
			return bn
		"nterm": return NeuralinkTerminal.new()
		"radio": return RadioTower.new()
		"modsynth": return ModSynth.new()
		"modsynth2":
			var ms2 := ModSynth.new()
			ms2.mk2 = true
			return ms2
		"modsynth3":
			var ms3 := ModSynth.new()
			ms3.mk3 = true
			return ms3
		"house": return House.new()
		"furn": return Furniture.new()
		"chairseat":
			var cn := Bench.new()
			cn.is_bench = false
			return cn
		"nreactor": return EMachines.NuclearReactor.new()
		"rocket": return Rocket.new()
		"rocket2":
			var r2 := Rocket.new()
			r2.mk2 = true
			return r2
	return null

# --------------------------------------------------------------- animals
