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
import ColorLib from 'color';

type DocumentColor = {
  r: number,
  g: number,
  b: number,
  a: number,
};

type Props = {
  colors: Array<DocumentColor>,
  selectedIndex: ?number,
  onColorSelect: (index: number, color: DocumentColor) => void,
  onAddColor: () => void,
  onDeleteColor: (index: number) => void,
};

export default class DocumentColorPicker extends React.Component {
  props: Props;

  handleColorClick = (index: number, color: DocumentColor) => {
    this.props.onColorSelect(index, color);
  };

  handleKeyDown = (event: KeyboardEvent) => {
    const {selectedIndex} = this.props;
    if (event.key === 'Backspace' || event.key === 'Delete') {
      if (selectedIndex != null && selectedIndex >= 0) {
        event.preventDefault();
        this.props.onDeleteColor(selectedIndex);
      }
    }
  };

  componentDidMount() {
    document.addEventListener('keydown', this.handleKeyDown);
  }

  componentWillUnmount() {
    document.removeEventListener('keydown', this.handleKeyDown);
  }

  render(): React.Node {
    const {colors, selectedIndex, onAddColor} = this.props;

    return (
      <div className={css(styles.root)}>
        <div className={css(styles.swatchGrid)}>
          {colors.map((color, index) => (
            <div
              key={index}
              className={css(
                styles.swatch,
                selectedIndex === index && styles.swatchSelected,
              )}
              style={{
                backgroundColor: ColorLib({
                  r: color.r,
                  g: color.g,
                  b: color.b,
                  alpha: color.a,
                }).rgbaString(),
              }}
              onClick={() => this.handleColorClick(index, color)}
              title={`rgba(${color.r}, ${color.g}, ${color.b}, ${color.a})`}
            />
          ))}
          <div
            className={css(styles.addSwatch)}
            onClick={onAddColor}
            title="Add current color to document colors">
            <span className={css(styles.addIcon)}>+</span>
          </div>
        </div>
      </div>
    );
  }
}

const styles = StyleSheet.create({
  root: {
    paddingTop: '4px',
    paddingBottom: '8px',
    paddingLeft: '8px',
    paddingRight: '8px',
  },
  swatchGrid: {
    display: 'grid',
    gridTemplateColumns: 'repeat(auto-fill, 27px)',
    gap: '12px',
    justifyContent: 'start',
    alignItems: 'center',
  },
  addSwatch: {
    width: '27px',
    height: '27px',
    borderRadius: '4px',
    border: '1px dashed rgba(0, 0, 0, 0.3)',
    cursor: 'pointer',
    boxSizing: 'border-box',
    display: 'flex',
    alignItems: 'center',
    justifyContent: 'center',
    ':hover': {
      borderColor: 'rgba(0, 0, 0, 0.5)',
      backgroundColor: 'rgba(0, 0, 0, 0.02)',
    },
  },
  addIcon: {
    color: 'rgba(0, 0, 0, 0.4)',
    fontSize: '16px',
    fontWeight: '300',
    lineHeight: 1,
    transform: 'translateY(-0.5px)',
  },
  swatch: {
    width: '27px',
    height: '27px',
    borderRadius: '4px',
    border: '1px solid rgba(0, 0, 0, 0.1)',
    cursor: 'pointer',
    boxSizing: 'border-box',
    ':hover': {
      borderColor: 'rgba(24, 119, 242, 0.5)',
    },
  },
  swatchSelected: {
    width: '29px',
    height: '29px',
    margin: '-1px',
    border: '2px solid rgba(24, 119, 242, 1)',
  },
});
