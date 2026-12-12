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

#import <Utils/DDefines.h>
#import <ViewUtils/DEButton.h>
#import <ViewUtils/DESizable.h>

/**
 Typically, buttons don't select themselves, you do that in response to actions.
 This one will autoselect/deselect itself for arrow-key events though. In doing so it
 sends actions for DEControlEventValueChanged.
 */
NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEInspectorArrowView : DEButton <DESizable>

D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frame NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
