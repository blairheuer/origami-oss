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

#import <Model/DIdentifierMutableDictionary.h>

@class DEPatchInstance;
@class DEResourceInfo;
@class DEValue;
@protocol DEPatchMain;

struct DELibraryInstance {
  DEPatchInstance *instance;
  NSObject<DEPatchMain> *main;
  DIdentifierDictionary<DEValue *> *values;
  NSArray<DEResourceInfo *>
    *legacyResources; // TODO: When a main component is always used then we don't need this
};
