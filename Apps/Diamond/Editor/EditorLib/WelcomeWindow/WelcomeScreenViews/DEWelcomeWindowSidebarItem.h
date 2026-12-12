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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEWelcomeWindowSidebarItemTemplateMatchHandler)(NSImage *icon,
                                                               NSString *title,
                                                               NSString *subtitle,
                                                               NSString *key);
typedef void (^DEWelcomeWindowSidebarItemFileMatchHandler)(NSImage *icon,
                                                           NSString *title,
                                                           NSString *subtitle,
                                                           NSURL *url);
typedef void (^DEWelcomeWindowSidebarItemTabMatchHandler)(NSImage *icon,
                                                          NSString *title,
                                                          NSInteger index,
                                                          BOOL current);

D_FINAL_CLASS
@interface DEWelcomeWindowSidebarItem : NSObject <NSCopying>

+ (instancetype)fileWithIcon:(NSImage *)icon
                       title:(NSString *)title
                    subtitle:(NSString *)subtitle
                         url:(NSURL *)url NS_SWIFT_NAME(file(icon:title:subtitle:url:));

+ (instancetype)tabWithIcon:(NSImage *)icon
                      title:(NSString *)title
                      index:(NSInteger)index
                    current:(BOOL)current NS_SWIFT_NAME(tab(icon:title:index:current:));

+ (instancetype)templateWithIcon:(NSImage *)icon
                           title:(NSString *)title
                        subtitle:(NSString *)subtitle
                             key:(NSString *)key NS_SWIFT_NAME(template(icon:title:subtitle:key:));

D_INIT_AND_NEW_UNAVAILABLE

- (void)matchTemplate:(nullable NS_NOESCAPE DEWelcomeWindowSidebarItemTemplateMatchHandler)templateMatchHandler
                 file:(nullable NS_NOESCAPE DEWelcomeWindowSidebarItemFileMatchHandler)fileMatchHandler
                  tab:(nullable NS_NOESCAPE DEWelcomeWindowSidebarItemTabMatchHandler)tabMatchHandler
  NS_SWIFT_NAME(match(template:file:tab:));

@end

NS_ASSUME_NONNULL_END
