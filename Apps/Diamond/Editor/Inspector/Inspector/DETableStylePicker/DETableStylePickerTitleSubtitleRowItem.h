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
#import <Utils/DDefines.h>

@interface DETableStylePickerTitleSubtitleRowItem : NSCollectionViewItem

- (instancetype)init NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithNibName:(nullable NSNibName)nibNameOrNil
                         bundle:(nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;
D_INIT_WITH_CODER_UNAVAILABLE

@property (nonatomic, copy) NSAttributedString *attributedTitle;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, assign) BOOL hovered;
@property (nonatomic, strong) NSImage *image;

- (CGFloat)layoutAndReturnPreferredHeightForWidth:(CGFloat)width;

@end
