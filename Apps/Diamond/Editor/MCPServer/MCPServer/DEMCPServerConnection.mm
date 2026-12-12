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

#import "DEMCPServerConnection.h"

#import <unistd.h>

#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPServerConnection {
  dispatch_io_t _channel;
  NSMutableData *_buffer;
  __weak id<DEMCPServerConnectionDelegate> _delegate;
}

- (instancetype)initWithFileDescriptor:(int)fileDescriptor delegate:(id<DEMCPServerConnectionDelegate>)delegate
{
  self = [super init];
  if (self) {
    _delegate = delegate;
    _buffer = [NSMutableData new];
    _channel = dispatch_io_create(DISPATCH_IO_STREAM, fileDescriptor, dispatch_get_main_queue(), ^(int error) {
      close(fileDescriptor);
    });
    // Deliver whatever arrives right away; a message can be shorter than the default low-water mark.
    dispatch_io_set_low_water(_channel, 1);
  }
  return self;
}

- (void)startReading
{
  auto __weak weakSelf = self;
  dispatch_io_read(
    _channel, 0, SIZE_MAX, dispatch_get_main_queue(), ^(bool done, dispatch_data_t _Nullable data, int error) {
      [weakSelf _didReadData:data done:done];
    });
}

- (void)sendLine:(NSData *)line
{
  NSMutableData *const payload = [line mutableCopy];
  [payload appendBytes:"\n" length:1];
  dispatch_data_t const data =
    dispatch_data_create(payload.bytes, payload.length, dispatch_get_main_queue(), DISPATCH_DATA_DESTRUCTOR_DEFAULT);
  // Write failures need no handling here: a client that went away also ends the read, which closes the connection.
  dispatch_io_write(_channel,
                    0,
                    data,
                    dispatch_get_main_queue(),
                    ^(bool done, dispatch_data_t _Nullable remaining, int error) {
                    });
}

- (void)close
{
  dispatch_io_close(_channel, DISPATCH_IO_STOP);
}

#pragma mark - Private

- (void)_didReadData:(nullable dispatch_data_t)data done:(BOOL)done
{
  if (NSData *const chunk = DESafeCastToClass(data, NSData)) {
    [_buffer appendData:chunk];
    [self _deliverCompleteLines];
  }
  if (done) {
    [_delegate connectionDidClose:self];
  }
}

- (void)_deliverCompleteLines
{
  while (true) {
    const char *const bytes = static_cast<const char *>(_buffer.bytes);
    const char *const newline = static_cast<const char *>(memchr(bytes, '\n', _buffer.length));
    if (!newline) {
      return;
    }
    NSUInteger lineLength = static_cast<NSUInteger>(newline - bytes);
    const NSUInteger consumedLength = lineLength + 1;
    if (lineLength > 0 && bytes[lineLength - 1] == '\r') {
      lineLength--;
    }
    NSData *const line = [_buffer subdataWithRange:NSMakeRange(0, lineLength)];
    [_buffer replaceBytesInRange:NSMakeRange(0, consumedLength) withBytes:nullptr length:0];
    if (line.length > 0) {
      [_delegate connection:self didReceiveLine:line];
    }
  }
}

@end

NS_ASSUME_NONNULL_END
