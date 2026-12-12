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

type Props = {
  color: Color,
  isSelected: bool,
  colorMode:string,
};

export default function ColorPill({
  color,
  isSelected,
  colorMode,
}: Props) {

  const backgroundColor = ColorLib(color.rgba).rgbaString();
  const image = "url('data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACQAAAASCAYAAAAzI3woAAAAAXNSR0IArs4c6QAAAFJJREFUSA1jZGBgUANiDPD//38MMZAAIyMjVnFqqWfCavoACo46iFDgj4YQoRBioVbuoFbuG40yQlE2GkJDLoRYqJU7qJVbR9PQkEtDo1FGKMoA06QbS9tQbRIAAAAASUVORK5CYII=')" 
  return (
    <div
      className={cx(css(styles.pill), css(styles[`${colorMode}Pill`]))}
      style={{"background-image": `linear-gradient(0deg, ${backgroundColor}, ${backgroundColor}), ${image}`}}
      
    />
  )
}

const styles = StyleSheet.create({
  pill: {
    border: `1px solid rgba(0, 0, 0, 0.2)`, // var(fds-black-alpha-20)
    borderRadius: 9,
    height: 18,
    flexShrink: 1,
    width: 36,
    "background-repeat" : "repeat",
    overflow: 'hidden',
    display: 'inline-block',
  },
  "pill-foreground": {
    width: "100%",
    height: "100%",
  },
  darkPill: {
    border: `1px solid rgba(255, 255, 255, 0.5)`, // var(fds-white-alpha-20)
  },
});
