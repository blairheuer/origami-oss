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

#import "DEDebugCreateComponentLibraryMakerCommand.h"

#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel.h>
#import <ComponentStoreManager/DEComponentStoreManager.h>
#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <ComponentStoreModel/DEComponentStoreLibrary.h>
#import <ComponentStoreModel/DEComponentStoreLibraryVersion.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DESystemLookup.h>
#import <Model/DComponentReference+Mutations.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DEComponentAndValues+Utils.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <PatchLibraryCore/DEPatchLibrarySource.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSEnumerator+DAdditions.h>
#import <Utils/NSURL+TempDirectory.h>

@implementation DEDebugCreateComponentLibraryMakerCommand {
  NSString *_systemID;

  DDebugCommandMenu *_componentLibraryMenu;
  NSDictionary<DEPatchLibrarySource *, NSSet<DEPatchLibraryMain *> *> *_allLibrarySourcesAndComponents;
  NSDictionary<DEPatchLibrarySource *, DESystemInfoModel *> *_librarySourceToSystemInfo;
  NSArray<DEPatchLibrarySource *> *_orderedSources;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  auto *const definition = [DDebugCommandDefinition
    definitionWithInvocationCommand:@"create-component-library-maker"
                               type:DDebugCommandTypeDocument
                        description:@"Creates a component library maker from an installed component library."];

  [definition addArgumentWithType:DDebugArgumentTypeString
                             name:@"identifier"
                        shortName:@"i"
                         optional:YES
                      description:@"Specify the component library system identifier to use."];

  return definition;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  return DDebugCommandActionTerminate;
}

- (DDebugCommandAction)readInput:(NSString *)input
                         context:(id<DDebugExecutionContext>)context
                          output:(id<DDebugConsoleOutput>)output
{
  if (![_componentLibraryMenu handleMenuWithInput:input output:output]) {
    [_componentLibraryMenu showMenuWithOutput:output];
    return DDebugCommandActionWaitForTextInput;
  }

  return DDebugCommandActionContinue;
}

- (void)_componentLibrarySelected:(DDebugCommandMenuItem *)item
{
  const NSUInteger index = [_componentLibraryMenu indexOfMenuItem:item];
  if (index == NSNotFound || index >= _orderedSources.count) {
    return;
  }

  auto *const source = _orderedSources[index];
  if (!source) {
    return;
  }

  auto *const info = _librarySourceToSystemInfo[source];
  if (!info) {
    return;
  }

  _systemID = info.systemID;
}


@end
