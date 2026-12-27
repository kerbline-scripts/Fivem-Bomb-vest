Made by Kerbline | Discord: bigbojo4763

# Kerbline Sticky | OneSync beta
Copy kerb_IED to resources/[weapons] and ensure kerb_IED once. Your server already starts the [weapons] group. Restart and reconnect to load the add-on metadata. Requires OneSync. No inventory or Canvas Rig dependency.

Use /IED on foot. The command keeps your character unarmed and attaches the supplied w_ex_krsticky model to the two-handed box-carry animation. No weapon or ammo is granted. The command restricts sprinting, jumping and getting into vehicles. /stickyclear cancels. Adjust Carry in config.lua for your ped and mesh. The prop follows both palms. The model centre and long axis come from its bounds. Carry.lift and Carry.forward are in metres. Nearby clients draw the carry pose using OneSync state.

Aim within 3 m at the green point. E attaches to a fixed surface or networked vehicle/object. G starts the three-second gardening animation at a level world surface. Backspace cancels digging. Buried placements are invisible. The surface test uses slope, not soil type, so some pavement also works. Moving targets follow position and heading, not full pitch or roll.

J or /stickyphone draws or stows prop_v_m_phone_o1s. This uses a different binding from Canvas Rig's G. Stow the vest phone first. Drawing the vest phone during placement or sticky phone use clears the unfired sticky. Right click unlocks, hold left mouse then release to start the five-second music loop and fuse. Pause or opening a menu during the hold cancels that hold. The phone works on foot within 100 m. The blast occurs at the placement, not on the player. Damage to the player does not start this separate controller.

Use /stickyclear to remove your placement before the fuse starts. One per player. After release, disconnecting, changing routing bucket or deleting the attached entity cancels it. No persistent placements. The closest available client within 180 m runs the native game effect. Without a nearby client it expires silently. The music is local to the owner. Server explosion filters may block the effect.

Default access is public. For restricted access set Ace='kerb.sticky' in config.lua and grant your group with add_ace group.admin kerb.sticky allow. Cooldown defaults to 30 seconds. The release music was rendered from your previously supplied MIDI and SoundFont.

Staging checks: verify the wheel and model textures after reconnect, check a wall, a parked vehicle and level terrain, test a second player joining late, and verify cleanup. Adjust PropOffset for model fit. Verify the original sticky bomb and Canvas Rig independently. Custom inventory systems may need separate weapon registration.
XL effects: one native explosion plus a central fireball, expanding ring, rising burst and smoke rendered locally for observers within 180 m in the same routing bucket. Tune FireballScale, SmokeScale, FlashRange and ShakeStrength in config.lua. FlashRange and ShakeStrength can be set to zero to disable the extra flash and shake. Damage and fuse timing remain unchanged.

Vehicles within 9 m of their nearest model bounds receive a direct vehicle explosion from the controlling client, including occupied vehicles. Set DestroyVehicles=false for the older partial damage. Secondary vehicle blasts can reach beyond 9 m. Nearby damageable props take extra health damage within 6 m. Distance checks do not account for walls. Map geometry, invulnerable entities and protection scripts can prevent damage. Test in staging with occupied and empty vehicles.

## Recovery
After a successful disarm, the IED remains in place and buried props become visible. On foot with no active sticky, approach within 2 metres and press E. Any player can recover it. The recovered item uses the two-hand carry pose and cannot be planted or triggered. Type /dispose IED while carrying it. Only the holder can remove it. Death, disconnect, entering a vehicle or changing instance returns it to its original placement. Inert props last until disposal or a resource restart. The vest is unchanged.
