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

#import "DEEditorFocus.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEEditorFocus

- (instancetype)initWithResponder:(DEEditorResponder)responder
                           target:(DEEditorFocusTarget)target
                  selectedPatches:(NSArray<NSNumber *> *)selectedPatches
                     selectedPort:(DEIdentifier)selectedPort
            selectedPortComponent:(NSUInteger)selectedPortComponent
              selectedCanvasState:(DEIdentifier)selectedCanvasState
                selectedTextRange:(NSRange)selectedTextRange
                          context:(nullable id)context
{
  DEReportMustFixIfNil(selectedPatches, @"Expected `selectedPatches` to be non-nil");
  self = [super init];
  if (self) {
    _responder = responder;
    _target = target;
    _selectedPatches = [selectedPatches copy];
    _selectedPort = selectedPort;
    _selectedPortComponent = selectedPortComponent;
    _selectedCanvasState = selectedCanvasState;
    _selectedTextRange = selectedTextRange;
    _context = [context copy];
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEEditorFocus class]]) {
    return NO;
  }
  DEEditorFocus *other = object;
  return _responder == other->_responder && _target == other->_target &&
    DEModelObjectsEqual(_selectedPatches, other->_selectedPatches) && _selectedPort == other->_selectedPort &&
    _selectedPortComponent == other->_selectedPortComponent && _selectedCanvasState == other->_selectedCanvasState &&
    NSEqualRanges(_selectedTextRange, other->_selectedTextRange) && DEModelObjectsEqual(_context, other->_context);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, static_cast<NSUInteger>(_responder));
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_target));
  hash = DEModelHashCombine(hash, _selectedPatches.hash);
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_selectedPort));
  hash = DEModelHashCombine(hash, _selectedPortComponent);
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_selectedCanvasState));
  hash = DEModelHashCombine(hash, DEModelHashRange(_selectedTextRange));
  return DEModelHashCombine(hash, [_context hash]);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t responder: %lu; \n\t target: %lu; \n\t selectedPatches: %@; \n\t selectedPort: %llu; \n\t selectedPortComponent: %lu; \n\t selectedCanvasState: %llu; \n\t selectedTextRange: %@; \n\t context: %@; \n",
      [super description],
      static_cast<unsigned long>(_responder),
      static_cast<unsigned long>(_target),
      _selectedPatches,
      static_cast<unsigned long long>(_selectedPort),
      static_cast<unsigned long>(_selectedPortComponent),
      static_cast<unsigned long long>(_selectedCanvasState),
      NSStringFromRange(_selectedTextRange),
      _context];
}

@end

NS_ASSUME_NONNULL_END
