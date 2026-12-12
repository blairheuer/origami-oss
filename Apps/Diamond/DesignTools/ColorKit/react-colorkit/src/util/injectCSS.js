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

export default function injectCSS(styleTagID, cssContent) {
  // a la aphrodite: https://github.com/Khan/aphrodite/blob/8f2e11f2443fe56a48399eb67e19965ded9cdc8f/src/inject.js
  const sheet = document.getElementById(styleTagID);
  const head = document.head || document.getElementsByTagName('head')[0];

  if (!sheet) {
    const styleTag = document.createElement('style');
    styleTag.id = styleTagID;
    styleTag.type = 'text/css';
    styleTag.appendChild(document.createTextNode(cssContent));
    head.appendChild(styleTag);
  }
}
