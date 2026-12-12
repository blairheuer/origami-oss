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
#import <DYLayout/DYLayout.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// Control that creates a simple label (non editable text field)
/// It also supports links via attributed string.
@interface DYLabel : DEView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE
- (instancetype)initWithAttributedString:(NSAttributedString *)str NS_DESIGNATED_INITIALIZER;

@property (nonatomic, strong) NSAttributedString *attributedString;
@property (nonatomic, assign) BOOL enableTruncation;
@property (nonatomic, assign) BOOL enableSelection;
@property (nonatomic, assign) NSUInteger maxNumberOfLines;
@property (nonatomic, assign) BOOL useSingleLineMode;
@property (nonatomic, assign) NSLineBreakMode lineBreakMode;

+ (NSParagraphStyle *)centeredParagraph;

- (CGSize)sizeThatFits:(CGSize)size;

@end

NS_ASSUME_NONNULL_END
