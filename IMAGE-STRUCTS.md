# Field maps of the classes (inferred from the code)

For every class that has a vtable: each offset its virtual methods and constructor access through `this` (offsets from 0x20), with the width the code uses (`f32` float, `f64` double, `i32`/`i64` integers or pointers, `u8`, `u16`, `vec16` 16-byte copy), how many loads (`ld`) and stores (`st`) there are, and `0` in the init column when the constructor stores zero. "known name" comes from the measured tables in `lua/scripts/20_entity.lua`. Width is what the code does, not a declared type: an `i32` may be a float moved through a w register, a pointer is `i64`. Offsets below 0x3f0 in entity classes are the shared Entity base.

## IsaacAfterbirth::Cutscene::VideoPart  (vtable 0xa88498, 13 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 4 | 0 |  |  |
| 0x2f | u8 | 2 | 0 |  |  |
| 0x30 | i64 | 4 | 0 |  | Index |
| 0x38 | i64 | 3 | 0 |  | Type |
| 0x40 | i64 | 4 | 0 |  | SubType |
| 0x50 | i32 | 0 | 1 |  | _sprite |
| 0x54 | i32 | 0 | 2 |  |  |
| 0x58 | i64 | 2 | 0 |  |  |

## IsaacAfterbirth::Entity_Bomb  (vtable 0xa86fd8, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | f32/i32 | 2 | 0 |  |  |
| 0x30 | i32 | 6 | 0 |  | Index |
| 0x34 | i32 | 8 | 0 |  |  |
| 0x38 | i32 | 1 | 0 |  | Type |
| 0x3c | i32/f64 | 8 | 3 |  | Variant |
| 0x55c | i32 | 2 | 0 |  |  |
| 0x563 | u8 | 2 | 1 |  |  |
| 0x566 | u8 | 1 | 1 |  |  |
| 0x580 | i32/f64 | 1 | 4 |  |  |
| 0x584 | i32 | 2 | 3 |  |  |
| 0x658 | i64 | 2 | 0 |  |  |
| 0x668 | f64 | 3 | 0 |  |  |
| 0x68c | f32 | 2 | 0 |  |  |
| 0x690 | f32 | 3 | 1 |  |  |
| 0x698 | f32 | 1 | 1 |  |  |
| 0x69c | f32 | 4 | 0 |  |  |
| 0x6c8 | i64 | 5 | 0 |  |  |
| 0x6d8 | i64 | 2 | 0 |  |  |
| 0xc20 | i32/i64 | 5 | 9 | 0 |  |
| 0xc24 | f32/i32 | 5 | 5 |  |  |
| 0xc28 | i32 | 2 | 3 |  |  |
| 0xc30 | i64/u8 | 14 | 5 | 0 |  |
| 0xc32 | u8 | 3 | 0 |  |  |
| 0xc34 | u8 | 2 | 0 |  |  |
| 0xc38 | u8 | 6 | 3 | 0 |  |
| 0xc3c | f32/i32 | 4 | 3 |  |  |
| 0xc40 | i64 | 4 | 1 | 0 |  |
| 0xc48 | i32 | 1 | 1 |  |  |

## IsaacAfterbirth::Entity_Dummy  (vtable 0xa87398, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | i32 | 1 | 0 |  | Index |

## IsaacAfterbirth::Entity_Knife  (vtable 0xa89170, 10 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x22 | u8 | 0 | 6 |  |  |
| 0x30 | i32 | 1 | 0 |  | Index |
| 0x38 | i32 | 2 | 0 |  | Type |
| 0x3c | i32 | 1 | 0 |  | Variant |
| 0x50c | f32 | 2 | 6 |  |  |
| 0x55c | i32 | 1 | 1 |  |  |
| 0x565 | u8 | 4 | 2 |  |  |
| 0x668 | i64 | 4 | 0 |  |  |
| 0x698 | f32 | 2 | 2 |  |  |
| 0x6b4 | f32/i32 | 3 | 1 |  |  |
| 0x6c8 | i64 | 19 | 0 |  |  |
| 0x6d8 | i64 | 2 | 0 |  |  |
| 0xc20 | i64 | 16 | 3 | 0 |  |
| 0xc22 | u8 | 3 | 0 |  |  |
| 0xc23 | u8 | 2 | 0 |  |  |
| 0xc25 | u8 | 4 | 0 |  |  |
| 0xc30 | f32 | 4 | 0 |  |  |
| 0xc34 | f32 | 3 | 0 |  |  |
| 0xc38 | f32 | 4 | 2 |  |  |
| 0xc3c | f32/i32 | 8 | 3 | 0 |  |
| 0xc40 | f32 | 2 | 1 |  |  |
| 0xc54 | f32 | 2 | 1 |  |  |
| 0xc58 | f32 | 2 | 1 |  |  |
| 0xc5c | u8 | 10 | 3 | 0 |  |
| 0xcd0 | i64 | 3 | 0 |  |  |
| 0xcd8 | i64 | 2 | 0 |  |  |
| 0xce8 | i32 | 2 | 2 | 0 |  |
| 0xcec | f32/i32 | 1 | 2 |  |  |
| 0xcf4 | i32/f32 | 1 | 1 |  |  |
| 0xcf8 | i64 | 0 | 3 |  |  |
| 0xd00 | i64 | 4 | 3 | 0 |  |
| 0xd08 | i64 | 0 | 3 | 0 |  |

## IsaacAfterbirth::Entity_Laser  (vtable 0xa87688, 12 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | vec16 | 7 | 0 |  | Index |
| 0x34 | i32 | 3 | 0 |  |  |
| 0x38 | i32 | 10 | 0 |  | Type |
| 0x3c | i32 | 1 | 0 |  | Variant |
| 0x50 | i64 | 7 | 0 |  | _sprite |
| 0x58 | i32 | 7 | 0 |  |  |
| 0x5c | vec16 | 7 | 1 |  |  |
| 0x4d8 | i32 | 5 | 0 |  |  |
| 0x510 | vec16 | 2 | 0 |  |  |
| 0x520 | vec16 | 3 | 0 |  |  |
| 0x530 | i64 | 3 | 0 |  |  |
| 0x538 | i32 | 3 | 0 |  |  |
| 0x561 | u8 | 2 | 0 |  |  |
| 0x562 | u8 | 2 | 0 |  |  |
| 0x668 | i64 | 2 | 0 |  |  |
| 0xc2c | f32 | 2 | 0 |  |  |
| 0xc38 | i64 | 4 | 0 |  |  |
| 0xc44 | u8 | 2 | 2 | 0 |  |
| 0xc45 | u8 | 3 | 0 |  |  |
| 0xc48 | f32/i32 | 4 | 1 | 0 |  |
| 0xc70 | i64 | 18 | 0 |  |  |
| 0xc78 | i64 | 8 | 0 |  |  |
| 0xd08 | i64 | 1 | 1 | 0 |  |

## IsaacAfterbirth::Entity_Pickup  (vtable 0xa87d38, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | i32 | 1 | 0 |  | Index |
| 0x34 | i32 | 42 | 1 |  |  |
| 0x38 | i32 | 31 | 4 | 0 | Type |
| 0x3c | i32/f64 | 2 | 1 |  | Variant |
| 0x40 | i32 | 1 | 0 |  | SubType |
| 0x50 | i64 | 1 | 0 |  | _sprite |
| 0x74 | i32 | 3 | 0 |  |  |
| 0x4d8 | i32 | 2 | 0 |  |  |
| 0x510 | vec16 | 1 | 1 |  |  |
| 0x520 | vec16 | 1 | 1 |  |  |
| 0x530 | i64 | 1 | 1 |  |  |
| 0x538 | i32 | 1 | 1 |  |  |
| 0x55c | i32 | 1 | 1 |  |  |
| 0x561 | u8 | 1 | 1 | 0 |  |
| 0x563 | u8 | 3 | 1 |  |  |
| 0x584 | i32 | 0 | 7 | 0 |  |
| 0x668 | f64 | 9 | 0 |  |  |
| 0x690 | f32 | 1 | 1 |  |  |
| 0x698 | f32 | 1 | 1 |  |  |
| 0x69c | i32/f32 | 1 | 1 |  |  |
| 0xc20 | u8 | 0 | 2 | 0 |  |
| 0x1128 | i32 | 1 | 3 |  |  |
| 0x1130 | i32/f64 | 18 | 6 |  |  |
| 0x1134 | i32 | 5 | 1 |  |  |
| 0x1138 | i32 | 1 | 3 |  |  |
| 0x113c | i32 | 3 | 2 |  |  |
| 0x1140 | i32 | 1 | 1 |  |  |
| 0x1144 | i32 | 3 | 4 | 0 |  |
| 0x1148 | i32 | 2 | 3 | 0 |  |
| 0x1158 | f32/i32 | 1 | 2 |  |  |
| 0x1174 | i32/f32 | 2 | 1 |  |  |
| 0x1178 | i32 | 5 | 5 | 0 |  |
| 0x1c4c | i32 | 5 | 0 |  |  |
| 0x1c50 | i32 | 2 | 0 |  |  |
| 0x1c58 | i32 | 3 | 0 |  |  |
| 0x1cb8 | i32 | 3 | 0 |  |  |
| 0x1de8 | f32/f64 | 2 | 0 |  |  |
| 0x1e70 | i32 | 5 | 0 |  |  |
| 0x1e74 | i32 | 2 | 0 |  |  |
| 0x1f18 | i32 | 1 | 1 |  |  |

## IsaacAfterbirth::Entity_Player  (vtable 0xa87868, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | i32 | 1 | 0 |  | Index |
| 0x34 | i32 | 26 | 0 |  |  |
| 0x3c | i64 | 3 | 0 |  | Variant |
| 0x44 | i32 | 1 | 1 | 0 |  |
| 0x48 | i64/f32 | 2 | 0 |  |  |
| 0x4c | i32 | 1 | 1 |  |  |
| 0x78 | i32/f32 | 7 | 0 |  |  |
| 0x80 | i64 | 2 | 0 |  |  |
| 0x1c8 | u8 | 2 | 0 |  |  |
| 0x378 | f32 | 3 | 0 |  |  |
| 0x510 | vec16 | 1 | 1 |  |  |
| 0x520 | vec16 | 1 | 4 |  |  |
| 0x530 | i64 | 1 | 4 |  |  |
| 0x538 | i32 | 1 | 4 |  |  |
| 0x55c | i32/u8 | 7 | 2 |  |  |
| 0x55d | u8 | 6 | 0 |  |  |
| 0x561 | u8 | 1 | 3 | 0 |  |
| 0x563 | u8 | 7 | 0 |  |  |
| 0x5c0 | vec16 | 2 | 0 |  |  |
| 0x5d0 | vec16 | 2 | 0 |  |  |
| 0x5e0 | i64 | 2 | 0 |  |  |
| 0x5e8 | i32 | 2 | 0 |  |  |
| 0x658 | i64 | 3 | 0 |  |  |
| 0x66c | f32/i32 | 1 | 1 |  |  |
| 0x684 | i32/f32 | 0 | 2 |  |  |
| 0x698 | f32 | 1 | 1 |  |  |
| 0x69c | f32 | 2 | 0 |  |  |
| 0x6a8 | f32/i32 | 3 | 2 |  |  |
| 0xb63 | u8 | 2 | 0 |  |  |
| 0xb64 | u8 | 2 | 0 |  |  |
| 0xc24 | i32 | 1 | 1 |  |  |
| 0xc28 | i32 | 1 | 1 |  |  |
| 0x1640 | i64 | 2 | 0 |  |  |
| 0x164c | i32 | 2 | 0 |  |  |
| 0x1ad0 | i32 | 2 | 0 |  |  |
| 0x1b48 | i64 | 3 | 0 |  |  |
| 0x1c30 | i64 | 1 | 1 | 0 |  |
| 0x1c4c | i32 | 3 | 0 |  |  |
| 0x1c50 | i32 | 8 | 1 |  |  |
| 0x1c54 | i32 | 1 | 1 | 0 |  |
| 0x1c58 | i32 | 4 | 0 |  |  |
| 0x1c74 | i32/f32 | 3 | 0 |  |  |
| 0x1c80 | i32 | 1 | 3 | 0 |  |
| 0x1c88 | i32 | 2 | 2 | 0 |  |
| 0x1c8c | i32 | 1 | 3 |  |  |
| 0x1c98 | i64 | 2 | 1 | 0 |  |
| 0x1ca0 | i64/vec16 | 1 | 2 | 0 |  |
| 0x1cb4 | i32 | 5 | 6 | 0 |  |
| 0x1cb8 | i32 | 5 | 2 | 0 |  |
| 0x1cd4 | i32 | 1 | 1 | 0 |  |
| 0x1ce0 | vec16/i64 | 1 | 1 |  |  |
| 0x1d10 | i64/vec16 | 1 | 2 | 0 |  |
| 0x1d28 | i64 | 2 | 0 |  |  |
| 0x1e5c | f32 | 7 | 0 |  |  |
| 0x1e64 | i32 | 7 | 9 | 0 |  |
| 0x1e70 | i32/f64 | 5 | 1 |  |  |
| 0x1e74 | i32 | 2 | 1 |  |  |
| 0x1e7c | i32 | 2 | 1 | 0 |  |
| 0x1e80 | i32 | 2 | 1 | 0 |  |
| 0x1e94 | i32 | 3 | 1 |  |  |
| 0x1e98 | f64/i32 | 1 | 1 |  |  |
| 0x1e9c | i32/f32 | 3 | 0 |  |  |
| 0x1ea0 | i32 | 2 | 1 |  |  |
| 0x1ed0 | i32 | 2 | 2 | 0 |  |
| 0x1f18 | i32/f64 | 0 | 2 |  |  |
| 0x1f1c | i32 | 1 | 1 |  |  |
| 0x2270 | i32 | 2 | 0 |  |  |
| 0x2504 | i32 | 3 | 0 |  |  |

## IsaacAfterbirth::Entity_Slot  (vtable 0xa87768, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x34 | i32 | 21 | 0 |  |  |
| 0x80 | i64 | 3 | 0 |  |  |
| 0x55c | i32 | 2 | 2 |  |  |
| 0x561 | u8 | 0 | 2 |  |  |
| 0x580 | i32 | 0 | 2 | 0 |  |
| 0x668 | f64/f32 | 2 | 0 |  |  |
| 0x67c | i32 | 0 | 6 |  |  |
| 0x698 | f32 | 2 | 2 |  |  |
| 0xc20 | i32 | 17 | 28 | 0 |  |
| 0xc24 | i32 | 16 | 9 | 0 |  |
| 0xc28 | i32/i64 | 5 | 2 | 0 |  |
| 0xc2c | i32 | 5 | 6 | 0 |  |
| 0xc30 | i32 | 2 | 2 |  |  |
| 0xc34 | i32 | 6 | 8 | 0 |  |
| 0x10c8 | i32 | 2 | 0 |  |  |

## IsaacAfterbirth::Entity_Tear  (vtable 0xa872d0, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 7 | 0 |  |  |
| 0x30 | i32 | 9 | 0 |  | Index |
| 0x34 | i32 | 19 | 2 |  |  |
| 0x38 | i32 | 2 | 1 |  | Type |
| 0x3c | i32 | 3 | 0 |  | Variant |
| 0xb0 | f32 | 2 | 0 |  |  |
| 0x50c | f32/i32 | 0 | 7 |  |  |
| 0x53c | u8 | 0 | 2 |  |  |
| 0x563 | u8 | 8 | 8 |  |  |
| 0x568 | i64 | 3 | 0 |  |  |
| 0x570 | i64 | 2 | 0 |  |  |
| 0x580 | i32/f64 | 0 | 6 | 0 |  |
| 0x58c | u8 | 3 | 0 |  |  |
| 0x658 | i64 | 3 | 0 |  |  |
| 0x668 | f64/f32 | 9 | 0 |  |  |
| 0x66c | f32 | 3 | 0 |  |  |
| 0x67c | f32/i32 | 0 | 5 |  |  |
| 0x68c | f32 | 5 | 0 |  |  |
| 0x690 | f32 | 3 | 0 |  |  |
| 0x698 | f32 | 1 | 1 |  |  |
| 0x69c | f32 | 3 | 0 |  |  |
| 0x6b4 | f32/i32 | 15 | 10 |  |  |
| 0x6c8 | i64 | 31 | 0 |  |  |
| 0x6d0 | i64 | 5 | 0 |  |  |
| 0xc20 | f32/i64 | 12 | 4 |  |  |
| 0xc24 | f32 | 2 | 5 |  |  |
| 0xc28 | f32 | 5 | 2 |  |  |
| 0xc30 | f32 | 5 | 3 |  |  |
| 0xc34 | f32 | 4 | 4 |  |  |
| 0xc38 | i64/u8 | 37 | 8 | 0 |  |
| 0xc39 | u8 | 4 | 0 |  |  |
| 0xc3c | u8 | 4 | 0 |  |  |
| 0xc3d | u8 | 3 | 0 |  |  |
| 0xc40 | i32 | 8 | 4 | 0 |  |
| 0xc50 | i64 | 0 | 5 |  |  |
| 0xc58 | i64 | 6 | 5 | 0 |  |
| 0xc60 | i64 | 0 | 5 | 0 |  |
| 0xc6c | f32/i32 | 2 | 2 |  |  |
| 0xc70 | f32/i64 | 1 | 1 |  |  |
| 0xc7c | f32/i32 | 1 | 1 | 0 |  |
| 0xc88 | i64 | 9 | 1 | 0 |  |
| 0xc98 | i32 | 2 | 3 | 0 |  |
| 0x164c | i32 | 2 | 0 |  |  |
| 0x1c78 | i32 | 2 | 0 |  |  |
| 0x1d28 | i64 | 2 | 0 |  |  |

## IsaacAfterbirth::GetProductListState  (vtable 0xa87170, 3 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x238 | i64 | 2 | 1 |  |  |

## IsaacAfterbirth::GridEntity_Gravity  (vtable 0xa87eb8, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 2 | 0 |  |  |
| 0x40 | i32 | 0 | 1 | 0 | SubType |
| 0x55c | i32 | 1 | 1 |  |  |

## IsaacAfterbirth::GridEntity_Lock  (vtable 0xa879d0, 6 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i64 | 2 | 0 |  |  |
| 0x40 | i32 | 0 | 2 | 0 | SubType |

## IsaacAfterbirth::GridEntity_PressurePlate  (vtable 0xa87f30, 6 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i64/i32 | 1 | 1 |  |  |
| 0x560 | vec16/i64 | 0 | 2 | 0 |  |

## IsaacAfterbirth::GridEntity_Stairs  (vtable 0xa88920, 6 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|

## IsaacAfterbirth::GridEntity_Statue  (vtable 0xa87610, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i64/i32 | 2 | 1 |  |  |
| 0x40 | i32 | 0 | 1 |  | SubType |
| 0x550 | i64/vec16 | 1 | 3 | 0 |  |
| 0x560 | vec16/i64 | 0 | 2 | 0 |  |

## IsaacAfterbirth::GridEntity_Web  (vtable 0xa892e0, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x40 | i32 | 0 | 1 | 0 | SubType |

## IsaacAfterbirth::PurchaseProductState  (vtable 0xa87210, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x236 | u8 | 0 | 2 | 0 |  |
| 0x238 | i64 | 2 | 1 |  |  |

## IsaacAfterbirth::RestorePurchasesState  (vtable 0xa871c0, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x238 | i64 | 2 | 1 |  |  |

## IsaacAfterbirth::TouchOverlay::Button  (vtable 0xa886e0, 10 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x548 | i64 | 1 | 2 | 0 |  |

## IsaacAfterbirth::TouchOverlay::ItemButton  (vtable 0xa88618, 14 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x548 | i64 | 6 | 0 |  |  |
| 0x560 | u8 | 5 | 1 |  |  |

## IsaacAfterbirth::TouchOverlay::Stick  (vtable 0xa88690, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x4f8 | i64 | 0 | 2 |  |  |
| 0x500 | i32 | 0 | 2 |  |  |
| 0x518 | u8 | 5 | 4 | 0 |  |
| 0x520 | i64 | 2 | 2 | 0 |  |
| 0x548 | f32 | 1 | 1 |  |  |
| 0x550 | f32 | 3 | 0 |  |  |
| 0x554 | f32 | 0 | 3 |  |  |
| 0x560 | f32 | 2 | 0 |  |  |
| 0x564 | i32/f32 | 1 | 4 | 0 |  |
| 0x570 | f32/f64 | 4 | 1 |  |  |
| 0x578 | u8/u16 | 2 | 1 |  |  |
| 0x579 | u8 | 3 | 0 |  |  |
| 0x57c | i32/f32 | 1 | 1 |  |  |
| 0xa88 | f32 | 2 | 0 |  |  |
| 0xaa0 | i64 | 0 | 2 |  |  |

## IsaacAfterbirthPlus::Cutscene::VideoPart  (vtable 0xa8b5d8, 13 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 5 | 0 |  |  |
| 0x30 | i64 | 4 | 0 |  | Index |
| 0x38 | i64 | 2 | 0 |  | Type |
| 0x40 | i64 | 4 | 0 |  | SubType |
| 0x58 | i64 | 2 | 0 |  |  |

## IsaacAfterbirthPlus::Entity_Bomb  (vtable 0xa8a580, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | f32/i32 | 2 | 0 |  |  |
| 0x30 | i32 | 3 | 0 |  | Index |
| 0x34 | i32 | 7 | 0 |  |  |
| 0x38 | i32 | 1 | 0 |  | Type |
| 0x3c | i32/f64 | 8 | 3 |  | Variant |
| 0x569 | u8 | 2 | 0 |  |  |
| 0x56b | u8 | 3 | 1 |  |  |
| 0x588 | i32/f64 | 1 | 6 |  |  |
| 0x58c | i32 | 2 | 3 |  |  |
| 0x680 | f64 | 4 | 0 |  |  |
| 0x694 | i32/f32 | 2 | 4 | 0 |  |
| 0x6a4 | f32 | 2 | 0 |  |  |
| 0x6a8 | f32 | 3 | 1 |  |  |
| 0x6b0 | f32 | 1 | 1 |  |  |
| 0x6b4 | f32 | 6 | 0 |  |  |
| 0x6cc | f32/i32 | 3 | 2 | 0 |  |
| 0x6e0 | i64 | 4 | 0 |  |  |
| 0x6f0 | i64 | 2 | 0 |  |  |
| 0x738 | i32 | 4 | 0 |  |  |
| 0x740 | i32/f64 | 5 | 8 | 0 |  |
| 0x748 | f32/i32 | 6 | 6 |  |  |
| 0x74c | i32/f32 | 1 | 6 | 0 |  |
| 0x750 | i32/f64 | 1 | 2 |  |  |
| 0x754 | i32 | 2 | 3 |  |  |
| 0x758 | i64/u8 | 17 | 5 | 0 |  |
| 0x75a | u8 | 3 | 0 |  |  |
| 0x75c | u8 | 2 | 0 |  |  |
| 0x760 | u8 | 7 | 3 | 0 |  |
| 0x764 | f32/i32 | 4 | 3 |  |  |
| 0x768 | i64 | 4 | 1 | 0 |  |
| 0x770 | i32 | 1 | 1 |  |  |
| 0x2a50 | i64 | 2 | 0 |  |  |

## IsaacAfterbirthPlus::Entity_Dummy  (vtable 0xa8acc8, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | i32 | 1 | 0 |  | Index |

## IsaacAfterbirthPlus::Entity_Knife  (vtable 0xa8ada8, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x22 | u8 | 1 | 7 |  |  |
| 0x30 | i32 | 1 | 0 |  | Index |
| 0x34 | i32 | 7 | 0 |  |  |
| 0x38 | i32 | 6 | 0 |  | Type |
| 0x3c | i32 | 1 | 0 |  | Variant |
| 0x64 | u8 | 0 | 2 |  |  |
| 0x50c | f32/i32 | 8 | 11 | 0 |  |
| 0x560 | i64 | 1 | 1 |  |  |
| 0x56b | u8 | 2 | 0 |  |  |
| 0x56d | u8 | 5 | 2 |  |  |
| 0x670 | i64 | 2 | 0 |  |  |
| 0x680 | i64/f64 | 9 | 0 |  |  |
| 0x694 | f32 | 1 | 3 |  |  |
| 0x6b0 | f32 | 2 | 2 |  |  |
| 0x6b4 | f32 | 1 | 1 |  |  |
| 0x6cc | f32/i32 | 7 | 1 |  |  |
| 0x6e0 | i64 | 24 | 0 |  |  |
| 0x6f0 | i64 | 2 | 0 |  |  |
| 0x740 | i64 | 22 | 3 | 0 |  |
| 0x742 | u8 | 5 | 0 |  |  |
| 0x747 | u8 | 6 | 0 |  |  |
| 0x74c | f32 | 1 | 3 |  |  |
| 0x750 | f32 | 9 | 1 |  |  |
| 0x754 | f32 | 5 | 0 |  |  |
| 0x758 | f32/i64 | 10 | 5 |  |  |
| 0x75c | f32/i32 | 11 | 2 | 0 |  |
| 0x760 | f32 | 7 | 1 |  |  |
| 0x774 | f32 | 4 | 1 |  |  |
| 0x778 | f32 | 5 | 2 |  |  |
| 0x77c | u8 | 20 | 5 | 0 |  |
| 0x77d | u8 | 5 | 0 |  |  |
| 0x7f0 | i64 | 4 | 0 |  |  |
| 0x7f8 | i64 | 2 | 0 |  |  |
| 0x808 | i32 | 2 | 2 | 0 |  |
| 0x80c | f32/i32 | 1 | 2 |  |  |
| 0x818 | f32/i32 | 5 | 6 | 0 |  |
| 0x81c | f32/i32 | 4 | 7 | 0 |  |
| 0x820 | f32 | 4 | 2 |  |  |
| 0x828 | i64 | 0 | 6 |  |  |
| 0x830 | i64 | 7 | 5 | 0 |  |
| 0x838 | i64 | 0 | 6 | 0 |  |
| 0x841 | u8 | 0 | 2 | 0 |  |
| 0x848 | i64 | 3 | 0 |  |  |
| 0x850 | i64 | 7 | 0 |  |  |

## IsaacAfterbirthPlus::Entity_Laser  (vtable 0xa8b3b0, 12 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | vec16 | 7 | 0 |  | Index |
| 0x34 | i32 | 3 | 0 |  |  |
| 0x38 | i32 | 10 | 0 |  | Type |
| 0x3c | i32 | 1 | 0 |  | Variant |
| 0x50 | i64 | 7 | 0 |  | _sprite |
| 0x58 | i32 | 7 | 0 |  |  |
| 0x5c | vec16 | 7 | 0 |  |  |
| 0x4d8 | i32 | 5 | 0 |  |  |
| 0x510 | vec16 | 2 | 0 |  |  |
| 0x520 | vec16 | 3 | 0 |  |  |
| 0x530 | i64 | 3 | 0 |  |  |
| 0x538 | i32 | 3 | 0 |  |  |
| 0x569 | u8 | 2 | 0 |  |  |
| 0x56a | u8 | 4 | 0 |  |  |
| 0x680 | i64 | 2 | 0 |  |  |
| 0x69c | f32/i32 | 1 | 1 | 0 |  |
| 0x74c | f32 | 3 | 0 |  |  |
| 0x758 | i64 | 4 | 1 | 0 |  |
| 0x764 | u8 | 2 | 2 | 0 |  |
| 0x765 | u8 | 3 | 0 |  |  |
| 0x768 | f32/i32 | 4 | 1 | 0 |  |
| 0x790 | i64 | 18 | 0 |  |  |
| 0x798 | i64 | 8 | 0 |  |  |

## IsaacAfterbirthPlus::Entity_Pickup  (vtable 0xa89fc0, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | i32 | 2 | 0 |  | Index |
| 0x34 | i32 | 35 | 2 |  |  |
| 0x38 | i32 | 46 | 4 | 0 | Type |
| 0x3c | i32/f64 | 2 | 1 |  | Variant |
| 0x40 | i32 | 2 | 0 |  | SubType |
| 0x74 | i32 | 3 | 0 |  |  |
| 0x4d8 | i32 | 2 | 0 |  |  |
| 0x510 | vec16 | 1 | 1 |  |  |
| 0x520 | vec16 | 1 | 1 |  |  |
| 0x530 | i64 | 1 | 1 |  |  |
| 0x538 | i32 | 1 | 1 |  |  |
| 0x560 | i64 | 1 | 1 |  |  |
| 0x569 | u8 | 1 | 1 | 0 |  |
| 0x56b | u8 | 6 | 1 |  |  |
| 0x58c | i32 | 1 | 8 | 0 |  |
| 0x680 | f64 | 14 | 0 |  |  |
| 0x6a8 | f32 | 1 | 1 |  |  |
| 0x6b0 | f32 | 1 | 2 |  |  |
| 0x6b4 | f32/i32 | 3 | 1 |  |  |
| 0x740 | u8 | 0 | 2 | 0 |  |
| 0xc48 | i32 | 1 | 6 | 0 |  |
| 0xc4c | u8 | 4 | 3 | 0 |  |
| 0xc4d | u8 | 2 | 2 | 0 |  |
| 0xc50 | i32 | 13 | 4 | 0 |  |
| 0xc54 | u8 | 1 | 1 |  |  |
| 0xc58 | i32/f64 | 5 | 2 |  |  |
| 0xc5c | i32 | 2 | 3 |  |  |
| 0xc60 | i32/vec16 | 3 | 3 |  |  |
| 0xc64 | i32 | 1 | 1 |  |  |
| 0xc68 | i32 | 4 | 4 | 0 |  |
| 0xc6c | i32 | 2 | 3 | 0 |  |
| 0xc7c | f32/i32 | 1 | 2 |  |  |
| 0xc80 | vec16 | 1 | 1 |  |  |
| 0xc90 | i64/f32 | 2 | 1 |  |  |
| 0xc98 | i32/f32 | 2 | 1 |  |  |
| 0xc9c | i32 | 5 | 5 | 0 |  |
| 0x2684 | i32 | 2 | 0 |  |  |
| 0x2688 | i32 | 2 | 0 |  |  |
| 0x2690 | i32 | 2 | 0 |  |  |
| 0x26ac | i32 | 3 | 0 |  |  |
| 0x26f8 | i32 | 6 | 0 |  |  |
| 0x2840 | f32/f64 | 2 | 0 |  |  |
| 0x28dc | i32 | 3 | 0 |  |  |
| 0x2990 | i32 | 1 | 1 |  |  |
| 0x2a50 | i64 | 10 | 0 |  |  |
| 0x2a58 | i64 | 5 | 0 |  |  |
| 0x3a18 | i32 | 2 | 0 |  |  |
| 0x3a38 | i64 | 2 | 0 |  |  |

## IsaacAfterbirthPlus::Entity_Player  (vtable 0xa893d8, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | i32/i64 | 2 | 0 |  | Index |
| 0x34 | i32 | 29 | 0 |  |  |
| 0x60 | i64 | 2 | 0 |  |  |
| 0x78 | i32/f32 | 7 | 0 |  |  |
| 0x80 | i64 | 2 | 1 | 0 |  |
| 0xa4 | f32 | 2 | 0 |  |  |
| 0xb4 | f32 | 2 | 0 |  |  |
| 0xc4 | f32 | 3 | 0 |  |  |
| 0xf9 | u8 | 3 | 0 |  |  |
| 0x378 | f32 | 3 | 0 |  |  |
| 0x520 | vec16 | 1 | 4 |  |  |
| 0x530 | i64 | 1 | 4 |  |  |
| 0x538 | i32 | 1 | 4 |  |  |
| 0x560 | i64/u8 | 11 | 4 |  |  |
| 0x561 | u8 | 7 | 0 |  |  |
| 0x569 | u8 | 1 | 3 | 0 |  |
| 0x56b | u8 | 8 | 0 |  |  |
| 0x670 | i64 | 3 | 0 |  |  |
| 0x680 | f64/i64 | 2 | 0 |  |  |
| 0x684 | f32/i32 | 1 | 1 |  |  |
| 0x694 | f32 | 2 | 0 |  |  |
| 0x69c | f32/i32 | 0 | 3 |  |  |
| 0x6b0 | f32 | 1 | 1 |  |  |
| 0x6b4 | f32 | 4 | 0 |  |  |
| 0x6c0 | f32/i32 | 3 | 2 |  |  |
| 0x738 | i32/f64 | 2 | 1 |  |  |
| 0x744 | i32 | 1 | 1 |  |  |
| 0x748 | i32 | 1 | 1 |  |  |
| 0x758 | i64/i32 | 2 | 0 |  |  |
| 0x768 | i32 | 2 | 0 |  |  |
| 0x78c | f32 | 0 | 2 |  |  |
| 0x790 | i32 | 0 | 2 |  |  |
| 0x1640 | i64 | 3 | 0 |  |  |
| 0x164c | i32 | 3 | 0 |  |  |
| 0x2508 | i32 | 2 | 0 |  |  |
| 0x2580 | i64/vec16 | 9 | 1 |  |  |
| 0x2668 | i64 | 1 | 1 | 0 |  |
| 0x2684 | i32 | 8 | 0 |  |  |
| 0x2688 | i32 | 15 | 1 |  |  |
| 0x268c | i32 | 3 | 3 | 0 |  |
| 0x2690 | i32 | 7 | 0 |  |  |
| 0x26ac | i32/f32 | 3 | 0 |  |  |
| 0x26b4 | i32 | 1 | 1 |  |  |
| 0x26b8 | i32/f64 | 1 | 3 | 0 |  |
| 0x26bc | i32 | 3 | 3 | 0 |  |
| 0x26c0 | i32 | 2 | 2 | 0 |  |
| 0x26c4 | i32 | 1 | 3 |  |  |
| 0x26c8 | i32 | 1 | 2 | 0 |  |
| 0x26d0 | i32 | 1 | 3 |  |  |
| 0x26d8 | i64 | 2 | 1 | 0 |  |
| 0x26e0 | i64/vec16 | 1 | 2 | 0 |  |
| 0x26f4 | i32 | 5 | 8 | 0 |  |
| 0x26f8 | i32 | 7 | 2 | 0 |  |
| 0x2748 | i64 | 2 | 0 |  |  |
| 0x2758 | i64 | 1 | 1 | 0 |  |
| 0x2770 | i64 | 2 | 0 |  |  |
| 0x28c8 | f32 | 7 | 0 |  |  |
| 0x28d0 | i32 | 9 | 11 | 0 |  |
| 0x28dc | i32 | 6 | 0 |  |  |
| 0x28e0 | i32 | 2 | 1 |  |  |
| 0x28e8 | i32 | 2 | 1 | 0 |  |
| 0x28ec | i32 | 2 | 1 | 0 |  |
| 0x2908 | i32 | 3 | 1 |  |  |
| 0x2910 | i32/f32 | 3 | 0 |  |  |
| 0x2914 | i32 | 3 | 1 |  |  |
| 0x2944 | i32 | 2 | 2 | 0 |  |
| 0x2990 | i32/f64 | 0 | 2 |  |  |
| 0x2994 | i32 | 1 | 1 |  |  |
| 0x2998 | i32/i64 | 1 | 1 | 0 |  |
| 0x29a0 | i64/vec16 | 4 | 1 |  |  |
| 0x29a8 | i64 | 3 | 3 |  |  |
| 0x29b8 | i64 | 8 | 0 |  |  |
| 0x29c0 | i64/vec16 | 4 | 3 |  |  |
| 0x29d0 | i64/vec16 | 3 | 1 |  |  |
| 0x29d8 | i64 | 0 | 3 |  |  |
| 0x29e8 | i64 | 3 | 0 |  |  |
| 0x29f0 | i64/vec16 | 1 | 3 |  |  |
| 0x2a38 | i64 | 28 | 1 |  |  |
| 0x2a40 | i64 | 9 | 2 |  |  |
| 0x2a48 | i64 | 2 | 1 |  |  |
| 0x2a50 | i64 | 18 | 1 |  |  |
| 0x2a58 | i64 | 6 | 2 |  |  |
| 0x2a60 | i64 | 2 | 1 |  |  |
| 0x2a68 | i64 | 2 | 1 |  |  |
| 0x2a70 | i64 | 3 | 2 |  |  |
| 0x2a78 | i64 | 2 | 1 |  |  |
| 0x2a80 | i64 | 2 | 1 |  |  |
| 0x2a88 | i64 | 3 | 2 |  |  |
| 0x2a90 | i64 | 2 | 1 |  |  |
| 0x2b64 | i32 | 1 | 2 | 0 |  |
| 0x2b68 | i32/f64 | 1 | 2 |  |  |
| 0x2ba0 | i32/vec16 | 1 | 2 |  |  |
| 0x2ba4 | i32 | 1 | 1 |  |  |
| 0x2ba8 | i32 | 1 | 1 |  |  |
| 0x2bac | i32 | 1 | 1 |  |  |
| 0x2bb0 | i32/vec16 | 1 | 2 |  |  |
| 0x2bb4 | i32 | 1 | 1 |  |  |
| 0x2bb8 | i32 | 1 | 1 |  |  |
| 0x2bbc | i32 | 1 | 1 |  |  |
| 0x2bc0 | i32/vec16 | 1 | 2 |  |  |
| 0x2c10 | i32 | 1 | 1 |  |  |
| 0x2c14 | i32 | 1 | 1 |  |  |
| 0x2f44 | i32 | 2 | 2 | 0 |  |
| 0x2f4c | i32 | 6 | 4 |  |  |
| 0x2f88 | i64 | 3 | 1 | 0 |  |
| 0x2f90 | i32 | 1 | 2 | 0 |  |
| 0x2f98 | i32 | 1 | 2 | 0 |  |
| 0x34e0 | i64 | 3 | 0 |  |  |
| 0x3a00 | i64/vec16 | 2 | 1 |  |  |
| 0x3a08 | i64 | 0 | 2 |  |  |
| 0x3a28 | i32/f64 | 7 | 2 |  |  |
| 0x3a30 | i32 | 1 | 1 | 0 |  |
| 0x3a38 | i64 | 2 | 2 | 0 |  |

## IsaacAfterbirthPlus::Entity_Projectile  (vtable 0xa8ac00, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | i32 | 4 | 0 |  | Index |
| 0x34 | i32 | 6 | 0 |  |  |
| 0x3c | i32/f64 | 9 | 3 |  | Variant |
| 0x50c | f32 | 0 | 2 |  |  |
| 0x560 | i64/u8 | 6 | 3 |  |  |
| 0x56b | u8 | 3 | 4 |  |  |
| 0x56e | u8 | 0 | 2 | 0 |  |
| 0x588 | i32 | 0 | 3 | 0 |  |
| 0x58c | i32 | 0 | 2 | 0 |  |
| 0x670 | i64 | 2 | 0 |  |  |
| 0x680 | f64 | 7 | 0 |  |  |
| 0x694 | f32 | 0 | 3 |  |  |
| 0x6a4 | f32 | 8 | 0 |  |  |
| 0x6a8 | f32 | 8 | 0 |  |  |
| 0x6e0 | i64 | 10 | 0 |  |  |
| 0x740 | f32/i32 | 15 | 6 |  |  |
| 0x744 | f32 | 7 | 3 |  |  |
| 0x748 | f32/i32 | 4 | 3 | 0 |  |
| 0x750 | f32/vec16 | 12 | 4 |  |  |
| 0x760 | i64/u8 | 24 | 6 | 0 |  |
| 0x761 | u8 | 2 | 0 |  |  |
| 0x768 | i32 | 5 | 5 |  |  |
| 0x76c | i32 | 6 | 0 |  |  |
| 0x770 | u8 | 1 | 2 | 0 |  |
| 0x778 | i64 | 2 | 2 | 0 |  |
| 0x780 | f32/i64 | 1 | 1 |  |  |
| 0x784 | i32 | 2 | 0 |  |  |
| 0x26ac | i32 | 2 | 0 |  |  |

## IsaacAfterbirthPlus::Entity_Slot  (vtable 0xa899e8, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x34 | i32 | 29 | 0 |  |  |
| 0x50 | i64 | 3 | 0 |  | _sprite |
| 0x80 | i64 | 3 | 0 |  |  |
| 0xa4 | f32 | 15 | 0 |  |  |
| 0xb4 | f32 | 2 | 0 |  |  |
| 0x560 | i64 | 2 | 2 |  |  |
| 0x569 | u8 | 0 | 4 | 0 |  |
| 0x588 | i32 | 0 | 2 | 0 |  |
| 0x680 | f32/f64 | 2 | 0 |  |  |
| 0x694 | i32 | 0 | 6 |  |  |
| 0x6b0 | f32 | 2 | 2 |  |  |
| 0x740 | i32 | 12 | 15 | 0 |  |
| 0x744 | i32 | 16 | 9 | 0 |  |
| 0x748 | u16 | 5 | 2 | 0 |  |
| 0x74a | u16 | 6 | 10 | 0 |  |
| 0x74c | i32 | 5 | 6 | 0 |  |
| 0x750 | i32 | 2 | 2 |  |  |
| 0x754 | u16/i32 | 1 | 3 | 0 |  |
| 0x756 | u16 | 4 | 4 | 0 |  |
| 0xbe8 | i32 | 2 | 0 |  |  |
| 0x26f8 | i32 | 2 | 0 |  |  |
| 0x2a38 | i64 | 2 | 0 |  |  |
| 0x2a50 | i64 | 4 | 0 |  |  |
| 0x2a58 | i64 | 2 | 0 |  |  |

## IsaacAfterbirthPlus::Entity_Tear  (vtable 0xa8b478, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 11 | 0 |  |  |
| 0x30 | i32/f64 | 16 | 0 |  | Index |
| 0x34 | i32 | 33 | 2 |  |  |
| 0x38 | u8/i32 | 7 | 1 |  | Type |
| 0x3c | i32/f64 | 4 | 0 |  | Variant |
| 0xa0 | f32/i64 | 2 | 2 | 0 |  |
| 0xb0 | u8/f32 | 2 | 0 |  |  |
| 0x1e0 | vec16 | 1 | 1 |  | GridCollisionClass |
| 0x230 | vec16 | 1 | 1 |  |  |
| 0x408 | i64 | 1 | 0 |  | FallingAcceleration |
| 0x50c | f32/i32 | 0 | 7 |  |  |
| 0x510 | vec16 | 3 | 1 |  |  |
| 0x520 | vec16 | 3 | 2 |  |  |
| 0x530 | i64 | 3 | 2 |  |  |
| 0x538 | i32 | 3 | 2 |  |  |
| 0x53c | u8 | 0 | 2 |  |  |
| 0x560 | i64/i32 | 2 | 1 |  |  |
| 0x569 | u8 | 1 | 1 | 0 |  |
| 0x56b | u8 | 13 | 10 | 0 |  |
| 0x570 | i64 | 3 | 0 |  |  |
| 0x578 | i64 | 2 | 0 |  |  |
| 0x588 | i32/f64 | 0 | 7 | 0 |  |
| 0x594 | u8 | 4 | 0 |  |  |
| 0x670 | i64 | 3 | 0 |  |  |
| 0x680 | f64/f32 | 24 | 0 |  |  |
| 0x684 | f32 | 5 | 0 |  |  |
| 0x694 | f32/i32 | 0 | 10 |  |  |
| 0x6a4 | f32 | 5 | 0 |  |  |
| 0x6a8 | f32 | 3 | 0 |  |  |
| 0x6b0 | f32 | 4 | 4 |  |  |
| 0x6b4 | f32 | 11 | 0 |  |  |
| 0x6cc | f32/i32 | 27 | 13 |  |  |
| 0x6e0 | i64 | 38 | 0 |  |  |
| 0x6e8 | i64 | 7 | 0 |  |  |
| 0x6f0 | i64 | 3 | 0 |  |  |
| 0x740 | f32/i32 | 18 | 7 |  |  |
| 0x744 | f32 | 4 | 6 |  |  |
| 0x748 | f32/i32 | 9 | 2 |  |  |
| 0x750 | f32 | 12 | 9 |  |  |
| 0x754 | f32 | 8 | 10 |  |  |
| 0x758 | i64/u16 | 36 | 12 | 0 |  |
| 0x759 | u8 | 4 | 0 |  |  |
| 0x75c | u8/i32 | 3 | 0 |  |  |
| 0x75d | u8 | 3 | 0 |  |  |
| 0x75e | u8 | 2 | 0 |  |  |
| 0x75f | u8 | 5 | 0 |  |  |
| 0x760 | i32/u8 | 10 | 7 | 0 |  |
| 0x770 | i64 | 0 | 5 |  |  |
| 0x778 | i64 | 7 | 5 | 0 |  |
| 0x780 | i64 | 0 | 5 | 0 |  |
| 0x788 | i64/i32 | 1 | 3 |  |  |
| 0x78c | f32/i32 | 2 | 2 |  |  |
| 0x790 | f32/i64 | 1 | 2 |  |  |
| 0x79c | f32/i32 | 2 | 1 | 0 |  |
| 0x7a0 | u16/u8 | 2 | 2 | 0 |  |
| 0x7a4 | i32 | 3 | 1 |  |  |
| 0x7a8 | i32 | 10 | 11 |  |  |
| 0x7b0 | i64 | 11 | 1 | 0 |  |
| 0x7c0 | i32 | 2 | 4 | 0 |  |
| 0x7c8 | i64 | 5 | 1 | 0 |  |
| 0x7d0 | i64 | 2 | 1 | 0 |  |
| 0x7d8 | i64 | 1 | 1 | 0 |  |
| 0x810 | f32/i32 | 0 | 3 |  |  |
| 0x820 | u8 | 0 | 2 |  |  |
| 0x850 | u8 | 0 | 2 |  |  |
| 0x878 | u8 | 0 | 2 |  |  |
| 0xf3c | f32 | 5 | 0 |  |  |
| 0x164c | i32 | 2 | 0 |  |  |
| 0x170c | i32/i64 | 3 | 2 | 0 |  |
| 0x26b0 | i32 | 2 | 0 |  |  |
| 0x2770 | i64 | 2 | 0 |  |  |
| 0x27c0 | i32/f32 | 7 | 0 |  |  |
| 0x27d4 | f32 | 2 | 0 |  |  |

## IsaacAfterbirthPlus::Entity_Text  (vtable 0xa8a3a8, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | u8 | 2 | 0 |  |  |
| 0x34 | i32 | 3 | 0 |  |  |
| 0x740 | i32/f32 | 4 | 2 | 0 |  |
| 0x744 | i32/f32 | 3 | 2 |  |  |
| 0x854 | f32 | 0 | 2 |  |  |

## IsaacAfterbirthPlus::GetProductListState  (vtable 0xa8aaa0, 3 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x238 | i64 | 2 | 1 |  |  |

## IsaacAfterbirthPlus::GridEntity_Door  (vtable 0xa8a088, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 1 | 1 |  |  |
| 0x40 | i32 | 0 | 2 |  | SubType |
| 0x50 | u8 | 1 | 0 |  | _sprite |
| 0x554 | i32 | 5 | 0 |  |  |
| 0x558 | i32/i64 | 6 | 1 | 0 |  |
| 0x560 | vec16/i64 | 0 | 2 | 0 |  |
| 0xa68 | i64/u8 | 1 | 2 | 0 |  |
| 0xa6c | i32 | 3 | 1 |  |  |
| 0xa70 | i64/i32 | 0 | 2 | 0 |  |
| 0xa78 | i64 | 2 | 0 |  |  |
| 0xa8f | u8 | 2 | 0 |  |  |
| 0xa90 | i64 | 2 | 0 |  |  |
| 0xaa7 | u8 | 2 | 0 |  |  |
| 0xaa8 | i64 | 2 | 0 |  |  |
| 0xabf | u8 | 2 | 0 |  |  |
| 0xac0 | i64 | 2 | 0 |  |  |
| 0xad7 | u8 | 2 | 0 |  |  |

## IsaacAfterbirthPlus::GridEntity_Gravity  (vtable 0xa8a470, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 2 | 0 |  |  |
| 0x40 | i32 | 0 | 1 | 0 | SubType |
| 0x560 | i64 | 1 | 1 |  |  |

## IsaacAfterbirthPlus::GridEntity_Lock  (vtable 0xa8ba80, 6 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 2 | 0 |  |  |
| 0x40 | i32 | 0 | 3 | 0 | SubType |

## IsaacAfterbirthPlus::GridEntity_Poop  (vtable 0xa8b7d8, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 3 | 1 |  |  |
| 0x40 | i32 | 0 | 5 | 0 | SubType |
| 0x44 | i32 | 2 | 0 |  |  |
| 0x50 | u8 | 1 | 0 |  | _sprite |
| 0x53c | u8 | 1 | 2 |  |  |
| 0x550 | i32/vec16 | 1 | 5 | 0 |  |
| 0x558 | i64 | 2 | 1 | 0 |  |
| 0x560 | vec16/i64 | 0 | 2 | 0 |  |
| 0x56f | u8 | 2 | 0 |  |  |
| 0x570 | u8/vec16 | 2 | 4 | 0 |  |
| 0x680 | f64 | 3 | 0 |  |  |
| 0x2a38 | i64 | 2 | 0 |  |  |
| 0x2a50 | i64 | 4 | 0 |  |  |
| 0x2a58 | i64 | 2 | 0 |  |  |

## IsaacAfterbirthPlus::GridEntity_PressurePlate  (vtable 0xa8a330, 6 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 1 | 1 |  |  |
| 0x560 | vec16/i64 | 0 | 2 | 0 |  |

## IsaacAfterbirthPlus::GridEntity_Rock  (vtable 0xa8b2d8, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x23 | u8 | 4 | 4 |  |  |
| 0x28 | i32 | 9 | 1 |  |  |
| 0x2c | f32 | 2 | 2 |  |  |
| 0x40 | i32/i64 | 1 | 6 | 0 | SubType |
| 0x44 | i32 | 2 | 0 |  |  |
| 0xb0 | f32 | 2 | 0 |  |  |
| 0xc4 | f32 | 2 | 0 |  |  |
| 0x244 | f32 | 2 | 0 |  |  |
| 0x4d8 | i32 | 8 | 0 |  |  |
| 0x520 | vec16 | 0 | 2 |  |  |
| 0x530 | i64/f32 | 1 | 1 |  |  |
| 0x550 | i64/vec16 | 2 | 1 |  |  |
| 0x560 | vec16/i64 | 0 | 2 | 0 |  |
| 0x567 | u8 | 3 | 0 |  |  |
| 0x568 | i64 | 2 | 1 | 0 |  |
| 0x57f | u8 | 3 | 0 |  |  |
| 0x580 | i64/vec16 | 4 | 2 |  |  |
| 0x588 | i64 | 4 | 4 |  |  |
| 0x590 | i64 | 1 | 2 | 0 |  |
| 0x598 | i32 | 2 | 2 |  |  |
| 0xbfc | f32 | 2 | 0 |  |  |
| 0x2a50 | i64 | 14 | 0 |  |  |
| 0x2a58 | i64 | 7 | 0 |  |  |

## IsaacAfterbirthPlus::GridEntity_Spikes  (vtable 0xa8a6c0, 6 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x24 | i32 | 1 | 1 |  |  |
| 0x28 | i32 | 3 | 0 |  |  |
| 0x40 | i32 | 0 | 1 | 0 | SubType |
| 0x50 | u8 | 2 | 0 |  | _sprite |
| 0x550 | i32 | 1 | 3 |  |  |

## IsaacAfterbirthPlus::GridEntity_Statue  (vtable 0xa8a898, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 2 | 1 |  |  |
| 0x40 | i32 | 0 | 1 |  | SubType |
| 0x550 | i64/vec16 | 1 | 3 | 0 |  |
| 0x560 | vec16/i64 | 0 | 2 | 0 |  |

## IsaacAfterbirthPlus::GridEntity_Web  (vtable 0xa8a1d0, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x40 | i32 | 0 | 1 | 0 | SubType |

## IsaacAfterbirthPlus::PurchaseProductState  (vtable 0xa8ab40, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x236 | u8 | 0 | 2 | 0 |  |
| 0x238 | i64 | 2 | 1 |  |  |

## IsaacAfterbirthPlus::RestorePurchasesState  (vtable 0xa8aaf0, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x238 | i64 | 2 | 1 |  |  |

## IsaacAfterbirthPlus::TouchOverlay::Button  (vtable 0xa8b0c8, 10 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x548 | i64 | 1 | 2 | 0 |  |

## IsaacAfterbirthPlus::TouchOverlay::ItemButton  (vtable 0xa8b000, 14 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x548 | i64 | 6 | 0 |  |  |
| 0x560 | u8 | 5 | 1 |  |  |

## IsaacAfterbirthPlus::TouchOverlay::Stick  (vtable 0xa8b078, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x4f8 | i64 | 0 | 2 |  |  |
| 0x500 | i32 | 0 | 2 |  |  |
| 0x518 | u8 | 5 | 4 | 0 |  |
| 0x520 | i64 | 2 | 2 | 0 |  |
| 0x548 | f32 | 1 | 1 |  |  |
| 0x550 | f32 | 3 | 0 |  |  |
| 0x554 | f32 | 0 | 3 |  |  |
| 0x560 | f32 | 2 | 0 |  |  |
| 0x564 | i32/f32 | 1 | 4 | 0 |  |
| 0x570 | f32/f64 | 4 | 1 |  |  |
| 0x578 | u8/u16 | 2 | 1 |  |  |
| 0x579 | u8 | 3 | 0 |  |  |
| 0x57c | i32/f32 | 1 | 1 |  |  |
| 0xa88 | f32 | 2 | 0 |  |  |
| 0xaa0 | i64 | 0 | 2 |  |  |

## IsaacRebirth::Cutscene::VideoPart  (vtable 0xa86cd8, 13 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 4 | 0 |  |  |
| 0x2f | u8 | 2 | 0 |  |  |
| 0x30 | i64 | 4 | 0 |  | Index |
| 0x38 | i64 | 3 | 0 |  | Type |
| 0x40 | i64 | 4 | 0 |  | SubType |
| 0x50 | i32 | 0 | 1 |  | _sprite |
| 0x54 | i32 | 0 | 2 |  |  |
| 0x58 | i64 | 2 | 0 |  |  |

## IsaacRebirth::Entity_Pickup  (vtable 0xa86220, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x74 | i32 | 3 | 0 |  |  |
| 0x4c0 | i32 | 2 | 0 |  |  |
| 0x518 | i64 | 1 | 1 |  |  |
| 0x520 | i32 | 1 | 1 |  |  |
| 0x54b | u8 | 2 | 1 |  |  |
| 0x56c | i32 | 0 | 2 |  |  |
| 0x670 | f64/f32 | 9 | 0 |  |  |
| 0x690 | f32 | 1 | 1 |  |  |
| 0x698 | f32 | 1 | 1 |  |  |
| 0x69c | i32/f32 | 1 | 1 |  |  |
| 0x1128 | i32 | 1 | 3 |  |  |
| 0x1130 | i32/vec16 | 11 | 3 |  |  |
| 0x1134 | i32 | 1 | 1 |  |  |
| 0x1138 | i32 | 1 | 2 |  |  |
| 0x113c | i32 | 3 | 1 |  |  |
| 0x1140 | i32/f64 | 3 | 3 |  |  |
| 0x1144 | i32 | 2 | 3 | 0 |  |
| 0x1154 | f32/i32 | 2 | 3 | 0 |  |
| 0x1168 | i64/f32 | 2 | 1 |  |  |
| 0x1170 | i32/f32 | 2 | 1 |  |  |
| 0x123c | i32 | 5 | 0 |  |  |
| 0x1240 | i32 | 2 | 0 |  |  |
| 0x1248 | i32 | 3 | 0 |  |  |
| 0x1404 | i32 | 3 | 0 |  |  |
| 0x1408 | i32 | 2 | 0 |  |  |
| 0x14a0 | i32 | 1 | 1 |  |  |
| 0x74d8 | i64 | 3 | 0 |  |  |

## IsaacRebirth::Entity_Player  (vtable 0xa86550, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x68 | i64 | 5 | 0 |  |  |
| 0x78 | i32/f32 | 6 | 0 |  |  |
| 0x518 | i64 | 1 | 4 |  |  |
| 0x520 | i32 | 1 | 4 |  |  |
| 0x528 | i32/f32 | 0 | 2 |  |  |
| 0x544 | i32/u8 | 3 | 1 |  |  |
| 0x545 | u8 | 5 | 0 |  |  |
| 0x549 | u8 | 1 | 2 | 0 |  |
| 0x54b | u8 | 5 | 0 |  |  |
| 0x5e8 | i64 | 2 | 0 |  |  |
| 0x5f0 | i32 | 2 | 0 |  |  |
| 0x660 | i64 | 3 | 0 |  |  |
| 0x670 | f64 | 4 | 1 |  |  |
| 0x674 | f32/i32 | 1 | 1 |  |  |
| 0x698 | f32 | 1 | 1 |  |  |
| 0x69c | f32 | 2 | 0 |  |  |
| 0x6a8 | f32/i32 | 3 | 2 |  |  |
| 0xc18 | i32/f64 | 1 | 2 |  |  |
| 0xc1c | i32 | 1 | 1 |  |  |
| 0xc38 | f32/i32 | 0 | 2 |  |  |
| 0x10b8 | i32 | 2 | 0 |  |  |
| 0x1130 | i64/vec16 | 6 | 1 |  |  |
| 0x1220 | i64 | 1 | 1 | 0 |  |
| 0x123c | i32 | 6 | 0 |  |  |
| 0x1240 | i32 | 10 | 4 |  |  |
| 0x1244 | i32 | 1 | 1 | 0 |  |
| 0x1248 | i32 | 5 | 1 |  |  |
| 0x124c | i32 | 1 | 1 |  |  |
| 0x1260 | i32/f32 | 3 | 0 |  |  |
| 0x126c | i32 | 1 | 3 | 0 |  |
| 0x1274 | i32 | 2 | 2 | 0 |  |
| 0x1278 | i32 | 1 | 3 |  |  |
| 0x1280 | i32 | 3 | 4 | 0 |  |
| 0x1284 | i32 | 5 | 2 | 0 |  |
| 0x1290 | i32/f64 | 5 | 1 |  |  |
| 0x12a0 | i64/vec16 | 2 | 2 | 0 |  |
| 0x12c8 | i64 | 1 | 1 | 0 |  |
| 0x12d0 | vec16/i64 | 1 | 1 |  |  |
| 0x12f8 | i32 | 1 | 2 | 0 |  |
| 0x13f4 | f32 | 7 | 0 |  |  |
| 0x13fc | i32 | 1 | 3 | 0 |  |
| 0x1408 | i32 | 2 | 1 |  |  |
| 0x1410 | i32 | 4 | 2 | 0 |  |
| 0x1414 | i32 | 2 | 1 | 0 |  |
| 0x1428 | i32 | 3 | 1 |  |  |
| 0x1434 | i32 | 1 | 1 |  |  |
| 0x14a0 | i32 | 0 | 2 | 0 |  |
| 0x17f4 | i32 | 2 | 0 |  |  |
| 0x3778 | i32 | 1 | 2 | 0 |  |
| 0x377c | i32 | 1 | 2 | 0 |  |
| 0x378c | i32 | 7 | 5 |  |  |
| 0x74d8 | i64 | 4 | 0 |  |  |
| 0x7508 | i64 | 2 | 2 |  |  |

## IsaacRebirth::Entity_Projectile  (vtable 0xa85c20, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x1d8 | f64 | 2 | 0 |  |  |
| 0x544 | i32/u8 | 2 | 0 |  |  |
| 0x54b | u8 | 1 | 4 |  |  |
| 0x54f | u8 | 1 | 2 | 0 |  |
| 0x568 | i32 | 0 | 6 | 0 |  |
| 0x56c | i32 | 0 | 2 | 0 |  |
| 0x660 | i64 | 3 | 0 |  |  |
| 0x670 | f64 | 11 | 0 |  |  |
| 0x684 | f32 | 0 | 2 |  |  |
| 0x68c | f32 | 2 | 0 |  |  |
| 0x690 | f32 | 2 | 0 |  |  |
| 0x6c0 | i64 | 5 | 0 |  |  |
| 0xc14 | f32/i32 | 5 | 4 |  |  |
| 0xc18 | f32 | 3 | 3 |  |  |
| 0xc1c | f32/i32 | 2 | 2 | 0 |  |
| 0xc24 | f32 | 7 | 1 |  |  |
| 0xc30 | f64/i32 | 2 | 4 |  |  |
| 0xc34 | i32/u8 | 23 | 4 |  |  |
| 0xc35 | u8 | 2 | 0 |  |  |
| 0xc36 | u8 | 2 | 0 |  |  |
| 0xc38 | i32 | 3 | 4 |  |  |
| 0x1260 | i32 | 2 | 0 |  |  |

## IsaacRebirth::Entity_Slot  (vtable 0xa84dd0, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x50 | i64 | 3 | 0 |  | _sprite |
| 0x68 | i64 | 2 | 0 |  |  |
| 0xa4 | f32 | 2 | 0 |  |  |
| 0x544 | i32 | 1 | 1 |  |  |
| 0x568 | i32 | 0 | 2 | 0 |  |
| 0x670 | f64/f32 | 4 | 0 |  |  |
| 0x684 | i32 | 0 | 4 |  |  |
| 0x698 | f32 | 2 | 2 |  |  |
| 0xc14 | i32 | 14 | 19 | 0 |  |
| 0xc18 | i32 | 13 | 7 | 0 |  |
| 0xc1c | i32/i64 | 5 | 2 | 0 |  |
| 0xc20 | i32 | 3 | 4 | 0 |  |
| 0xc24 | i32 | 6 | 6 | 0 |  |
| 0x10c0 | i32 | 2 | 0 |  |  |
| 0x74d8 | i64 | 17 | 0 |  |  |

## IsaacRebirth::Entity_Tear  (vtable 0xa853f0, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x4f4 | f32/i32 | 0 | 7 |  |  |
| 0x524 | u8 | 0 | 2 |  |  |
| 0x54b | u8 | 6 | 7 |  |  |
| 0x550 | i64 | 3 | 0 |  |  |
| 0x558 | i64 | 2 | 0 |  |  |
| 0x568 | i32/f64 | 0 | 5 | 0 |  |
| 0x574 | u8 | 3 | 0 |  |  |
| 0x660 | i64 | 3 | 0 |  |  |
| 0x670 | f64/f32 | 7 | 0 |  |  |
| 0x674 | f32 | 3 | 0 |  |  |
| 0x684 | f32/i32 | 0 | 5 |  |  |
| 0x68c | f32 | 5 | 0 |  |  |
| 0x690 | f32 | 3 | 0 |  |  |
| 0x698 | f32 | 1 | 1 |  |  |
| 0x69c | f32 | 3 | 0 |  |  |
| 0x6b4 | f32/i32 | 12 | 8 |  |  |
| 0x6c0 | i64 | 17 | 0 |  |  |
| 0x6c8 | i64 | 5 | 0 |  |  |
| 0x6d0 | i64 | 3 | 0 |  |  |
| 0xc14 | f32/i32 | 6 | 4 |  |  |
| 0xc18 | f32 | 2 | 5 |  |  |
| 0xc1c | f32 | 5 | 2 |  |  |
| 0xc24 | f32 | 4 | 3 |  |  |
| 0xc28 | f32/u8 | 5 | 4 |  |  |
| 0xc30 | i64/u8 | 33 | 3 | 0 |  |
| 0xc31 | u8 | 2 | 0 |  |  |
| 0xc33 | u8 | 5 | 0 |  |  |
| 0xc34 | u8 | 6 | 0 |  |  |
| 0xc38 | i32 | 8 | 3 | 0 |  |
| 0xc48 | i64 | 0 | 4 |  |  |
| 0xc50 | i64 | 5 | 4 | 0 |  |
| 0xc58 | i64 | 0 | 4 | 0 |  |
| 0xc64 | f32/i32 | 2 | 2 |  |  |
| 0xc68 | f32/i64 | 1 | 1 |  |  |
| 0x1264 | i32 | 2 | 0 |  |  |

## IsaacRebirth::GetProductListState  (vtable 0xa85680, 3 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x238 | i64 | 2 | 1 |  |  |

## IsaacRebirth::GridEntity_Stairs  (vtable 0xa85ce8, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|

## IsaacRebirth::GridEntity_Wall  (vtable 0xa850f0, 6 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x24 | i64/i32 | 2 | 0 |  |  |
| 0x3c | i32 | 0 | 1 |  | Variant |

## IsaacRebirth::PurchaseProductState  (vtable 0xa85720, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x236 | u8 | 0 | 2 | 0 |  |
| 0x238 | i64 | 2 | 1 |  |  |

## IsaacRebirth::RestorePurchasesState  (vtable 0xa856d0, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x238 | i64 | 2 | 1 |  |  |

## IsaacRebirth::TouchOverlay::Button  (vtable 0xa85ea0, 10 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x550 | i64 | 1 | 2 | 0 |  |

## IsaacRebirth::TouchOverlay::ItemButton  (vtable 0xa85dd8, 14 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x550 | i64/vec16 | 6 | 1 |  |  |
| 0x568 | u8 | 5 | 1 |  |  |

## IsaacRebirth::TouchOverlay::Stick  (vtable 0xa85e50, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x4f0 | vec16 | 0 | 2 |  |  |
| 0x500 | i64 | 0 | 2 |  |  |
| 0x508 | i32 | 0 | 2 |  |  |
| 0x520 | u8 | 5 | 4 | 0 |  |
| 0x528 | i64 | 2 | 2 | 0 |  |
| 0x550 | f32 | 1 | 1 |  |  |
| 0x558 | f32 | 3 | 0 |  |  |
| 0x55c | f32 | 0 | 3 |  |  |
| 0x568 | f32 | 2 | 0 |  |  |
| 0x56c | i32/f32 | 1 | 4 | 0 |  |
| 0x578 | f32/f64 | 4 | 1 |  |  |
| 0x580 | u8/u16 | 2 | 1 |  |  |
| 0x581 | u8 | 3 | 0 |  |  |
| 0x584 | f32/i32 | 1 | 1 |  |  |
| 0xa98 | f32 | 2 | 0 |  |  |
| 0xab0 | i64 | 0 | 2 |  |  |

## IsaacRepentance::Cutscene::ANM2Part  (vtable 0xa8f1b8, 13 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x27 | u8 | 2 | 0 |  |  |
| 0x28 | i64 | 2 | 0 |  |  |
| 0x30 | i64/i32 | 0 | 2 | 0 | Index |
| 0x34 | i32 | 1 | 1 |  |  |
| 0x3c | i32 | 0 | 1 |  | Variant |
| 0x40 | i64/vec16 | 2 | 1 |  | SubType |
| 0x50 | vec16 | 0 | 1 |  | _sprite |
| 0x57 | u8 | 2 | 0 |  |  |
| 0x58 | i64 | 3 | 0 |  |  |
| 0x6f | u8 | 3 | 0 |  |  |
| 0x70 | i32/vec16 | 3 | 2 |  |  |
| 0x74 | i32 | 3 | 0 |  |  |
| 0x1d8 | i32/i64 | 3 | 3 | 0 |  |
| 0x1dc | i32 | 2 | 1 |  |  |
| 0x1e0 | i64 | 1 | 1 |  | GridCollisionClass |

## IsaacRepentance::Cutscene::TemporaryPart  (vtable 0xa8f2b0, 13 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x27 | u8 | 3 | 0 |  |  |
| 0x3c | i32 | 0 | 1 |  | Variant |

## IsaacRepentance::Cutscene::VideoPart  (vtable 0xa8f228, 13 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 4 | 0 |  |  |
| 0x27 | u8 | 3 | 0 |  |  |
| 0x28 | i64 | 2 | 0 |  |  |
| 0x30 | i64/i32 | 4 | 2 | 0 | Index |
| 0x34 | i32 | 1 | 1 |  |  |
| 0x3c | i32 | 0 | 2 |  | Variant |
| 0x40 | i64 | 7 | 1 | 0 | SubType |
| 0x48 | i64 | 2 | 1 | 0 |  |
| 0x57 | u8 | 7 | 0 |  |  |
| 0x58 | u8/i64 | 3 | 2 | 0 |  |
| 0x60 | i64 | 7 | 1 |  |  |
| 0x68 | i64 | 1 | 1 |  |  |

## IsaacRepentance::Entity_Bomb  (vtable 0xa8d330, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | f32/i32 | 2 | 0 |  | Index |
| 0x38 | i32/f64 | 6 | 0 |  | Type |
| 0x3c | i32 | 38 | 0 |  | Variant |
| 0x40 | i32 | 1 | 0 |  | SubType |
| 0x44 | f64/i32 | 16 | 5 |  |  |
| 0x88 | i64 | 3 | 0 |  |  |
| 0xf4 | vec16 | 5 | 0 |  |  |
| 0x134 | f32/i32 | 2 | 2 | 0 |  |
| 0x190 | u8 | 1 | 1 |  |  |
| 0x1b8 | i64/u8 | 8 | 5 |  | _flags |
| 0x1bf | u8 | 3 | 0 |  |  |
| 0x1c1 | u8 | 4 | 0 |  | _visible |
| 0x1c2 | u8 | 1 | 0 |  | _exists |
| 0x1c3 | u8 | 3 | 2 | 0 | _dead |
| 0x1e0 | i32/i64 | 1 | 6 | 0 | GridCollisionClass |
| 0x1e4 | i32 | 2 | 2 |  | EntityCollisionClass |
| 0x1ec | u8 | 2 | 0 |  |  |
| 0x310 | f64 | 9 | 0 |  | _pos |
| 0x324 | f32/i32 | 4 | 5 | 0 |  |
| 0x334 | f32 | 2 | 0 |  | _vel |
| 0x338 | f32 | 3 | 1 |  |  |
| 0x340 | f32/i32 | 2 | 4 |  | Friction |
| 0x344 | f32 | 8 | 0 |  | Size |
| 0x35c | i32/f32 | 2 | 2 | 0 |  |
| 0x370 | f32 | 4 | 0 |  |  |
| 0x390 | i64 | 7 | 0 |  |  |
| 0x3a0 | i64 | 4 | 0 |  |  |
| 0x3a8 | i64 | 7 | 0 |  |  |
| 0x3e8 | i32 | 3 | 0 |  |  |
| 0x3f8 | i32 | 4 | 0 |  |  |
| 0x400 | i32/f64 | 6 | 13 | 0 | _countdown |
| 0x404 | i32 | 0 | 2 |  |  |
| 0x408 | f32/i32 | 6 | 5 |  | ExplosionDamage |
| 0x40c | f32/i32 | 4 | 5 | 0 |  |
| 0x410 | f32/i32 | 3 | 1 |  |  |
| 0x414 | i32 | 1 | 2 | 0 |  |
| 0x418 | f32/i32 | 10 | 4 | 0 |  |
| 0x41c | i32/f32 | 1 | 3 | 0 |  |
| 0x420 | u16/i64 | 2 | 4 |  |  |
| 0x422 | u16 | 2 | 2 |  |  |
| 0x424 | f32 | 9 | 2 |  | RadiusMultiplier |
| 0x428 | i64 | 12 | 0 |  | _flags_lo |
| 0x430 | i64 | 13 | 0 |  | _flags_hi |
| 0x438 | u8 | 12 | 5 | 0 |  |
| 0x43c | f32/i32 | 3 | 3 |  |  |
| 0x440 | i64 | 5 | 1 | 0 |  |
| 0x448 | i32 | 1 | 1 |  |  |
| 0x44c | i32 | 1 | 3 | 0 |  |
| 0x450 | i32 | 2 | 3 | 0 |  |
| 0x454 | i32/u8 | 0 | 3 | 0 |  |
| 0x455 | u8 | 1 | 2 | 0 |  |
| 0x456 | u8/u16 | 3 | 1 | 0 |  |
| 0x457 | u8 | 2 | 4 |  |  |
| 0x458 | i32 | 0 | 2 |  |  |
| 0xb10 | i64 | 2 | 0 |  |  |
| 0xb18 | i64 | 0 | 2 |  |  |
| 0x1bc8 | i64 | 2 | 0 |  |  |

## IsaacRepentance::Entity_Effect  (vtable 0xa8d4c0, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64/f32 | 73 | 1 |  |  |
| 0x24 | f32/f64 | 6 | 0 |  |  |
| 0x28 | i32/i64 | 13 | 9 |  |  |
| 0x2c | i32/u8 | 1 | 6 |  |  |
| 0x30 | i64/i32 | 38 | 5 | 0 | Index |
| 0x34 | i32 | 0 | 5 | 0 |  |
| 0x38 | i32/f32 | 97 | 0 |  | Type |
| 0x3c | i32/f32 | 58 | 0 |  | Variant |
| 0x40 | i32/i64 | 147 | 7 | 0 | SubType |
| 0x44 | i32/f32 | 38 | 14 |  |  |
| 0x48 | i64/u8 | 44 | 1 |  |  |
| 0x4c | f32 | 3 | 2 |  |  |
| 0x50 | i64/u8 | 13 | 2 |  | _sprite |
| 0x58 | i64/i32 | 60 | 0 |  |  |
| 0x5c | f32/vec16 | 5 | 9 |  |  |
| 0x60 | vec16 | 0 | 5 |  |  |
| 0x70 | vec16/i64 | 15 | 11 |  |  |
| 0x78 | i64/i32 | 44 | 6 |  |  |
| 0x7c | u8 | 0 | 14 | 0 |  |
| 0x80 | i64/vec16 | 9 | 3 |  |  |
| 0x88 | i64/vec16 | 21 | 1 |  |  |
| 0x98 | i64 | 6 | 0 |  |  |
| 0x9c | f32 | 0 | 2 |  |  |
| 0xa0 | f32 | 29 | 0 |  |  |
| 0xa4 | f32 | 31 | 0 |  |  |
| 0xa8 | vec16 | 3 | 2 |  |  |
| 0xb0 | f32 | 24 | 0 |  |  |
| 0xb4 | f32 | 27 | 0 |  |  |
| 0xb8 | f32/i64 | 8 | 0 |  |  |
| 0xc4 | f32 | 8 | 0 |  |  |
| 0xe4 | vec16 | 3 | 0 |  |  |
| 0xe8 | vec16 | 5 | 4 |  |  |
| 0xf8 | vec16/f32 | 9 | 4 |  |  |
| 0x100 | i32 | 6 | 0 |  |  |
| 0x124 | f32 | 6 | 0 |  |  |
| 0x12c | f32 | 43 | 0 |  |  |
| 0x130 | f32 | 2 | 0 |  |  |
| 0x134 | f32 | 9 | 42 |  |  |
| 0x138 | f32/i64 | 2 | 1 |  |  |
| 0x13c | f32 | 1 | 1 |  |  |
| 0x140 | f32/i32 | 2 | 1 |  |  |
| 0x144 | f32/i32 | 17 | 32 | 0 |  |
| 0x148 | f32 | 1 | 1 |  |  |
| 0x14c | f32 | 1 | 1 |  |  |
| 0x150 | f32 | 1 | 1 |  |  |
| 0x154 | f32 | 1 | 1 |  |  |
| 0x158 | i64/f32 | 10 | 40 |  |  |
| 0x15c | f32 | 1 | 1 |  |  |
| 0x160 | i32/f32 | 10 | 40 |  |  |
| 0x178 | f32 | 2 | 0 |  |  |
| 0x184 | f32 | 4 | 0 |  |  |
| 0x18c | f32 | 2 | 0 |  |  |
| 0x190 | u8/f32 | 6 | 28 | 0 |  |
| 0x191 | u8 | 2 | 6 | 0 |  |
| 0x194 | f32/i32 | 0 | 4 | 0 |  |
| 0x1a0 | i32/f32 | 7 | 5 |  |  |
| 0x1a8 | i32/f32 | 0 | 3 |  |  |
| 0x1ac | f32 | 0 | 3 |  |  |
| 0x1b8 | i64/u8 | 38 | 32 |  | _flags |
| 0x1b9 | u8 | 3 | 0 |  |  |
| 0x1ba | u8 | 5 | 0 |  |  |
| 0x1bb | u8 | 15 | 0 |  |  |
| 0x1bc | u8 | 2 | 0 |  |  |
| 0x1c1 | u8 | 10 | 26 | 0 | _visible |
| 0x1c2 | u8 | 1 | 0 |  | _exists |
| 0x1c3 | u8 | 111 | 37 | 0 | _dead |
| 0x1c6 | u8 | 0 | 7 |  |  |
| 0x1e0 | i32/i64 | 10 | 13 | 0 | GridCollisionClass |
| 0x1e4 | i32 | 24 | 5 | 0 | EntityCollisionClass |
| 0x22c | f32 | 6 | 0 |  |  |
| 0x240 | f32 | 2 | 0 |  |  |
| 0x244 | f32 | 21 | 0 |  |  |
| 0x274 | f32/i32 | 5 | 2 |  |  |
| 0x2e8 | i32 | 3 | 1 |  |  |
| 0x300 | i64 | 4 | 0 |  |  |
| 0x308 | i64/f32 | 11 | 0 |  |  |
| 0x30c | f32 | 8 | 2 |  |  |
| 0x310 | f64/f32 | 166 | 2 |  | _pos |
| 0x314 | f32 | 25 | 5 |  |  |
| 0x320 | f32 | 3 | 0 |  | _spriteoffset |
| 0x324 | f32/i32 | 13 | 34 | 0 |  |
| 0x328 | i32/f64 | 4 | 24 |  |  |
| 0x32c | i32/f32 | 1 | 28 | 0 |  |
| 0x330 | i32 | 1 | 32 | 0 |  |
| 0x334 | f32/i32 | 6 | 3 | 0 | _vel |
| 0x338 | f32 | 8 | 6 |  |  |
| 0x340 | f32/i32 | 39 | 37 |  | Friction |
| 0x344 | f32 | 79 | 5 |  | Size |
| 0x350 | f32/i32 | 4 | 2 | 0 | Mass |
| 0x354 | f32 | 1 | 0 |  | HitPoints |
| 0x358 | i32/f32 | 1 | 1 | 0 | MaxHitPoints |
| 0x35c | f32/i32 | 40 | 3 |  |  |
| 0x360 | f32 | 3 | 0 |  |  |
| 0x364 | f32 | 3 | 0 |  |  |
| 0x36c | f32 | 6 | 0 |  |  |
| 0x370 | f32 | 52 | 0 |  |  |
| 0x374 | f32 | 4 | 0 |  |  |
| 0x378 | f32 | 34 | 0 |  |  |
| 0x37c | f32 | 3 | 0 |  |  |
| 0x380 | f32 | 3 | 0 |  |  |
| 0x388 | f32 | 7 | 0 |  |  |
| 0x390 | i64/f32 | 125 | 0 |  |  |
| 0x398 | i64 | 22 | 0 |  |  |
| 0x3a0 | i64/f32 | 89 | 1 | 0 |  |
| 0x3a4 | f32 | 4 | 0 |  |  |
| 0x3a8 | i64/f32 | 62 | 0 |  |  |
| 0x3e8 | i32/u8 | 14 | 0 |  |  |
| 0x400 | f32/i32 | 24 | 34 | 0 |  |
| 0x404 | f32/i32 | 15 | 23 | 0 |  |
| 0x408 | i32/f32 | 12 | 18 | 0 |  |
| 0x410 | i64/vec16 | 14 | 9 | 0 |  |
| 0x418 | i64/i32 | 8 | 3 |  |  |
| 0x41c | i32 | 1 | 4 |  |  |
| 0x420 | f64/f32 | 0 | 2 |  |  |
| 0x424 | f32 | 2 | 4 |  |  |
| 0x428 | i64/f32 | 4 | 9 | 0 |  |
| 0x438 | i64/f32 | 1 | 1 |  |  |
| 0x448 | i32/u8 | 176 | 127 | 0 | State |
| 0x44c | f32/i32 | 13 | 16 | 0 |  |
| 0x450 | f32/i32 | 15 | 12 | 0 |  |
| 0x454 | i32/f32 | 52 | 38 |  | Timeout |
| 0x458 | i32/f32 | 17 | 13 |  | LifeSpan |
| 0x45c | u8 | 3 | 2 | 0 |  |
| 0x468 | i32 | 2 | 3 | 0 |  |
| 0x46c | f32/i32 | 50 | 39 |  |  |
| 0x470 | f32/i32 | 32 | 26 | 0 |  |
| 0x478 | i64 | 10 | 1 | 0 |  |
| 0x480 | i64 | 2 | 8 | 0 |  |
| 0x490 | i64/vec16 | 6 | 0 |  |  |
| 0x4fc | f32 | 4 | 0 |  |  |
| 0x500 | f32 | 2 | 0 |  |  |
| 0x50c | u8 | 0 | 3 |  |  |
| 0x564 | i32/u8 | 3 | 2 |  |  |
| 0x568 | i32/i64 | 3 | 0 |  |  |
| 0x910 | f32 | 2 | 0 |  |  |
| 0xa78 | i64 | 1 | 1 |  |  |
| 0xa80 | vec16 | 1 | 1 |  |  |
| 0xad8 | f32 | 2 | 0 |  |  |
| 0xb70 | i32 | 2 | 1 |  |  |
| 0xbf4 | f32 | 2 | 0 |  |  |
| 0xd50 | f32 | 2 | 0 |  |  |
| 0xea8 | f32 | 2 | 0 |  |  |
| 0xf3c | f32 | 24 | 0 |  |  |
| 0xffc | f32 | 2 | 0 |  |  |
| 0x1734 | i32 | 1 | 1 |  |  |
| 0x1738 | i32 | 2 | 0 |  |  |
| 0x1838 | f32 | 2 | 0 |  |  |
| 0x1960 | f32 | 3 | 0 |  |  |
| 0x1964 | i32 | 2 | 0 |  |  |
| 0x19c8 | i64 | 9 | 0 |  |  |
| 0x19d4 | i32 | 14 | 0 |  |  |
| 0x1a00 | i32 | 4 | 0 |  |  |
| 0x1a58 | i32 | 5 | 0 |  |  |
| 0x1a5c | i32 | 5 | 0 |  |  |
| 0x1bb0 | i64 | 2 | 0 |  |  |
| 0x21dc | i32 | 5 | 0 |  |  |
| 0x23d0 | i32 | 6 | 0 |  |  |

## IsaacRepentance::Entity_Familiar  (vtable 0xa904b0, 17 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64/vec16 | 24 | 0 |  |  |
| 0x30 | i32/i64 | 7 | 0 |  | Index |
| 0x38 | i32/f64 | 20 | 0 |  | Type |
| 0x3a | u8 | 0 | 2 |  |  |
| 0x3c | i32/f32 | 72 | 0 |  | Variant |
| 0x40 | i32 | 34 | 12 | 0 | SubType |
| 0x44 | f32/f64 | 7 | 2 |  |  |
| 0x48 | u8 | 3 | 0 |  |  |
| 0x58 | i64 | 5 | 0 |  |  |
| 0x60 | vec16 | 0 | 3 |  |  |
| 0x70 | i64 | 0 | 3 |  |  |
| 0x78 | i64/i32 | 11 | 3 |  |  |
| 0x80 | i64/vec16 | 9 | 0 |  |  |
| 0x88 | i64 | 4 | 0 |  |  |
| 0xa0 | f32/u8 | 8 | 0 |  |  |
| 0xa4 | f32 | 6 | 0 |  |  |
| 0xb0 | f32 | 3 | 0 |  |  |
| 0xb4 | f32 | 6 | 0 |  |  |
| 0xbc | i64/f32 | 2 | 0 |  |  |
| 0xc4 | f32/i32 | 8 | 0 |  |  |
| 0xd0 | i64 | 2 | 0 |  |  |
| 0xdf | u8 | 2 | 0 |  |  |
| 0xe4 | vec16 | 5 | 0 |  |  |
| 0x100 | i32/i64 | 4 | 0 |  |  |
| 0x124 | f32 | 3 | 0 |  |  |
| 0x134 | f32 | 1 | 1 |  |  |
| 0x158 | i64 | 1 | 2 |  |  |
| 0x160 | i32 | 0 | 2 |  |  |
| 0x190 | u8/u16 | 2 | 4 |  |  |
| 0x1a8 | i32/f32 | 0 | 5 | 0 |  |
| 0x1b8 | i64/u8 | 19 | 12 |  | _flags |
| 0x1b9 | u8 | 10 | 0 |  |  |
| 0x1bb | u8 | 4 | 0 |  |  |
| 0x1bd | u8 | 4 | 0 |  |  |
| 0x1bf | u8 | 2 | 0 |  |  |
| 0x1c1 | u8 | 10 | 15 | 0 | _visible |
| 0x1c2 | u8 | 4 | 0 |  | _exists |
| 0x1c3 | u8 | 7 | 3 | 0 | _dead |
| 0x1e0 | i32/f64 | 3 | 16 | 0 | GridCollisionClass |
| 0x1e4 | i32 | 1 | 10 | 0 | EntityCollisionClass |
| 0x244 | f32 | 3 | 0 |  |  |
| 0x274 | i32/f32 | 2 | 2 |  |  |
| 0x27c | i32 | 7 | 2 |  |  |
| 0x300 | i64 | 4 | 0 |  |  |
| 0x308 | f32/f64 | 3 | 2 |  |  |
| 0x30c | f32 | 2 | 1 |  |  |
| 0x310 | f64/i64 | 51 | 0 |  | _pos |
| 0x324 | i32/f32 | 1 | 6 |  |  |
| 0x32c | i32/f32 | 1 | 4 |  |  |
| 0x334 | f32 | 2 | 0 |  | _vel |
| 0x338 | f32/i32 | 3 | 3 | 0 |  |
| 0x340 | f32 | 14 | 12 |  | Friction |
| 0x344 | f32 | 7 | 2 |  | Size |
| 0x350 | f32/i32 | 5 | 2 | 0 | Mass |
| 0x354 | f32 | 0 | 1 |  | HitPoints |
| 0x358 | f32 | 2 | 1 |  | MaxHitPoints |
| 0x35c | f32/i32 | 13 | 7 |  |  |
| 0x370 | f32 | 6 | 0 |  |  |
| 0x384 | u8 | 1 | 1 |  |  |
| 0x390 | i64 | 6 | 0 |  |  |
| 0x3a0 | i64/f32 | 5 | 0 |  |  |
| 0x3a8 | i64 | 5 | 0 |  |  |
| 0x3d8 | i32 | 2 | 0 |  |  |
| 0x3e8 | i32 | 5 | 0 |  |  |
| 0x400 | i64/f32 | 150 | 2 |  |  |
| 0x404 | f32 | 1 | 1 |  |  |
| 0x408 | f32/i64 | 3 | 3 | 0 |  |
| 0x418 | f32/i64 | 3 | 1 |  |  |
| 0x41c | f32 | 1 | 1 |  |  |
| 0x420 | i64 | 2 | 0 |  |  |
| 0x428 | i64/i32 | 6 | 3 |  |  |
| 0x438 | u8 | 2 | 1 |  |  |
| 0x43c | f32 | 1 | 1 |  |  |
| 0x448 | i32 | 1 | 1 |  |  |
| 0x44e | u8 | 1 | 1 |  |  |
| 0x450 | i32 | 1 | 1 |  |  |
| 0x454 | u8 | 3 | 1 |  |  |
| 0x458 | f32 | 1 | 1 |  |  |
| 0x460 | f32 | 1 | 1 |  |  |
| 0x468 | u8 | 2 | 2 |  |  |
| 0x469 | u8 | 1 | 1 |  |  |
| 0x4e4 | f32 | 2 | 1 |  |  |
| 0x4f8 | f32 | 1 | 1 |  |  |
| 0x4fc | i32/f32 | 3 | 1 |  |  |
| 0x524 | f32 | 1 | 1 |  |  |
| 0x538 | u8 | 1 | 1 |  |  |
| 0x560 | u8 | 1 | 1 |  |  |
| 0x561 | u8 | 1 | 1 |  |  |
| 0xcc8 | u8 | 0 | 2 | 0 |  |
| 0xd60 | i32/f64 | 20 | 19 | 0 |  |
| 0xd64 | i32 | 2 | 1 |  |  |
| 0xd68 | f64/i32 | 0 | 2 |  |  |
| 0xd6c | i32 | 0 | 2 |  |  |
| 0xd70 | i32 | 0 | 2 |  |  |
| 0xd74 | f32/i32 | 7 | 10 | 0 |  |
| 0xd80 | f32/i32 | 6 | 6 | 0 |  |
| 0xd84 | i32/i64 | 16 | 6 |  |  |
| 0xd88 | u8 | 1 | 1 |  |  |
| 0xd89 | u8 | 1 | 1 |  |  |
| 0xd8a | u8 | 0 | 3 | 0 |  |
| 0xd8c | i32 | 5 | 3 | 0 |  |
| 0xd94 | i32 | 0 | 2 | 0 |  |
| 0xd98 | i32 | 22 | 22 | 0 |  |
| 0xda8 | i32 | 3 | 4 | 0 |  |
| 0xdb0 | i64/vec16 | 7 | 2 | 0 |  |
| 0xdb8 | i64 | 0 | 8 | 0 |  |
| 0xdc0 | i64 | 0 | 2 | 0 |  |
| 0xdc8 | i32 | 2 | 2 |  |  |
| 0xdd0 | i64/vec16 | 1 | 1 |  |  |
| 0xde0 | u8 | 2 | 1 | 0 |  |
| 0xe18 | f32 | 3 | 0 |  |  |
| 0xf40 | i64/vec16 | 1 | 1 |  |  |
| 0xf50 | i64 | 0 | 2 | 0 |  |
| 0xf58 | i64 | 3 | 1 | 0 |  |
| 0x1738 | i32 | 6 | 0 |  |  |
| 0x1834 | f32 | 2 | 0 |  |  |
| 0x1960 | f32 | 3 | 0 |  |  |
| 0x19c8 | i64 | 3 | 0 |  |  |
| 0x19d4 | i32 | 2 | 0 |  |  |
| 0x1a00 | i32 | 4 | 0 |  |  |

## IsaacRepentance::Entity_Knife  (vtable 0xa8ea70, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 6 | 0 |  |  |
| 0x30 | i64/i32 | 2 | 0 |  | Index |
| 0x38 | i32 | 10 | 0 |  | Type |
| 0x3a | u8 | 1 | 6 |  |  |
| 0x3c | i32/f32 | 12 | 0 |  | Variant |
| 0x40 | i32 | 12 | 0 |  | SubType |
| 0x58 | i64 | 6 | 0 |  |  |
| 0x78 | i64 | 5 | 0 |  |  |
| 0x7c | u8 | 0 | 4 |  |  |
| 0x80 | i64 | 4 | 0 |  |  |
| 0xa0 | f32/f64 | 1 | 1 |  |  |
| 0xb4 | f32 | 2 | 0 |  |  |
| 0x128 | f32 | 2 | 0 |  |  |
| 0x12c | f32 | 2 | 0 |  |  |
| 0x134 | f32/i32 | 9 | 12 | 0 |  |
| 0x144 | f32 | 1 | 3 |  |  |
| 0x158 | i64 | 1 | 1 |  |  |
| 0x160 | i32 | 1 | 1 |  |  |
| 0x1b8 | i64 | 2 | 2 |  | _flags |
| 0x1c1 | u8 | 5 | 2 |  | _visible |
| 0x1c3 | u8 | 2 | 0 |  | _dead |
| 0x1c5 | u8 | 8 | 2 |  |  |
| 0x1d8 | f64 | 2 | 0 |  |  |
| 0x1e0 | i32 | 0 | 1 | 0 | GridCollisionClass |
| 0x300 | i64 | 3 | 0 |  |  |
| 0x310 | f64/i64 | 12 | 0 |  | _pos |
| 0x324 | f32 | 1 | 3 |  |  |
| 0x334 | f32 | 1 | 0 |  | _vel |
| 0x340 | f32 | 2 | 2 |  | Friction |
| 0x344 | f32 | 1 | 1 |  | Size |
| 0x350 | i32 | 0 | 1 | 0 | Mass |
| 0x35c | f32/i32 | 7 | 1 |  |  |
| 0x390 | i64 | 18 | 0 |  |  |
| 0x3a0 | i64 | 2 | 0 |  |  |
| 0x3a8 | i64 | 5 | 0 |  |  |
| 0x3e8 | i32 | 3 | 0 |  |  |
| 0x400 | vec16/i64 | 40 | 4 |  | _flags_lo |
| 0x408 | i64 | 16 | 0 |  | _flags_hi |
| 0x420 | i32 | 0 | 1 |  | Scale |
| 0x424 | f32 | 1 | 2 |  |  |
| 0x428 | f32 | 10 | 1 |  | Rotation |
| 0x42c | f32 | 9 | 0 |  |  |
| 0x430 | f32 | 14 | 4 |  |  |
| 0x434 | f32/i32 | 15 | 2 | 0 |  |
| 0x438 | f32 | 13 | 1 |  |  |
| 0x448 | i32 | 1 | 1 |  |  |
| 0x450 | f32 | 5 | 1 |  |  |
| 0x454 | u8 | 20 | 5 | 0 |  |
| 0x455 | u8 | 5 | 0 |  |  |
| 0x456 | u8 | 2 | 0 |  |  |
| 0x4c8 | i64 | 4 | 0 |  |  |
| 0x4d0 | i64 | 2 | 0 |  |  |
| 0x4e0 | i32 | 2 | 2 | 0 |  |
| 0x4e4 | f32/i32 | 2 | 3 |  |  |
| 0x4f0 | f32/i32 | 5 | 6 | 0 |  |
| 0x4f4 | f32/i32 | 4 | 7 | 0 |  |
| 0x4f8 | f32 | 4 | 3 |  |  |
| 0x500 | i64/vec16 | 7 | 1 |  |  |
| 0x508 | i64 | 1 | 7 |  |  |
| 0x51b | u8 | 2 | 1 | 0 |  |
| 0x51c | u8/u16 | 1 | 1 | 0 |  |
| 0x51e | u8 | 6 | 1 | 0 |  |
| 0x524 | u16 | 3 | 2 | 0 |  |
| 0x528 | i64 | 2 | 0 |  |  |
| 0x538 | i64 | 3 | 0 |  |  |
| 0x540 | i64 | 7 | 0 |  |  |
| 0x548 | f32/i32 | 4 | 2 |  |  |
| 0x54c | f32 | 2 | 0 |  |  |
| 0x558 | f32/i32 | 2 | 2 |  |  |
| 0x55c | f32 | 1 | 1 |  |  |

## IsaacRepentance::Entity_Laser  (vtable 0xa90178, 15 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | vec16/i32 | 7 | 4 | 0 | Index |
| 0x34 | i32 | 0 | 4 | 0 |  |
| 0x38 | i32 | 1 | 0 |  | Type |
| 0x3c | i32 | 7 | 0 |  | Variant |
| 0x40 | i32 | 14 | 0 |  | SubType |
| 0x44 | i32 | 2 | 0 |  |  |
| 0x50 | i64 | 7 | 0 |  | _sprite |
| 0x58 | i32 | 7 | 0 |  |  |
| 0x5c | vec16 | 7 | 0 |  |  |
| 0x78 | i64 | 3 | 0 |  |  |
| 0x80 | vec16 | 3 | 0 |  |  |
| 0x90 | i32 | 3 | 0 |  |  |
| 0x100 | i32 | 5 | 0 |  |  |
| 0x134 | f32 | 1 | 2 |  |  |
| 0x158 | i64 | 3 | 0 |  |  |
| 0x160 | i32 | 3 | 0 |  |  |
| 0x190 | u8 | 5 | 0 |  |  |
| 0x1a0 | i32 | 2 | 1 |  |  |
| 0x1c1 | u8 | 2 | 2 | 0 | _visible |
| 0x1c2 | u8 | 7 | 0 |  | _exists |
| 0x1c7 | u8 | 6 | 0 |  |  |
| 0x1e0 | i32 | 0 | 1 |  | GridCollisionClass |
| 0x1e4 | i32 | 2 | 0 |  | EntityCollisionClass |
| 0x310 | i64 | 3 | 0 |  | _pos |
| 0x320 | f32 | 1 | 0 |  | _spriteoffset |
| 0x324 | f32 | 2 | 0 |  |  |
| 0x32c | i32/f32 | 1 | 1 | 0 |  |
| 0x344 | f32 | 2 | 0 |  | Size |
| 0x390 | i64 | 3 | 0 |  |  |
| 0x398 | i64 | 2 | 0 |  |  |
| 0x408 | f64 | 0 | 1 |  | AngleDegrees |
| 0x40c | f32 | 4 | 0 |  |  |
| 0x410 | i32 | 0 | 1 | 0 | LastAngleDegrees |
| 0x418 | i64 | 5 | 1 |  | _flags_lo |
| 0x420 | i64 | 5 | 1 |  | _flags_hi |
| 0x448 | i32 | 1 | 1 | 0 |  |
| 0x44c | u8 | 3 | 2 | 0 | _first_update |
| 0x44d | u8 | 6 | 0 |  |  |
| 0x450 | f32/i32 | 5 | 1 | 0 |  |
| 0x478 | i64 | 21 | 0 |  |  |
| 0x480 | i64 | 10 | 0 |  |  |
| 0x4f8 | i64/f32 | 1 | 1 | 0 |  |
| 0x508 | f32/i32 | 1 | 1 |  |  |
| 0x50c | u8 | 0 | 2 | 0 | _disable_follow |
| 0x510 | i64/vec16 | 3 | 1 |  |  |
| 0x518 | i64 | 3 | 0 |  |  |
| 0x520 | i32 | 1 | 1 | 0 |  |
| 0x570 | i64/vec16 | 2 | 1 |  |  |
| 0x578 | i64 | 0 | 3 |  |  |
| 0x588 | i64 | 2 | 0 |  |  |
| 0x5a0 | i64/vec16 | 4 | 1 |  |  |
| 0x5a8 | i64 | 11 | 0 |  |  |
| 0x5b0 | i32 | 3 | 4 | 0 | Timeout |
| 0x5b4 | i32 | 0 | 1 |  | _max_distance |

## IsaacRepentance::Entity_NPC  (vtable 0xa8dd60, 21 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64/f32 | 11 | 1 |  |  |
| 0x2c | u8 | 2 | 0 |  |  |
| 0x30 | i32/i64 | 11 | 0 |  | Index |
| 0x38 | i32/f64 | 86 | 1 |  | Type |
| 0x3c | i32 | 51 | 0 |  | Variant |
| 0x40 | i32 | 10 | 4 | 0 | SubType |
| 0x44 | i32/f64 | 5 | 1 | 0 |  |
| 0x48 | i64/u8 | 7 | 0 |  |  |
| 0x50 | i64 | 2 | 0 |  | _sprite |
| 0x58 | i64 | 2 | 0 |  |  |
| 0x68 | u8 | 2 | 0 |  |  |
| 0x78 | i64/i32 | 11 | 1 |  |  |
| 0x7c | u8 | 1 | 1 |  |  |
| 0x80 | i64 | 3 | 0 |  |  |
| 0x88 | i64 | 2 | 0 |  |  |
| 0x98 | i64 | 9 | 0 |  |  |
| 0xa0 | f32 | 2 | 0 |  |  |
| 0xa4 | f32 | 6 | 0 |  |  |
| 0xa8 | i64 | 2 | 0 |  |  |
| 0xb0 | f32 | 3 | 0 |  |  |
| 0xb8 | f32/i64 | 2 | 0 |  |  |
| 0xc0 | i64 | 2 | 0 |  |  |
| 0xe8 | vec16 | 1 | 1 |  |  |
| 0xf8 | vec16 | 1 | 1 |  |  |
| 0x100 | i32 | 4 | 0 |  |  |
| 0x138 | f32 | 1 | 1 |  |  |
| 0x13c | f32 | 1 | 1 |  |  |
| 0x140 | f32 | 1 | 1 |  |  |
| 0x144 | f32 | 4 | 4 |  |  |
| 0x158 | i64/f32 | 3 | 9 |  |  |
| 0x160 | i32/f32 | 3 | 9 |  |  |
| 0x18c | i32 | 0 | 3 |  |  |
| 0x190 | u8 | 1 | 1 |  |  |
| 0x1a8 | f32/i32 | 3 | 2 | 0 |  |
| 0x1b8 | i64/u8 | 25 | 18 |  | _flags |
| 0x1b9 | u8 | 2 | 0 |  |  |
| 0x1bb | u8 | 11 | 0 |  |  |
| 0x1be | u8 | 4 | 0 |  |  |
| 0x1bf | u8 | 2 | 0 |  |  |
| 0x1c1 | u8 | 7 | 10 | 0 | _visible |
| 0x1c2 | u8 | 4 | 0 |  | _exists |
| 0x1c3 | u8 | 16 | 4 | 0 | _dead |
| 0x1c4 | u8 | 1 | 1 |  |  |
| 0x1e0 | i32 | 4 | 3 |  | GridCollisionClass |
| 0x1e4 | i32 | 2 | 6 | 0 | EntityCollisionClass |
| 0x274 | i32/f32 | 1 | 1 |  |  |
| 0x2e8 | i32 | 3 | 1 |  |  |
| 0x300 | i64 | 16 | 0 |  |  |
| 0x30c | f32 | 2 | 0 |  |  |
| 0x310 | f64/i64 | 16 | 0 |  | _pos |
| 0x314 | f32 | 4 | 0 |  |  |
| 0x324 | f32 | 3 | 1 |  |  |
| 0x32c | i32/f32 | 0 | 4 |  |  |
| 0x334 | f32 | 1 | 0 |  | _vel |
| 0x338 | f32/i32 | 1 | 2 | 0 |  |
| 0x33c | f32 | 3 | 0 |  |  |
| 0x340 | f32 | 7 | 9 |  | Friction |
| 0x344 | f32 | 8 | 0 |  | Size |
| 0x34c | f32 | 2 | 0 |  |  |
| 0x350 | f32/f64 | 1 | 1 |  | Mass |
| 0x354 | f32/i32 | 12 | 6 |  | HitPoints |
| 0x358 | f32/i32 | 5 | 2 |  | MaxHitPoints |
| 0x35c | f32 | 4 | 0 |  |  |
| 0x370 | f32 | 7 | 1 |  |  |
| 0x378 | f32 | 3 | 0 |  |  |
| 0x384 | u8 | 1 | 11 | 0 |  |
| 0x390 | i64 | 16 | 0 |  |  |
| 0x398 | i64 | 7 | 0 |  |  |
| 0x3a0 | i64/f32 | 5 | 0 |  |  |
| 0x3a8 | i64 | 3 | 0 |  |  |
| 0x3b0 | i64 | 1 | 1 |  |  |
| 0x3c8 | i64 | 5 | 0 |  |  |
| 0x3e8 | i32 | 5 | 0 |  |  |
| 0x3ec | i32 | 3 | 1 | 0 |  |
| 0x400 | i32/f64 | 6 | 10 | 0 |  |
| 0x500 | f32 | 3 | 0 |  |  |
| 0xb70 | i32 | 32 | 13 | 0 |  |
| 0xb74 | i32 | 3 | 1 |  |  |
| 0xb7c | i32 | 2 | 1 |  |  |
| 0xb80 | i32 | 0 | 10 | 0 |  |
| 0xb98 | i32 | 1 | 1 |  |  |
| 0xba0 | i32 | 3 | 3 | 0 |  |
| 0xba8 | i64 | 3 | 0 |  |  |
| 0xbb0 | i64 | 0 | 4 |  |  |
| 0xbc0 | f32/i32 | 0 | 2 | 0 |  |
| 0xbc8 | i64 | 0 | 2 | 0 |  |
| 0xbd0 | i32/f64 | 2 | 1 |  |  |
| 0xbd8 | i32 | 3 | 5 | 0 |  |
| 0xbdc | i32/f32 | 1 | 1 |  |  |
| 0xbe0 | i32/f32 | 1 | 2 | 0 |  |
| 0xbf0 | i32/f64 | 5 | 6 | 0 |  |
| 0xbf4 | i32 | 1 | 3 |  |  |
| 0xbf8 | i32/i64 | 1 | 1 | 0 |  |
| 0xc20 | i64 | 16 | 1 | 0 |  |
| 0xc60 | i64 | 2 | 1 |  |  |
| 0xc68 | i64 | 2 | 0 |  |  |
| 0xc90 | i64 | 2 | 1 |  |  |
| 0xc98 | i64 | 2 | 0 |  |  |
| 0xcc4 | f32/i32 | 3 | 4 |  |  |
| 0xcc8 | u8/u16 | 1 | 5 | 0 |  |
| 0xcc9 | u8 | 5 | 2 | 0 |  |
| 0xcca | u8 | 1 | 2 | 0 |  |
| 0xce0 | i64 | 2 | 1 |  |  |
| 0xce8 | i64 | 2 | 0 |  |  |
| 0xd08 | f32/i32 | 2 | 3 | 0 |  |
| 0xd0c | u8 | 1 | 2 | 0 |  |
| 0xd0f | u8 | 8 | 3 | 0 |  |
| 0xd10 | i32/i64 | 35 | 2 |  |  |
| 0xd14 | i32 | 2 | 3 |  |  |
| 0xd18 | i32/i64 | 1 | 4 | 0 |  |
| 0xd1c | f32 | 3 | 1 |  |  |
| 0xd20 | u16/i32 | 5 | 4 | 0 |  |
| 0xd22 | u16 | 1 | 1 |  |  |
| 0xd24 | i32 | 1 | 3 |  |  |
| 0xd38 | f32/i32 | 1 | 2 |  |  |
| 0xd54 | i32/f32 | 2 | 1 |  |  |
| 0xed1 | u8 | 2 | 0 |  |  |
| 0xed8 | i32 | 1 | 1 |  |  |
| 0xf3c | f32 | 2 | 0 |  |  |
| 0x1038 | i64 | 4 | 1 | 0 |  |
| 0x1040 | i64 | 0 | 5 | 0 |  |
| 0x1050 | i64 | 4 | 1 | 0 |  |
| 0x1058 | i64 | 0 | 4 | 0 |  |
| 0x1068 | i32/f64 | 1 | 3 |  |  |
| 0x106c | i32 | 3 | 0 |  |  |
| 0x1078 | i64 | 2 | 1 | 0 |  |
| 0x1090 | i64 | 4 | 1 | 0 |  |
| 0x1098 | i32 | 1 | 4 | 0 |  |
| 0x10a0 | i64 | 4 | 2 | 0 |  |
| 0x10b0 | i32 | 4 | 2 |  |  |
| 0x10b8 | i64 | 2 | 0 |  |  |
| 0x10c0 | i64 | 2 | 0 |  |  |
| 0x10c8 | i64 | 5 | 1 | 0 |  |
| 0x1950 | f32 | 2 | 0 |  |  |
| 0x19c8 | i64 | 3 | 0 |  |  |
| 0x19d4 | i32 | 2 | 0 |  |  |
| 0x2200 | i64 | 2 | 0 |  |  |
| 0x2208 | i64 | 2 | 0 |  |  |

## IsaacRepentance::Entity_Pickup  (vtable 0xa8e760, 13 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 4 | 0 |  |  |
| 0x30 | i32 | 1 | 0 |  | Index |
| 0x38 | i32 | 10 | 0 |  | Type |
| 0x3c | i32 | 55 | 3 |  | Variant |
| 0x40 | i32 | 36 | 6 |  | SubType |
| 0x44 | i32/f64 | 4 | 2 |  |  |
| 0x48 | i32 | 2 | 0 |  |  |
| 0x58 | i64 | 4 | 0 |  |  |
| 0x74 | i32 | 4 | 0 |  |  |
| 0x7c | u8 | 0 | 2 | 0 |  |
| 0x80 | i64/f64 | 5 | 1 |  |  |
| 0x88 | i64 | 1 | 1 |  |  |
| 0xd0 | i32 | 2 | 0 |  |  |
| 0xf8 | vec16/i32 | 2 | 0 |  |  |
| 0x158 | i64 | 1 | 1 |  |  |
| 0x160 | i32 | 1 | 1 |  |  |
| 0x190 | u8 | 0 | 3 |  |  |
| 0x1a0 | i32/u8 | 6 | 4 |  |  |
| 0x1b8 | i64/u8 | 17 | 14 |  | _flags |
| 0x1bf | u8 | 5 | 0 |  |  |
| 0x1c1 | u8 | 2 | 5 | 0 | _visible |
| 0x1c2 | u8 | 1 | 0 |  | _exists |
| 0x1c3 | u8 | 5 | 1 |  | _dead |
| 0x1e0 | f64/i32 | 0 | 6 | 0 | GridCollisionClass |
| 0x1e4 | i32 | 5 | 10 | 0 | EntityCollisionClass |
| 0x1ec | u8 | 2 | 0 |  |  |
| 0x310 | f64/f32 | 13 | 0 |  | _pos |
| 0x314 | f32 | 2 | 0 |  |  |
| 0x324 | f32/i32 | 0 | 3 | 0 |  |
| 0x338 | f32 | 3 | 3 |  |  |
| 0x340 | f32 | 3 | 3 |  | Friction |
| 0x344 | f32 | 4 | 0 |  | Size |
| 0x350 | i32 | 0 | 1 |  | Mass |
| 0x370 | f32 | 2 | 0 |  |  |
| 0x390 | i64/f32 | 4 | 0 |  |  |
| 0x398 | i64 | 2 | 0 |  |  |
| 0x3a0 | i64 | 3 | 0 |  |  |
| 0x3e8 | i32/u8 | 5 | 0 |  |  |
| 0x400 | u8 | 0 | 2 | 0 |  |
| 0x558 | i32 | 1 | 8 | 0 |  |
| 0x55c | i32 | 2 | 2 | 0 |  |
| 0x560 | u8/f64 | 4 | 3 |  |  |
| 0x562 | u8 | 2 | 1 | 0 |  |
| 0x563 | u8 | 3 | 1 |  |  |
| 0x564 | i32 | 13 | 2 |  |  |
| 0x568 | u8 | 1 | 1 |  |  |
| 0x56c | i32 | 5 | 2 |  |  |
| 0x570 | i32 | 3 | 5 |  |  |
| 0x574 | i32 | 3 | 4 | 0 |  |
| 0x578 | i32 | 1 | 1 |  |  |
| 0x57c | i32 | 5 | 5 | 0 |  |
| 0x580 | i32 | 2 | 3 | 0 |  |
| 0x584 | i32 | 2 | 3 | 0 |  |
| 0x594 | f32/i32 | 1 | 2 |  |  |
| 0x5a8 | i64/f32 | 2 | 1 |  |  |
| 0x5b0 | i32/f32 | 2 | 1 |  |  |
| 0x5b4 | i32 | 6 | 6 | 0 |  |
| 0x5b8 | i32 | 1 | 2 |  |  |
| 0x5c0 | i64/vec16 | 2 | 1 |  |  |
| 0x5c8 | i64 | 3 | 0 |  |  |
| 0x5d0 | i64/vec16 | 7 | 1 |  |  |
| 0x5d8 | i64 | 5 | 0 |  |  |
| 0x5e0 | i32/f32 | 3 | 3 | 0 |  |
| 0x5e4 | i32 | 1 | 1 |  |  |
| 0x604 | i32 | 2 | 4 | 0 |  |
| 0x608 | i32 | 1 | 1 |  |  |
| 0x610 | i64/vec16 | 2 | 1 |  |  |
| 0x769 | u8 | 4 | 0 |  |  |
| 0x778 | f32/f64 | 4 | 4 | 0 |  |
| 0x77c | f32 | 2 | 2 |  |  |
| 0x16bc | i32 | 4 | 0 |  |  |
| 0x16e0 | i32 | 3 | 0 |  |  |
| 0x1738 | i32 | 6 | 0 |  |  |
| 0x1964 | i32 | 2 | 0 |  |  |
| 0x1bc8 | i64 | 5 | 0 |  |  |
| 0x1bd0 | i64 | 3 | 0 |  |  |
| 0x2460 | i64 | 3 | 0 |  |  |
| 0x24f8 | i32 | 1 | 1 |  |  |

## IsaacRepentance::Entity_Player  (vtable 0xa8c0b8, 14 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64/f32 | 17 | 1 |  |  |
| 0x28 | i64 | 3 | 4 |  |  |
| 0x30 | i64 | 2 | 0 |  | Index |
| 0x38 | i32/i64 | 7 | 0 |  | Type |
| 0x3c | i32/f32 | 33 | 1 |  | Variant |
| 0x40 | f32/i32 | 2 | 3 |  | SubType |
| 0x44 | f32/i32 | 2 | 1 |  |  |
| 0x48 | i64/f32 | 9 | 1 |  |  |
| 0x4c | f32/i32 | 2 | 1 |  |  |
| 0x50 | i64/u8 | 4 | 0 |  | _sprite |
| 0x60 | vec16 | 0 | 3 |  |  |
| 0x68 | i64 | 2 | 0 |  |  |
| 0x70 | i64 | 1 | 3 |  |  |
| 0x78 | i64/i32 | 15 | 3 |  |  |
| 0x7c | u8 | 1 | 3 | 0 |  |
| 0x80 | i64 | 3 | 0 |  |  |
| 0x88 | i64 | 3 | 0 |  |  |
| 0x94 | i32 | 1 | 1 |  |  |
| 0xa0 | f32 | 4 | 0 |  |  |
| 0xa4 | f32 | 8 | 0 |  |  |
| 0xb0 | i32/f32 | 3 | 1 | 0 |  |
| 0xb4 | f32 | 3 | 0 |  |  |
| 0xb8 | f32 | 2 | 0 |  |  |
| 0xc4 | f32 | 3 | 0 |  |  |
| 0x134 | f32 | 0 | 3 |  |  |
| 0x150 | i32 | 1 | 1 |  |  |
| 0x158 | i64 | 5 | 6 |  |  |
| 0x160 | i32 | 1 | 6 |  |  |
| 0x166 | u8 | 3 | 0 |  |  |
| 0x197 | u8 | 4 | 0 |  |  |
| 0x199 | u8 | 4 | 0 |  |  |
| 0x1a0 | i32 | 1 | 1 |  |  |
| 0x1b8 | i64/u8 | 13 | 10 |  | _flags |
| 0x1b9 | u8 | 4 | 0 |  |  |
| 0x1bb | u8 | 2 | 0 |  |  |
| 0x1bc | u8 | 2 | 0 |  |  |
| 0x1bf | u8 | 3 | 0 |  |  |
| 0x1c0 | u8 | 3 | 0 |  |  |
| 0x1c1 | u8 | 1 | 6 | 0 | _visible |
| 0x1c2 | u8 | 1 | 0 |  | _exists |
| 0x1c3 | u8 | 19 | 0 |  | _dead |
| 0x1e0 | i32/u8 | 3 | 4 | 0 | GridCollisionClass |
| 0x1e4 | i32 | 0 | 1 | 0 | EntityCollisionClass |
| 0x23c | u8/f32 | 2 | 0 |  |  |
| 0x244 | f32 | 3 | 0 |  |  |
| 0x24c | u8 | 1 | 1 |  |  |
| 0x300 | i64 | 4 | 0 |  |  |
| 0x308 | f32/i32 | 1 | 2 |  |  |
| 0x310 | f64/i64 | 9 | 0 |  | _pos |
| 0x314 | f32/i32 | 1 | 1 |  |  |
| 0x324 | f32/i32 | 5 | 4 | 0 |  |
| 0x328 | i32 | 0 | 2 |  |  |
| 0x32c | i32/f32 | 0 | 8 |  |  |
| 0x340 | f32/i32 | 2 | 3 |  | Friction |
| 0x344 | f32 | 7 | 0 |  | Size |
| 0x350 | f32/i32 | 4 | 4 |  | Mass |
| 0x370 | f32 | 2 | 1 |  |  |
| 0x374 | f32 | 2 | 0 |  |  |
| 0x378 | f32 | 9 | 0 |  |  |
| 0x380 | f32 | 2 | 0 |  |  |
| 0x390 | i64 | 9 | 0 |  |  |
| 0x3a0 | i64 | 2 | 0 |  |  |
| 0x3e8 | i32 | 1 | 1 |  |  |
| 0x3f8 | i32/f64 | 1 | 1 |  |  |
| 0x400 | i64/u8 | 2 | 3 |  |  |
| 0x404 | i32 | 1 | 1 |  |  |
| 0x408 | i32 | 1 | 1 |  |  |
| 0x428 | i64/f32 | 1 | 2 |  |  |
| 0x44c | f32 | 0 | 2 |  |  |
| 0x450 | i32 | 0 | 2 |  |  |
| 0x46c | i32/f32 | 0 | 2 | 0 |  |
| 0x4d8 | f64 | 2 | 0 |  |  |
| 0x500 | f32 | 2 | 0 |  |  |
| 0x559 | u8 | 2 | 0 |  |  |
| 0xe08 | f32 | 2 | 0 |  |  |
| 0xe48 | u8 | 9 | 0 |  |  |
| 0xf3c | f32 | 3 | 0 |  |  |
| 0x1388 | i32 | 2 | 0 |  |  |
| 0x1588 | i64 | 14 | 0 |  |  |
| 0x15a0 | i64 | 3 | 0 |  |  |
| 0x15b0 | i32 | 2 | 0 |  |  |
| 0x1698 | i64 | 1 | 1 | 0 |  |
| 0x16b0 | i32/f64 | 1 | 2 |  |  |
| 0x16b8 | i32 | 5 | 0 |  |  |
| 0x16bc | i32/f32 | 24 | 0 |  |  |
| 0x16c0 | i32 | 3 | 3 | 0 |  |
| 0x16c4 | i32 | 13 | 1 |  |  |
| 0x16e0 | i32/f32 | 4 | 0 |  |  |
| 0x16e8 | i32 | 2 | 2 |  |  |
| 0x16ec | i32 | 1 | 2 | 0 |  |
| 0x16f0 | i32 | 3 | 3 | 0 |  |
| 0x16f4 | u16/i32 | 1 | 2 | 0 |  |
| 0x16f8 | u16 | 1 | 3 |  |  |
| 0x16fa | u16 | 2 | 1 |  |  |
| 0x16fc | u16 | 1 | 1 |  |  |
| 0x1704 | i32 | 4 | 5 | 0 |  |
| 0x170c | i32 | 1 | 3 |  |  |
| 0x1718 | i64 | 2 | 1 | 0 |  |
| 0x1720 | i64/vec16 | 1 | 2 | 0 |  |
| 0x1734 | i32 | 12 | 16 | 0 |  |
| 0x1738 | i32 | 32 | 2 | 0 |  |
| 0x1740 | i64 | 1 | 1 | 0 |  |
| 0x1758 | i64 | 2 | 0 |  |  |
| 0x1760 | i64 | 4 | 1 |  |  |
| 0x17a0 | i64 | 16 | 0 |  |  |
| 0x17d8 | i64 | 2 | 0 |  |  |
| 0x17f0 | i64 | 2 | 0 |  |  |
| 0x17f8 | i64 | 2 | 0 |  |  |
| 0x1800 | i64 | 3 | 0 |  |  |
| 0x18c4 | f32 | 3 | 0 |  |  |
| 0x18cc | f32 | 2 | 0 |  |  |
| 0x18d8 | i32 | 2 | 0 |  |  |
| 0x1930 | f32/vec16 | 0 | 2 |  |  |
| 0x1940 | f32/i64 | 0 | 2 | 0 |  |
| 0x1950 | f32 | 9 | 0 |  |  |
| 0x1958 | i32 | 15 | 18 | 0 |  |
| 0x1960 | f32/i32 | 2 | 1 |  |  |
| 0x1980 | i32 | 2 | 0 |  |  |
| 0x19c8 | i64 | 3 | 0 |  |  |
| 0x19d4 | i32 | 5 | 2 | 0 |  |
| 0x19ec | i32 | 14 | 1 |  |  |
| 0x19f0 | i32/f64 | 2 | 1 |  |  |
| 0x19f8 | i32/f64 | 2 | 1 |  |  |
| 0x19fc | i32 | 2 | 0 |  |  |
| 0x1a00 | i32 | 2 | 1 |  |  |
| 0x1a30 | i32 | 2 | 2 | 0 |  |
| 0x1aa0 | i64/vec16 | 1 | 3 |  |  |
| 0x1aa8 | f64 | 1 | 1 |  |  |
| 0x1ab0 | i32/i64 | 2 | 1 | 0 |  |
| 0x1ab8 | i64 | 6 | 0 |  |  |
| 0x1ac0 | i64 | 4 | 2 |  |  |
| 0x1ad0 | i64 | 3 | 0 |  |  |
| 0x1ad8 | i64 | 1 | 2 |  |  |
| 0x1b50 | i64 | 0 | 2 |  |  |
| 0x1b60 | i64 | 3 | 0 |  |  |
| 0x1b68 | i64 | 1 | 2 |  |  |
| 0x1b78 | i64 | 3 | 0 |  |  |
| 0x1b80 | i64 | 0 | 3 |  |  |
| 0x1b90 | i64 | 3 | 0 |  |  |
| 0x1b98 | i64 | 0 | 3 |  |  |
| 0x1bb0 | i64/vec16 | 28 | 2 |  |  |
| 0x1bb8 | i64 | 9 | 2 |  |  |
| 0x1bc0 | i64/vec16 | 2 | 2 |  |  |
| 0x1bc8 | i64 | 30 | 1 |  |  |
| 0x1bd0 | i64/vec16 | 6 | 3 |  |  |
| 0x1bd8 | i64 | 2 | 1 |  |  |
| 0x1be0 | i64/vec16 | 2 | 2 |  |  |
| 0x1be8 | i64 | 3 | 2 |  |  |
| 0x1bf0 | i64/vec16 | 2 | 2 |  |  |
| 0x1bf8 | i64 | 2 | 1 |  |  |
| 0x1c00 | i64/vec16 | 3 | 3 |  |  |
| 0x1c08 | i64 | 2 | 1 |  |  |
| 0x1c38 | i64 | 1 | 1 | 0 |  |
| 0x1cfc | i32 | 1 | 2 | 0 |  |
| 0x1d00 | i32/f64 | 2 | 1 |  |  |
| 0x1d08 | u16 | 1 | 2 | 0 |  |
| 0x1d38 | i32 | 1 | 1 |  |  |
| 0x1d3c | i32 | 1 | 1 |  |  |
| 0x1d40 | i32 | 1 | 1 |  |  |
| 0x1d44 | i32 | 1 | 1 |  |  |
| 0x1d48 | i32 | 1 | 1 |  |  |
| 0x1d4c | i32 | 1 | 1 |  |  |
| 0x1d50 | i32 | 1 | 1 |  |  |
| 0x1d54 | i32 | 1 | 1 |  |  |
| 0x1d58 | i32 | 1 | 1 |  |  |
| 0x1d78 | i32/i64 | 1 | 1 | 0 |  |
| 0x1dac | i32 | 1 | 1 |  |  |
| 0x1db0 | i32 | 1 | 1 |  |  |
| 0x1dc4 | i32 | 1 | 3 | 0 |  |
| 0x20e4 | i32 | 2 | 2 | 0 |  |
| 0x20e8 | i32 | 7 | 4 |  |  |
| 0x2124 | i32 | 1 | 2 | 0 |  |
| 0x212c | i32 | 1 | 2 | 0 |  |
| 0x22c8 | i64 | 3 | 0 |  |  |
| 0x2450 | i32/f64 | 11 | 3 | 0 |  |
| 0x2458 | i32/i64 | 1 | 1 | 0 |  |
| 0x2460 | i64 | 2 | 2 | 0 |  |
| 0x2474 | i32 | 2 | 2 | 0 |  |
| 0x24b0 | i64 | 1 | 1 | 0 |  |
| 0x24b8 | i64 | 0 | 2 |  |  |
| 0x2540 | i64 | 0 | 2 |  |  |
| 0x2558 | i64 | 5 | 1 |  |  |
| 0x2560 | i64 | 4 | 0 |  |  |
| 0x2570 | i64 | 4 | 1 |  |  |
| 0x2578 | i64 | 3 | 1 | 0 |  |
| 0x2580 | i64 | 25 | 0 |  |  |
| 0x2588 | i64 | 10 | 3 | 0 |  |
| 0x2590 | f32/i32 | 2 | 6 | 0 |  |
| 0x2598 | i64 | 2 | 0 |  |  |
| 0x25a0 | i64/vec16 | 2 | 1 |  |  |
| 0x25a8 | i64 | 5 | 0 |  |  |
| 0x25b0 | i64/vec16 | 2 | 1 |  |  |
| 0x25c8 | i32 | 8 | 4 | 0 |  |
| 0x25d0 | i64 | 1 | 1 | 0 |  |
| 0x2610 | i64/vec16 | 1 | 1 |  |  |
| 0x261c | i32 | 1 | 4 | 0 |  |
| 0x2620 | i32/vec16 | 2 | 3 |  |  |
| 0x2624 | i32/f32 | 1 | 3 |  |  |
| 0x2650 | i64 | 2 | 1 |  |  |
| 0x2658 | i64 | 2 | 0 |  |  |
| 0x2678 | i32/f64 | 6 | 2 |  |  |
| 0x269c | i32 | 2 | 1 |  |  |
| 0x26d0 | i64 | 1 | 1 | 0 |  |
| 0x26e0 | f32/i32 | 3 | 4 | 0 |  |
| 0x26e4 | f32 | 2 | 2 |  |  |
| 0x2700 | i64 | 1 | 1 | 0 |  |
| 0x2708 | i64 | 0 | 3 | 0 |  |
| 0x2720 | i64 | 1 | 1 | 0 |  |
| 0x27c0 | vec16/i64 | 1 | 1 |  |  |
| 0x27c8 | i64 | 0 | 2 |  |  |
| 0x2848 | f32/i32 | 1 | 1 | 0 |  |
| 0x2878 | i64 | 3 | 0 |  |  |
| 0x2888 | i64 | 2 | 0 |  |  |
| 0x2890 | i64 | 0 | 2 |  |  |

## IsaacRepentance::Entity_Projectile  (vtable 0xa8dc68, 9 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | i32 | 1 | 0 |  | Index |
| 0x38 | i32 | 5 | 0 |  | Type |
| 0x3c | i32 | 18 | 0 |  | Variant |
| 0x40 | i32 | 7 | 4 | 0 | SubType |
| 0x44 | f64/i32 | 39 | 17 |  |  |
| 0x48 | i32 | 7 | 1 |  |  |
| 0x88 | i64 | 6 | 0 |  |  |
| 0x134 | f32/i32 | 1 | 7 | 0 |  |
| 0x144 | f32/i32 | 2 | 3 | 0 |  |
| 0x158 | i64 | 1 | 3 |  |  |
| 0x160 | i32 | 1 | 3 |  |  |
| 0x190 | u8 | 0 | 2 |  |  |
| 0x191 | u8 | 1 | 2 |  |  |
| 0x1a0 | i32/u8 | 3 | 2 |  |  |
| 0x1a8 | f32 | 0 | 2 |  |  |
| 0x1b8 | i64/u8 | 14 | 8 |  | _flags |
| 0x1bb | u8 | 5 | 0 |  |  |
| 0x1c1 | u8 | 1 | 0 |  | _visible |
| 0x1c3 | u8 | 5 | 13 | 0 | _dead |
| 0x1c8 | i64 | 3 | 0 |  |  |
| 0x1e0 | i32 | 0 | 2 |  | GridCollisionClass |
| 0x1e4 | i32 | 0 | 1 | 0 | EntityCollisionClass |
| 0x1ec | u8 | 1 | 1 | 0 |  |
| 0x2e8 | i32 | 1 | 1 |  |  |
| 0x300 | i64 | 2 | 0 |  |  |
| 0x310 | f64/f32 | 12 | 0 |  | _pos |
| 0x314 | f32 | 4 | 0 |  |  |
| 0x324 | f32/i32 | 1 | 3 |  |  |
| 0x328 | i32 | 0 | 2 |  |  |
| 0x32c | i32 | 0 | 4 |  |  |
| 0x334 | f32 | 12 | 0 |  | _vel |
| 0x338 | f32 | 15 | 2 |  |  |
| 0x340 | i32 | 0 | 1 |  | Friction |
| 0x354 | f32/i32 | 3 | 3 |  | HitPoints |
| 0x358 | f64 | 0 | 1 |  | MaxHitPoints |
| 0x35c | f32 | 3 | 0 |  |  |
| 0x370 | f32 | 13 | 1 |  |  |
| 0x374 | f32 | 4 | 0 |  |  |
| 0x378 | f32 | 20 | 0 |  |  |
| 0x390 | i64 | 23 | 0 |  |  |
| 0x398 | i64 | 3 | 0 |  |  |
| 0x3a0 | i64 | 10 | 0 |  |  |
| 0x3a8 | i64 | 29 | 0 |  |  |
| 0x3d8 | i32/u8 | 7 | 0 |  |  |
| 0x3e8 | i32 | 5 | 0 |  |  |
| 0x400 | f32/i32 | 14 | 11 |  |  |
| 0x404 | f32/i32 | 11 | 6 | 0 |  |
| 0x408 | f32/i32 | 8 | 10 | 0 |  |
| 0x410 | f32/vec16 | 13 | 9 |  |  |
| 0x414 | f32 | 2 | 1 |  |  |
| 0x418 | f32/i32 | 1 | 2 |  |  |
| 0x41c | f32/i32 | 2 | 1 |  |  |
| 0x420 | f32/i32 | 4 | 1 | 0 |  |
| 0x428 | i64/u8 | 29 | 15 | 0 |  |
| 0x429 | u8 | 3 | 0 |  |  |
| 0x42b | u8 | 3 | 0 |  |  |
| 0x42e | u8 | 2 | 0 |  |  |
| 0x430 | i32 | 12 | 10 |  |  |
| 0x434 | f32/i32 | 5 | 1 |  |  |
| 0x438 | i64 | 2 | 4 | 0 |  |
| 0x440 | i64/f32 | 1 | 1 |  |  |
| 0x444 | i32 | 3 | 2 |  |  |
| 0x454 | i32 | 0 | 2 |  |  |
| 0x458 | i64/i32 | 2 | 3 | 0 |  |
| 0x46c | f32 | 0 | 3 |  |  |
| 0x470 | f32 | 0 | 2 |  |  |
| 0x16e0 | i32 | 2 | 0 |  |  |

## IsaacRepentance::Entity_Slot  (vtable 0xa8dec8, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x38 | i32 | 1 | 0 |  | Type |
| 0x3c | i32 | 20 | 0 |  | Variant |
| 0x7c | u8/i32 | 1 | 2 |  |  |
| 0x88 | i64 | 3 | 0 |  |  |
| 0x100 | i32 | 2 | 0 |  |  |
| 0x1b8 | i64 | 3 | 3 |  | _flags |
| 0x1c1 | u8 | 0 | 4 | 0 | _visible |
| 0x1c2 | u8 | 1 | 0 |  | _exists |
| 0x1e0 | i32 | 0 | 2 | 0 | GridCollisionClass |
| 0x1e4 | i32 | 0 | 1 | 0 | EntityCollisionClass |
| 0x310 | f32/f64 | 2 | 0 |  | _pos |
| 0x324 | i32 | 0 | 6 |  |  |
| 0x32c | i32 | 0 | 4 |  |  |
| 0x340 | f32 | 2 | 2 |  | Friction |
| 0x3d8 | i32 | 3 | 0 |  |  |
| 0x3e8 | i32 | 4 | 0 |  |  |
| 0x400 | i32 | 13 | 25 | 0 |  |
| 0x404 | i32 | 23 | 12 | 0 |  |
| 0x408 | u16 | 6 | 2 | 0 |  |
| 0x40a | u16 | 7 | 14 | 0 |  |
| 0x40c | i32 | 6 | 8 | 0 |  |
| 0x410 | i32 | 4 | 8 | 0 |  |
| 0x414 | u16/i32 | 1 | 3 | 0 |  |
| 0x416 | u16 | 4 | 4 | 0 |  |
| 0x4c8 | i32 | 4 | 0 |  |  |
| 0x570 | i32 | 4 | 1 | 0 |  |
| 0x16e0 | i32 | 2 | 0 |  |  |
| 0x1734 | i32 | 1 | 1 | 0 |  |
| 0x1738 | i32 | 3 | 0 |  |  |
| 0x1bb0 | i64 | 2 | 0 |  |  |
| 0x1bc8 | i64 | 8 | 0 |  |  |
| 0x1bd0 | i64 | 4 | 0 |  |  |

## IsaacRepentance::Entity_Tear  (vtable 0xa90a40, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | i32 | 13 | 0 |  | Index |
| 0x38 | i32 | 32 | 0 |  | Type |
| 0x3c | i32 | 22 | 0 |  | Variant |
| 0x40 | u8/i32 | 10 | 1 |  | SubType |
| 0x44 | f64/i32 | 2 | 2 |  |  |
| 0x70 | f64 | 0 | 2 |  |  |
| 0x78 | f64 | 0 | 2 |  |  |
| 0x88 | i64 | 4 | 0 |  |  |
| 0x134 | i32/f32 | 0 | 9 | 0 |  |
| 0x144 | f32 | 1 | 1 |  |  |
| 0x158 | i64 | 3 | 2 |  |  |
| 0x160 | i32 | 3 | 2 |  |  |
| 0x190 | u8 | 0 | 2 |  |  |
| 0x1b8 | i64/i32 | 6 | 4 |  | _flags |
| 0x1c1 | u8 | 2 | 3 | 0 | _visible |
| 0x1c2 | u8 | 2 | 0 |  | _exists |
| 0x1c3 | u8 | 20 | 16 | 0 | _dead |
| 0x1e0 | i32/i64 | 4 | 7 | 0 | GridCollisionClass |
| 0x1e4 | i32 | 0 | 3 | 0 | EntityCollisionClass |
| 0x1ec | u8 | 4 | 0 |  |  |
| 0x300 | i64 | 4 | 0 |  |  |
| 0x310 | f64/f32 | 27 | 0 |  | _pos |
| 0x314 | f32 | 6 | 0 |  |  |
| 0x320 | f32 | 1 | 0 |  | _spriteoffset |
| 0x324 | f32/i32 | 0 | 4 |  |  |
| 0x32c | i32/f32 | 0 | 4 |  |  |
| 0x334 | f32 | 9 | 0 |  | _vel |
| 0x338 | f32 | 9 | 0 |  |  |
| 0x340 | f32/i32 | 7 | 8 |  | Friction |
| 0x344 | f32 | 15 | 1 |  | Size |
| 0x350 | i32 | 0 | 1 | 0 | Mass |
| 0x354 | f32 | 1 | 0 |  | HitPoints |
| 0x358 | i32 | 0 | 1 | 0 | MaxHitPoints |
| 0x35c | f32/i32 | 32 | 14 |  |  |
| 0x370 | f32 | 10 | 1 |  |  |
| 0x378 | f32 | 12 | 0 |  |  |
| 0x390 | i64 | 45 | 0 |  |  |
| 0x398 | i64 | 8 | 0 |  |  |
| 0x3a0 | i64 | 11 | 0 |  |  |
| 0x3a8 | i64 | 12 | 0 |  |  |
| 0x3e8 | i32 | 2 | 0 |  |  |
| 0x400 | f32/i64 | 20 | 6 |  | Height |
| 0x404 | f32 | 6 | 5 |  | FallingSpeed |
| 0x408 | f32/i64 | 4 | 7 | 0 | FallingAcceleration |
| 0x40c | f32 | 1 | 1 |  |  |
| 0x410 | f32 | 31 | 12 |  | Scale |
| 0x414 | f32/i32 | 8 | 12 |  | BaseScale |
| 0x418 | i64 | 43 | 9 |  | _flags_lo |
| 0x419 | u8 | 4 | 0 |  |  |
| 0x41f | u8 | 3 | 0 |  |  |
| 0x420 | i64 | 37 | 4 |  | _flags_hi |
| 0x421 | u8 | 2 | 0 |  |  |
| 0x426 | u8 | 3 | 0 |  |  |
| 0x428 | i32/f32 | 12 | 6 | 0 | WaitFrames |
| 0x42c | f32 | 0 | 3 |  | ContinueVelocity |
| 0x438 | i64/u8 | 7 | 1 |  |  |
| 0x440 | i64 | 0 | 7 |  |  |
| 0x448 | i32/i64 | 1 | 5 | 0 |  |
| 0x450 | i32/f32 | 4 | 3 | 0 |  |
| 0x454 | f32/i32 | 6 | 3 |  |  |
| 0x455 | u8 | 2 | 0 |  |  |
| 0x456 | u8 | 2 | 0 |  |  |
| 0x458 | f32/i32 | 1 | 3 |  |  |
| 0x464 | f32 | 2 | 0 |  |  |
| 0x468 | u16 | 1 | 1 |  |  |
| 0x46a | u8 | 1 | 1 | 0 |  |
| 0x46b | u8 | 1 | 1 |  |  |
| 0x46c | u16/f32 | 4 | 4 |  |  |
| 0x46e | u16 | 3 | 1 |  |  |
| 0x470 | i32 | 2 | 1 |  |  |
| 0x474 | i32/u8 | 13 | 14 | 0 |  |
| 0x478 | i64 | 13 | 1 | 0 |  |
| 0x488 | i32 | 2 | 3 | 0 |  |
| 0x490 | i64 | 6 | 1 | 0 |  |
| 0x498 | i64 | 3 | 1 | 0 |  |
| 0x4a0 | i64 | 3 | 1 | 0 |  |
| 0x4a8 | i64 | 3 | 0 |  |  |
| 0x4b0 | i64 | 4 | 0 |  |  |
| 0x4b8 | i64 | 14 | 0 |  |  |
| 0x4c8 | i64 | 2 | 1 | 0 |  |
| 0x4d0 | i32 | 1 | 3 | 0 |  |
| 0x4f8 | f32/i32 | 0 | 4 |  |  |
| 0x50c | u8 | 0 | 2 |  |  |
| 0x51c | u8 | 0 | 2 | 0 |  |
| 0x520 | i32 | 0 | 2 |  |  |
| 0x6e0 | i32 | 2 | 0 |  |  |
| 0x779 | u8 | 3 | 0 |  |  |
| 0x781 | u8 | 3 | 0 |  |  |
| 0x8e0 | u8 | 2 | 4 | 0 |  |
| 0x8f4 | i32/i64 | 3 | 2 | 0 |  |
| 0x910 | f32/f64 | 2 | 3 |  |  |
| 0x914 | f32 | 4 | 2 |  |  |
| 0x918 | f32/i32 | 4 | 1 |  |  |
| 0xc00 | i64 | 0 | 2 | 0 |  |
| 0x17d8 | i64 | 2 | 0 |  |  |
| 0x1834 | f32 | 4 | 0 |  |  |
| 0x1838 | f32 | 3 | 0 |  |  |

## IsaacRepentance::Entity_Text  (vtable 0xa8ef40, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | u8 | 2 | 0 |  | Index |
| 0x3c | i32 | 4 | 0 |  | Variant |
| 0x1c2 | u8 | 1 | 0 |  | _exists |
| 0x1e0 | i64 | 0 | 1 | 0 | GridCollisionClass |
| 0x200 | f32 | 2 | 0 |  |  |
| 0x204 | f32 | 2 | 0 |  |  |
| 0x308 | f32 | 2 | 0 |  |  |
| 0x340 | f32 | 0 | 1 |  | Friction |
| 0x400 | i32/f32 | 7 | 2 | 0 |  |
| 0x404 | i32/f32 | 4 | 2 |  |  |
| 0x514 | f32 | 0 | 2 |  |  |
| 0x518 | i32 | 0 | 2 |  |  |

## IsaacRepentance::GetProductListState  (vtable 0xa8c6b8, 3 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x238 | i64 | 2 | 1 |  |  |

## IsaacRepentance::GridEntity_Decoration  (vtable 0xa8c030, 6 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x191 | u8 | 2 | 0 |  |  |
| 0x1e0 | i32 | 1 | 0 |  | GridCollisionClass |
| 0x310 | f64 | 1 | 0 |  | _pos |

## IsaacRepentance::GridEntity_Door  (vtable 0xa8e9e8, 9 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 1 | 1 |  |  |
| 0x40 | i32 | 0 | 2 |  | SubType |
| 0x50 | u8 | 1 | 0 |  | _sprite |
| 0x60 | vec16 | 0 | 3 |  |  |
| 0x70 | i64 | 0 | 3 |  |  |
| 0x78 | i32 | 0 | 3 |  |  |
| 0x80 | i64 | 2 | 0 |  |  |
| 0x1a0 | i32/vec16 | 1 | 1 |  |  |
| 0x1a4 | i32 | 4 | 1 | 0 |  |
| 0x1a8 | i32/i64 | 6 | 2 | 0 |  |
| 0x1ac | i32/i64 | 3 | 1 |  |  |
| 0x1e0 | i32/i64 | 1 | 1 | 0 | GridCollisionClass |
| 0x308 | u8/u16 | 1 | 2 | 0 |  |
| 0x30a | u8 | 1 | 1 | 0 |  |
| 0x30c | i32 | 4 | 1 |  |  |
| 0x310 | i32/f32 | 1 | 2 | 0 | _pos |
| 0x314 | i32/f32 | 1 | 1 |  |  |
| 0x318 | u8/i32 | 7 | 1 | 0 |  |
| 0x320 | i64/vec16 | 2 | 1 |  | _spriteoffset |
| 0x337 | u8 | 2 | 0 |  |  |
| 0x338 | i64 | 2 | 0 |  |  |
| 0x340 | vec16 | 0 | 1 |  | Friction |
| 0x34f | u8 | 2 | 0 |  |  |
| 0x350 | i64 | 2 | 0 |  | Mass |
| 0x367 | u8 | 2 | 0 |  |  |
| 0x368 | i64 | 2 | 0 |  |  |
| 0x37f | u8 | 2 | 0 |  |  |

## IsaacRepentance::GridEntity_Poop  (vtable 0xa91138, 10 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 4 | 1 |  |  |
| 0x3c | i32 | 2 | 0 |  | Variant |
| 0x40 | i32 | 0 | 6 | 0 | SubType |
| 0x44 | i32 | 2 | 0 |  |  |
| 0x50 | u8 | 1 | 0 |  | _sprite |
| 0x150 | i64 | 0 | 2 |  |  |
| 0x158 | i32 | 0 | 2 |  |  |
| 0x188 | u8 | 1 | 2 |  |  |
| 0x1a0 | i32/vec16 | 1 | 5 | 0 |  |
| 0x1a8 | i64 | 1 | 1 | 0 |  |
| 0x1c0 | u8/u16 | 2 | 4 | 0 |  |
| 0x1c1 | u8 | 1 | 1 | 0 | _visible |
| 0x1e0 | i64 | 0 | 1 | 0 | GridCollisionClass |
| 0x310 | f64/i64 | 3 | 1 | 0 | _pos |
| 0x320 | vec16 | 0 | 1 |  | _spriteoffset |
| 0x340 | vec16 | 0 | 1 |  | Friction |
| 0x344 | f32 | 1 | 0 |  | Size |

## IsaacRepentance::GridEntity_PressurePlate  (vtable 0xa8c440, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 1 | 1 |  |  |
| 0x1e0 | i64 | 0 | 1 | 0 | GridCollisionClass |
| 0x310 | i64 | 0 | 1 | 0 | _pos |
| 0x320 | vec16 | 0 | 1 |  | _spriteoffset |
| 0x340 | vec16 | 0 | 1 |  | Friction |

## IsaacRepentance::GridEntity_Statue  (vtable 0xa8f660, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 2 | 0 |  |  |
| 0x40 | i32 | 0 | 1 |  | SubType |
| 0x1a0 | i64 | 1 | 2 | 0 |  |

## IsaacRepentance::GridEntity_Teleporter  (vtable 0xa8f520, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i32 | 1 | 1 |  |  |
| 0x1e0 | i64 | 0 | 1 | 0 | GridCollisionClass |
| 0x310 | i64 | 0 | 1 | 0 | _pos |
| 0x320 | vec16 | 0 | 1 |  | _spriteoffset |
| 0x340 | vec16 | 0 | 1 |  | Friction |

## IsaacRepentance::GridEntity_Web  (vtable 0xa8bed8, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x40 | i32 | 0 | 1 | 0 | SubType |
| 0x310 | f64 | 1 | 0 |  | _pos |

## IsaacRepentance::IsaacsBodyData  (vtable 0xa907c8, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x38 | i32/f32 | 2 | 0 |  | Type |
| 0x3c | i32/f32 | 11 | 0 |  | Variant |
| 0x40 | i32 | 9 | 5 | 0 | SubType |
| 0x60 | vec16 | 0 | 3 |  |  |
| 0x70 | i64 | 0 | 3 |  |  |
| 0x78 | i32 | 0 | 3 |  |  |
| 0xd0 | i64 | 2 | 0 |  |  |
| 0xdf | u8 | 2 | 0 |  |  |
| 0x100 | i32/i64 | 4 | 0 |  |  |
| 0x190 | u8/u16 | 2 | 2 |  |  |
| 0x1b8 | i64 | 6 | 6 |  | _flags |
| 0x1c1 | u8 | 0 | 1 | 0 | _visible |
| 0x1c2 | u8 | 1 | 0 |  | _exists |
| 0x1e0 | i32/f64 | 0 | 10 | 0 | GridCollisionClass |
| 0x1e4 | i32 | 0 | 3 | 0 | EntityCollisionClass |
| 0x300 | i64 | 3 | 0 |  |  |
| 0x324 | i32 | 0 | 2 |  |  |
| 0x344 | f32 | 0 | 2 |  | Size |
| 0x354 | f32 | 0 | 1 |  | HitPoints |
| 0x358 | f32 | 2 | 1 |  | MaxHitPoints |
| 0x35c | f32/i32 | 0 | 6 |  |  |
| 0x3d8 | i32 | 2 | 0 |  |  |
| 0x400 | i64 | 13 | 1 |  |  |
| 0xd60 | f64/i32 | 0 | 4 |  |  |
| 0xd68 | f64/i32 | 0 | 2 |  |  |
| 0xd6c | i32 | 0 | 2 |  |  |
| 0xd70 | i32 | 0 | 2 |  |  |
| 0xd74 | i32/f32 | 0 | 3 | 0 |  |
| 0xd80 | i32/i64 | 0 | 3 | 0 |  |
| 0xd84 | i32/i64 | 4 | 2 |  |  |
| 0xd88 | u8 | 1 | 1 |  |  |
| 0xd89 | u8 | 1 | 1 |  |  |
| 0xd8a | u8 | 0 | 3 | 0 |  |
| 0xd94 | i32 | 0 | 2 | 0 |  |
| 0xd98 | i32 | 0 | 6 | 0 |  |
| 0xda8 | i32 | 0 | 2 | 0 |  |
| 0xf50 | i64 | 0 | 2 | 0 |  |
| 0x1960 | f32 | 3 | 0 |  |  |

## IsaacRepentance::PurchaseProductState  (vtable 0xa8c758, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x236 | u8 | 0 | 2 | 0 |  |
| 0x238 | i64 | 2 | 1 |  |  |

## IsaacRepentance::RestorePurchasesState  (vtable 0xa8c708, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x238 | i64 | 2 | 1 |  |  |

## IsaacRepentance::SpriteTrailData  (vtable 0xa8d8b0, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64/f32 | 73 | 1 |  |  |
| 0x24 | f32/f64 | 6 | 0 |  |  |
| 0x28 | i32/i64 | 11 | 9 |  |  |
| 0x2c | i32 | 0 | 6 |  |  |
| 0x30 | i32/i64 | 36 | 5 | 0 | Index |
| 0x34 | i32 | 0 | 5 | 0 |  |
| 0x38 | i32/f32 | 94 | 0 |  | Type |
| 0x3c | i32/f32 | 47 | 0 |  | Variant |
| 0x40 | i32/i64 | 139 | 7 | 0 | SubType |
| 0x44 | i32/f32 | 38 | 13 |  |  |
| 0x48 | i64/u8 | 44 | 1 |  |  |
| 0x4c | f32 | 3 | 2 |  |  |
| 0x50 | i64/u8 | 12 | 2 |  | _sprite |
| 0x58 | i64/i32 | 59 | 0 |  |  |
| 0x5c | f32/i32 | 4 | 9 |  |  |
| 0x60 | vec16 | 0 | 4 |  |  |
| 0x70 | vec16/i64 | 15 | 10 |  |  |
| 0x78 | i64/i32 | 44 | 5 |  |  |
| 0x7c | u8 | 0 | 10 | 0 |  |
| 0x80 | i64/vec16 | 9 | 3 |  |  |
| 0x88 | i64/vec16 | 21 | 1 |  |  |
| 0x98 | i64 | 6 | 0 |  |  |
| 0x9c | f32 | 0 | 2 |  |  |
| 0xa0 | f32 | 29 | 0 |  |  |
| 0xa4 | f32 | 31 | 0 |  |  |
| 0xa8 | vec16 | 3 | 2 |  |  |
| 0xb0 | f32 | 24 | 0 |  |  |
| 0xb4 | f32 | 27 | 0 |  |  |
| 0xb8 | f32/i64 | 7 | 0 |  |  |
| 0xc4 | f32 | 8 | 0 |  |  |
| 0xe4 | vec16 | 3 | 0 |  |  |
| 0xe8 | vec16 | 4 | 4 |  |  |
| 0xf8 | vec16/f32 | 8 | 4 |  |  |
| 0x100 | i32 | 6 | 0 |  |  |
| 0x124 | f32 | 6 | 0 |  |  |
| 0x12c | f32 | 41 | 0 |  |  |
| 0x130 | f32 | 2 | 0 |  |  |
| 0x134 | f32 | 9 | 42 |  |  |
| 0x138 | f32/i64 | 2 | 1 |  |  |
| 0x13c | f32 | 1 | 1 |  |  |
| 0x140 | f32/i32 | 2 | 1 |  |  |
| 0x144 | f32/i32 | 16 | 32 | 0 |  |
| 0x148 | f32 | 1 | 1 |  |  |
| 0x14c | f32 | 1 | 1 |  |  |
| 0x150 | f32 | 1 | 1 |  |  |
| 0x154 | f32 | 1 | 1 |  |  |
| 0x158 | i64/f32 | 8 | 40 |  |  |
| 0x15c | f32 | 1 | 1 |  |  |
| 0x160 | i32/f32 | 8 | 40 |  |  |
| 0x178 | f32 | 2 | 0 |  |  |
| 0x184 | f32 | 4 | 0 |  |  |
| 0x18c | f32 | 2 | 0 |  |  |
| 0x190 | u8/f32 | 6 | 28 | 0 |  |
| 0x191 | u8 | 0 | 4 | 0 |  |
| 0x194 | f32/i32 | 0 | 4 | 0 |  |
| 0x1a0 | i32/f32 | 7 | 5 |  |  |
| 0x1a8 | i32/f32 | 0 | 3 |  |  |
| 0x1ac | f32 | 0 | 3 |  |  |
| 0x1b8 | i64/u8 | 38 | 32 |  | _flags |
| 0x1b9 | u8 | 3 | 0 |  |  |
| 0x1ba | u8 | 5 | 0 |  |  |
| 0x1bb | u8 | 15 | 0 |  |  |
| 0x1bc | u8 | 2 | 0 |  |  |
| 0x1c1 | u8 | 8 | 26 | 0 | _visible |
| 0x1c2 | u8 | 1 | 0 |  | _exists |
| 0x1c3 | u8 | 111 | 37 | 0 | _dead |
| 0x1c6 | u8 | 0 | 7 |  |  |
| 0x1e0 | i32/i64 | 10 | 13 | 0 | GridCollisionClass |
| 0x1e4 | i32 | 24 | 5 | 0 | EntityCollisionClass |
| 0x22c | f32 | 6 | 0 |  |  |
| 0x240 | f32 | 2 | 0 |  |  |
| 0x244 | f32 | 21 | 0 |  |  |
| 0x274 | f32/i32 | 5 | 2 |  |  |
| 0x2e8 | i32 | 2 | 1 |  |  |
| 0x300 | i64 | 4 | 0 |  |  |
| 0x308 | f32/i64 | 8 | 0 |  |  |
| 0x30c | f32 | 8 | 2 |  |  |
| 0x310 | f64/f32 | 166 | 2 |  | _pos |
| 0x314 | f32 | 25 | 5 |  |  |
| 0x320 | f32 | 3 | 0 |  | _spriteoffset |
| 0x324 | f32/i32 | 12 | 32 | 0 |  |
| 0x328 | i32/f64 | 4 | 24 |  |  |
| 0x32c | i32/f32 | 1 | 28 | 0 |  |
| 0x330 | i32 | 1 | 32 | 0 |  |
| 0x334 | f32/i32 | 6 | 3 | 0 | _vel |
| 0x338 | f32 | 8 | 6 |  |  |
| 0x340 | f32/i32 | 39 | 37 |  | Friction |
| 0x344 | f32 | 79 | 5 |  | Size |
| 0x350 | f32/i32 | 4 | 2 | 0 | Mass |
| 0x354 | f32 | 1 | 0 |  | HitPoints |
| 0x358 | i32/f32 | 1 | 1 | 0 | MaxHitPoints |
| 0x35c | f32/i32 | 40 | 3 |  |  |
| 0x360 | f32 | 3 | 0 |  |  |
| 0x364 | f32 | 3 | 0 |  |  |
| 0x36c | f32 | 6 | 0 |  |  |
| 0x370 | f32 | 49 | 0 |  |  |
| 0x374 | f32 | 4 | 0 |  |  |
| 0x378 | f32 | 27 | 0 |  |  |
| 0x37c | f32 | 3 | 0 |  |  |
| 0x380 | f32 | 3 | 0 |  |  |
| 0x388 | f32 | 7 | 0 |  |  |
| 0x390 | i64/f32 | 98 | 0 |  |  |
| 0x398 | i64 | 21 | 0 |  |  |
| 0x3a0 | i64/f32 | 82 | 1 | 0 |  |
| 0x3a4 | f32 | 4 | 0 |  |  |
| 0x3a8 | i64/f32 | 58 | 0 |  |  |
| 0x3e8 | i32/u8 | 14 | 0 |  |  |
| 0x400 | f32/i32 | 23 | 34 | 0 |  |
| 0x404 | f32/i32 | 13 | 23 | 0 |  |
| 0x408 | i32/f32 | 11 | 18 | 0 |  |
| 0x410 | i64/vec16 | 14 | 9 | 0 |  |
| 0x418 | i64/i32 | 8 | 3 |  |  |
| 0x41c | i32 | 1 | 4 |  |  |
| 0x420 | f64/f32 | 0 | 2 |  |  |
| 0x424 | f32 | 2 | 4 |  |  |
| 0x428 | i64/f32 | 4 | 9 | 0 |  |
| 0x438 | i64/f32 | 1 | 1 |  |  |
| 0x448 | i32/u8 | 168 | 126 | 0 |  |
| 0x44c | f32/i32 | 13 | 16 | 0 |  |
| 0x450 | f32/i32 | 15 | 12 | 0 |  |
| 0x454 | i32/f32 | 47 | 38 |  |  |
| 0x458 | i32/f32 | 13 | 13 |  |  |
| 0x45c | u8 | 1 | 2 | 0 |  |
| 0x468 | i32 | 2 | 3 | 0 |  |
| 0x46c | f32/i32 | 49 | 39 |  |  |
| 0x470 | f32/i32 | 31 | 25 | 0 |  |
| 0x478 | i64 | 9 | 1 | 0 |  |
| 0x480 | i64 | 2 | 7 | 0 |  |
| 0x490 | vec16/i64 | 3 | 0 |  |  |
| 0x4fc | f32 | 4 | 0 |  |  |
| 0x500 | f32 | 2 | 0 |  |  |
| 0x50c | u8 | 0 | 3 |  |  |
| 0x564 | i32/u8 | 3 | 2 |  |  |
| 0x910 | f32 | 2 | 0 |  |  |
| 0xa78 | i64 | 1 | 1 |  |  |
| 0xa80 | vec16 | 1 | 1 |  |  |
| 0xad8 | f32 | 2 | 0 |  |  |
| 0xb70 | i32 | 2 | 1 |  |  |
| 0xbf4 | f32 | 2 | 0 |  |  |
| 0xd50 | f32 | 2 | 0 |  |  |
| 0xea8 | f32 | 2 | 0 |  |  |
| 0xf3c | f32 | 24 | 0 |  |  |
| 0x1734 | i32 | 1 | 1 |  |  |
| 0x1738 | i32 | 2 | 0 |  |  |
| 0x1838 | f32 | 2 | 0 |  |  |
| 0x1960 | f32 | 3 | 0 |  |  |
| 0x1964 | i32 | 2 | 0 |  |  |
| 0x19c8 | i64 | 9 | 0 |  |  |
| 0x19d4 | i32 | 14 | 0 |  |  |
| 0x1a00 | i32 | 4 | 0 |  |  |
| 0x1a58 | i32 | 5 | 0 |  |  |
| 0x1a5c | i32 | 5 | 0 |  |  |
| 0x1bb0 | i64 | 2 | 0 |  |  |
| 0x21dc | i32 | 5 | 0 |  |  |
| 0x23d0 | i32 | 6 | 0 |  |  |

## IsaacRepentance::TouchOverlay::Button  (vtable 0xa90c40, 10 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x198 | i64 | 1 | 2 | 0 |  |

## IsaacRepentance::TouchOverlay::ItemButton  (vtable 0xa90c98, 14 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x198 | i64 | 6 | 1 | 0 |  |
| 0x1b0 | u8 | 5 | 1 |  |  |

## IsaacRepentance::TouchOverlay::Stick  (vtable 0xa90bf0, 12 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x38 | i32 | 1 | 0 |  | Type |
| 0x3c | i32 | 3 | 0 |  | Variant |
| 0x118 | i64 | 0 | 2 |  |  |
| 0x120 | i32 | 0 | 2 |  |  |
| 0x168 | u8 | 5 | 4 | 0 |  |
| 0x170 | i64 | 2 | 2 | 0 |  |
| 0x198 | f32 | 1 | 1 |  |  |
| 0x1a0 | f32 | 3 | 0 |  |  |
| 0x1a4 | f32 | 0 | 3 |  |  |
| 0x1b0 | f32 | 2 | 0 |  |  |
| 0x1b4 | i32/f32 | 1 | 4 | 0 |  |
| 0x1b8 | i64 | 1 | 1 |  | _flags |
| 0x1c0 | f32/f64 | 4 | 1 |  |  |
| 0x1c8 | u8/u16 | 2 | 1 |  |  |
| 0x1c9 | u8 | 3 | 0 |  |  |
| 0x1cc | f32/i32 | 1 | 1 |  |  |
| 0x310 | f64 | 2 | 0 |  | _pos |
| 0x328 | f32 | 2 | 0 |  |  |
| 0x340 | f32/i64 | 1 | 3 |  | Friction |
| 0x400 | i32 | 2 | 2 | 0 |  |
| 0xb70 | i32 | 2 | 4 |  |  |
| 0xbf0 | i32 | 2 | 1 |  |  |

## IsaacRepentance::UmbilicalBabyData  (vtable 0xa8f410, 3 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | f32 | 4 | 1 |  |  |
| 0x28 | i64/vec16 | 25 | 1 |  |  |
| 0x2c | f32 | 4 | 1 |  |  |
| 0x30 | i64 | 18 | 0 |  | Index |
| 0x38 | f32/i32 | 7 | 1 |  | Type |
| 0x3c | i32 | 2 | 1 |  | Variant |
| 0x44 | f32 | 1 | 1 |  |  |
| 0x48 | f32 | 1 | 1 |  |  |
| 0x50 | f32 | 3 | 1 |  | _sprite |
| 0x5c | f32 | 3 | 0 |  |  |
| 0x68 | f32 | 3 | 0 |  |  |
| 0x190 | i64/u8 | 4 | 1 | 0 |  |
| 0x1a0 | u8/u16 | 1 | 2 | 0 |  |
| 0x1a1 | u8 | 1 | 1 |  |  |
| 0x1a4 | f32/i32 | 2 | 2 |  |  |
| 0x1b4 | f32 | 3 | 3 |  |  |
| 0x1b8 | i64 | 1 | 0 |  | _flags |
| 0x1bb | u8 | 3 | 0 |  |  |
| 0x1c1 | u8 | 1 | 2 | 0 | _visible |
| 0x1c3 | u8 | 3 | 0 |  | _dead |
| 0x1e4 | i32 | 2 | 0 |  | EntityCollisionClass |
| 0x310 | f64/i64 | 12 | 0 |  | _pos |
| 0x344 | f32 | 2 | 0 |  | Size |
| 0x350 | f32 | 1 | 0 |  | Mass |
| 0x35c | f32 | 1 | 1 |  |  |
| 0x370 | f32 | 4 | 0 |  |  |
| 0x378 | f32 | 4 | 0 |  |  |
| 0x390 | i64 | 4 | 0 |  |  |
| 0x398 | i64 | 2 | 0 |  |  |
| 0x400 | i64/f32 | 20 | 0 |  |  |
| 0xd60 | i32 | 2 | 1 |  |  |
| 0xd64 | i32 | 4 | 1 |  |  |
| 0xd6c | i32 | 2 | 1 |  |  |
| 0xd98 | i32 | 2 | 1 |  |  |
| 0xda8 | i32 | 2 | 1 |  |  |
| 0xdd8 | i64 | 6 | 1 |  |  |

## IsaacRepentance::Weapon::Factory  (vtable 0xa8fcd0, 1 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x50 | vec16 | 0 | 1 |  | _sprite |

## IsaacRepentance::Weapon::Factory  (vtable 0xa8fd10, 1 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x50 | i64 | 0 | 1 | 0 | _sprite |

## IsaacRepentance::Weapon::Factory  (vtable 0xa8fd40, 1 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x50 | i64 | 0 | 1 | 0 | _sprite |

## IsaacRepentance::Weapon::Factory  (vtable 0xa8fda0, 1 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x50 | vec16 | 0 | 1 |  | _sprite |

## IsaacRepentance::Weapon::Factory  (vtable 0xa8fdd0, 1 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x50 | i64 | 0 | 1 | 0 | _sprite |

## IsaacRepentance::Weapon::Factory  (vtable 0xa8fe00, 1 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x50 | i64 | 0 | 1 | 0 | _sprite |

## IsaacRepentance::Weapon::Factory  (vtable 0xa8fe60, 1 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x50 | i64 | 0 | 1 | 0 | _sprite |

## IsaacRepentance::Weapon::Factory  (vtable 0xa8fe90, 1 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x50 | i64 | 0 | 1 | 0 | _sprite |

## IsaacRepentance::Weapon::Factory  (vtable 0xa8ff20, 1 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x50 | i64 | 0 | 1 | 0 | _sprite |

## IsaacRepentance::Weapon::Factory  (vtable 0xa8ff50, 1 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|

## IsaacRepentance::Weapon_Fetus  (vtable 0xa8f5a8, 9 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | f32/i32 | 4 | 2 | 0 |  |
| 0x3c | u8 | 1 | 0 |  | Variant |

## IsaacRepentance::Weapon_MonstrosLung  (vtable 0xa8f6e8, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | f32/i32 | 3 | 2 | 0 |  |
| 0x3c | i32/u8 | 2 | 0 |  | Variant |

## IsaacRepentance::Weapon_Rockets  (vtable 0xa8edd0, 10 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x3c | i32 | 1 | 0 |  | Variant |
| 0x40 | i32 | 0 | 3 |  | SubType |
| 0x50 | i64 | 7 | 1 | 0 | _sprite |
| 0x1c1 | u8 | 0 | 1 | 0 | _visible |
| 0x310 | f64 | 5 | 0 |  | _pos |
| 0x448 | i32 | 0 | 4 |  |  |
| 0x454 | i32 | 0 | 4 |  |  |
| 0x458 | i32 | 0 | 4 |  |  |

## IsaacRepentance::Weapon_TechX  (vtable 0xa902b0, 9 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | f32/i32 | 2 | 2 | 0 |  |
| 0x3c | u8 | 1 | 0 |  | Variant |

## IsaacRepentance::Weapon_UmbilicalWhip  (vtable 0xa8ee88, 12 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x50 | i64 | 6 | 1 | 0 | _sprite |
| 0x1c1 | u8 | 1 | 0 |  | _visible |
| 0x310 | f64 | 1 | 0 |  | _pos |

## KAGE::Filesys::BufferedStream  (vtable 0xa927a0, 21 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i64 | 4 | 2 | 0 |  |
| 0x30 | i32/f64 | 6 | 6 | 0 | Index |
| 0x34 | i32 | 8 | 5 |  |  |
| 0x38 | i32 | 0 | 3 | 0 | Type |
| 0x40 | i64 | 0 | 3 |  | SubType |

## KAGE::Filesys::ContentManager  (vtable 0xa919b8, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i64 | 2 | 0 |  |  |
| 0x30 | i64 | 1 | 1 |  | Index |
| 0x40 | i64 | 2 | 0 |  | SubType |
| 0x48 | i64 | 1 | 1 |  |  |

## KAGE::Filesys::IContentManager::ContentMountPoint  (vtable 0xa91ff8, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64/i32 | 4 | 6 | 0 |  |
| 0x28 | i32/i64 | 0 | 6 |  |  |
| 0x38 | i64 | 1 | 0 |  | Type |

## KAGE::Filesys::Manager  (vtable 0xa94b18, 3 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|

## KAGE::Graphics::ImageBase  (vtable 0xa92ee8, 2 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x40 | i64 | 0 | 1 | 0 | SubType |
| 0x50 | vec16 | 0 | 1 |  | _sprite |
| 0x58 | i64 | 2 | 0 |  |  |
| 0x60 | i64 | 0 | 2 |  |  |
| 0x78 | i64 | 2 | 0 |  |  |
| 0x80 | i64 | 0 | 2 |  |  |

## KAGE::Graphics::Manager  (vtable 0xa93f00, 27 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 6 | 1 |  |  |
| 0x28 | i64 | 3 | 0 |  |  |
| 0x31 | u8 | 1 | 1 |  |  |
| 0x38 | i64 | 1 | 1 |  | Type |
| 0x40 | i64 | 1 | 1 | 0 | SubType |
| 0x2f0 | i64 | 3 | 1 |  |  |
| 0x310 | i32 | 1 | 1 |  | _pos |
| 0x314 | i32 | 1 | 1 |  |  |

## KAGE::Graphics::Manager_GL  (vtable 0xa91728, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 0 | 2 | 0 |  |

## KAGE::Graphics::ProceduralImagePlatform  (vtable 0xa93030, 30 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 3 | 1 |  |  |
| 0x28 | i32 | 0 | 3 | 0 |  |
| 0x50 | i64 | 2 | 4 | 0 | _sprite |
| 0x58 | i64 | 5 | 0 |  |  |
| 0x78 | i64 | 3 | 0 |  |  |
| 0xb8 | i32 | 5 | 0 |  |  |
| 0xbc | i32 | 2 | 0 |  |  |
| 0xc8 | i32 | 3 | 0 |  |  |

## KAGE::Input::DeviceiOS  (vtable 0xa92d88, 14 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | u8 | 4 | 1 |  |  |
| 0x30 | i64 | 3 | 0 |  | Index |
| 0x38 | i64 | 1 | 0 |  | Type |
| 0x40 | i64 | 3 | 0 |  | SubType |
| 0x5e8 | i32 | 4 | 1 |  |  |

## KAGE::Input::ManagerBase  (vtable 0xa93188, 50 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 2 | 2 | 0 |  |
| 0x28 | i64/vec16 | 1 | 1 |  |  |
| 0x30 | i64 | 1 | 0 |  | Index |
| 0x38 | vec16 | 0 | 1 |  | Type |
| 0x40 | i64 | 2 | 0 |  | SubType |
| 0x48 | i64/vec16 | 2 | 1 |  |  |
| 0x58 | i64/vec16 | 1 | 1 |  |  |
| 0x60 | i64 | 2 | 0 |  |  |
| 0x88 | u8 | 1 | 3 | 0 |  |

## KAGE::Memory::HeapBase  (vtable 0xa93bc8, 5 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|

## KAGE::Memory::ManagerBase  (vtable 0xa93850, 7 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x58 | i64 | 2 | 1 | 0 |  |
| 0x60 | i64 | 1 | 1 |  |  |

## KAGE::Sound::Manager  (vtable 0xa93908, 14 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x60 | i64 | 3 | 3 | 0 |  |
| 0x68 | i64 | 1 | 2 | 0 |  |
| 0x88 | i64 | 1 | 1 |  |  |
| 0x90 | i64 | 1 | 1 |  |  |

## KAGE::Sound::SampleSourceBase  (vtable 0xa91bf8, 6 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x70 | i64 | 1 | 1 | 0 |  |

## KAGE::Sound::SampleSourceOgg  (vtable 0xa924a8, 9 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x80 | i32/f64 | 6 | 1 |  |  |
| 0x84 | i32 | 1 | 1 |  |  |
| 0x88 | i32 | 2 | 0 |  |  |

## KAGE::Sound::SampleSourceWav  (vtable 0xa92950, 10 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x80 | i32/vec16 | 2 | 2 | 0 |  |
| 0x88 | i64 | 2 | 3 | 0 |  |

## KAGE::Sound::SoundSourcePlatformBase  (vtable 0xa911c0, 3 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|

## KAGE::Sound::StreamSourceOgg  (vtable 0xa92a58, 13 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x80 | i64 | 2 | 3 | 0 |  |
| 0xf0 | i64 | 4 | 2 | 0 |  |
| 0xf8 | i64 | 3 | 2 | 0 |  |
| 0x120 | i64 | 1 | 1 | 0 |  |
| 0x137 | u8 | 2 | 0 |  |  |

## KAGE::Sound::StreamSourcePlatformBase  (vtable 0xa91ef0, 3 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|

## KAGE::Sound::StreamSourceWav  (vtable 0xa91d60, 12 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x80 | i64 | 4 | 2 | 0 |  |
| 0x100 | i32 | 1 | 1 |  |  |

## KAGE::System::DownloadScoresOp  (vtable 0xa92230, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x3230 | i64 | 1 | 2 |  |  |

## KAGE::System::GetLeaderboardOp  (vtable 0xa92190, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x3220 | i64 | 0 | 2 | 0 |  |

## KAGE::System::LeaderboardManager  (vtable 0xa920b0, 18 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x3210 | i64 | 3 | 0 |  |  |

## KAGE::System::Manager  (vtable 0xa912c8, 12 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x40 | i64 | 1 | 0 |  | SubType |
| 0x58 | i64 | 5 | 1 | 0 |  |

## KAGE::System::TheoraAudioInterfaceKAGE  (vtable 0xa91480, 11 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | f32 | 0 | 2 |  |  |
| 0x2c | i32/f64 | 11 | 1 |  |  |
| 0x30 | i32 | 4 | 3 | 0 | Index |
| 0x34 | i32 | 1 | 1 |  |  |
| 0x38 | i64 | 3 | 2 | 0 | Type |
| 0x40 | i32/f32 | 1 | 3 | 0 | SubType |
| 0x44 | i32/f64 | 2 | 3 |  |  |
| 0x48 | i32/f32 | 2 | 1 |  |  |
| 0x50 | vec16 | 0 | 1 |  | _sprite |
| 0x58 | i64 | 2 | 0 |  |  |
| 0x70 | i64/vec16 | 3 | 2 |  |  |
| 0x78 | i64 | 3 | 0 |  |  |

## KAGE::System::TheoraDataSourceKAGE  (vtable 0xa91430, 10 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 5 | 2 | 0 |  |

## KAGE::System::UgcManager  (vtable 0xa91e90, 9 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x40 | u8 | 0 | 1 | 0 | SubType |

## KAGE::System::UploadScoreOp  (vtable 0xa921e0, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x3220 | i32 | 0 | 2 | 0 |  |

## ReferenceCount  (vtable 0xa854b8, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i64 | 1 | 2 | 0 |  |

## ReferenceCount  (vtable 0xa8c268, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|

## ReferenceCount  (vtable 0xa8c8c8, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i64 | 1 | 2 | 0 |  |

## ReferenceCount  (vtable 0xa8c928, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|

## ReferenceCount  (vtable 0xa8d8f0, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i64 | 1 | 2 | 0 |  |

## ReferenceCount  (vtable 0xa913d0, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i64 | 1 | 2 | 0 |  |

## ReferenceCount  (vtable 0xa91d00, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i64 | 1 | 2 | 0 |  |

## ReferenceCount  (vtable 0xa94ab8, 8 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x28 | i64 | 1 | 2 | 0 |  |

## theoraplayer::Manager  (vtable 0xa94ea8, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 4 | 0 |  |  |
| 0x28 | i64/vec16 | 1 | 4 |  |  |
| 0x38 | i64 | 0 | 1 |  | Type |
| 0x50 | i32 | 0 | 1 |  | _sprite |
| 0x58 | i64 | 2 | 1 |  |  |

## theoraplayer::Thread  (vtable 0xa94e78, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 1 | 2 | 0 |  |
| 0x28 | u8 | 1 | 1 | 0 |  |

## theoraplayer::VideoClip_Theora  (vtable 0xa94fc8, 12 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64 | 1 | 1 |  |  |
| 0x28 | i64 | 9 | 0 |  |  |
| 0x30 | i64 | 6 | 1 |  | Index |
| 0x38 | i64 | 10 | 0 |  | Type |
| 0x50 | i64 | 3 | 0 |  | _sprite |
| 0x70 | u8 | 2 | 0 |  |  |
| 0x80 | f32 | 1 | 1 |  |  |
| 0x8c | f32/i32 | 0 | 2 |  |  |
| 0x90 | i32 | 2 | 1 |  |  |
| 0x94 | f32 | 3 | 1 |  |  |
| 0x98 | u8 | 1 | 3 | 0 |  |
| 0xac | i32/i64 | 6 | 1 |  |  |
| 0xb5 | u8 | 3 | 2 | 0 |  |
| 0xb8 | i32 | 2 | 1 |  |  |
| 0xc0 | i32 | 1 | 1 |  |  |
| 0xc8 | f32/i32 | 3 | 1 |  |  |
| 0xd0 | i64 | 3 | 0 |  |  |
| 0x428 | i64 | 2 | 0 |  |  |
| 0x4a8 | i64 | 4 | 0 |  |  |
| 0x4b0 | i64 | 14 | 3 |  |  |
| 0x4c0 | i32/i64 | 2 | 0 |  |  |
| 0x668 | i32/f32 | 2 | 4 | 0 |  |
| 0x670 | i64 | 0 | 3 | 0 |  |

## theoraplayer::VideoFrame  (vtable 0xa950d0, 4 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x20 | i64/vec16 | 3 | 1 |  |  |

## theoraplayer::WorkerThread  (vtable 0xa94f18, 3 functions scanned)

| offset | width | ld | st | init | known name |
|---|---|---|---|---|---|
| 0x30 | i64 | 0 | 1 | 0 | Index |
