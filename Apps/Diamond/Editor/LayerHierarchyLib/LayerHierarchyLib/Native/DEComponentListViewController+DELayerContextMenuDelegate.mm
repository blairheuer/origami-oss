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

#import "DEComponentListViewController+DELayerContextMenuDelegate.h"

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wprotocol"
#pragma clang diagnostic ignored "-Wincomplete-implementation"

@implementation DEComponentListViewController (DELayerContextMenuDelegate)

- (NSMethodSignature *)methodSignatureForSelector:(SEL)aSelector
{
  NSMethodSignature *signature = [super methodSignatureForSelector:aSelector];
  if (!signature) {
    signature = [[(NSObject *)self.layerContextMenuDelegate class] instanceMethodSignatureForSelector:aSelector];
  }
  return signature;
}

- (void)forwardInvocation:(NSInvocation *)anInvocation
{
  if ([(NSObject *)self.layerContextMenuDelegate respondsToSelector:anInvocation.selector]) {
    [anInvocation invokeWithTarget:self.layerContextMenuDelegate];
  } else {
    [super forwardInvocation:anInvocation];
  }
}

@end

#pragma clang diagnostic pop
