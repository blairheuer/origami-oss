#!/usr/bin/env node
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

const path = require('path');
const pify = require('pify');

const fs = pify(require('fs'));
const glob = pify(require('glob'));
const mkdirp = pify(require('mkdirp'));
const ncp = pify(require('ncp'));

function merge(/* args */) {
  const objs = [].slice.call(arguments);

  return objs.reduce((acc, obj) => {
    Object.keys(obj).forEach(k => {
      if (Array.isArray(obj[k])) {
        acc[k] = acc[k] || [];
        if (!Array.isArray(acc[k])) {
          throw new Error(`merge: type mismatch. current value for ${k} is an array but existing value is not`);
        }
        acc[k] = obj[k].concat(acc[k]);
      } else {
        acc[k] = obj[k];
      }
    })

    return acc;
  }, {});
}

const OVERRIDES_RE = /(.*)\-overrides.json$/;

glob(path.join(__dirname, 'src', 'colors', '**.json')).then(jsonFiles => {
  return mkdirp(path.join(__dirname, 'dist', 'colors')).then(() =>
    Promise.all(jsonFiles.map(name => {
      if (OVERRIDES_RE.test(path.basename(name))) {
        return Promise.all([
          fs.readFile(name),
          fs.readFile(path.join(__dirname, 'src', 'colors', 'com.facebook.fds.json')),
        ]).then((args) => {
          const overrides = JSON.parse(args[0]);
          const fds = JSON.parse(args[1]);

          const big = merge(fds, overrides);
          const compiled = path.basename(name)
            .replace(
              /(.*)\-overrides.json$/,
              (_, part) => part + '.json'
            );

          return fs.writeFile(
            path.join(__dirname, 'dist', 'colors', compiled),
            JSON.stringify(big, null, 2)
          );
        })
      }

      return ncp(name, path.join(__dirname, 'dist', 'colors', path.basename(name)));
    }))
  );
})
