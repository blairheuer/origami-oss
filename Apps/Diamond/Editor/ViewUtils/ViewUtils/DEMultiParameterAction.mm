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

#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>
#import <ViewUtils/DEMultiParameterAction.h>

@interface _DEActionProxy : NSObject
+ (instancetype)proxyForObject:(id)object;
@end

@implementation _DEActionProxy {
  __weak id _object;
}

+ (instancetype)proxyForObject:(id)object
{
  _DEActionProxy *slef = [_DEActionProxy alloc];
  slef->_object = object;

  return slef;
}

- (id)forwardingTargetForSelector:(SEL)aSelector
{
  if ([_object respondsToSelector:@selector(targetForAction:withSender:)]) {
    id responder = [_object targetForAction:aSelector withSender:_object];
    // This will search the responder chain for anything that responds to this
    // selector. If none are found it will return nil, which means this object
    // (_DEActionProxy) will receive the message.
    return [responder targetForAction:aSelector withSender:responder];
  }
  return nil;
}

- (void)_doNothingMethodUsedForMethodSignature
{
}

- (NSMethodSignature *)methodSignatureForSelector:(SEL)selector
{
  // This is only called when we've returned nil from forwardingTargetForSelector, which means
  // we haven't found an object that can handle the method. We return a non-nil method signature
  // here so that the system will call forwardInvocation: and we can catch the error without
  // crashing.
  return [super methodSignatureForSelector:@selector(_doNothingMethodUsedForMethodSignature)];
}

- (void)forwardInvocation:(NSInvocation *)anInvocation
{
  // Get a list of all receivers in the responder chain
  id nextInChain = _object;
  NSMutableString *classesInResponderChain = [NSMutableString string];
  while (nextInChain != nil) {
    [classesInResponderChain appendString:NSStringFromClass([nextInChain class])];
    [classesInResponderChain appendString:@" "];

    if ([nextInChain respondsToSelector:@selector(nextResponder)]) {
      nextInChain = [nextInChain nextResponder];
    } else {
      break;
    }
  }
  NSString *unrecognizedSelectorName = NSStringFromSelector(anInvocation.selector);
  // First log a more verbose message
  DLogWarn(@"No receiver for de_sendAction method %@. The responder chain has the classes %@",
           unrecognizedSelectorName,
           classesInResponderChain);
  // Note that if you are getting this error you can either:
  // A: Spend a bunch of time fixing the responder chain
  // B: Help remove magic from the codebase and replace de_sendAction with a delegate
  DEReportMustFix(@"No receiver for de_sendAction method %@", unrecognizedSelectorName);
}

@end

@implementation NSObject (DEMultiParameterAction)

- (id)de_sendAction
{
  if ([self respondsToSelector:@selector(nextResponder)]) {
    id obj = [self performSelector:@selector(nextResponder)];
    return [_DEActionProxy proxyForObject:obj];
  }
  DEReportMustFix(@"Every time you call de_sendAction with no nextResponder in sight bunny dies");
  return nil;
}

@end

@implementation NSResponder (DEMultiParameterAction)
- (id)targetForAction:(SEL)action withSender:(id)sender
{
  return [self respondsToSelector:action] ? self : [[self nextResponder] targetForAction:action withSender:sender];
}

@end
