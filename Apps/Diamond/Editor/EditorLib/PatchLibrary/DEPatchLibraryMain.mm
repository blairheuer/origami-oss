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

#import "DEPatchLibraryMain.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EngineBridge/DEBuiltinLibrary.h>
#import <Model/DEComponentUpgradeResult.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchAndValuesModel+Mutations.h>
#import <Model/DEPatchContainerValidator.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <ModelSupport/DEModelHash.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchLibraryMain ()
@property (nonatomic, readonly, copy) DIdentifierDictionary<DEValue *> *instanceOverrideValues;
@end

@implementation DEPatchLibraryMain

- (instancetype)initWithDocumentComponent:(DEComponentAndValues *)documentComponent
{
  return [self initWithMain:documentComponent
     instanceOverrideValues:[DIdentifierDictionary new]
                libraryInfo:[DEPatchLibraryInfo infoForPatch:documentComponent
                                                    metadata:@{}
                                                  fromSource:nil
                                             specialBehavior:DEPatchLibraryInfoSpecialBehavior::None]];
}

- (instancetype)initWithBuiltin:(DEBuiltin *)builtin
         instanceOverrideValues:(DIdentifierDictionary<DEValue *> *)instanceOverrideValues
                    libraryInfo:(DEPatchLibraryInfo *)libraryInfo
{
  return [self initWithMain:builtin instanceOverrideValues:instanceOverrideValues libraryInfo:libraryInfo];
}

- (instancetype)initWithSystemComponent:(DEExternalComponent *)systemComponent fromSource:(DEPatchLibrarySource *)source
{
  return [self initWithMain:[self _removeUnlinkedPrototype:systemComponent]
     instanceOverrideValues:[DIdentifierDictionary new]
                libraryInfo:[DEPatchLibraryInfo infoForPatch:systemComponent
                                                    metadata:@{}
                                                  fromSource:source
                                             specialBehavior:DEPatchLibraryInfoSpecialBehavior::None]];
}

- (instancetype)initWithMain:(nullable id<DEPatchMain>)main
      instanceOverrideValues:(DIdentifierDictionary<DEValue *> *)instanceOverrideValues
                 libraryInfo:(DEPatchLibraryInfo *)libraryInfo
{
  DEReportMustFixIfNil(instanceOverrideValues, @"Expected `instanceOverrideValues` to be non-nil");
  DEReportMustFixIfNil(libraryInfo, @"Expected `libraryInfo` to be non-nil");
  self = [super init];
  if (self) {
    _main = main;
    _instanceOverrideValues = [instanceOverrideValues copy];
    _libraryInfo = libraryInfo;
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEPatchLibraryMain class]]) {
    return NO;
  }
  DEPatchLibraryMain *other = object;
  return DEModelObjectsEqual(_main, other->_main) &&
    DEModelObjectsEqual(_instanceOverrideValues, other->_instanceOverrideValues) &&
    DEModelObjectsEqual(_libraryInfo, other->_libraryInfo);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _main.hash);
  hash = DEModelHashCombine(hash, _instanceOverrideValues.hash);
  return DEModelHashCombine(hash, _libraryInfo.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t main: %@; \n\t instanceOverrideValues: %@; \n\t libraryInfo: %@; \n",
                                    [super description],
                                    _main,
                                    _instanceOverrideValues,
                                    _libraryInfo];
}

- (instancetype)copyByAddingOverrideValues:(DIdentifierDictionary<DEValue *> *)overrideValues
{
  if (overrideValues.count == 0) {
    return self;
  }
  return [self copyByAddingOverrideValues:overrideValues libraryInfo:self.libraryInfo];
}

- (instancetype)copyByAddingOverrideValues:(DIdentifierDictionary<DEValue *> *)overrideValues
                               libraryInfo:(DEPatchLibraryInfo *)libraryInfo
{
  DIdentifierMutableDictionary<DEValue *> *combinedValues =
    [DIdentifierMutableDictionary mutableCopyOf:_instanceOverrideValues];
  [combinedValues addEntriesFrom:overrideValues];

  return [[self.class alloc] initWithMain:_main
                   instanceOverrideValues:combinedValues.immutableCopy
                              libraryInfo:libraryInfo];
}

- (DELibraryInstance)newUniqueInstance
{
  return [self _newInstanceWithID:DEIdentifierCreate() usingOverrides:YES];
}

- (DELibraryInstance)newUniqueInstanceWithoutOverrides
{
  return [self _newInstanceWithID:DEIdentifierCreate() usingOverrides:NO];
}

- (DELibraryInstance)newInstanceWithID:(DEIdentifier)instanceID
{
  return [self _newInstanceWithID:instanceID usingOverrides:YES];
}

- (DELibraryInstance)_newInstanceWithID:(DEIdentifier)instanceID usingOverrides:(BOOL)usingOverrides
{
  auto main = _main;
  DEPatchInstance *instance = [main newInstanceWithIdentifier:instanceID];
  if (self.libraryInfo.name.length > 0) {
    instance = [instance modelByChangingName:self.libraryInfo.name];
  }

  DIdentifierDictionary<DEValue *> *instanceValues = [_main staticValuesForInstance:instanceID];
  if (usingOverrides && _instanceOverrideValues.count > 0) {
    // We need to take the values by tag and set them on the instances
    DIdentifierMutableDictionary<DEValue *> *mutableInstanceValues =
      [DIdentifierMutableDictionary mutableCopyOf:instanceValues];

    [_instanceOverrideValues enumerateObjects:^(DEIdentifier portTag, DEValue *value, BOOL *_Nonnull stop) {
      DEIdentifier instancePortID = [instance inputPortIDForTag:portTag];
      if (instancePortID != DEIdentifierInvalid) {
        mutableInstanceValues[instancePortID] = value;
      }
    }];

    instanceValues = mutableInstanceValues.immutableCopy;
  }

  return {.instance = instance, .main = main, .values = instanceValues};
}

- (NSArray<NSString *> *)replaceableBuiltins
{
  return _main.replaceableBuiltins;
}

- (nullable DEExternalComponent *)externalComponent
{
  return DESafeCastToClass(_main, DEExternalComponent);
}

- (DEExternalComponent *)_removeUnlinkedPrototype:(DEExternalComponent *)externalComponent
{
  DEExternalComponent *updated = externalComponent;

  // Update patch
  {
    DEComponentAndValues *main = updated.container;
    DEComponent *container = main.component;
    // Update editor data
    {
      DEPatchEditorData *updatedEditorData = container.editorData;

      // Make sure we do not keep an unlinked prototype since this is from the library.
      updatedEditorData = [updatedEditorData withUnlinkedCleared];

      container = [container modelByApplyingEditorData:updatedEditorData];
      main = [[DEComponentAndValues alloc] initWithMain:container
                                           staticValues:main.staticValues
                                              resources:main.resources];
    }

    updated = [[DEExternalComponent alloc] initWithContainer:main
                                          directDependencies:externalComponent.directDependencies];
  }

  return updated;
}

@end

NS_ASSUME_NONNULL_END
