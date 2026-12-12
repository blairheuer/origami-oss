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
import {StyleSheet, css} from 'aphrodite';

import type {Color, Palette} from './types';
import cx from 'classnames';

type ColorSquareParams = {
  color: Color,
  isSelected: bool,
  props: Array<mixed>,
  style: Object,
};

export default function ColorSquare({
  className,
  color,
  isSelected,
  style,
  ...props
}: ColorSquareParams) {
  return (
    <div
      className={cx(css(styles.square), className)}
      style={{
        backgroundColor: ColorLib(color.rgba).rgbaString(),
        border: `1px solid rgba(0,0,0,0.1)`,
        ...style,
      }}
      {...props}
    />
  )
}

const styles = StyleSheet.create({
  square: {
    height: 18,
    flexShrink: 1,
    padding: 1,
    width: 18,
  },
});
