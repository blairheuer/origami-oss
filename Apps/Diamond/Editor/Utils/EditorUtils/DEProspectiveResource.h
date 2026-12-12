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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Model/DEResourceType.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

static const CGFloat DEProspectiveResourceNativeDeviceScale = 0;

typedef NS_ENUM(NSUInteger, DEProspectiveResourceSource) {
  DEProspectiveResourceSourceURL,
  DEProspectiveResourceSourceData,
};

/* Represents a future resource by a URL and minimal other information.
 * This resource can be resolved into a DEResourceInfo if valid.
 * The DEResourceInfo can then be added to the prototype via an insertion model
 */
D_FINAL_CLASS
@interface DEProspectiveResource : NSObject <NSCopying>
D_INIT_AND_NEW_UNAVAILABLE

// Designated initializer to create a prospective resource from a file URL
// returns nil if URL is invalid or we can't determine the type of content
+ (nullable instancetype)resourceWithURL:(NSURL *)URL liveResource:(BOOL)liveResource;

// Designated initializer to create a prospective resource from image data (e.g. pasteboard)
+ (instancetype)imageResourceWithData:(NSData *)data fileName:(NSString *)fileName originScale:(CGFloat)originScale;

// Designated initializer to create a prospective resource from other (non-image) data
+ (instancetype)resourceWithData:(NSData *)data fileName:(NSString *)fileName ofType:(DEResourceType)type;

// Gets assigned automatically when this is created and will be transferred to
// the resource reference if this object is valid.
@property (nonatomic, readonly, assign) DEIdentifier opaque;

@property (nonatomic, readonly, assign) DEResourceType type;

@property (nonatomic, readonly, assign) DEProspectiveResourceSource source;

@property (nonatomic, readonly, assign) BOOL liveResource;

// Pass DEProspectiveResourceNativeDeviceScale to assume the content is the scale of the device
@property (nonatomic, readonly, assign) CGFloat originScale;

@property (nullable, nonatomic, readonly, copy) NSURL *URL;

@property (nullable, nonatomic, readonly, copy) NSData *data;

@end

NS_ASSUME_NONNULL_END
