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

#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYProgressIndicator.h>
#import <DYLayout/DYContainer.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Utils/DDefines.h>

@protocol DEValueInspectorViewDelegate;

@interface DEValueInspectorView : DYContainerView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) id<DEValueInspectorViewDelegate> delegate;

@property (nonatomic, readonly, assign) DEIdentifier dictionaryPortId;
@property (nonatomic, readonly) NSScrollView *scrollView;
@property (nonatomic, readonly) DYContainer *headerContainer;
@property (nonatomic, readonly) DYNode *progressIndicatorNode;
@property (nonatomic, readonly) DYProgressIndicator *progressIndicator;
@property (nonatomic) DYLabel *titleField;
@property (nonatomic) DYLabel *subtitleField;
@property (nonatomic) BOOL isLoopedValue;

- (void)setValueCount:(NSInteger)valueCount;

- (void)showTitleAndButton;

- (void)setName:(NSString *)name;

- (void)setType:(DEValueType)name andSubtype:(DEValueSubtype)subtype;

@end

@protocol DEValueInspectorViewDelegate <NSObject>

- (void)showPatch:(NSButton *)sender;
@property (nonatomic, assign) DEIdentifier dictionaryPortId;

@end
