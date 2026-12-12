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

#import "DRRendererFactory.h"

#import <objc/runtime.h>

#import <DEReportObjC/DEReportObjC.h>
#import <Renderer/DREvaluator.h>
#import <Renderer/DRRenderer.h>
#import <Renderer/DRRendererEngineBridge.h>
#import <Renderer/DRViewRenderer.h>
#import <RendererBase/DRMediaManager.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DRRendererFactory

+ (void)createRendererOfClass:(Class)c
                withEvaluator:(DREvaluator *)evaluator
                   completion:(void (^)(DRRenderer *_Nullable renderer))completionBlock
{
  // Validate the base class inherits from DRRenderer, otherwise return nil.
  Class superClass = class_getSuperclass(c);
  if (superClass != DRRenderer.class) {
    DEReportMustFix(@"%@ does not inherit directly from DRRenderer, but it should.", NSStringFromClass(c));
    completionBlock(nil);
    return;
  }

  DRRenderer *renderer = [[c alloc] init];

  // This is gross!
  // But I want to avoid people initializing the Renderer in any other way that is not via this factory method.
  // And we need to initialize this read-only property.
  Ivar ivar = class_getInstanceVariable([DRRenderer class], "_evaluator");
  if (ivar == nil) {
    DEReportMustFix(@"DRRenderer does not have instance variable _evaluator to set evaluator.");
    completionBlock(nil);
    return;
  }
  object_setIvar(renderer, ivar, evaluator);

  // Keep a strong reference to renderer for this callback, which it clears when done.
  {
    __block DRRenderer *requestConfigWithCompletionRenderer = renderer;
    [evaluator.rendererEngineBridge requestConfigWithCompletion:^(NSURL *_Nullable cacheDirectoryURL) {
      if (cacheDirectoryURL) {
        requestConfigWithCompletionRenderer.mediaManager.cacheDirectoryURL = cacheDirectoryURL;
      }
      requestConfigWithCompletionRenderer = nil;
    }];
  }

  // Keep a strong reference to renderer for this callback, which it clears when done.
  {
    __block DRRenderer *readinessCompletionHandlerRenderer = renderer;
    renderer.readinessCompletionHandler = ^void() {
      completionBlock(readinessCompletionHandlerRenderer);
      readinessCompletionHandlerRenderer = nil;
    };
  }
}

+ (Class)preferredRendererClass
{
  return DRViewRenderer.class;
}

@end

NS_ASSUME_NONNULL_END
