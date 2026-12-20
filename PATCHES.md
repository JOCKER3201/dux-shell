# DMS with extra patches

This fork of [DMS](https://github.com/duxlabs-dev/dux-shell) keeps a small
patch series on the `patched` branch, on top of upstream tag `v2.2.1`. Each
patch is one commit and is also exported to `patches/`, so the series can be
applied to another DMS tree with `patch.sh`.

All patches change the shell only (`quickshell/`); the Go backend is
untouched.

## The patches

1. `01-bars-own-corners.patch`: a left or right dock in taskbar mode
   starts below a top bar and ends above a bottom bar, so horizontal bars span
   the full width and keep the screen corners (as in GNOME/Ubuntu). It also
   fixes the dock body being shifted by half the difference of its start and
   end insets.
2. `02-dock-hover-bounce-option.patch`: new dock option `hoverBounce`
   ("Bounce on hover" under Dock > Appearance > Visual effects, on by
   default) to stop dock icons from sliding when the pointer is over them.
3. `03-launcher-side-edges.patch`: "Launcher emerge side" (Bar > Settings,
   connected frame) also offers the left and right frame edges; the arc
   extender is greyed out there, and the overview launcher slides in from a
   side edge too.
4. `04-launcher-fullscreen.patch`: new launcher option
   `dankLauncherV2Fullscreen` ("Fullscreen" under Launcher > Appearance). The
   launcher fills the space the bars, the frame and the docks leave free;
   grids keep the tile size of the chosen launcher size and gain columns.
5. `05-launcher-visible-dock.patch`: new frame option
   `frameLauncherBesideDock` ("Emerge beside the dock", on by default). A
   launcher emerging from the dock's edge starts at the dock's inner edge and
   the dock stays visible, instead of retracting. Needs patches 3 and 4.
6. `06-default-settings.patch`: this fork's configuration becomes the
   default for a fresh profile (no settings file yet): connected frame mode,
   a top bar, a left taskbar dock, a fullscreen launcher from the left, blur,
   the dynamic theme, the Hyprland look, and the bar, dock and control center
   layouts. The overrides live in one table at the end of
   `Common/settings/SettingsSpec.js`. The bar includes widgets of the public
   dankKDEConnect, orbitBluetooth and quickCapture plugins, and the dock has
   the button of the keyboardShortcuts plugin (a keyboard shortcuts guide)
   under the launcher; each shows up once its plugin is installed. Pinned
   dock apps, the wallpaper and plugin settings are kept elsewhere (session
   state, plugin files) and are not part of it.
7. `07-workspaces-keep-shown.patch`: with "Show occupied workspaces only",
   a workspace that a monitor shows stays in the switcher even when it is
   empty. Before, only the focused one did, so an empty workspace blinked out
   and back when Hyprland moved focus to another monitor for a moment (it
   does that when the launcher lets go of the keyboard), and it disappeared
   while another monitor had focus.
8. `08-launcher-apps-and-categories.patch`: two new launcher options under
   Launcher > Appearance, both on by default. "Categories beside the
   results" (`dankLauncherV2CategoryRail`) shows the app categories as one
   full-height card of rows next to the results, in place of the section
   header and its dropdown: on the right when a connected launcher emerges
   from the right edge, else on the left; grids keep their tile size by
   dropping columns for it, and the results sit on a matching card. "Apps
   only" (`dankLauncherV2AppsOnly`) keeps the launcher in apps mode,
   without file search, plugin triggers, mode switching or the footer. In
   every language, the category list also starts with "All" and every
   category has its own icon. Needs patch 4.

## patch.sh

`patch.sh` applies the series in `patches/` (in file name order) to a DMS
source tree or to an installed DMS shell directory:

```sh
./patch.sh /path/to/dux-shell                 # source tree (has quickshell/)
sudo ./patch.sh /usr/share/quickshell/dms     # installed shell directory
./patch.sh --check /path/to/dux-shell         # report only, change nothing
./patch.sh --revert /path/to/dux-shell        # take the patches back out
```

It needs `git` (for `git apply`). Before touching the target it rehearses the
change on a temporary copy of the affected files, so a patch that does not
fit leaves the target as it was. It works out how many patches of the series
the target already has, so running it again only adds what is missing.

A `dms` binary built with the embedded shell (the `withshell` Go build tag)
has no shell directory on disk. Either patch a copy of `quickshell/` from the
same DMS release and start DMS with `dms run -c DIR` (or `DMS_SHELL_DIR=DIR`),
or apply the patches to the source tree and rebuild. Restart DMS after
patching a shell directory.

## Moving to a new DMS release

```sh
git fetch upstream --tags
git rebase --onto vX.Y.Z v2.2.1 patched   # resolve conflicts per commit
```

Then export the commits again, reusing the existing file names in order
(the loop assumes the series still has the same number of patches; a new
patch needs a new file name first):

```sh
set -- patches/*.patch
for c in $(git rev-list --reverse vX.Y.Z..patched -- quickshell); do
	{
		git log -1 --format=%B "$c" | sed '/^Co-Authored-By:/d' | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}'
		echo
		git diff --no-color --no-ext-diff "$c^" "$c" -- quickshell
	} > "$1"
	shift
done
```

The default settings patch is a table of values, so after a release that
renames or drops settings, check its keys against `SettingsSpec.js`.

Update the base tag in this file as well.
