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

#import <DYLayout/DYEnums.h>
#import <DYLayout/DYTypes.h>
#import <yoga/Yoga.h>

@class DYContainer;
@class DYNode;

NS_ASSUME_NONNULL_BEGIN

/// This method returns a Yoga hierarchy out of a DYNode hierarchy.
struct YGNode *
convertDYNodeToYoga(__kindof DYNode *layer, DYContainer *_Nullable parent, const BOOL isLastChild, YGConfigRef config);

/// Updates all the managed DYViews from a solved Yoga hierarchy.
void updateViewFramesFromYoga(struct YGNode *yogaNode, CGSize parentSize);

/// This method updates whether a view is hidden from the DYNode.
void updateViewHiddenFromDYNodes(__kindof DYNode *layer);

#pragma mark - Anchor Utils

CGPoint anchorPointFromAlignment(DYAlignment alignment);

#pragma mark - Type Utils

BOOL DYFloatEquals(const DYFloat, const DYFloat);

NS_ASSUME_NONNULL_END
