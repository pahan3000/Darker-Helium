![DownloadCount](https://img.shields.io/github/downloads/pahan3000/Darker-Helium/total.svg)
# Darker Helium ( NOW THE OLED VERSION IS AVAILABLE FOR DOWNLOAD)
A darker variant of [Helium](https://github.com/darklinkpower/Helium), the Steam-inspired theme for [Playnite](https://github.com/JosefNemec/Playnite) Desktop Mode. 
""Now the Oled version of the theme is available for download.**

> **Credits:** Darker Helium is a fork of Helium by [darklinkpower](https://github.com/darklinkpower). All the original design and work belongs to him. This fork is based on Helium 1.71 and is not affiliated with or supported by the original author.

## What's different
- A darker color palette compared to the original Helium, to match the modern Steam UI.
- The achievements button now opens the achievements list. Works with [Playnite Achievements](https://github.com/justin-delano/PlayniteAchievements).

**MADE WITH AI. Low effort piece of rubbish.**


## Installation
1. Download the latest packaged `pthm` theme file from the [Releases page](https://github.com/pahan3000/Darker-Helium/releases/latest).
2. Open the file and Playnite will install the theme.
3. In Playnite, go to **Settings → Appearance → General** and select **Darker Helium**.

Darker Helium has its own theme ID, so it installs alongside the original Helium instead of replacing it.


## Screenshots
**STEAM-LIKE**
![Screenshot](https://raw.githubusercontent.com/pahan3000/Darker-Helium/master/screenshots/screenshot_01.webp)

![Screenshot](https://raw.githubusercontent.com/pahan3000/Darker-Helium/master/screenshots/screenshot_02.webp)

![Screenshot](https://raw.githubusercontent.com/pahan3000/Darker-Helium/master/screenshots/screenshot_03.webp)

**OLED Pure Black version**
![Screenshot](https://raw.githubusercontent.com/pahan3000/Darker-Helium/master/screenshots/oled_01.png)

![Screenshot](https://raw.githubusercontent.com/pahan3000/Darker-Helium/master/screenshots/oled_02.png)

![Screenshot](https://raw.githubusercontent.com/pahan3000/Darker-Helium/master/screenshots/oled_03.png)

## Building the theme
The theme files live in the [`source`](source) folder. To package them into an installable `.pthm` file:

1. Make sure `theme.yaml` in `source` has the correct `Id`, `Name`, `Author` and `Version`.
2. Open a terminal in your Playnite installation folder, where `Toolbox.exe` is located.
3. Run:
   ```
   Toolbox.exe pack "C:\path\to\Darker-Helium\source" "C:\path\to\output"
   ```
4. The packaged `.pthm` file is created in the output folder, named after the theme ID and version.

## License and credits
Released under the same license as the original project, see [LICENSE](LICENSE). Original theme by [darklinkpower](https://github.com/darklinkpower/Helium).
