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

#import "DEMCPBridgeSocketInstance.h"

#import <errno.h>
#import <sys/socket.h>
#import <sys/un.h>
#import <unistd.h>

#import <Utils/DESafeAccess.h>

// Reading a large component can take a while on the app's main thread.
static const time_t kDEMCPBridgeResponseTimeoutSeconds = 120;

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPBridgeSocketInstance {
  int _fileDescriptor;
  NSMutableData *_buffer;
}

+ (nullable instancetype)instanceConnectedToPath:(NSString *)path
{
  struct sockaddr_un address = {};
  address.sun_family = AF_UNIX;
  if (strlcpy(address.sun_path, path.fileSystemRepresentation, sizeof(address.sun_path)) >= sizeof(address.sun_path)) {
    return nil;
  }
  const int fileDescriptor = socket(AF_UNIX, SOCK_STREAM, 0);
  if (fileDescriptor < 0) {
    return nil;
  }
  if (connect(fileDescriptor, reinterpret_cast<const struct sockaddr *>(&address), sizeof(address)) != 0) {
    close(fileDescriptor);
    return nil;
  }
  const int noSigPipe = 1;
  setsockopt(fileDescriptor, SOL_SOCKET, SO_NOSIGPIPE, &noSigPipe, sizeof(noSigPipe));
  const struct timeval timeout = {.tv_sec = kDEMCPBridgeResponseTimeoutSeconds, .tv_usec = 0};
  setsockopt(fileDescriptor, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));
  return [[self alloc] initWithFileDescriptor:fileDescriptor path:path];
}

- (instancetype)initWithFileDescriptor:(int)fileDescriptor path:(NSString *)path
{
  self = [super init];
  if (self) {
    _fileDescriptor = fileDescriptor;
    _path = [path copy];
    _buffer = [NSMutableData new];
  }
  return self;
}

- (void)dealloc
{
  [self close];
}

- (void)close
{
  if (_fileDescriptor >= 0) {
    close(_fileDescriptor);
    _fileDescriptor = -1;
  }
}

- (nullable NSData *)responseForRequest:(NSData *)request
{
  id const requestID = DESafeDictionary([NSJSONSerialization JSONObjectWithData:request options:0 error:nil])[@"id"];
  if (!requestID || ![self _writeLine:request]) {
    return nil;
  }
  // Skip anything else, such as a late answer to a request that timed out earlier.
  while (NSData *const line = [self _readLine]) {
    NSDictionary<NSString *, id> *const response = DESafeDictionary([NSJSONSerialization JSONObjectWithData:line
                                                                                                    options:0
                                                                                                      error:nil]);
    if ([response[@"id"] isEqual:requestID]) {
      return line;
    }
  }
  return nil;
}

- (BOOL)sendNotification:(NSData *)notification
{
  return [self _writeLine:notification];
}

- (BOOL)_writeLine:(NSData *)line
{
  NSMutableData *const payload = [line mutableCopy];
  [payload appendBytes:"\n" length:1];
  const uint8_t *bytes = static_cast<const uint8_t *>(payload.bytes);
  size_t remaining = payload.length;
  while (remaining > 0 && _fileDescriptor >= 0) {
    const ssize_t written = write(_fileDescriptor, bytes, remaining);
    if (written < 0 && errno == EINTR) {
      continue;
    }
    if (written <= 0) {
      return NO;
    }
    bytes += written;
    remaining -= static_cast<size_t>(written);
  }
  return remaining == 0;
}

- (nullable NSData *)_readLine
{
  while (_fileDescriptor >= 0) {
    const char *const bytes = static_cast<const char *>(_buffer.bytes);
    if (const char *const newline = static_cast<const char *>(memchr(bytes, '\n', _buffer.length))) {
      const NSUInteger lineLength = static_cast<NSUInteger>(newline - bytes);
      NSData *const line = [_buffer subdataWithRange:NSMakeRange(0, lineLength)];
      [_buffer replaceBytesInRange:NSMakeRange(0, lineLength + 1) withBytes:nullptr length:0];
      return line;
    }
    uint8_t chunk[64 * 1024];
    const ssize_t count = read(_fileDescriptor, chunk, sizeof(chunk));
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      return nil;
    }
    [_buffer appendBytes:chunk length:static_cast<NSUInteger>(count)];
  }
  return nil;
}

@end

NS_ASSUME_NONNULL_END
