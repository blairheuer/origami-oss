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

NS_ASSUME_NONNULL_BEGIN

/**
 Helper class for TextFieldCells for centering the text vertically with padding and a adding nice hairline border
 */
@interface DEFormBorderedTextFieldCellHelper : NSObject

+ (CGRect)rectForRect:(CGRect)rect withFont:(NSFont *)font;
+ (CGRect)rectForRect:(CGRect)rect withFont:(NSFont *)font verticalPadding:(CGFloat)verticalPadding;
+ (void)drawCustomHairlineInView:(NSView *)controlView;

@end

NS_ASSUME_NONNULL_END
