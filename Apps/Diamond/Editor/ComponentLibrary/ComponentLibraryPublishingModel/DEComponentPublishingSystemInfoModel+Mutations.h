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

#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>

NS_ASSUME_NONNULL_BEGIN

@class DDocumentSystemInfoModel;

@interface DEComponentPublishingSystemInfoModel (Mutations)

- (DEComponentPublishingSystemInfoModel *)withDetails:(DESystemInfoDetailsModel *)details;
- (DEComponentPublishingSystemInfoModel *)withTextStylesURL:(nullable NSURL *)textStylesURL;
- (DEComponentPublishingSystemInfoModel *)withColorsURL:(nullable NSURL *)colorsURL;
- (DEComponentPublishingSystemInfoModel *)withComponents:(NSArray<DEComponent *> *)components;
- (DEComponentPublishingSystemInfoModel *)withDestinationModel:(DESystemPublishingDestinationModel *)destinationModel;
+ (nullable DEComponentPublishingSystemInfoModel *)fromDocumentModel:(DDocumentSystemInfoModel *)documentSystemInfoModel
                                                           withError:(NSError *_Nullable *_Nonnull)error;

/**
 * @abstract Creates a "blank" instance.
 *
 * @discussion Convenience initializer for creating a blank model
 * where the @c systemID property is set to  the @c identifier argument.
 */
+ (nullable DEComponentPublishingSystemInfoModel *)newWithIdentifier:(NSString *)libraryIdentifier;

/**
 * @abstract URL for bundled icon image.
 *
 * @discussion URL pointing to the bundled image of the default icon image.
 * This image is intended to be used in the Publishing Wizard, as well as various local-only places in Origami Studio.
 * For example, the Patch Picker and Layer List.
 * While the image should always exist in the bundle. It technically can be accidentally removed, in which case, this will return nil.
 * Prefer to report if this is nil, instead of a simple nil-check.
 */
+ (nullable NSURL *)componentSystemDefaultIconImageURL;

/**
 * @abstract URL for bundled thumbnail image.
 *
 * @discussion URL pointing to the bundled image of the default thumbnail image.
 * This image is intended to be used in the Publishing Wizard, and other network-related places such as the Component Store and Admin console.
 * It is the more visible of the two default images.
 * While the image should always exist in the bundle. It technically can be accidentally removed, in which case, this will return nil.
 * Prefer to report if this is nil, instead of a simple nil-check.
 */
+ (nullable NSURL *)componentSystemDefaultThumbnailImageURL;
@end

NS_ASSUME_NONNULL_END
