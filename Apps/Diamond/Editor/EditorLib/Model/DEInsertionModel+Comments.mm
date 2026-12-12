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

#import "DEInsertionModel+Comments.h"

#import <Common/DPlatformDefines.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DECommentPatchViewLayout.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEStyle.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DELibraryInstance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEInsertionModel (Comments)

- (DEInsertionModel *)insertCommentAroundContentRect:(CGRect)contentRect
                                               title:(nullable NSString *)title
                                        patchLibrary:(DEPatchLibrary *)patchLibrary
                                          mainLookup:(id<DEMainLookup>)mainLookup
{
  DEPatchLibraryMain *const main = [patchLibrary defaultMainForPrototype:DEPatchPrototypeComment];
  DELibraryInstance libraryInstance = [main newUniqueInstance];
  DEPortModel *const sizePort = [libraryInstance.instance findInputPortWithTag:DECommentPortTagSize];
  if (!sizePort || !libraryInstance.instance.editorData) {
    DEReportMustFix(
      @"Couldn't find an appropriate comment patch (%@) %@.", DEPatchPrototypeComment, libraryInstance.instance);
    return self;
  }
  const CGRect outsetRect = DEEdgeInsetsInsetRect(contentRect, {.top = -3, .bottom = -1, .left = -2, .right = -2});
  libraryInstance.instance = [libraryInstance.instance modelWithPosition:outsetRect.origin];
  if (title.length > 0) {
    libraryInstance.instance = [libraryInstance.instance modelByChangingName:title];
  }
  DEInsertionModel *const inserted = [self insertInstanceFromLibrary:libraryInstance mainLookup:mainLookup];
  // A comment's Size counts half grid rows.
  const CGSize size = [DECommentPatchViewLayout roundCommentSize:{outsetRect.size.width, outsetRect.size.height * 2}];
  return [inserted addValues:@{
    @(sizePort.identifier) :
      [DEValue valueWithFloatVec2:{static_cast<float>(size.width), static_cast<float>(size.height)}]
  }];
}

- (DEInsertionModel *)insertCommentAroundGraphRect:(CGRect)graphRect
                                             title:(nullable NSString *)title
                                      patchLibrary:(DEPatchLibrary *)patchLibrary
                                        mainLookup:(id<DEMainLookup>)mainLookup
{
  const CGRect contentRect = {
    .origin = {graphRect.origin.x / DEGraphGrid.width, graphRect.origin.y / DEGraphGrid.height},
    .size = {graphRect.size.width / DEGraphGrid.width, graphRect.size.height / DEGraphGrid.height},
  };
  return [self insertCommentAroundContentRect:contentRect title:title patchLibrary:patchLibrary mainLookup:mainLookup];
}

@end

NS_ASSUME_NONNULL_END
