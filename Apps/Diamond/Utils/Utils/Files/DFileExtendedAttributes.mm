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

#import "DFileExtendedAttributes.h"

#import <sys/xattr.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DFileExtendedAttributes {
  NSURL *_fileURL;
  NSString *_domain;
}

+ (nullable instancetype)newWithFileURL:(nullable NSURL *)fileURL domain:(NSString *)domain
{
  auto *xttr = [DFileExtendedAttributes new];
  if (xttr) {
    xttr->_fileURL = fileURL;
    xttr->_domain = domain;
  }
  return xttr;
}

#pragma mark - Extended Attributes - BOOL

NS_INLINE NSString *_BoolToNSString(BOOL b)
{
  return [NSString stringWithFormat:@"%hhd", b];
}

- (BOOL)readBoolFromKey:(NSString *)key defaultValue:(BOOL)defaultValue
{
  NSString *defaultValueString = _BoolToNSString(defaultValue);
  NSString *valueString = [self readNSStringFromKey:key defaultValue:defaultValueString];
  return [valueString boolValue];
}

- (BOOL)writeBoolToKey:(NSString *)key value:(BOOL)value
{
  NSString *valueString = _BoolToNSString(value);
  return [self writeNSStringToKey:key value:valueString];
}

#pragma mark - Extended Attributes - NSInteger

NS_INLINE NSString *_NSIntegerToNSString(NSInteger i)
{
  return [NSString stringWithFormat:@"%ld", (long)i];
}

- (NSInteger)readNSIntegerFromKey:(NSString *)key defaultValue:(NSInteger)defaultValue
{
  NSString *defaultValueString = _NSIntegerToNSString(defaultValue);
  NSString *valueString = [self readNSStringFromKey:key defaultValue:defaultValueString];
  return [valueString integerValue];
}

- (BOOL)writeNSIntegerToKey:(NSString *)key value:(NSInteger)value
{
  NSString *valueString = _NSIntegerToNSString(value);
  return [self writeNSStringToKey:key value:valueString];
}

#pragma mark - Extended Attributes - CGFloat

NS_INLINE NSString *_CGFloatToNSString(CGFloat f)
{
  return [NSString stringWithFormat:@"%f", f];
}

- (std::optional<CGFloat>)readOptionalCGFloatFromKey:(NSString *)key
{
  if (NSString *const valueString = [self readNSStringFromKey:key]) {
    return [valueString doubleValue];
  }
  return std::nullopt;
}

- (BOOL)writeCGFloatToKey:(NSString *)key value:(CGFloat)value
{
  NSString *const valueString = _CGFloatToNSString(value);
  return [self writeNSStringToKey:key value:valueString];
}

- (BOOL)writeOptionalCGFloatToKey:(NSString *)key value:(std::optional<CGFloat>)value
{
  if (value.has_value()) {
    return [self writeCGFloatToKey:key value:*value];
  } else {
    return [self _removeAttributeForKey:key];
  }
}

#pragma mark - Extended Attributes - NSString

- (nullable NSString *)readNSStringFromKey:(NSString *)key
{
  // If no fileURL to read from, then return default
  if (!_fileURL) {
    return nil;
  }

  // Compute the path and attribute name
  const char *filePath = _fileURL.fileSystemRepresentation;
  const char *attributeName = [[self attributeNameForKey:key] UTF8String];

  // Get the size of the buffer
  int bufferLength = getxattr(filePath, attributeName, NULL, 0, 0, 0);
  if (bufferLength <= 0) { // Returns -1 when not found, empty is also no good for us
    return nil;
  }

  // Read the attribute into a buffer
  char *buffer = (char *)malloc(bufferLength);
  getxattr(filePath, attributeName, buffer, bufferLength, 0, 0);

  // Convert the buffer into an NSString
  NSString *value = [[NSString alloc] initWithBytes:buffer length:bufferLength encoding:NSUTF8StringEncoding];

  // Release buffer and return value
  free(buffer);
  buffer = NULL;

  return value;
}

- (nullable NSString *)readNSStringFromKey:(NSString *)key defaultValue:(nullable NSString *)defaultValue
{
  NSString *s = [self readNSStringFromKey:key];
  return s ?: defaultValue;
}

- (BOOL)writeNSStringToKey:(NSString *)key value:(nullable NSString *)value
{
  // If no fileURL to read from, then unable to write
  if (!_fileURL) {
    return NO;
  }

  // Avoid crash with calling strlen() on a null string/char
  if (key == nil || value == nil) {
    return NO;
  }

  // Compute the path and attribute name
  const char *filePath = _fileURL.fileSystemRepresentation;
  const char *attributeName = [[self attributeNameForKey:key] UTF8String];

  // Write to the extended attribute
  const char *chars = [value UTF8String];
  int result = setxattr(filePath, attributeName, chars, strlen(chars), 0, 0);
  return result >= 0; // -1 indicates an error
}

#pragma mark - Extended Attributes - NSArray

- (nullable NSArray<id> *)readNSArrayFromKey:(NSString *)key defaultValue:(nullable NSArray<id> *)defaultValue
{
  return (NSArray<id> *)[self _readCodableObjectFromKey:key ofClass:[NSArray class] defaultValue:defaultValue];
}

- (BOOL)writeNSArrayToKey:(NSString *)key value:(nullable NSArray<id> *)value
{
  return [self _writeCodableObjectToKey:key value:value];
}

- (nullable id<NSCoding>)_readCodableObjectFromKey:(NSString *)key
                                           ofClass:(nonnull Class)ofClass
                                      defaultValue:(nullable id<NSCoding>)defaultValue
{
  // If no fileURL to read from, then return default
  if (!_fileURL) {
    return defaultValue;
  }

  // Avoid crash with calling getxattr() on a null string/char
  if (key == nil || defaultValue == nil) {
    return defaultValue;
  }

  // Compute the path and attribute name
  const char *filePath = _fileURL.fileSystemRepresentation;
  const char *attributeName = [[self attributeNameForKey:key] UTF8String];

  // Get the size of the buffer
  int bufferLength = getxattr(filePath, attributeName, NULL, 0, 0, 0);
  if (bufferLength <= 0) { // Returns -1 when not found, empty is also no good for us
    return defaultValue;
  }

  // Read the attribute into a buffer
  char *buffer = (char *)malloc(bufferLength);
  getxattr(filePath, attributeName, buffer, bufferLength, 0, 0);

  // Convert the buffer into an NSArray
  NSData *data = [NSData dataWithBytesNoCopy:buffer length:bufferLength freeWhenDone:NO];
  id<NSCoding> value = [NSKeyedUnarchiver unarchivedObjectOfClass:ofClass fromData:data error:nil];

  // Release buffer and return value
  free(buffer);
  buffer = NULL;

  return value;
}

- (BOOL)_writeCodableObjectToKey:(NSString *)key value:(nullable id<NSCoding>)codableObject
{
  if (!_fileURL) {
    return NO;
  }

  // Avoid crash with calling strlen() on a null string/char
  if (key == nil || codableObject == nil) {
    return NO;
  }

  // Compute the path and attribute name
  const char *filePath = _fileURL.fileSystemRepresentation;
  const char *attributeName = [[self attributeNameForKey:key] UTF8String];

  // Write to the extended attribute
  NSData *data = [NSKeyedArchiver archivedDataWithRootObject:codableObject requiringSecureCoding:NO error:nil];
  int result = setxattr(filePath, attributeName, data.bytes, data.length, 0, 0);
  return result >= 0; // -1 indicates an error
}

#pragma mark - Extended Attributes

- (NSString *)attributeNameForKey:(NSString *)key
{
  NSString *const bundleIdentifier = [NSBundle mainBundle].bundleIdentifier;
  return [NSString stringWithFormat:@"%@:%@:%@", bundleIdentifier, _domain, key];
}

- (BOOL)_removeAttributeForKey:(NSString *)key
{
  // Compute the path and attribute name
  const char *filePath = _fileURL.fileSystemRepresentation;
  const char *attributeName = [[self attributeNameForKey:key] UTF8String];

  // Remove the extended attribute
  int result = removexattr(filePath, attributeName, 0);
  return result >= 0; // -1 indicates an error
}

@end

NS_ASSUME_NONNULL_END
