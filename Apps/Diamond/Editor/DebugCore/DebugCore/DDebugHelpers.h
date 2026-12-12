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

#import <string>

#import <DebugCore/DDebugIdentifier.h>
#import <EngineTypeAdapter/objc_interop.h>

#define DEBUG_COMPONENT_TITLE_IDENTIFIER_LENGTH 5

namespace debug {
NS_INLINE NSString *_stringForIdentifier(DDebugIdentifier identifier)
{
  NSString *fullIdentifierString = [NSString stringWithFormat:@"%llu", identifier];
  NSUInteger index = MIN(DEBUG_COMPONENT_TITLE_IDENTIFIER_LENGTH, fullIdentifierString.length);
  return [fullIdentifierString substringToIndex:index];
}

NS_INLINE NSString *stringIdentifier(DDebugIdentifier identifier)
{
  return [NSString stringWithFormat:@"(%@)", _stringForIdentifier(identifier)];
}

NS_INLINE NSString *stringComponentPatchTitleWithIdentifier(NSString *title, DDebugIdentifier identifier)
{
  if (title.length == 0) {
    return _stringForIdentifier(identifier);
  } else {
    return [title stringByAppendingFormat:@" (%@)", _stringForIdentifier(identifier)];
  }
}

NS_INLINE NSString *stringComponentPortTitleWithIdentifier(NSString *title, DDebugIdentifier identifier, BOOL isInput)
{
  if (title.length == 0) {
    return _stringForIdentifier(identifier);
  } else if (isInput) {
    return [_stringForIdentifier(identifier) stringByAppendingFormat:@" - %@", title];
  } else {
    return [title stringByAppendingFormat:@" - %@", _stringForIdentifier(identifier)];
  }
}

NS_INLINE NSString *stringComponentPortTagWithTag(DDebugIdentifier tag)
{
  return _stringForIdentifier(tag);
}
}; // namespace debug
