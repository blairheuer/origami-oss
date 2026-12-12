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

#import <Model/DEIdentifier.h>
#import <Renderer/DRRenderStateInspector.h>
#import <Utils/DDefines.h>

@class DEDeviceInfo;
@class DEEngineBridge;
@class DEPatchContainer;
@class DEValue;
@class DREvaluator;

NS_ASSUME_NONNULL_BEGIN

/**
 This class actually does not create a real renderer.
 But it creates the model (RenderStateInspector) that would be needed to fulfill all renderer XCTest expectations.
 You need to wait for frames to render.
 */
@interface DETestRenderer : NSObject

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly, assign) DEIdentifier evaluatorID;

+ (instancetype)rendererWithDeviceSize:(CGSize)size scale:(CGFloat)scale;

+ (instancetype)rendererWithDeviceInfo:(DEDeviceInfo *)info;

+ (instancetype)rendererWithDeviceInfo:(DEDeviceInfo *)info engineBridge:(nullable DEEngineBridge *)engineBridge;

- (void)setValuesForPorts:(NSDictionary<NSNumber *, DEValue *> *)portValues;

- (void)setCurrentContainer:(DEPatchContainer *)currentContainer;

@property (nonatomic, readonly) DREvaluator *evaluator;
@property (nonnull, nonatomic, readonly) DRRenderStateInspector *renderStateInspector;

@end

NS_ASSUME_NONNULL_END
