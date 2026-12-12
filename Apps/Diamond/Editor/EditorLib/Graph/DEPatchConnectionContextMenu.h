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

#ifndef DE_DEPatchConnectionContextMenu_h
#define DE_DEPatchConnectionContextMenu_h

#import <Cocoa/Cocoa.h>
#import <Model/DEValueType.h>

@class DEConnectionDraggingTarget;
@protocol DEPatchConnectionContextMenuDelegate;

@interface DEPatchConnectionContextMenu : NSObject

+ (NSMenu *)menuForDraggingTarget:(DEConnectionDraggingTarget *)draggingTarget
                         delegate:(id<DEPatchConnectionContextMenuDelegate>)delegate;

@end

@protocol DEPatchConnectionContextMenuDelegate

- (void)contextMenuCreateLogicPatchForDraggingTarget:(DEConnectionDraggingTarget *)target
                                    withPrototypeKey:(NSString *)key;
- (void)contextMenuReplaceExistingConnectionForDraggingTarget:(DEConnectionDraggingTarget *)target;

@end
#endif // DE_DEPatchConnectionContextMenu_h
