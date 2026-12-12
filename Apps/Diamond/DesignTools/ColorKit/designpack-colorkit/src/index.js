/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

/**
 *
 * @flow
 */

import React from 'react';
import {render} from 'react-dom';
import ColorLib from 'color';
import ColorKit from 'react-colorkit/src';
import DocumentColorPicker from 'react-colorkit/src/DocumentColorPicker';

import origami from 'react-colorkit/dist/colors/com.facebook.origami.json';

import {lookUpByID, lookUpByColor} from 'react-colorkit/src/util/lookUpColor';
import {css, StyleSheet} from 'aphrodite';

type DocumentColor = {
  r: number,
  g: number,
  b: number,
  a: number,
};

type State = {
  selectedColor: Object,
  currentRGBA: {
    r : Number,
    g : Number,
    b : Number,
    a : Number
  },
  documentColors: Array<DocumentColor>,
  showDocumentColors: boolean,
  documentColorsEnabled: boolean,
  documentColorSelectedIndex: ?number,
};

const orgUUIDToPalette = {
  '4FC76CEA-0375-4B95-80B1-1915492356A9': origami,
}

const systemNameToUUID = {
  "Origami" : '4FC76CEA-0375-4B95-80B1-1915492356A9',
}

function getPalette(orgUUID) {
  if (!(orgUUID in orgUUIDToPalette)) {
    console.log(`Organization with uuid ${orgUUID} not found in palette mapping. falling back to fds.`)
    return fds;
  }

  var palette = orgUUIDToPalette[orgUUID.toUpperCase()];
  palette['colorMode'] = 'default';
  return palette;
}

function getSafeColorMode(paletteMap, mode) {
  return paletteMap.hasOwnProperty(mode)
    ? mode : Object.keys(paletteMap)[0];
}

class App extends React.Component {
  state: State = {
    isLoading: true,
    selectedColor: this.props.initialColor,
    selectedPalette: null,
    availableColorSystems: [],
    selectedColorMode: 'default',
    isSketch: false,
    initialSelectedRGBA: null,
    preferredColorMode: 'default',
    documentColors: [],
    showDocumentColors: false,
    documentColorsEnabled: false,
    documentColorSelectedIndex: null,
  };

  getSystemFromOrganisationId = (availableColorSystems, orgUUID)  => {
    var systemId = Object.keys(systemNameToUUID).find(key => systemNameToUUID[key] === orgUUID);
    if (!systemId) {
      systemId = orgUUID;
    }

    let foundSystem = availableColorSystems.find(system => system.id === systemId);
    return foundSystem ? foundSystem : availableColorSystems.find(system => system.id === "FDS");
  }

  getColorAndPaletteFromSystem = (system, rgba) => {

    var preferredPalette = this.state.selectedPalette;
    if (preferredPalette) {
      const selectedColor = lookUpByColor(preferredPalette, {rgba});
      return {
        'color' : selectedColor,
        'palette' : preferredPalette,
        'system' : system,
        'colorGroupOrTheme' : this.state.selectedColorGroupOrTheme,
        'colorMode' : this.state.preferredColorMode,
      }
    }

    var foundNonPreferedColor = null;

    for (var section of system.sections) {
      var paletteList = section.palette
      for (var mode in paletteList) {
        var palette = paletteList[mode];
        if (palette) {
          const selectedColor = lookUpByColor(palette, {rgba});
          if (selectedColor) {
            const result = {
              'color' : selectedColor,
              'palette' : palette,
              'system' : system,
              'colorGroupOrTheme' : section,
              'colorMode' : mode,
            }
            if (mode == this.state.preferredColorMode) {
              return result
            } else if (foundNonPreferedColor == null) {
              foundNonPreferedColor = result;
            }
          }
        }
      }
    }

    return foundNonPreferedColor;
  }

  updateSelectedColor = rgba => {
    var currentRGBA = this.state.currentRGBA;
    if (currentRGBA &&
      currentRGBA.r === rgba.r &&
      currentRGBA.g === rgba.g &&
      currentRGBA.b === rgba.b &&
      currentRGBA.a === rgba.a) {
        return;
    }

    console.log('updateSelectedColor called with', rgba);
    const result = this.getColorAndPaletteFromSystem(this.state.selectedSystem, rgba);
    if (result && result.color) {
      this.setState({
        initialSelectedRGBA: null,
        selectedColor: {
          id : result.color.identifier,
          colorMode: result.colorMode,
        },
        currentRGBA: rgba,
        documentColorSelectedIndex: null,
      });
    } else {
      console.log("can't find selected color");
      this.setState({
        initialSelectedRGBA: rgba,
        selectedColor : null,
        currentRGBA: rgba,
        documentColorSelectedIndex: null,
      })
    }
  };

  updateWithSelection = (selectedOrganization, colorMode, colorSystem) => {
    var system = this.getSystemFromOrganisationId(this.state.availableColorSystems, selectedOrganization);
    var selectedColorGroupOrTheme = system.sections[0]

    if (colorSystem) {
      selectedColorGroupOrTheme = system.sections.find(element => element.id == colorSystem);
    }

    var paletteMap = selectedColorGroupOrTheme.palette;
    var colorMode = getSafeColorMode(paletteMap, colorMode);
    var palette  = paletteMap[colorMode];

    this.setState(
      {
        selectedColorMode : colorMode,
        preferredColorMode : colorMode,
        selectedSystem  : system,
        selectedPalette : palette,
        selectedColorGroupOrTheme : selectedColorGroupOrTheme,
      });
  }

  setIsSketch = (isSketch) => {
    this.setState({isSketch});
  }

  componentDidMount() {
    window.onSelectedColorChange = this.updateSelectedColor;
    window.updateWithSelection = this.updateWithSelection;
    window.onColorDataChange = this.updateColorData;
    window.setIsSketch = this.setIsSketch;
    window.onViewWillAppear = this.onViewWillAppear;
    window.setDocumentColors = this.setDocumentColors;
    window.setDocumentColorsEnabled = this.setDocumentColorsEnabled;
    window.onColorSystemChange = this.onColorSystemChange;
  }

  componentWillUnmount() {
    if (window.onSelectedColorChange === this.updateSelectedColor) {
      delete window.onSelectedColorChange;
    }
    if (window.updateWithSelection === this.updateWithSelection) {
      delete window.updateWithSelection;
    }

    if (window.setIsSketch === this.setIsSketch) {
      delete window.setIsSketch;
    }

    if (window.onColorDataChange === this.updateColorData) {
      delete window.onColorDataChange;
    }

    if (window.onViewWillAppear === this.onViewWillAppear) {
      delete window.onViewWillAppear;
    }

    if (window.setDocumentColors === this.setDocumentColors) {
      delete window.setDocumentColors;
    }

    if (window.setDocumentColorsEnabled === this.setDocumentColorsEnabled) {
      delete window.setDocumentColorsEnabled;
    }

    if (window.onColorSystemChange === this.onColorSystemChange) {
      delete window.onColorSystemChange;
    }
  }

  setDocumentColors = (colors: Array<DocumentColor>) => {
    this.setState({documentColors: colors || []});
  };

  setDocumentColorsEnabled = (enabled: boolean) => {
    this.setState({documentColorsEnabled: enabled});
  };

  onDocumentColorSelect = (index: number, color: DocumentColor) => {
    const designPackColor = {
      identifier: `document-color-${index}`,
      name: `Document Color ${index + 1}`,
      rgba: color,
    };
    window.webkit.messageHandlers.setSelectedColor.postMessage(designPackColor);
    this.setState({documentColorSelectedIndex: index});
  };

  onAddDocumentColor = () => {
    const {currentRGBA} = this.state;
    if (currentRGBA) {
      const colorData = {
        rgba: {
          r: Math.round(currentRGBA.r),
          g: Math.round(currentRGBA.g),
          b: Math.round(currentRGBA.b),
          a: currentRGBA.a,
        },
      };
      window.webkit.messageHandlers.saveDocumentColor.postMessage(colorData);
    }
  };

  onDeleteDocumentColor = (index: number) => {
    window.webkit.messageHandlers.deleteDocumentColor.postMessage(index);
  };

  onColorSystemChange = (selectedColorSystem : Object) => {
    if (selectedColorSystem.colorGroupOrTheme && selectedColorSystem.colorGroupOrTheme.isDocumentColors) {
      this.setState({showDocumentColors: true});
      return;
    }

    this.setState({showDocumentColors: false});
		var colorGroupOrTheme = selectedColorSystem.colorGroupOrTheme;
    var selectedSystem = this.state.availableColorSystems.find(s => s.id === selectedColorSystem.systemId);
    var paletteMap = colorGroupOrTheme.palette;
    var colorMode = getSafeColorMode(paletteMap, this.state.preferredColorMode);

    const newState = {
      selectedPalette : colorGroupOrTheme.palette[colorMode],
      selectedColorGroupOrTheme : colorGroupOrTheme,
      selectedSystem:selectedSystem,
      selectedColorMode:colorMode
    }

    if (this.state.currentRGBA) {
      const matchingColor = this.getColorAndPaletteFromSystem(selectedSystem, this.state.currentRGBA);
      if (matchingColor && matchingColor.color) {
        newState.selectedColor = {
          id: matchingColor.color.identifier,
          colorMode: matchingColor.colorMode,
        }
      }
    }

    this.setState(newState);

    if (selectedColorSystem) {
      window.webkit.messageHandlers.onDesignSystemSelection.postMessage(selectedColorSystem.systemId)
      if (colorGroupOrTheme) {
        window.webkit.messageHandlers.onDesignSystemColorGroupOrTheme.postMessage(colorGroupOrTheme.id)
      }
    }
  }

	onColorModeChange = (selectedColorMode : string) => {
		var colorGroupOrTheme = this.state.selectedColorGroupOrTheme;
		this.setState({
      currentRGBA: null,
			selectedPalette : colorGroupOrTheme.palette[selectedColorMode],
			selectedColorMode : selectedColorMode,
      preferredColorMode : selectedColorMode
		})

    window.webkit.messageHandlers.onColorModeSelection.postMessage(selectedColorMode)
	}

	onColorChange = (selectedColor : Object) => {
    let designPackColor = Object.assign({}, selectedColor);
    designPackColor.identifier = designPackColor.identifier || "unknown"
    designPackColor.name = designPackColor.name || "unknown"

    window.webkit.messageHandlers.setSelectedColor.postMessage(designPackColor)

    this.setState({selectedColor : {
      initialSelectedRGBA: null,
      id:selectedColor.identifier,
      colorMode:this.state.selectedColorMode,
    }});
	}

  onSketchButtonClick = () => {
    window.webkit.messageHandlers.onSketchButtonClick.postMessage()
  }

  _transformThemeUsageGroupToColorGroupPalette = (theme : Object, colorModeToColorGroups : Object) => {
    var result = {};
    for (var mode in colorModeToColorGroups) {
      result[mode] = {
        name: theme.name,
        identifier: theme.id,
        groups : colorModeToColorGroups[mode],
        colorMode : mode,
      }
    }

    return result;
  };

  _getUsageGroupColors = (usages : Object, platform) => {
    var colors = {}
    for (var u of usages) {
      var colorModes = u.modes;
      for (var m in colorModes) {
        if (colors[m] === undefined) {
          colors[m] = [];
        }

        colors[m].push({
          "identifier": u.code[platform],
          "name": u.name,
          "rgba": {
            "r": colorModes[m].value.r,
            "g": colorModes[m].value.g,
            "b": colorModes[m].value.b,
            "a": colorModes[m].value.a
          },
          "usage": u.description
        });
      }
    }

    return colors;
  }

  onViewWillAppear = () => {
    if (window.dropdownComponent) {
      window.dropdownComponent.closeMenu();
    }
  }

  updateColorData = (colorData : Object) => {
    var availableColorSystems = []
    for (var system in colorData) {
      var systemData = colorData[system];
      var mainPlatform = systemData.platforms[0]
      var themesAndColorGroup = [];
      for (var theme of systemData.themes) {
        var colorModeToColorGroups = {}
        // Iterate semantic groups
        for (var key of theme['semantic_groups_order']) {
          var usageGroup = theme['semantic_groups'][key];
          var usageGroupName = usageGroup.name;

          // Get all the colors for a semantic group mapped by color mode
          var usageGroupColors = this._getUsageGroupColors(usageGroup.usages, mainPlatform);
          for (var m in usageGroupColors) {

            // Transform the color groups for display
            if (colorModeToColorGroups[m] === undefined) {
              colorModeToColorGroups[m] = []
            }

            colorModeToColorGroups[m].push({
              name: usageGroupName,
              identifier: usageGroup.id,
              colors:usageGroupColors[m],
            })
          }
        }


        themesAndColorGroup.push({
          id: theme.id,
          name: theme.name,
          type: 'theme',
          modes: theme.modes,
          palette : this._transformThemeUsageGroupToColorGroupPalette(theme, colorModeToColorGroups)
        })
      }

      if (systemData.hasOwnProperty('palettes')) {
      var paletteGroups = systemData['palettes'];
      for (var palette of paletteGroups) {
        var groups = []
        for (var groupKey of palette['color_groups_order']) {
          var colorGroup = palette['color_groups'][groupKey];
          var colors = colorGroup.colors.map((color) => {
            return {
              identifier : color.code[mainPlatform],
              name : color.name,
              rgba : {
                r: color.value.r,
                g: color.value.g,
                b: color.value.b,
                a: color.value.a,
              },
              usage: "",
            }
          });

          groups.push({
            identifier:groupKey,
            name: colorGroup.name,
            colors: colors
          })
        }

        themesAndColorGroup.push({
          id: palette.id,
          name: palette.name,
          type: 'palette_group',
          modes: ['default'],
          palette: {
            default : {
              name: palette.name,
              identifier: palette.id,
              groups: groups,
              colorMode: 'default',
            }
          }
        })
      }
    }

      if (themesAndColorGroup.length > 0) {
        availableColorSystems.push({id: system, name: systemData['name'], sections: themesAndColorGroup});
      }
    }

    for (var key in systemNameToUUID) {
      if (colorData[key] === undefined) {
        var uuid = systemNameToUUID[key];
        availableColorSystems.push({id: key, name: key, sections:[
          {
            id: key,
            name: key,
            type: 'old_system',
            modes:['default'],
            palette : {
              default : getPalette(uuid)
            }
          }
        ]})
      }
    }


    var selectedSystem = this.state.selectedSystem || availableColorSystems[0];
    var selectedColorGroupOrTheme = selectedSystem.sections[0]
    var palette = selectedColorGroupOrTheme.palette[this.state.selectedColorMode];
    this.setState({
      isLoading:false,
      availableColorSystems: availableColorSystems,
      selectedSystem: system,
      selectedPalette: palette,
      selectedColorGroupOrTheme: selectedColorGroupOrTheme,
    });

    if (this.state.initialSelectedRGBA) {
      this.updateSelectedColor(this.state.initialSelectedRGBA);
    }
  }

  render() {
    const {
      availableColorSystems,
      selectedPalette,
      selectedSystem,
      selectedColorGroupOrTheme,
      selectedColor,
      isLoading,
      selectedColorMode,
      isSketch,
      documentColors,
      showDocumentColors,
      documentColorsEnabled,
    } = this.state;

    var selectedColorGroupOrThemeId = selectedColorGroupOrTheme && selectedColorGroupOrTheme.id;

    var availableColorSystemsWithDocColors = documentColorsEnabled
      ? [
          ...availableColorSystems,
          {
            id: '__document_colors__',
            name: 'Document',
            sections: [{
              id: '__document_colors__',
              name: 'Document colors',
              type: 'document_colors',
              modes: ['default'],
              palette: {},
              isDocumentColors: true,
            }],
          },
        ]
      : availableColorSystems;

    return (
      <div className={css(styles.root)}>
        {isLoading ? (
          <div style={{margin: 'auto'}}>Loading&hellip;</div>
        ) : (
          <div className={css(styles.content)}>
            <ColorKit
              availableColorSystems={availableColorSystemsWithDocColors}
              palette={showDocumentColors ? null : selectedPalette}
              onColorSystemChange={this.onColorSystemChange}
              onColorChange={this.onColorChange}
              onColorModeChange={this.onColorModeChange}
              selectedSystemId={showDocumentColors ? '__document_colors__' : ((selectedSystem && selectedSystem.id) || "FDS")}
              selectedColorGroupOrThemeId={showDocumentColors ? '__document_colors__' : selectedColorGroupOrThemeId}
              selectedColorMode={selectedColorMode}
              onSketchButtonClick={this.onSketchButtonClick}
              isSketch={isSketch}
              style={{flex: 1}}
              value={selectedColor}
              documentColorsView={showDocumentColors ? (
                <DocumentColorPicker
                  colors={documentColors}
                  selectedIndex={this.state.documentColorSelectedIndex}
                  onColorSelect={this.onDocumentColorSelect}
                  onAddColor={this.onAddDocumentColor}
                  onDeleteColor={this.onDeleteDocumentColor}
                />
              ) : null}
            />
          </div>
        )}
      </div>
    );
  }
}

const styles = StyleSheet.create({
  root: {
    display: 'flex',
    height: '100vh',
    width: '100%',
  },
  content: {
    display: 'flex',
    flexDirection: 'column',
    maxHeight: '100vh',
    width: '100%',
  },
  preview: {
    flexShrink: 0,
  },
  documentColorsContainer: {
    flex: 1,
    display: 'flex',
    flexDirection: 'column',
    overflow: 'hidden',
  },
});

const root = document.createElement('div');
root.style.maxHeight = '100vh';
document.body.appendChild(root);

console.log('updated');

render(
  <App />,
  root
);
