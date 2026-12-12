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

#import <DEView/DEView.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DESizable.h>

D_FINAL_CLASS
@interface DEInspectorAutocompleteCellView : DEView <DESizable>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame
                        title:(NSString *)title
                     subtitle:(NSString *)subtitle
                     iconName:(NSString *)iconName NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_FRAME_UNAVAILABLE

@property (class, nonatomic, readonly) CGFloat defaultCellHeight;

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *iconName;

@end
