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

#import <EditorLib/DESystemBuilderLogLevel.h>
#import <Utils/DDefines.h>

@class DESystemMakerModel;

@protocol DESystemBuilderOperationDelegate;

// Any system builder operation should inherit from this class
@interface DESystemBuilderOperation : NSOperation

D_INIT_AND_NEW_UNAVAILABLE

+ (BOOL)validateJSON:(id)json withSchema:(NSString *)schemaFileName;

- (instancetype)initWithTempURL:(NSURL *)tempURL makerModel:(DESystemMakerModel *)makerModel NS_DESIGNATED_INITIALIZER;

// These will be automatically available for subclasses
@property (nonatomic, readonly, copy) NSURL *tempURL;
@property (nonatomic, readonly, copy) DESystemMakerModel *model;

// Allow subclasses to write these (readonly in NSOperation)
@property (readwrite, getter=isExecuting) BOOL executing;
@property (readwrite, getter=isFinished) BOOL finished;

@property (nonatomic, weak) id<DESystemBuilderOperationDelegate> delegate;

@end

@protocol DESystemBuilderOperationDelegate <NSObject>

// If logLevel == DESystemBuilderLogLevelCriticalError then this will abort future operations
- (void)reportInformation:(NSString *)information logLevel:(DESystemBuilderLogLevel)logLevel;

@end
