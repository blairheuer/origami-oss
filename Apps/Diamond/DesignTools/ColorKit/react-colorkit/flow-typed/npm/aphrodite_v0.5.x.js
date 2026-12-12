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

// flow-typed signature: a64cf90baeb3dca04068c4f24917df45
// flow-typed version: 7fc28637a1/aphrodite_v0.5.x/flow_>=v0.28.x

declare module 'aphrodite' {
  declare type DehydratedServerContent = {
    html: string,
    css: {
      content: string,
      renderedClassNames: Array<string>,
    },
  };

  declare type SheetDefinition = {
    [key: string]: Object,
  };

  declare type StyleDefinition = {
    [key: string]: {
      _name: string,
      _definition: Object,
    }
  };

  declare export var css: (...definitions: StyleDefinition[]) => string;

  declare export var StyleSheetServer :{
    renderStatic(renderFunc: Function): DehydratedServerContent;
  };

  declare export var StyleSheet: {
    create(sheetDefinition: SheetDefinition): {
      [key: string]: StyleDefinition
    }
  };

  declare export var StyleSheetTestUtils: {
    suppressStyleInjection: () => void;
    clearBufferAndResumeStyleInjection: () => void;
  };
};
