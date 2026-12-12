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

#import <Model/DEComposition.h>
#import <Model/DEWirelessReceiverOrigin.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEWirelessReceiverOrigin (GlobalVariables)

/// Returns the name of a wireless receiver origin
- (NSString *)getNameOfWirelessReceiverOrigin;

/// Returns the container of a global wireless receiver origin
- (NSString *)getContainerOfWirelessReceiverOrigin;

/// Returns the identifier of a global wireless receiver origin
- (DEIdentifier)getIdentifierOfGlobalWirelessReceiverOrigin:(DEComposition *)composition;

/// Returns the identifier of a local wireless receiver origin
- (DEIdentifier)getIdentifierOfLocalWirelessReceiverOrigin;

/// Returns the type of a global wireless receiver origin
- (DETypeInfo *)getTypeOfWirelessReceiverOrigin;

/// Makes sure the selected wireless receiver origin is a valid choice
- (BOOL)isValid:(nullable DEWirelessReceiverOrigin *)knownReceiverOrigin;

/// Checks if the passed wireless receiver origin is selected
- (BOOL)isSelected:(DEWirelessReceiverOrigin *)knownReceiverOrigin;

@end

NS_ASSUME_NONNULL_END
