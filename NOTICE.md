# Notices

## Omarchy (MIT)

`payload/omarchy/vista/bin/vista-mode` and `vista-compat-test` work on
Omarchy's shell configuration and plugin format, and later Vista plugins are
modified copies of stock Omarchy plugins (named in their `manifest.json` as
`omarchy.clonedFrom`). Omarchy is MIT-licensed, Copyright (c) David
Heinemeier Hansson.

Two stock files are carried unmodified under the same licence:
`ocko.vista-agents/vendor/elsewhen/Model.js` is Omarchy 4.6.0's
`shell/plugins/panels/elsewhen/Model.js` (the agents panel imports it by a
relative path a clone cannot reach), and `ocko.vista-agents/assets/` is
Omarchy 4.6.0's `shell/plugins/agents/assets/` (the provider marks).

## hyprland-plugins (BSD-3-Clause)

`payload/omarchy/vista/hyprbars/vista-captions.patch` modifies hyprbars from
[hyprwm/hyprland-plugins](https://github.com/hyprwm/hyprland-plugins), which
`hyprbars/build` downloads and patches on your machine. Its licence:

```
BSD 3-Clause License

Copyright (c) 2023, Hypr Development

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

3. Neither the name of the copyright holder nor the names of its
   contributors may be used to endorse or promote products derived from
   this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```

## omarchy-windows-xp (MIT)

The installer, `vista-mode`, `vista-compat-test` and `vista-state-dump` are
adapted from the same author's omarchy-windows-xp (MIT, see `LICENSE`).

## B00merang Windows Vista (GPL-3.0)

The GTK theme "Windows Vista" is the B00merang Project's
(https://github.com/B00merang-Project/Windows-Vista, commit 719b12bdb6f6),
GPL-3.0. It is not redistributed here: `fetch-assets.sh` downloads it on your
machine, pinned by sha256.

## Frutiger Aero wallpapers (Wikimedia Commons)

Twenty photographs from Wikimedia Commons, downloaded by `fetch-assets.sh` on
your machine (pinned by sha256, not redistributed here) and shown as
wallpapers; each scheme links a 2560 px wide copy made from the original,
which stays under the original's licence. Credits:

- "Blacktip reef sharks (Carcharhinus melanopterus) Moorea" by Charles J. Sharp (Sharp Photography, sharpphotography.co.uk), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Blacktip_reef_sharks_%28Carcharhinus_melanopterus%29_Moorea.jpg
- "Water Droplet on Green Leaf" by Navaneethpp, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Water_Droplet_on_Green_Leaf.jpg
- "Diamonds Thudufushi Beach and Water Villas, May 2017 -09" by Martin Falbisoner, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Diamonds_Thudufushi_Beach_and_Water_Villas%2C_May_2017_-09.jpg
- "Liebenfels Rosenbichl Landschaft mit Bäumen und Feldern 27042020 7458" by Johann Jaritz, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Liebenfels_Rosenbichl_Landschaft_mit_B%C3%A4umen_und_Feldern_27042020_7458.jpg
- "Dew on grass Luc Viatour" by Luc Viatour / www.lucnix.be, [CC BY-SA 2.5](https://creativecommons.org/licenses/by-sa/2.5), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Dew_on_grass_Luc_Viatour.jpg
- "Isla Phi Phi Lay, Tailandia, 2013-08-19, DD 04" by Diego Delso, [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Isla_Phi_Phi_Lay%2C_Tailandia%2C_2013-08-19%2C_DD_04.JPG
- "Water Drops (29076462192)" by kuhnmi, [CC BY 2.0](https://creativecommons.org/licenses/by/2.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Water_Drops_%2829076462192%29.jpg
- "Diamonds Thudufushi Beach and Water Villas, May 2017 -08" by Martin Falbisoner, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Diamonds_Thudufushi_Beach_and_Water_Villas%2C_May_2017_-08.jpg
- "Havelock Island, Sandy lagoon, Andaman Islands" by Vyacheslav Argenberg, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Havelock_Island%2C_Sandy_lagoon%2C_Andaman_Islands.jpg
- "Aurora borealis over Eielson Air Force Base, Alaska" by U.S. Air Force photo by Senior Airman Joshua Strang, Public domain (US Government work), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Aurora_borealis_over_Eielson_Air_Force_Base%2C_Alaska.jpg
- "Water ripples in a swimming pool, Beirã, Portugal julesvernex2" by Jules Verne Times Two (julesvernex2.com), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Water_ripples_in_a_swimming_pool%2C_Beir%C3%A3%2C_Portugal_julesvernex2.jpg
- "Blacktip reef shark (Carcharhinus melanopterus) Moorea 4" by Charles J. Sharp (Sharp Photography, sharpphotography.co.uk), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Blacktip_reef_shark_%28Carcharhinus_melanopterus%29_Moorea_4.jpg
- "Drops Impact" by Marlon Felippe, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Drops_Impact.jpg
- "Water drops on a leaf" by Boris Maric, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Water_drops_on_a_leaf.jpg
- "Bubble Bokeh (explored)" by Rob (koocbor on Flickr), [CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Bubble_Bokeh_%28explored%29_-_Flickr_-_koocbor.jpg
- "Bubble Ring in Sunlight" by Joe Burch, [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Bubble_Ring_in_Sunlight.JPG
- "Splash (2302361580)" by Anderson Mancini, [CC BY 2.0](https://creativecommons.org/licenses/by/2.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Splash_%282302361580%29.jpg
- "Water drop impact on a water-surface - (3)" by Davide Restivo, [CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Water_drop_impact_on_a_water-surface_-_%283%29.jpg
- "Bubbles in the Woods" by Gwoodak, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Bubbles_in_the_Woods.jpg
- "Coral as seen from below in aquarium" by CanopyFalls, [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0), via Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Coral_as_seen_from_below_in_aquarium.jpg

## Microsoft

Microsoft's files are not distributed here; see `ASSETS.md`.

## Browser dark mode palettes

The colour values in `payload/omarchy/themes/*/zen-dark.css` and
`chromium-dark.theme` were sampled (as hex values only) from screenshots of
Microsoft's Windows Vista Start menu and Windows Media Center. No screenshot or other
Microsoft file is included in this repository.
