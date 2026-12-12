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

#import "DEAIGenerationCredentialStore.h"

#import <Security/Security.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEAIGenerationCredentialStoreErrorDomain = @"com.meta.origami.AIGenerationCredentialStore";
static NSString *const kDEAIGenerationCredentialStoreServiceSuffix = @".ai-generation";

static NSError *DEAIGenerationCredentialStoreError(OSStatus status, NSString *action)
{
  return [NSError
    errorWithDomain:kDEAIGenerationCredentialStoreErrorDomain
               code:status
           userInfo:@ {
             NSLocalizedDescriptionKey : [NSString stringWithFormat:@"Failed to %@ AI credential in Keychain.", action],
           }];
}

@implementation DEAIGenerationCredentialStore

+ (instancetype)sharedStore
{
  static DEAIGenerationCredentialStore *sharedStore;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedStore = [[self alloc] _init];
  });
  return sharedStore;
}

- (instancetype)_init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  return self;
}

- (nullable NSString *)credentialForIdentifier:(NSString *)credentialIdentifier
                                         error:(NSError *_Nullable *_Nullable)error
{
  if (credentialIdentifier.length == 0) {
    return nil;
  }

  NSMutableDictionary<NSString *, id> *query = [self _baseQueryForIdentifier:credentialIdentifier];
  query[(__bridge id)kSecReturnData] = @YES;
  query[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;

  CFTypeRef result = NULL;
  OSStatus const status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &result);
  if (status == errSecItemNotFound) {
    return nil;
  }
  if (status != errSecSuccess || result == NULL) {
    if (error != NULL) {
      *error = DEAIGenerationCredentialStoreError(status, @"read");
    }
    return nil;
  }

  NSData *const data = (__bridge_transfer NSData *)result;
  NSString *const credential = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
  if (credential.length == 0 && error != NULL) {
    *error = DEAIGenerationCredentialStoreError(errSecDecode, @"decode");
  }
  return credential.length > 0 ? credential : nil;
}

- (BOOL)saveCredential:(NSString *)credential
         forIdentifier:(NSString *)credentialIdentifier
                 error:(NSError *_Nullable *_Nullable)error
{
  if (credentialIdentifier.length == 0 || credential.length == 0) {
    if (error != NULL) {
      *error = DEAIGenerationCredentialStoreError(errSecParam, @"store");
    }
    return NO;
  }

  NSData *const credentialData = [credential dataUsingEncoding:NSUTF8StringEncoding];
  if (credentialData.length == 0) {
    if (error != NULL) {
      *error = DEAIGenerationCredentialStoreError(errSecParam, @"encode");
    }
    return NO;
  }

  NSMutableDictionary<NSString *, id> *attributes = [NSMutableDictionary new];
  attributes[(__bridge id)kSecValueData] = credentialData;

  OSStatus const updateStatus =
    SecItemUpdate((__bridge CFDictionaryRef)[self _baseQueryForIdentifier:credentialIdentifier],
                  (__bridge CFDictionaryRef)attributes);
  if (updateStatus == errSecSuccess) {
    return YES;
  }
  if (updateStatus != errSecItemNotFound) {
    if (error != NULL) {
      *error = DEAIGenerationCredentialStoreError(updateStatus, @"update");
    }
    return NO;
  }

  NSMutableDictionary<NSString *, id> *query = [self _baseQueryForIdentifier:credentialIdentifier];
  query[(__bridge id)kSecValueData] = credentialData;

  OSStatus const addStatus = SecItemAdd((__bridge CFDictionaryRef)query, NULL);
  if (addStatus == errSecSuccess) {
    return YES;
  }
  if (error != NULL) {
    *error = DEAIGenerationCredentialStoreError(addStatus, @"store");
  }
  return NO;
}

- (BOOL)removeCredentialForIdentifier:(NSString *)credentialIdentifier error:(NSError *_Nullable *_Nullable)error
{
  if (credentialIdentifier.length == 0) {
    return YES;
  }

  OSStatus const status = SecItemDelete((__bridge CFDictionaryRef)[self _baseQueryForIdentifier:credentialIdentifier]);
  if (status == errSecSuccess || status == errSecItemNotFound) {
    return YES;
  }
  if (error != NULL) {
    *error = DEAIGenerationCredentialStoreError(status, @"delete");
  }
  return NO;
}

- (NSMutableDictionary<NSString *, id> *)_baseQueryForIdentifier:(NSString *)credentialIdentifier
{
  return [@{
    (__bridge id)kSecClass : (__bridge id)kSecClassGenericPassword,
    (__bridge id)kSecAttrService : [self _serviceName],
    (__bridge id)kSecAttrAccount : credentialIdentifier,
    (__bridge id)kSecAttrAccessible : (__bridge id)kSecAttrAccessibleAfterFirstUnlock,
  } mutableCopy];
}

- (NSString *)_serviceName
{
  NSString *const bundleIdentifier = NSBundle.mainBundle.bundleIdentifier;
  NSString *const prefix = bundleIdentifier.length > 0 ? bundleIdentifier : @"org.origami.studio";
  return [prefix stringByAppendingString:kDEAIGenerationCredentialStoreServiceSuffix];
}

@end

NS_ASSUME_NONNULL_END
