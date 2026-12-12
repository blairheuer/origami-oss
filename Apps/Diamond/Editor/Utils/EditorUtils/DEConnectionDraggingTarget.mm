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

#import "DEConnectionDraggingTarget.h"

#import <Model/NSNumber+DEIdentifier.h>

@implementation DEConnectionDraggingTarget

+ (instancetype)targetWithResponder:(DEEditorResponder)responder
                              ports:(NSArray<NSNumber *> *)ports
                              patch:(DEIdentifier)patch
                          component:(NSUInteger)component
{
  DEConnectionDraggingTarget *t = [[self alloc] init];
  if (!t) {
    return nil;
  }

  t->_responder = responder;
  t->_ports = [ports copy];
  t->_patch = patch;
  t->_component = component;

  return t;
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }

  return [object isKindOfClass:[DEConnectionDraggingTarget class]] && [self isEqualToConnectionDraggingTarget:object];
}

- (BOOL)isEqualToConnectionDraggingTarget:(DEConnectionDraggingTarget *)other
{
  if (other == self) {
    return YES;
  }

  return other && _responder == other->_responder && _patch == other->_patch &&
    (_ports == other->_ports || [_ports isEqualToArray:other->_ports]) && _component == other->_component;
}

- (DEIdentifier)singleSelectionPort
{
  return _ports.firstObject.deIdentifierValue;
}

- (NSString *)description
{
  NSString *where = NSStringFromDEEditorResponder(_responder);
  return [NSString stringWithFormat:@"<ports:%@ component:%llu patch:%llu in %@>",
                                    _ports,
                                    (uint64_t)_component,
                                    (uint64_t)_patch,
                                    where];
}

@end
