## Espacios de equipamiento.
##
## Son 6 categorías; "armas" ocupa dos espacios (mano derecha + mano izquierda):
##   Armas (MAIN_HAND + OFF_HAND), Casco, Pechera, Rodilleras, Botas, Capa.
class_name EquipmentSlot
extends RefCounted

enum Slot { MAIN_HAND, OFF_HAND, HELMET, CHEST, KNEES, BOOTS, CAPE }

## Sockets (nodos dentro del cuerpo) donde se coloca el visual de cada espacio.
## Rodilleras y botas usan dos sockets: la escena se coloca una vez por pierna.
const SOCKET_NAMES := {
	Slot.MAIN_HAND: [&"MainHandSocket"],
	Slot.OFF_HAND: [&"OffHandSocket"],
	Slot.HELMET: [&"HelmetSocket"],
	Slot.CHEST: [&"ChestSocket"],
	Slot.KNEES: [&"KneeSocketR", &"KneeSocketL"],
	Slot.BOOTS: [&"FootSocketR", &"FootSocketL"],
	Slot.CAPE: [&"CapeSocket"],
}

const DISPLAY_NAMES := {
	Slot.MAIN_HAND: "Mano derecha",
	Slot.OFF_HAND: "Mano izquierda",
	Slot.HELMET: "Casco",
	Slot.CHEST: "Pechera",
	Slot.KNEES: "Rodilleras",
	Slot.BOOTS: "Botas",
	Slot.CAPE: "Capa",
}
