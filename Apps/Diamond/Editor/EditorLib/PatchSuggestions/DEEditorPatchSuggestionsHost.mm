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

#import "DEEditorPatchSuggestionsHost.h"

#import <Model/DEPatchModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValueType.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEEditor.h"
#import "DEModelController.h"
#import "DEPatchLibrary.h"
#import "DEPatchLibraryInfo.h"
#import "DEPatchLibraryMain.h"
#import "DEPatchTypeVarianceManager.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEEditorPatchSuggestionsHost {
  DEEditor *_editor;
}

- (instancetype)initWithEditor:(DEEditor *)editor
{
  self = [super init];
  if (self) {
    _editor = editor;
  }
  return self;
}

- (nullable DEPatchContainer *)currentContainer
{
  return _editor.currentContainer;
}

- (id<DEPatchTypeVarianceResolver>)typeVarianceResolver
{
  return _editor.modelController.typeVarianceManager;
}

- (nullable DEPatchLibraryMain *)mainForPrototype:(NSString *)prototype
                                         typeInfo:(nullable DETypeInfo *)typeInfo
                                          library:(DEPatchLibrary *)library
{
  if (!typeInfo) {
    return [library variantPatchForPrototype:prototype withPortType:DEValueType {}];
  }
  return [library variantPatchForPrototype:prototype withPortType:typeInfo.type preferPortSubtype:typeInfo.subtype];
}

- (NSString *)nameOfMain:(DEPatchLibraryMain *)main
{
  return main.libraryInfo.name;
}

- (NSString *)prototypeOfMain:(DEPatchLibraryMain *)main
{
  return main.libraryInfo.prototype;
}

- (nullable NSString *)nameOfInputPortWithTag:(NSUInteger)tag onMain:(DEPatchLibraryMain *)main
{
  return
    [main.main.inputs de_firstObjectPassingTest:^BOOL(DEPortModel *obj, NSUInteger idx, BOOL *stop) {
      return obj.tag == tag;
    }].name;
}

@end

NS_ASSUME_NONNULL_END
