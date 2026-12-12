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

#import "NSObject+CollectionProxy.h"

#import <objc/runtime.h>

#import <Foundation/Foundation.h>

@interface _FBCollectionProxy : NSProxy
+ (instancetype)proxyForProtocol:(Protocol *)protocol withArray:(id<NSFastEnumeration>)observers;
@end

@implementation _FBCollectionProxy {
  Protocol *_collectionType;
  id<NSFastEnumeration> _observers;
}

+ (instancetype)proxyForProtocol:(Protocol *)protocol withArray:(id<NSFastEnumeration>)observers
{
  _FBCollectionProxy *slef = [_FBCollectionProxy alloc];
  slef->_observers = observers;
  slef->_collectionType = protocol;
  return slef;
}

- (NSMethodSignature *)methodSignatureForSelector:(SEL)sel
{
  struct objc_method_description method = protocol_getMethodDescription(_collectionType, sel, YES, YES);
  return [NSMethodSignature signatureWithObjCTypes:method.types];
}

- (void)forwardInvocation:(NSInvocation *)invocation
{
  for (id ptr in _observers) {
    if (ptr && [ptr respondsToSelector:invocation.selector]) {
      invocation.target = ptr;
      [invocation invoke];
    }
  }
}

@end

@implementation NSObject (CollectionProxy)

- (id)proxyForProtocol:(Protocol *)protocol
{
  return [_FBCollectionProxy proxyForProtocol:protocol withArray:(id<NSFastEnumeration>)self];
}

@end
