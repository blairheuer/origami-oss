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

#import "DEComponentIndexPath.h"

@implementation DEComponentIndexPath

+ (instancetype)patch:(DEIdentifier)patch
{
  return [self responder:DEEditorResponderPatchEditor patch:patch port:DEIdentifierInvalid isInput:NO];
}

+ (instancetype)responder:(DEEditorResponder)responder
                    patch:(DEIdentifier)patch
                     port:(DEIdentifier)port
                  isInput:(BOOL)isInput
{
  return [self responder:responder patch:patch port:port subport:NSNotFound isInput:isInput];
}

+ (instancetype)responder:(DEEditorResponder)responder
                    patch:(DEIdentifier)patch
                     port:(DEIdentifier)port
                  subport:(NSUInteger)subport
                  isInput:(BOOL)isInput
{
  DEComponentIndexPath *c = [[self alloc] init];
  if (!c) {
    return nil;
  }

  c->_responder = responder;
  c->_patch = patch;
  c->_port = port;
  c->_subport = subport;
  c->_isInput = isInput;

  return c;
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:[DEComponentIndexPath class]] && [object isEqualToIndexPath:self];
}

- (BOOL)isEqualToIndexPath:(DEComponentIndexPath *)other
{
  if (other == self) {
    return YES;
  }

  return other && (_responder == other->_responder) && (_patch == other->_patch) && (_port == other->_port) &&
    (_subport == other->_subport) && (_isInput == other->_isInput);
}

- (NSString *)description
{
  NSString *subportDesc =
    _subport != NSNotFound ? [NSString stringWithFormat:@" subport: %lu", (unsigned long)_subport] : @"";
  return [NSString stringWithFormat:@"(res:%@ patch:%llu port:%llu%@)",
                                    NSStringFromDEEditorResponder(_responder),
                                    _patch,
                                    _port,
                                    subportDesc];
}

- (NSString *)debugDescription
{
  NSString *subportDesc =
    _subport != NSNotFound ? [NSString stringWithFormat:@" subport: %lu", (unsigned long)_subport] : @"";
  return [NSString stringWithFormat:@"<%@ responder:%@ patch:%llu port:%llu%@>",
                                    self.class,
                                    NSStringFromDEEditorResponder(_responder),
                                    _patch,
                                    _port,
                                    subportDesc];
}

@end
