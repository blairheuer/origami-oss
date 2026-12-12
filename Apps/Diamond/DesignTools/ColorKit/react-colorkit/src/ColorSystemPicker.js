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
 * @format
 */

'use strict';

import React from 'react';
import {StyleSheet, css} from 'aphrodite';
import cx from 'classnames';

import ColorPill from './ColorPill';
import Dropdown from './Dropdown';
import VariantsIcon from './VariantsIcon';
import {lookUpByID} from './util/lookUpColor';
import ColorModePicker from './ColorModePicker';

import type {Palette} from './types';

export default class ColorSystemPicker extends React.Component {
  props: {
    isSketch : bool,
    onColorSystemChange: (value: Object) => void,
    onColorModeChange: (mode: string) => void,
    onSketchButtonClick: () => void,
    availableColorSystems: [Object],
    selectedColorMode: ?string,
    style: Object,
    selectedSystemId: ?string,
    selectedColorGroupOrThemeId: ?string
  };

  static defaultProps = {
    mode: "default",
    isSketch : false,
  };

  static isSystemEqual(value1, value2) : bool {
    if (value1 && value2) {
      return value1.systemId == value2.systemId && value1.colorGroupOrTheme.id == value2.colorGroupOrTheme.id
    }
    return false;
  }
  
  render(): React.Node {
    const {
      isSketch,
      onColorSystemChange, 
      availableColorSystems, 
      style, 
      selectedSystemId, 
      selectedColorGroupOrThemeId,
      onColorModeChange,
      selectedColorMode,
      onSketchButtonClick
    } = this.props;

    var options = []
    var colorModes = [];
    var selectionIndex = -1;
    for (var i = 0; i < availableColorSystems.length; i++) {
      var system = availableColorSystems[i];
      options.push({
        type: 'title',
        label: system.name,
      });

      var foundSelectedSystem = (selectedSystemId && system.id == selectedSystemId);
      for (var colorGroupOrTheme of system.sections) {
        options.push({
          value:  {
            "systemId" : system.id,
            "colorGroupOrTheme" : colorGroupOrTheme
          },
          isEqualFunc: ColorSystemPicker.isSystemEqual,
          label: colorGroupOrTheme.name,
          type: 'value',
        });

        if (foundSelectedSystem && selectionIndex < 0) {
          if (!selectedColorGroupOrThemeId || colorGroupOrTheme.id == selectedColorGroupOrThemeId) {
            selectionIndex = (options.length - 1)
            colorModes = colorGroupOrTheme.modes;
          }
        }
      }

      if (i < availableColorSystems.length - 1) {
        options.push({
          type: 'divider',
        });
      }
    }

    const dropdownContainerStyle = (colorModes.length > 1) ? {'max-width' : 'calc(100% - 75px)'} : null; 

    var buttonDisplayValue = isSketch ? 'block' : 'none';
    return (
      <div className={css(styles.root)}>
        <div>
          <div className={css(styles["button-container"])} style={{display:buttonDisplayValue}}>
            <button className={css(styles.button)} onClick={() => onSketchButtonClick()}>Sketch Color Picker</button>
          </div>
          <div className={css(styles.pickerRoot)} style={style}>
            <div className={css(styles["dropdown-container"])} style={dropdownContainerStyle}>
              <Dropdown ref={(component) => {window.dropdownComponent = component}}
                className={css(styles.dropdown)}
                options={options} 
                onChange={(option) => { 
                  onColorSystemChange(option.value) 
                }} 
                value={options[Math.max(selectionIndex, 0)]} />
            </div>
            <ColorModePicker
                  segments={colorModes}
                  selectedValue={selectedColorMode}
                  variant="base"
                  style={{"flex-shrink" : "0"}}
                  onColorModeChange={(mode) => {
                    onColorModeChange(mode);
                  }}   
            />
          </div>
        </div>
      </div>
    );
  }
}

const styles = StyleSheet.create({
    root : {
        "background-color" : "#f5f6f7",
    },
    pickerRoot: {
      "display" : "flex",
      "margin" : "0px "
    },
    "dropdown-container" : {
      "flex-grow" : "1",
      "min-width" : "0",
    },
    dropdown : {
    },
    "button-container": {
      margin: "8px 8px 0px 8px",
    },
    button : {
      "width" : "100%",
      "background" : "#fff",
      "border-style": "solid",
      "border-color": "rgba(0,0,0,0.15)",
      "border-radius": "4px",
      "box-shadow" : "0px 1px 1px -1px rgba(0, 0, 0, 0.15)",
      "height" : "24px",
      "border-width" : "1px", 
      "white-space" : "nowrap",
      overflow : "hidden",
      "text-overflow" : "ellipsis",
      "font-size": "13px",
      ":active" : {
        "background-color" : "rgba(24, 119, 242, 1)",
        "font-color" : "white",
        "color" : "white",
      }
    }
});
