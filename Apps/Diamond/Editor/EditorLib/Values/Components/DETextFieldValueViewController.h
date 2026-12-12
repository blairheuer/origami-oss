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

#import <EditorLib/DEPortValueViewController.h>

@class DETextFieldValueViewController;

@protocol DETextFieldValueViewControllerDelegate <NSObject>

- (void)updateSubportValue:(DEValue *)subportValue subport:(NSUInteger)subport;
- (void)updateSubportValueFromScrub:(DEValue *)subportValue subport:(NSUInteger)subport;

- (void)addExtendedViewController:(DETextFieldValueViewController *)viewController;
- (void)removeExtendedViewController;

@end

@interface DETextFieldValueViewController : DEPortValueViewController

@property (nonatomic, weak) id<DETextFieldValueViewControllerDelegate> subportDelegate;
@property (nonatomic, assign) NSUInteger componentIndex;
@property (nonatomic, assign) BOOL editable;

- (void)viewSizeDidUpdate:(CGSize)viewSize withStyle:(const DEPortValueComponentStylingAttributes &)style;

@end
