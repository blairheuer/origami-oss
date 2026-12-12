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

#import "DEAnalyticsKeychain.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>

static NSString *const kDEAnalyticsKeychainServiceName = @"com.facebook.origami-studio";
static NSString *const kDEAnalyticsKeychainKey = @"uniqueid";
static NSString *const kDEAnalyticsKeychainErrorDomain = @"DEAnalyticsKeychainErrorDomain";

@implementation DEAnalyticsKeychain {
  NSString *_UUID;
}

+ (instancetype)sharedKeychain
{
  static DEAnalyticsKeychain *keychain;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    keychain = [DEAnalyticsKeychain new];
  });
  return keychain;
}

- (NSString *)storedDeviceIdentifier
{
  if (_UUID.length > 0) {
    return _UUID;
  }
  NSError *error = nil;
  _UUID = createOrFetchFromKeychain(kDEAnalyticsKeychainServiceName, kDEAnalyticsKeychainKey, &error);
  if (error) {
    DEReportMustFix(@"Failed to access keychain: %@", error);
    return nil;
  }
  return _UUID;
}

NS_INLINE NSDictionary *baseQuery(NSString *service, NSString *key)
{
  return @ {
    (__bridge id)kSecClass : (__bridge id)kSecClassGenericPassword,
    (__bridge id)kSecAttrService : service,
    (__bridge id)kSecAttrAccount : key,
    (__bridge id)kSecAttrAccessible : (__bridge id)kSecAttrAccessibleAfterFirstUnlock
  };
}

NS_INLINE NSString *createOrFetchFromKeychain(NSString *service, NSString *key, NSError **outError)
{
  NSMutableDictionary *query = [baseQuery(service, key) mutableCopy];

  CFDataRef keyData = NULL;
  query[(__bridge id)kSecReturnData] = (__bridge id)kCFBooleanTrue;
  query[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;

  NSString *randomId;
  @synchronized([DEAnalyticsKeychain class]) {
    OSStatus err = SecItemCopyMatching((__bridge CFDictionaryRef)query, (CFTypeRef *)&keyData);
    if (err == errSecItemNotFound) {
      // Not found so insert a new item now
      NSMutableDictionary *addQuery = [baseQuery(service, key) mutableCopy];
      randomId = [[NSUUID UUID] UUIDString];
      addQuery[(__bridge id)kSecValueData] = [randomId dataUsingEncoding:NSUTF8StringEncoding];
      err = SecItemAdd((__bridge CFDictionaryRef)addQuery, NULL);
      if (err) {
        if (outError) {
          NSDictionary *userInfo = @ {NSLocalizedDescriptionKey : @"Error storing analytics id in keychain"};
          *outError = [NSError errorWithDomain:kDEAnalyticsKeychainErrorDomain code:err userInfo:userInfo];
        }
        return nil;
      }
    } else if (err == errSecSuccess) {
      // Got a token back!
      randomId = [[NSString alloc] initWithData:(__bridge NSData *)keyData encoding:NSUTF8StringEncoding];
      CFRelease(keyData);
    } else {
      // Failed to fetch a token
      if (outError) {
        NSDictionary *userInfo = @ {NSLocalizedDescriptionKey : @"Error retrieving analytics id from keychain"};
        *outError = [NSError errorWithDomain:kDEAnalyticsKeychainErrorDomain code:err userInfo:userInfo];
      }
      return nil;
    }
  }
  return randomId;
}

@end
