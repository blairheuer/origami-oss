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

#import <EditorLib/DEValueInspectorView.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DEModelController;
@class DEPatchContainer;
@class DEPortModel;
@class DEResourceManager;
@class DETypeInfo;
@class DEValue;
@class DEValueFormatter;

@protocol DEValueInspectorViewControllerDelegate;

@interface DEValueInspectorViewController : NSViewController <DEValueInspectorViewDelegate>

D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)copyForDetachedWindow;

@property (nonatomic, weak) id<DEValueInspectorViewControllerDelegate> delegate;
@property (nonatomic, weak) NSPopover *popover;

@property (nonatomic, assign) DEIdentifier patchId;
@property (nonatomic, strong) DEPortModel *portModel;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) DEIdentifier dictionaryPortId;
@property (nonatomic, assign) NSUInteger selectedLoopIndex;
@property (nonatomic, copy) DETypeInfo *typeInfo;
@property (nonatomic, copy) NSArray<DEValue *> *values;
@property (nonatomic, strong) DEValue *value;
@property (nonatomic, strong) DEPatchContainer *currentContainer;
@property (nonatomic, strong) DEModelController *modelController;
@property (nonatomic, strong) DEResourceManager *resourceManager;
@property (nonatomic, strong) DEValueFormatter *valueFormatter;
@property (nonatomic) BOOL isLoopedValue;
@property (nonatomic) BOOL isInput;
@property (nonatomic) BOOL isDetaching;

- (void)updateForDetachedWindow;
- (void)closeDetachedWindow;

@end

@protocol DEValueInspectorViewControllerDelegate <NSObject>

- (void)valueInspector:(DEValueInspectorViewController *)controller
  changeSelectedLoopIndex:(NSUInteger)selectedLoopIndex;
- (void)bouncePatchWithIdentifier:(DEIdentifier)patchID;

@end
