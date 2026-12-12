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

#import "DEDocumentRegistry.h"

NS_ASSUME_NONNULL_BEGIN

static NSString *const kSessionIdentifierAlphabet = @"23456789abcdefghjkmnpqrstuvwxyz";
static const NSUInteger kSessionIdentifierLength = 5;

@implementation DEDocumentRegistry {
  NSString * (^_generator)(void);
  NSMapTable<NSString *, NSDocument *> *_documentsBySessionIdentifier;
  NSMapTable<NSDocument *, NSString *> *_sessionIdentifiersByDocument;
  NSMutableSet<NSString *> *_issuedSessionIdentifiers;
}

- (instancetype)initWithSessionIdentifierGenerator:(NSString * (^)(void))generator
{
  self = [super init];
  if (self) {
    _generator = [generator copy];
    _documentsBySessionIdentifier = [NSMapTable strongToWeakObjectsMapTable];
    _sessionIdentifiersByDocument = [NSMapTable weakToStrongObjectsMapTable];
    _issuedSessionIdentifiers = [NSMutableSet set];
  }
  return self;
}

- (instancetype)init
{
  return [self initWithSessionIdentifierGenerator:^NSString * {
    return [DEDocumentRegistry randomSessionIdentifier];
  }];
}

+ (NSString *)randomSessionIdentifier
{
  NSMutableString *const identifier = [NSMutableString stringWithCapacity:kSessionIdentifierLength];
  const auto alphabetLength = static_cast<uint32_t>(kSessionIdentifierAlphabet.length);
  for (NSUInteger i = 0; i < kSessionIdentifierLength; i++) {
    [identifier appendFormat:@"%C", [kSessionIdentifierAlphabet characterAtIndex:arc4random_uniform(alphabetLength)]];
  }
  return identifier;
}

- (NSString *)registerDocument:(NSDocument *)document
{
  if (NSString *existingIdentifier = [_sessionIdentifiersByDocument objectForKey:document]) {
    return existingIdentifier;
  }

  NSString *identifier;
  do {
    identifier = _generator();
  } while ([_issuedSessionIdentifiers containsObject:identifier]);

  [_issuedSessionIdentifiers addObject:identifier];
  [_documentsBySessionIdentifier setObject:document forKey:identifier];
  [_sessionIdentifiersByDocument setObject:identifier forKey:document];
  return identifier;
}

- (void)unregisterDocument:(NSDocument *)document
{
  if (NSString *identifier = [_sessionIdentifiersByDocument objectForKey:document]) {
    [_documentsBySessionIdentifier removeObjectForKey:identifier];
    [_sessionIdentifiersByDocument removeObjectForKey:document];
  }
}

- (nullable NSString *)sessionIdentifierForDocument:(NSDocument *)document
{
  return [_sessionIdentifiersByDocument objectForKey:document];
}

- (nullable NSDocument *)documentForSessionIdentifier:(NSString *)sessionIdentifier
{
  return [_documentsBySessionIdentifier objectForKey:sessionIdentifier];
}

@end

NS_ASSUME_NONNULL_END
