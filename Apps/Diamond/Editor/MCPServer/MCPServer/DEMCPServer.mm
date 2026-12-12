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

#import "DEMCPServer.h"

#import <fcntl.h>
#import <sys/socket.h>
#import <sys/stat.h>
#import <sys/un.h>
#import <unistd.h>

#import <DEReportObjC/DEReportObjC.h>
#import <MCPServer/DEMCPRequestHandler.h>
#import <MCPServer/DEMCPServerConnection.h>

static const int kDEMCPServerListenBacklog = 8;

NS_ASSUME_NONNULL_BEGIN

static NSError *_posixError(NSString *step)
{
  const int code = errno;
  NSString *const description = [NSString stringWithFormat:@"MCP server %@ failed: %s", step, strerror(code)];
  return [NSError errorWithDomain:NSPOSIXErrorDomain code:code userInfo:@ {NSLocalizedDescriptionKey : description}];
}

@interface DEMCPServer () <DEMCPServerConnectionDelegate>
@end

#pragma mark - DEMCPServer

@implementation DEMCPServer {
  DEMCPRequestHandler *_requestHandler;
  dispatch_source_t _acceptSource;
  NSMutableSet<DEMCPServerConnection *> *_connections;
}

- (instancetype)initWithSocketPath:(NSString *)socketPath requestHandler:(DEMCPRequestHandler *)requestHandler
{
  self = [super init];
  if (self) {
    _socketPath = [socketPath copy];
    _requestHandler = requestHandler;
    _connections = [NSMutableSet new];
  }
  return self;
}

- (void)dealloc
{
  [self stop];
}

- (BOOL)startWithError:(NSError **)error
{
  DEReportMustFixIfNotMainThread();
  if (_acceptSource) {
    return YES;
  }

  struct sockaddr_un address = {};
  address.sun_family = AF_UNIX;
  const char *const path = _socketPath.fileSystemRepresentation;
  if (strlcpy(address.sun_path, path, sizeof(address.sun_path)) >= sizeof(address.sun_path)) {
    errno = ENAMETOOLONG;
    if (error) {
      *error = _posixError(@"socket path check");
    }
    return NO;
  }

  const int fileDescriptor = socket(AF_UNIX, SOCK_STREAM, 0);
  if (fileDescriptor < 0) {
    if (error) {
      *error = _posixError(@"socket");
    }
    return NO;
  }
  fcntl(fileDescriptor, F_SETFD, FD_CLOEXEC);
  unlink(path);
  if (bind(fileDescriptor, reinterpret_cast<const struct sockaddr *>(&address), sizeof(address)) != 0 ||
      chmod(path, S_IRUSR | S_IWUSR) != 0 || listen(fileDescriptor, kDEMCPServerListenBacklog) != 0 ||
      fcntl(fileDescriptor, F_SETFL, O_NONBLOCK) != 0) {
    if (error) {
      *error = _posixError(@"listen");
    }
    close(fileDescriptor);
    unlink(path);
    return NO;
  }

  _acceptSource = dispatch_source_create(
    DISPATCH_SOURCE_TYPE_READ, static_cast<uintptr_t>(fileDescriptor), 0, dispatch_get_main_queue());
  auto __weak weakSelf = self;
  dispatch_source_set_event_handler(_acceptSource, ^{
    [weakSelf _acceptConnectionsOnFileDescriptor:fileDescriptor];
  });
  dispatch_source_set_cancel_handler(_acceptSource, ^{
    close(fileDescriptor);
  });
  dispatch_resume(_acceptSource);
  return YES;
}

- (void)stop
{
  if (!_acceptSource) {
    return;
  }
  // Removed right away rather than in the cancel handler, so a server started again at the same path keeps its file.
  unlink(_socketPath.fileSystemRepresentation);
  dispatch_source_cancel(_acceptSource);
  _acceptSource = nil;
  for (DEMCPServerConnection *connection in _connections) {
    [connection close];
  }
  [_connections removeAllObjects];
}

#pragma mark - Private

- (void)_acceptConnectionsOnFileDescriptor:(int)listeningFileDescriptor
{
  while (true) {
    const int fileDescriptor = accept(listeningFileDescriptor, nullptr, nullptr);
    if (fileDescriptor < 0) {
      return;
    }
    uid_t peerUserID = 0;
    gid_t peerGroupID = 0;
    if (getpeereid(fileDescriptor, &peerUserID, &peerGroupID) != 0 || peerUserID != getuid()) {
      close(fileDescriptor);
      continue;
    }
    fcntl(fileDescriptor, F_SETFD, FD_CLOEXEC);
    const int noSigPipe = 1;
    setsockopt(fileDescriptor, SOL_SOCKET, SO_NOSIGPIPE, &noSigPipe, sizeof(noSigPipe));

    DEMCPServerConnection *const connection = [[DEMCPServerConnection alloc] initWithFileDescriptor:fileDescriptor
                                                                                           delegate:self];
    [_connections addObject:connection];
    [connection startReading];
  }
}

#pragma mark - DEMCPServerConnectionDelegate

- (void)connection:(DEMCPServerConnection *)connection didReceiveLine:(NSData *)line
{
  // A tool may answer later; by then the client may have gone and the connection with it.
  auto __weak weakConnection = connection;
  [_requestHandler handleMessage:line
                      completion:^(NSData *_Nullable response) {
                        if (NSData *const responseLine = response) {
                          [weakConnection sendLine:responseLine];
                        }
                      }];
}

- (void)connectionDidClose:(DEMCPServerConnection *)connection
{
  [connection close];
  [_connections removeObject:connection];
}

@end

NS_ASSUME_NONNULL_END
