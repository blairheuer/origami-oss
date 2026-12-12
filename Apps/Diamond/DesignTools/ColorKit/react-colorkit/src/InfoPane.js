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

import ColorLib from 'color';
import React from 'react';
import cx from 'classnames';
import {StyleSheet, css} from 'aphrodite';

import ColorSquare from './ColorSquare';
import {lookUpByID} from './util/lookUpColor';
import sharedStyles from './shared-styles';

import {Palette} from './types';

import variantsAndSelfByLum from './variantsAndSelfByLum';

export default class InfoPane extends React.Component {
  props: {
    className: string,
    palette: Palette,
    style: object,
    value: string,
    colorMode: string,
  }

  render() {
    const {
      className,
      onColorChange,
      palette,
      style,
      value,
      colorMode,
      ...props
    } = this.props;

    if (!palette) {
      return;
    }
    const selectedColor = lookUpByID(palette, value.id);
    const parentColor = selectedColor && selectedColor.parent;
    const displayColor = parentColor || selectedColor;

    if (!selectedColor) {
      return (
        <div
          className={cx(css(styles.root), className)}
          style={{
            ...style,
            display: 'flex',
            flexGrow: 1,
          }}
          {...props}>
          <div style={{margin: 'auto', textAlign: 'center'}}>
            <div style={{marginBottom: 2}}>
              Current Color not in {palette.name}
            </div>
            <div
              className={css(sharedStyles.textSecondary)}>
              Choose a {palette.name} color from above
            </div>
          </div>
        </div>
      )
    }

    return (
      <div
        className={cx(css(styles.root), className, css(styles[colorMode]))}
        style={style}
        {...props}>
          <div className={css(styles.details)}>
            <h1 className={cx(css(styles.heading), css(styles[`${colorMode}Heading`]))}>
              {parentColor && !selectedColor.name.startsWith(parentColor.name)
                ? parentColor.name + ' — '
                : null
              }
              {selectedColor.name}
            </h1>
            <div style={{marginBottom: 8}}>
              {(selectedColor.usage || '').split('\n').map((line, index) =>
                <p key={index}>{line}</p>
              )}
            </div>
          </div>

          {(displayColor.variants && displayColor.variants.length) ? (
            <div className={css(styles.variants)}>
              {variantsAndSelfByLum(displayColor).map(v =>
                <ColorSquare
                  className={cx({
                    [css(styles.square)]: true,
                    [css(styles.baseColorSquare)]: v.identifier === displayColor.identifier,
                    [css(styles.selectedSquare)]: v.identifier === selectedColor.identifier,
                  })}
                  color={v}
                  key={v.identifier}
                  onClick={() => onColorChange(v)}
                />
              )}
            </div>
          ) : null}
      </div>
    );
  }
}

const styles = StyleSheet.create({
  root: {
    display: 'flex',
    flexDirection: 'column',
    padding: '8px 6px',
    width: '100%',
    color: 'rgba(110, 113, 117, 1)',
  },
  dark: {
    color: "rgba(176, 179, 184, 1)"
  },
  details: {
    flexGrow: 1,
  },
  defaultHeading: {
    color: "rgba(5, 5, 5, 1)",
  },
  heading: {
    fontSize: '1em',
    marginTop: '0',
    marginBottom: '2px',
  },
  slider: {
    ':-webkit-range-thumb': {
      backgroundColor: 'green',
    }
  },
  square: {
    cursor: 'pointer',
    'will-change': 'transform',
    transform: 'translateZ(0)',
    transition: 'transform .1s',
    ':hover': {
      opacity: .8,
    },
  },
  baseColorSquare: {
    margin: '0 4px',
  },
  selectedSquare: {
    'box-shadow': 'rgba(0, 0, 0, .5) 0 0 4px 1px',
    outline: '2px solid white',
    transform: 'translateZ(0) scale(1.15)',
    zIndex: 3,
  },
  variants: {
    display: 'flex',
    flex: '0 1 26px',
  },
});
