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

import memoize from 'lodash/memoize';
import assign from 'lodash/assign';
import ColorLib from 'color';

import type {Palette} from '../types';

type IdentifierToColorMap = { [key: string]: Color }

function normalizeRGBA(color) {
  const out = assign({}, color.rgba);
  if (!('a' in out)) {
    out.a = 1;
  }
  return out;
}

export function lookUpByID(palette: Palette, id: string): Color {
  const byId = colorsById(palette);
  return byId[id];
}

export function lookUpByColor(palette: Palette, color: Color) {
  const byRGBA = firstColorByRGBAString(palette);
  const key = ColorLib(normalizeRGBA(color)).rgbaString();
  return byRGBA[key];
}

const colorsById = memoize(function(palette: Palette) {
  return palette.groups.reduce((byId, group) => {
    group.colors.forEach(color => {
      byId[color.identifier] = color;
      if (color.variants) {
        color.variants.forEach(variant => {
          byId[variant.identifier] = variant;
          variant.parent = color;
        });
      }
    })
    return byId;
  }, {});
});

const firstColorByRGBAString = memoize(function(palette: Palette) {
  return palette.groups.reduce((byRGBA, group) => {
    group.colors.forEach(color => {
      const rgba = ColorLib(normalizeRGBA(color)).rgbaString();
      byRGBA[rgba] = byRGBA[rgba] || color;

      if (color.variants) {
        color.variants.forEach(variant => {
          const rgba = ColorLib(variant.rgba).rgbaString();
          byRGBA[rgba] = variant;
          variant.parent = color;
        });
      }
    })
    return byRGBA;
  }, {});
});
