#!/usr/bin/env bash
# Builds LootOddsDemo.rbxlx from src/ and demo/src/. Run: bash demo/build.sh
set -euo pipefail
cd "$(dirname "$0")/.."
out=demo/LootOddsDemo.rbxlx
ref=0

open() { ref=$((ref + 1)); printf '<Item class="%s" referent="R%d"><Properties><string name="Name">%s</string>%s</Properties>\n' "$1" "$ref" "$2" "${3:-}"; }
close() { echo '</Item>'; }
script() {
	if grep -q ']]>' "$3"; then echo "$3 contains ]]>" >&2; exit 1; fi
	open "$1" "$2" "<ProtectedString name=\"Source\"><![CDATA[$(cat "$3")
]]></ProtectedString>"; close
}
# part Name "size xyz" "position xyz" RRGGBB material [extra properties] [class]
part() {
	local s=($2) p=($3)
	open "${7:-Part}" "$1" "<bool name=\"Anchored\">true</bool><token name=\"TopSurface\">0</token><token name=\"BottomSurface\">0</token><token name=\"Material\">$5</token><Color3uint8 name=\"Color3uint8\">$((0xFF000000 | 16#$4))</Color3uint8><Vector3 name=\"size\"><X>${s[0]}</X><Y>${s[1]}</Y><Z>${s[2]}</Z></Vector3><CoordinateFrame name=\"CFrame\"><X>${p[0]}</X><Y>${p[1]}</Y><Z>${p[2]}</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>${6:-}"
}
prompt() { open ProximityPrompt "$1" "<string name=\"ActionText\">$2</string><string name=\"ObjectText\">$3</string><float name=\"HoldDuration\">0</float><float name=\"MaxActivationDistance\">9</float><bool name=\"RequiresLineOfSight\">false</bool>"; close; }
text() { # Name text top height weight color
	open TextLabel "$1" "<string name=\"Text\">$2</string><float name=\"BackgroundTransparency\">1</float><bool name=\"TextScaled\">true</bool><bool name=\"TextWrapped\">true</bool><UDim2 name=\"Position\"><XS>0.05</XS><XO>0</XO><YS>$3</YS><YO>0</YO></UDim2><UDim2 name=\"Size\"><XS>0.9</XS><XO>0</XO><YS>$4</YS><YO>0</YO></UDim2><Font name=\"FontFace\"><Family><url>rbxasset://fonts/families/GothamSSm.json</url></Family><Weight>$5</Weight><Style>Normal</Style></Font><Color3 name=\"TextColor3\"><R>$6</R><G>$7</G><B>$8</B></Color3>"; close
}
SMOOTH=272 NEON=288 PLANKS=528 METAL=1088 GRASS=1280 CONCRETE=816
BALL='<token name="shape">0</token>'

{
	echo '<roblox version="4">'
	open Workspace Workspace '<bool name="StreamingEnabled">true</bool>'
	open Folder Map
	part Ground "200 4 200" "0 -2 0" 6FA85B $GRASS; close
	part Path "14 0.2 32" "0 0.1 4" C9C2B2 $CONCRETE; close
	part Spawn "8 0.4 8" "0 0.3 14" 8FA3C8 $SMOOTH '<int name="Duration">0</int><bool name="Neutral">true</bool>' SpawnLocation; close

	open Model Crate
	part Dais "12 0.8 9" "0 0.4 -6" 4A5270 $SMOOTH; close
	part Body "6 3 4" "0 2.3 -6" A9703F $PLANKS; prompt OpenPrompt Open "Free crate"; close
	part Lid "6.4 0.9 4.4" "0 4.25 -6" 8A5629 $PLANKS; close
	part BandLeft "0.6 3.1 4.2" "-2 2.3 -6" E0B040 $METAL; close
	part BandRight "0.6 3.1 4.2" "2 2.3 -6" E0B040 $METAL; close
	part Latch "0.9 1 0.3" "0 3.2 -3.9" E0B040 $METAL; close
	close

	open Model LuckOrb
	part Pillar "2.6 3 2.6" "-12 1.5 -5" 4A5270 $SMOOTH; close
	part Orb "2.4 2.4 2.4" "-12 4.2 -5" FFC83C $NEON "$BALL"; prompt LuckPrompt "Change luck" "Luck orb"; close
	close

	open Model Sign
	part PostLeft "1 14 1" "-11 7 -17.9" 4A5270 $SMOOTH; close
	part PostRight "1 14 1" "11 7 -17.9" 4A5270 $SMOOTH; close
	part Board "26 8 0.6" "0 11 -17" 181B26 $SMOOTH
	open SurfaceGui Text '<token name="Face">2</token><token name="SizingMode">1</token><float name="PixelsPerStud">40</float>'
	text Title "LootOdds" 0.1 0.45 700 1 0.784 0.235
	text Subtitle "The odds shown are the odds rolled" 0.6 0.26 500 0.94 0.95 0.98
	close; close; close
	close; close

	open Lighting Lighting '<float name="Brightness">2</float><string name="TimeOfDay">14:00:00</string><bool name="GlobalShadows">true</bool><float name="EnvironmentDiffuseScale">1</float><float name="EnvironmentSpecularScale">1</float><Color3 name="Ambient"><R>0.27</R><G>0.27</G><B>0.27</B></Color3><Color3 name="OutdoorAmbient"><R>0.5</R><G>0.5</G><B>0.5</B></Color3>'; close
	open MaterialService MaterialService '<bool name="Use2022MaterialsXml">true</bool>'; close
	open TextChatService TextChatService '<token name="ChatVersion">1</token>'; close

	open ReplicatedStorage ReplicatedStorage
	script ModuleScript LootOdds src/init.luau
	script ModuleScript DemoConfig demo/src/DemoConfig.luau
	open Folder Remotes; open RemoteEvent CrateOpened; close; close
	close
	open ServerScriptService ServerScriptService; script Script Demo demo/src/Demo.server.luau; close
	open StarterPlayer StarterPlayer; open StarterPlayerScripts StarterPlayerScripts
	script LocalScript DemoClient demo/src/Demo.client.luau
	close; close
	echo '</roblox>'
} > "$out"
echo "Built $out"
