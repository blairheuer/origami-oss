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

#import "DEInsertionModelChangeProcessors.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorModel/DEInsertionModelChangeProcessor.h>
#import <Model/DEPatchModel.h>
#import <Utils/NSDictionary+DAdditions.h>

@implementation DEInsertionModelChangeProcessors {
  DEInsertionModelChangeProcessor *_rootChangeProcessor;
  NSMutableDictionary<NSString *, DEInsertionModelChangeProcessor *> *_documentComponentsChangeProcessors;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _rootChangeProcessor = [DEInsertionModelChangeProcessor new];
    _documentComponentsChangeProcessors = [NSMutableDictionary dictionary];
  }
  return self;
}

- (DEInsertionModelChangeProcessor *)changeProcessorForPatchContainer:(DEPatchContainer *)patchContainer
{
  DEInsertionModelChangeProcessor *changeProcessor = nil;
  if (patchContainer.isRoot) {
    changeProcessor = _rootChangeProcessor;
  } else {
    changeProcessor = _documentComponentsChangeProcessors[patchContainer.prototype];
    if (!changeProcessor) {
      DEReportWarning(@"Document component %@ does not have a change processor and it should.", patchContainer);
      changeProcessor = [DEInsertionModelChangeProcessor new];
      _documentComponentsChangeProcessors[patchContainer.prototype] = changeProcessor;
    }
  }
  return changeProcessor;
}

- (BOOL)registerInitialRoot:(DERoot *)root
{
  return [_rootChangeProcessor processNextRootPatch:root diff:nil];
}

- (BOOL)registerDocumentComponents:(NSDictionary<NSString *, DEComponent *> *)documentComponents
{
  __block BOOL allValid = YES;
  auto appendDocumentComponentsProcessors =
    [documentComponents mapObjects:^id(NSString *key, DEComponent *obj, BOOL *stop) {
      auto changeProcessor = [DEInsertionModelChangeProcessor new];
      const BOOL valid = [changeProcessor processNextRootPatch:obj diff:nil];
      DECReportMustFixIfNot(valid, @"The document component %@ was invalid (usually this is duplicate IDs)", obj);
      allValid = valid && allValid;
      return changeProcessor;
    }];

  [_documentComponentsChangeProcessors addEntriesFromDictionary:appendDocumentComponentsProcessors];
  return allValid;
}

- (void)unregisterDocumentComponents:(NSArray<NSString *> *)componentsPrototypes
{
  [_documentComponentsChangeProcessors removeObjectsForKeys:componentsPrototypes];
}

@end
