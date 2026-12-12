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
import VariantsIcon from './VariantsIcon';
import {lookUpByID} from './util/lookUpColor';

import type {Palette} from './types';

export default class ColorPicker extends React.Component {
  props: {
    onColorChange: (color: Object) => void,
    palette: Palette,
    value: Object,
  };

  state: {
    searchQuery: string,
  };

  constructor(props: Object) {
    super(props);
    this.state = {
      searchQuery: '',
    };
  }

  componentDidUpdate(prevProps: Object) {
    if (prevProps.palette && prevProps.palette.id !== this.props.palette.id) {
      this.setState({searchQuery: ''});
      window.scrollTo(0, 0);
    }
  }

  _getFilteredGroups(): Array<Object> {
    const {palette} = this.props;
    const query = this.state.searchQuery.toLowerCase().trim();
    if (!query || !palette) {
      return palette ? palette.groups : [];
    }

    return palette.groups
      .map(group => {
        const matchingColors = group.colors.filter(
          color =>
            color.name.toLowerCase().includes(query) ||
            color.identifier.toLowerCase().includes(query),
        );
        if (matchingColors.length > 0) {
          return {...group, colors: matchingColors};
        }
        return null;
      })
      .filter(Boolean);
  }

  render(): React.Node {
    const {onColorChange, value, palette, ...props} = this.props;
    const colorMode = palette ? this.getColorMode() : 'light';
    const filteredGroups = this._getFilteredGroups();

    return (
      <div className={cx(css(styles.root), css(styles[`${colorMode}Root`]))} {...props}>
        {palette ? (
          <div
            className={cx(
              css(styles['palette-container']),
              css(styles[`${colorMode}-palette-container`]),
            )}>
            <div
              className={cx(
                css(styles.searchContainer),
                css(styles[`${colorMode}SearchContainer`]),
              )}>
              <input
                autoCapitalize="off"
                autoComplete="off"
                autoCorrect="off"
                className={cx(
                  css(styles.searchInput),
                  css(styles[`${colorMode}SearchInput`]),
                )}
                onChange={e => this.setState({searchQuery: e.target.value})}
                placeholder="Search colors…"
                spellCheck={false}
                type="text"
                value={this.state.searchQuery}
              />
            </div>
            {filteredGroups.map(group => this._getColorGroup(group))}
            {this.state.searchQuery && filteredGroups.length === 0 && (
              <div
                className={cx(
                  css(styles.noResults),
                  css(styles[`${colorMode}NoResults`]),
                )}>
                No matching colors
              </div>
            )}
          </div>
        ) : null}
      </div>
    );
  }

  getColorMode() : string {
    return this.props.palette.colorMode;
  }

  _getColorGroup(group): React.Node {
    return (
      <section key={group.identifier}>
        <div className={cx(css(styles.header), css(styles[`${this.getColorMode()}Header`]))}>{group.name.toUpperCase()}</div>
        <div className={css(styles.group)}>
          {group.colors.map(color => this._getColorRow(color))}
        </div>
      </section>
    );
  }

  _getColorRow(color): React.Node {
    const {onColorChange, value, palette, ...props} = this.props;
    const selectedColor = (palette && value && value.colorMode === palette.colorMode ) ? lookUpByID(palette, value.id) : null;
    const displayColor =
      (selectedColor && selectedColor.parent) || selectedColor;
    const displayColorId = (displayColor && displayColor.identifier) 
    const isSelected = (displayColorId && (displayColorId === color.identifier));
    const colorMode = this.getColorMode();
    return (
      <div
        className={cx(css(styles.row), css(styles[`${colorMode}Row`]), {
          [css(styles[`selected`])]: isSelected,
          [css(styles[`${colorMode}-selected`])]: isSelected,
        })}
        onClick={() => onColorChange(color)}
        ref={elm => isSelected && elm && elm.focus()}
        tabIndex="-1">
        <div className={cx(css(styles.pillWrapper))}>
          <ColorPill color={color} isSelected={isSelected} colorMode={palette.colorMode}/>
        </div>
        <span className={cx(css(styles.label), css(styles[`${colorMode}Label`]))}>{color.name}</span>
        {this._getVariantsSymbol(color.variants)}
      </div>
    );
  }

  _getVariantsSymbol(variants): ?React.Node {
    if (!variants || variants.length < 1) {
      return null;
    }

    return <VariantsIcon style={{marginRight: 2, flexShrink: 0}} />;
  }
}

const styles = StyleSheet.create({
  root: {
    color: '#1C1E21', // fds-primary-text
    flexShrink: 1,
    maxHeight: 'inherit',
  },
  "palette-container": {
    "overflow" : "auto",
  },
  "dark-palette-container": {
    "background-color": "rgba(36,37,38,1)"
  },
  group: {
    paddingTop: 2,
    paddingBottom: 2,
  },
  header: {
    backgroundColor: 'rgba(201,204,209,1)', // fds-gray-80
    color: 'rgba(101,103,107,1)', // fds-secondary-text
    fontSize: '1em',
    fontWeight: 'bold',
    lineHeight: '18px',
    paddingBottom: 6,
    paddingLeft: 4,
    paddingRight: 4,
    paddingTop: 6,
    position: '-webkit-sticky',
    margin: 0,
    top: 34, // offset for search container height
    left: 0,
    right: 0,
  },
  darkHeader: {
    backgroundColor: "rgba(62,64,66,1)",
    color:"rgba(176,179,184,1)"
  },
  label: {
    flex: 1,
    color:"rgba(5,5,5,1)",
    "margin-top" : "2px",
    "padding-bottom" : "3px",
  },
  darkLabel: {
    color:"rgba(228,230,235,1)",
  },
  row: {
    display: 'flex',
    outline: 'none',
    overflow: 'hidden',
    paddingLeft: 4,
    paddingTop: 3,
    width: '100%',
    ':hover': {
      backgroundColor: '#E6F2FF', // fds-blue-05
    },
  },
  darkRow: {
    ':hover': {
      backgroundColor: 'rgba(101,103,107,1)'
    }
  },
  pillWrapper: {
    marginRight: 4,
  },
  selected: {
    backgroundColor: '#E6F2FF', // fds-blue-05
    ':hover': {
      backgroundColor: '#D1E7FF', // fds-blue-10
    },
  },
  "dark-selected": {
    backgroundColor: 'rgba(101,103,107,1)', // fds-blue-05
    ':hover': {
      backgroundColor: 'rgba(86,88,92,1)', // fds-blue-10
    },
  },
  searchContainer: {
    padding: 4,
    position: '-webkit-sticky',
    top: 0,
    zIndex: 1,
    backgroundColor: 'rgba(201,204,209,1)', // fds-gray-80
  },
  darkSearchContainer: {
    backgroundColor: 'rgba(62,64,66,1)',
  },
  searchInput: {
    backgroundColor: 'rgba(255,255,255,1)',
    border: '1px solid rgba(201,204,209,1)',
    borderRadius: 999,
    color: '#1C1E21',
    fontSize: '1em',
    lineHeight: '18px',
    outline: 'none',
    padding: '4px 6px',
    width: '100%',
    ':focus': {
      borderColor: 'rgba(24,119,242,0.5)',
    },
  },
  darkSearchInput: {
    backgroundColor: 'rgba(50,52,54,1)',
    border: '1px solid rgba(86,88,92,1)',
    color: 'rgba(228,230,235,1)',
    ':focus': {
      borderColor: 'rgba(69,153,255,0.5)',
    },
  },
  noResults: {
    color: 'rgba(101,103,107,1)',
    fontSize: '1em',
    padding: '12px 8px',
    textAlign: 'center',
  },
  darkRoot: {
    backgroundColor: 'rgba(36,37,38,1)',
  },
  darkNoResults: {
    color: 'rgba(176,179,184,1)',
  },
});
