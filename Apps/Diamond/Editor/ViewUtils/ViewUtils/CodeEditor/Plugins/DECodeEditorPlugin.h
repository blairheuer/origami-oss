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

#import <ViewUtils/DECodeEditorPluginInterface.h>
#import <ViewUtils/DECodeEditorUpdateSource.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Plugins are features that can run inside of the code editor to provide additional functionality.
 They can be configured per instance of the code editor to allow for different behaviors per context.
 */
@protocol DECodeEditorPlugin <NSObject>

/// This interface object can be used to control the code editor from an plugin
- (void)attachToEditorInterface:(id<DECodeEditorPluginInterface>)interface;

/// Called whenever the text changes in the code editor
- (void)codeEditorTextDidChange:(NSString *)text updateSource:(DECodeEditorUpdateSource)updateSource;

@end

NS_ASSUME_NONNULL_END
