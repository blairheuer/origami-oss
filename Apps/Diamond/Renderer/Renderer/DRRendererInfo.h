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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

@interface DRRendererInfo : NSObject <NSCopying>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithShowBrowserChrome:(BOOL)showBrowserChrome
                         enableBackButton:(BOOL)enableBackButton
                      enableForwardButton:(BOOL)enableForwardButton
                           addressBarText:(NSString *)addressBarText;

@property (nonatomic, readonly, copy) NSString *addressBarText;

@property (nonatomic, readonly, assign) BOOL showBrowserChrome;
@property (nonatomic, readonly, assign) BOOL enableBackButton;
@property (nonatomic, readonly, assign) BOOL enableForwardButton;

@end
