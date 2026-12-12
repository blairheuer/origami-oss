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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef id _Nonnull (^DEMCPToolResultSuccessMapper)(id JSONObject);
typedef id _Nonnull (^DEMCPToolResultErrorMapper)(NSString *message);

/**
 What a tool call returns.

 - success: a JSON object (NSDictionary or NSArray that NSJSONSerialization can write), sent to the client as JSON text,
   and optionally a PNG image, sent as image content after it.
 - error: a one-line message for the agent, sent as a tool error (e.g. an unknown document).
 */
D_FINAL_CLASS
@interface DEMCPToolResult : NSObject

+ (instancetype)successWithJSONObject:(id)JSONObject;
+ (instancetype)successWithJSONObject:(id)JSONObject PNGImage:(NSData *)PNGImage;
+ (instancetype)errorWithMessage:(NSString *)message;

D_INIT_AND_NEW_UNAVAILABLE

/// The PNG image a success carries, nil without one.
@property (nullable, nonatomic, readonly, copy) NSData *PNGImage;

/// The value of `success` for a success, or of `error` for an error.
- (id)mapSuccess:(NS_NOESCAPE DEMCPToolResultSuccessMapper)success error:(NS_NOESCAPE DEMCPToolResultErrorMapper)error;

@end

NS_ASSUME_NONNULL_END
