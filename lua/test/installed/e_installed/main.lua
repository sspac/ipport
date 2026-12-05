-- a mod installed through the port's ADD MOD (mods/<id>/): its main.lua runs too
local mod = RegisterMod("installed-test", 1)
Isaac.DebugString("[installed-test] ran from mods/")
