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

#import <Cocoa/Cocoa.h>
#import <OrigamiUICore/DEUIWithSizeConstraints.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEControl.h>

@protocol DEInspectorSoundViewDelegate;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEInspectorSoundView : DEControl <DEUIWithSizeConstraints>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frame NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

@property (nullable, nonatomic, copy) NSColor *borderColor;

@property (nullable, nonatomic, copy) NSColor *titleColor;

@property (nullable, nonatomic, copy) NSColor *tintColor;

@property (nonatomic, copy) NSString *title;

/**
 When set the control will show "Multiple"
 */
@property (nonatomic, assign) BOOL mixed;

@property (nullable, nonatomic, weak) id<DEInspectorSoundViewDelegate> delegate;

@end

@protocol DEInspectorSoundViewDelegate <NSObject>
- (NSDragOperation)dragOperatorForSoundView:(DEInspectorSoundView *)soundView;
- (BOOL)soundView:(DEInspectorSoundView *)soundView onPerformDragOperation:(id<NSDraggingInfo>)draggingInfo;
@end

NS_ASSUME_NONNULL_END
