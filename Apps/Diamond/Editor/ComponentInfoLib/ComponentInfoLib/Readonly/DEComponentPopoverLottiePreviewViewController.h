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

#import <ComponentInfoLib/DEPatchInfoContentController.h>
#import <Utils/DDefines.h>

@class DEResourceManager;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/**
 View controller that shows a preview of an Lottie animation resource.
 */
D_FINAL_CLASS
@interface DEComponentPopoverLottiePreviewViewController : NSViewController <DEPatchInfoContentController>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithLottieValue:(DEValue *)value
                    resourceManager:(DEResourceManager *)resourceManager NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_NIB_NAME_UNAVAILABLE

@end

NS_ASSUME_NONNULL_END
