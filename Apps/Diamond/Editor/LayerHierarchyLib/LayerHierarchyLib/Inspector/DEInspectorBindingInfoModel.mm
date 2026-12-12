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

#import "DEInspectorBindingInfoModel.h"

#import <vector>

#import <Model/DECanvasStateModel.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingsState.h>

@implementation DEInspectorBindingInfoModel {
  std::vector<BOOL> _componentBindingState;
}

- (instancetype)initWithBindingsByPortId:(DEInspectorBindingMap *)bindings
                           bindingsState:(DEPortBindingsState *)bindingsState
                             canvasState:(DECanvasStateModel *)canvasState
                             isDelegated:(BOOL)isDelegated
{
  self = [super init];
  if (!self) {
    return nil;
  }

  [self _invalidateBindings:bindings bindingsState:bindingsState canvasState:canvasState];
  _isDelegated = isDelegated;

  return self;
}

- (void)_invalidateBindings:(DEInspectorBindingMap *)bindings
              bindingsState:(DEPortBindingsState *)bindingsState
                canvasState:(DECanvasStateModel *)canvasState
{
  // Set our defaults to not be bound for any component
  _componentBindingState.clear();
  _componentBindingState.assign(DEMaxComponentCount, false);

  const DEIdentifier stateID = canvasState.stateID;

  // Pre-process our bindings so we can quickly answer information
  for (DEPortBindingModel *model in bindings.allValues) {
    if ([bindingsState binding:model hasActiveValueForWholePortInCanvasState:stateID]) {
      _isBoundToEntirePort = YES;
      _isBound |= YES;
    } else {
      for (NSUInteger i = 0; i < DEMaxComponentCount; i++) {
        if ([bindingsState binding:model hasActiveValueForComponent:i inCanvasState:stateID]) {
          _componentBindingState.at(i) = true;
          _isBound |= YES;
        }
      }
    }
  }
}

- (BOOL)isComponentBound:(NSUInteger)component
{
  return _componentBindingState[component];
}

@end
