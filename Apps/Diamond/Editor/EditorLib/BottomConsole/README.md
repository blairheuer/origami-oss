# Bottom HUD
The Bottom Heads Up Display (HUD) is a persistent bar on the bottom of the editor that expands into a surface to display debugging-related details such as console surfaces and toggleable tools. This centralizes debugging tools in one persistent, visible place and provides a reusable API to integrate new or existing tools into the HUD.
## Bottom Console (Replaced)
Before the HUD, the Bottom Console contained Javascript and AI consoles and could be opened through the toolbar. This was not a persistent display and only displayed the two consoles.
## Setup
The Bottom HUD has three main parts:

1. **Bottom HUD Container View Controller**, containing:
    * Primary View Controller: editor section above the HUD
    * Bottom HUD View Controller: the actual section of the Bottom HUD

This is in charge of expansion/collapse of the HUD when (1) left tab buttons clicked (2) drawer's chevron clicked (3) surfaces opened/closed through Main Menu. We pass in the primary view controller from the Editor View Controller to manage frame size changes.

2. **Bottom HUD View Controller**, containing:
    * Status Bar View: persistent bar with tab and toggle buttons
    * Drawer Label View: description of currently opened surface
    * Drawer Content View: displays the opened surface

This is the level that keeps track of the currently selected surface. Each surface is passed in as view controllers that conform to the *DEBottomHUDSurface* protocol. Drawer Content View is set to the view controller's view when the corresponding tab is selected.

3. **Status Bar View**, containing:
    * Tab buttons (left): each has a corresponding surface (tab). Clicking a tab button also expands or collapses the drawer.
    * Toggle buttons (right): toggles debugging tools like Loop Counts on and off. These do not expand or collapse the drawer when clicked
    * FPS Counter: displays frames-per-second count based on exponential smoothing average (https://en.wikipedia.org/wiki/Exponential_smoothing)
    * Drawer chevron: expands/collapses drawer

This view works with Bottom HUD View Controller to relay clicks to the bar and update the UI for selected/deselected tabs.

## Adding New Tools
Tools with surfaces to display should be **tabs** on the left side of the status bar.

Steps (See *DEAssetManagerHUDController* as example):
1. Create view controller that conforms to the *DEBottomHUDSurface* protocol
2. Initialize this view controller in *DEEditorViewController*, then add it to _HUDSurfaces
3. _HUDSurfaces is passed into the initialization of Bottom HUD Container View Controller to set tabs & corresponding surfaces

A tab that shows columns of information (Console, Log, Interactions, Assets, Fonts) uses *DEHUDTableController*: describe the columns once with a *DEHUDTableConfiguration* and hand it rows. *DELogTableController* is the example that reads the log history.

Tools with toggleable features should be **toggle** buttons on the right side.
1. Create a preference of kind: state
2. Create button within *DEBottomHUDStatusBarView* that turns preference on/off

WIP tools for the HUD are currently under "Experiments" with (HUD) label.
