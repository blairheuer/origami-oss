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

#import "DEAIGenerationRequestTarget.h"

NS_ASSUME_NONNULL_BEGIN

static BOOL DEOptionalStringsEqual(NSString *_Nullable lhs, NSString *_Nullable rhs)
{
  if (lhs == rhs) {
    return YES;
  }
  if (lhs == nil || rhs == nil) {
    return NO;
  }
  NSString *const rhsString = rhs ?: @"";
  return [lhs isEqualToString:rhsString];
}

@implementation DEAIGenerationRequestTarget

- (instancetype)initWithProviderID:(DEAIGenerationProviderIdentifier)providerID
                           entryID:(nullable NSString *)entryID
                             model:(nullable NSString *)model
                              kind:(DEAIGenerationRequestTargetKind)kind
                  groupDisplayName:(NSString *)groupDisplayName
                   itemDisplayName:(NSString *)itemDisplayName
                       displayName:(NSString *)displayName
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _providerID = [providerID copy];
  _entryID = [entryID copy];
  _model = [model copy];
  _kind = kind;
  _groupDisplayName = [groupDisplayName copy];
  _itemDisplayName = [itemDisplayName copy];
  _displayName = [displayName copy];
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEAIGenerationRequestTarget class]]) {
    return NO;
  }

  DEAIGenerationRequestTarget *const other = object;
  return self.kind == other.kind && [self.providerID isEqualToString:other.providerID] &&
    DEOptionalStringsEqual(self.entryID, other.entryID) && DEOptionalStringsEqual(self.model, other.model);
}

- (NSUInteger)hash
{
  NSUInteger hash = self.kind;
  hash = hash * 31u + self.providerID.hash;
  hash = hash * 31u + self.entryID.hash;
  hash = hash * 31u + self.model.hash;
  return hash;
}

@end

NS_ASSUME_NONNULL_END
