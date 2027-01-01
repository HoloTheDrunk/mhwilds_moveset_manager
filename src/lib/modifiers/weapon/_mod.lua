local data = require("lib.data")

return {
  [data.Weapon.LongSword] = require("lib.modifiers.weapon.longsword._mod"),
  [data.Weapon.InsectGlaive] = require("lib.modifiers.weapon.insect_glaive._mod"),
}
