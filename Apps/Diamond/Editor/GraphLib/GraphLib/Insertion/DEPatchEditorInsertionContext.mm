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

#import "DEPatchEditorInsertionContext.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

static NSUInteger DEHashObject(id object)
{
  return [object hash];
}

@implementation DEPatchEditorInsertionContext

- (instancetype)initWithFocus:(DEEditorFocus *)focus
                            modelController:(DEModelController *)modelController
                               patchLibrary:(DEPatchLibrary *)patchLibrary
                          portValuesManager:(DEPortValuesManager *)portValuesManager
                     wirelessBroadcastState:(DEWirelessBroadcastState *)wirelessBroadcastState
  preventInsertionBetweenExistingConnection:(BOOL)preventInsertionBetweenExistingConnection
{
  DEReportMustFixIfNil(focus, @"Expected `focus` to be non-nil");
  DEReportMustFixIfNil(modelController, @"Expected `modelController` to be non-nil");
  DEReportMustFixIfNil(patchLibrary, @"Expected `patchLibrary` to be non-nil");
  DEReportMustFixIfNil(portValuesManager, @"Expected `portValuesManager` to be non-nil");
  DEReportMustFixIfNil(wirelessBroadcastState, @"Expected `wirelessBroadcastState` to be non-nil");
  self = [super init];
  if (self) {
    _focus = focus;
    _modelController = modelController;
    _patchLibrary = patchLibrary;
    _portValuesManager = portValuesManager;
    _wirelessBroadcastState = wirelessBroadcastState;
    _preventInsertionBetweenExistingConnection = preventInsertionBetweenExistingConnection;
  }
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEPatchEditorInsertionContext class]]) {
    return NO;
  }
  DEPatchEditorInsertionContext *other = object;
  return DEModelObjectsEqual(_focus, other->_focus) && DEModelObjectsEqual(_modelController, other->_modelController) &&
    DEModelObjectsEqual(_patchLibrary, other->_patchLibrary) &&
    DEModelObjectsEqual(_portValuesManager, other->_portValuesManager) &&
    DEModelObjectsEqual(_wirelessBroadcastState, other->_wirelessBroadcastState) &&
    _preventInsertionBetweenExistingConnection == other->_preventInsertionBetweenExistingConnection;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEHashObject(_focus));
  hash = DEModelHashCombine(hash, DEHashObject(_modelController));
  hash = DEModelHashCombine(hash, DEHashObject(_patchLibrary));
  hash = DEModelHashCombine(hash, DEHashObject(_portValuesManager));
  hash = DEModelHashCombine(hash, DEHashObject(_wirelessBroadcastState));
  return DEModelHashCombine(hash, _preventInsertionBetweenExistingConnection);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t focus: %@; \n\t modelController: %@; \n\t patchLibrary: %@; \n\t portValuesManager: %@; \n\t wirelessBroadcastState: %@; \n\t preventInsertionBetweenExistingConnection: %d; \n",
      [super description],
      _focus,
      _modelController,
      _patchLibrary,
      _portValuesManager,
      _wirelessBroadcastState,
      _preventInsertionBetweenExistingConnection];
}

@end

NS_ASSUME_NONNULL_END
