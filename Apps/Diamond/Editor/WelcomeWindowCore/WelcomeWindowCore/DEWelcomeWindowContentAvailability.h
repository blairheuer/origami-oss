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

NS_ASSUME_NONNULL_BEGIN

/**
 Whether the content of a Welcome Window tab can be loaded.
 */
typedef NS_ENUM(NSUInteger, DEWelcomeWindowContentAvailability) {
  DEWelcomeWindowContentAvailabilityAvailable,
  DEWelcomeWindowContentAvailabilityCertificateRenewalRequired,
  DEWelcomeWindowContentAvailabilityNoInternetConnection,
  DEWelcomeWindowContentAvailabilityGenericError,
};

/**
 Checks whether remote content of a Welcome Window tab can be loaded before fetching it.
 */
@protocol DEWelcomeWindowContentAvailabilityChecker <NSObject>

/**
 Checks whether the content can be loaded.
 @param completion Called on the main queue with the availability.
 */
- (void)checkAvailabilityWithCompletionOnMainQueue:
  (void (^)(DEWelcomeWindowContentAvailability availability))completion;

/**
 Starts renewing the certificate when the availability is @c DEWelcomeWindowContentAvailabilityCertificateRenewalRequired.
 @param completion Called when the renewal has been triggered.
 */
- (void)renewCertificateWithCompletion:(void (^)(void))completion;

/**
 Logs the view state shown to the user.
 @param viewState A name for the view state.
 */
- (void)logViewState:(NSString *)viewState;

@end

NS_ASSUME_NONNULL_END
