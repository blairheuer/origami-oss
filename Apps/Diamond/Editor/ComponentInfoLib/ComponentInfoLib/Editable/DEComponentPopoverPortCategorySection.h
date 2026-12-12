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
#import <ViewUtils/DEComponentDetailSection.h>

@class DEPortModel;

NS_ASSUME_NONNULL_BEGIN

@interface DEComponentPopoverPortCategorySection : DEComponentDetailSection

D_INIT_AND_NEW_UNAVAILABLE

@property (class, nonatomic, readonly) NSString *addPortWithCategoryActionIdentifier;
@property (class, nonatomic, readonly) NSString *deleteActionIdentifier;
@property (nonatomic, readonly) NSArray<DEPortModel *> *ports;
@property (nonatomic, assign) BOOL isInput;
@property (nonatomic, assign) BOOL isDefaultCategory;
@property (nonatomic, readonly) NSString *defaultPortName;

- (instancetype)initWithTitle:(NSString *)title
                      isInput:(BOOL)isInput
                        ports:(NSArray<DEPortModel *> *)ports
              defaultPortName:(NSString *)defaultPortName
            isDefaultCategory:(BOOL)isDefaultCategory;

@end

NS_ASSUME_NONNULL_END
