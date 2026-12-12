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
#import <EditorLib/DEEditorSurfaceViewController.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEEditorSurfaceDispatcher : NSObject

D_INIT_AND_NEW_UNAVAILABLE
+ (instancetype)dispatcherWithSurfaces:(NSArray<__kindof DEEditorSurfaceViewController *> *)surfaces;

- (void)notifySurfaces:(void (^)(__kindof DEEditorSurfaceViewController *controller))action
           withContext:(nullable id)context;

@property (nullable, nonatomic, copy) BOOL (^filter)
  (__kindof DEEditorSurfaceViewController *controller, id _Nullable context);

@end

NS_ASSUME_NONNULL_END
