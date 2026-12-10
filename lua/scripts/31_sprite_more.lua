-- ipport lua layer: more of Sprite, from the animation functions of the image (0x89e82c .. 0x89eeb8).
-- The overlay is the mirror of the main animation: state at +0x60 instead of +0x30 (see anim_state in 30_game.lua),
-- Play 0x89ec38 (main 0x89e82c), the core "set" 0x89ecc0 (main 0x89e8b4), set-with-frame 0x89ee7c (main 0x89eab8).

local ffi = require("ffi")
local P = __PORT
local Sprite = P.api_objs.Sprite

function Sprite:PlayOverlay(name, force) P.fn(0x89ec38, "void (*)(void *, const char *, int)")(self.ptr, name, force and 1 or 0) end
function Sprite:SetOverlayFrame(name, frame)
    if frame == nil then                      -- SetOverlayFrame(frame): the overlay's current animation
        local st = ffi.cast("uint8_t *", self.ptr) + 0x60
        if ffi.cast("void **", st + 8)[0] ~= nil then P.fn(0x89d318, "void (*)(void *, float)")(st, name) end
        return
    end
    P.fn(0x89ee7c, "void (*)(void *, const char *, int)")(self.ptr, name, frame)
end
-- SetAnimation / SetOverlayAnimation(name, reset = true): the core setters take the same "force" flag Play does (0x89e82c
-- tests it first); SetFrame passes 1, so reset maps to it
function Sprite:SetAnimation(name, reset)
    return P.fn(0x89e8b4, "int (*)(void *, const char *, int)")(self.ptr, name, (reset == nil or reset) and 1 or 0) ~= 0
end
function Sprite:SetOverlayAnimation(name, reset)
    return P.fn(0x89ecc0, "int (*)(void *, const char *, int)")(self.ptr, name, (reset == nil or reset) and 1 or 0) ~= 0
end
function Sprite:GetFilename() return rawget(self, "path") or "" end
