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

#import <AppKit/AppKit.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DEModelController;
@class DEPatchContainer;
@class DEPatchEditorView;
@class DEPortModel;
@class DEResourceManager;
@class DEValue;
@class DEValueFormatter;
@class DEValueInspectorViewController;

@interface DEValueInspectorPopoverController : NSViewController

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDelegate:(DEPatchEditorView *)delegate
                         patchId:(DEIdentifier)patchId
                       portModel:(DEPortModel *)portModel
                          values:(NSArray<DEValue *> *)values
                 modelController:(DEModelController *)modelController
                 resourceManager:(DEResourceManager *)resourceManager
                  valueFormatter:(DEValueFormatter *)valueFormatter
                       container:(DEPatchContainer *)container
               selectedLoopIndex:(NSUInteger)selectedLoopIndex
                   isLoopedValue:(BOOL)isLoopedValue
                         isInput:(BOOL)isInput NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_NIB_NAME_UNAVAILABLE

/// Returns the detachable window for the given popover bounds. Will set the inspector view controller, if needed.
+ (NSWindow *)detachableWindowForPopover:(NSPopover *)popover;

@property (nonatomic) DEIdentifier patchId;

- (void)setDictionaryPortId:(DEIdentifier)portId;
- (DEIdentifier)dictionaryPortId;
- (NSPopover *)popover;
- (BOOL)popoverShown;
- (void)setValues:(NSArray *)values;
- (void)hideValueInspector;
- (void)showValueInspector:(DEPatchEditorView *)delegate;
- (void)showRelativeToRect:(CGRect)rect ofView:(NSView *)view preferredEdge:(NSRectEdge)edge;
- (void)closePopover;

@property (nonatomic, strong) DEValueInspectorViewController *valueInspector;

@end
