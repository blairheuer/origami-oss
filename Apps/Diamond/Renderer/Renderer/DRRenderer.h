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

#import <deque>

#import <QuartzCore/QuartzCore.h>

#import <Renderer/DRCalloutType.h>
#import <Renderer/DREvaluator.h>
#import <Renderer/DREvaluatorRenderer.h>
#import <Renderer/DRLocationManager.h>
#import <Renderer/DRMediaCaptureDelegate.h>
#import <Renderer/DRPhotoLibrary.h>
#import <Renderer/DRTimedAction.h>
#import <RendererBase/DRDefines.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/audio_metering_info.h>
#import <diamond/foundation/device_orientation.h>
#import <diamond/foundation/location_info.h>
#import <diamond/foundation/render_text_input_generated.h>
#import <diamond/foundation/timed_asset_info.h>

@class DEPatchIndexPathModel;
@class DRImage;
@class DRRendererInfo;
@protocol DRMediaManager;
@protocol DRRendererDelegate;
@protocol DRRendererTextInputDelegate;

NS_ASSUME_NONNULL_BEGIN

@interface DRRenderer
  : NSObject <DRMediaCaptureDelegate, DRPhotoLibraryDelegate, DRLocationManagerObserver, DREvaluatorRenderer>

D_INIT_AND_NEW_UNAVAILABLE

// Grab this and stick it where you want it
@property (nonatomic, readonly, strong) DRView *outputView;

/// Whether hosts should enable interaction on the output view to reach native descendants.
@property (nonatomic, readonly) BOOL outputViewSupportsNativeInteraction;

// If set then this renderer will render all the children of this layer, rather than the root layer
@property (nonatomic, assign) DRIdentifier renderRootIdentifier;
// This allows for the root identifier to match the 'root' object that renderRootIdentifier is encapsulated inside of.
// For the case of renderRootIdentifier being a sublayer container this will normally be the component wrapping the placeholder
@property (nonatomic, assign) DRIdentifier rootIdentifier;

@property (nonatomic, strong) DRColor *transparentBackgroundColor;

@property (atomic, readonly, strong) DREvaluator *evaluator;

@property (nonatomic, readonly) id<DRMediaManager> mediaManager;

// Default scale at which to render text
@property (nonatomic, assign) CGFloat screenScale;
@property (nonatomic, assign) CGSize screenSize;
@property (nonatomic, assign) BOOL shouldRasterize; // Defaults to YES

// We're not using the screenSize to do the rendering, instead using the root layer size on the layer hierarchy.
// This avoids issues where the size of the layers is one frame
// behind the size we believe the screen to be.
// However, for resizable states, we need to use the renderer screen size.
@property (nonatomic, assign) BOOL forceScreenSizeOnRootLayer;

// This is used to scale the callout layer size so it looks OK at different zoom levels
@property (nonatomic, assign) CGFloat zoomScale;

// Call-out these layers with a highlight color
// Note, today we actually only support showing one callout layer, which will show for the first found layer ID
@property (nullable, nonatomic, copy) NSArray<NSNumber *> *calloutLayers;
@property (nonatomic, assign) DRCalloutType calloutType;
// Use the topObservedInstancePath to determine the correct layer to find out the the calloutLayers in case they are looped.
@property (nullable, nonatomic, copy) DEPatchIndexPathModel *topObservedInstancePath;

/// Whether this renderer can handle media playback and capture, such as audio playback, video
/// recording, audio recording, and haptic feedback, which should only be done by ONE renderer
/// across the entire app at a time.
/// Use shouldHandleMediaPlaybackAndCapture, which combines this and whether a remote Renderer
/// has taken over.
@property (nonatomic, assign) BOOL shouldHandleMediaPlaybackAndCapture;

// The Preview renderer has some special cases for timed media (Video, Live Streaming, KeyFrames) and Particle systems.
// those cannot be kept running in the background when preview is finished.
@property (nonatomic, assign) BOOL isPreview;

// Whether this renderer is currently running
@property (nonatomic, readonly) BOOL isRunning;

// If this is set then the layer will be hidden in the renderer
@property (nonatomic, assign) DRIdentifier editingTextLayerIdentifier;

- (void)startRunning;
- (void)stopRunning;

/// Derived classes can put the code they need here to cleanup resources before ending the life-cycle of the renderer.
- (void)tearDown;

// Pauses the renderer. This is only safe to set on the renderer queue (usually the main thread)
// but it can be read from any thread.
@property (atomic, assign) BOOL paused;

@property (nonatomic, readonly) BOOL isReady;

@property (nullable, nonatomic, copy) void (^readinessCompletionHandler)(void);

// Updates the renderer state, bridge and layer hierarchy to a initial state, to be able to get a preview image.
- (void)updateRendererForPreview:(void (^)(void))completion;
- (void)updateRendererForPreview:(void (^)(void))completion bySteppingNumberOfFrames:(NSUInteger)framesToStep;

// Generates a 'Screenshot' Image of the current state of the renderer.
- (void)getPreviewFromRoot:(void (^)(DRImage *_Nullable))completion;
- (void)getPreviewFromRootFirstSublayer:(void (^)(DRImage *_Nullable))completion;

// Draws a 'Screenshot' of the initial state of the renderer after loading all the assets.
- (void)drawPreviewInContext:(CGContextRef)context completion:(void (^)(void))completion;

/**
 Returns an Image from the selected layer including all its sublayers.

 @param layerPath/legacyLayerID Path or legacy identifier of the layer.
 @param scale use 2.0 for retina.
 @param flipped If the image should flip the coordinate system.
 @param shadowNeedsUpdate Shadows are not going to be flipped with the Affine transform, but if we want to, we can flag this.
 @param shouldPauseExecution if the renderer should suspend execution while the image is being generated.
 @param maxSize If we want to constrain the maximum size of the image, otherwise pass CGSizeZero to use the layer natural size.
 @return the generated image.
 */
- (nullable DRImage *)imageFromLayerPath:(const diamond::engine::PatchIndexPath &)layerPath
                                   scale:(CGFloat)scale
                                 flipped:(BOOL)flipped
                           updateShadows:(BOOL)shadowNeedsUpdate
                    shouldPauseExecution:(BOOL)shouldPauseExecution
                                  opaque:(BOOL)opaque
                                 maxSize:(CGSize)maxSize;
- (nullable DRImage *)imageFromLegacyLayerID:(DRIdentifier)legacyLayerID
                                       scale:(CGFloat)scale
                                     flipped:(BOOL)flipped
                               updateShadows:(BOOL)shadowNeedsUpdate
                        shouldPauseExecution:(BOOL)shouldPauseExecution
                                      opaque:(BOOL)opaque
                                     maxSize:(CGSize)maxSize;

/**
 Returns an image of the entire renderer

 @param scale use 2.0 for retina.
 @param flipped If the image should flip the coordinate system.
 @param shadowNeedsUpdate Shadows are not going to be flipped with the Affine transform, but if we want to, we can flag this.
 @param shouldPauseExecution if the renderer should suspend execution while the image is being generated.
 @param maxSize If we want to constrain the maximum size of the image, otherwise pass CGSizeZero to use the layer natural size.
 @return the generated image.
 */
- (nullable DRImage *)imageFromRendererWithScale:(CGFloat)scale
                                         flipped:(BOOL)flipped
                                   updateShadows:(BOOL)shadowNeedsUpdate
                            shouldPauseExecution:(BOOL)shouldPauseExecution
                                          opaque:(BOOL)opaque
                                         maxSize:(CGSize)maxSize;

/// An image of the whole renderer as Core Animation composites it: 3D transforms, filters, Metal and shader content
/// included, which the image methods above leave out (they draw with `-renderInContext:`). Only for a renderer that is
/// not on screen; for one that is, use DROffscreenRendererImage.
- (nullable DRImage *)compositedImageWithScale:(CGFloat)scale;

/// Shows on this renderer's video layers the frames `renderer`'s matching video layers show, without changing those, so a
/// copy of `renderer` (DROffscreenRendererImage) shows the videos where they are. `renderer` is of the same class.
- (void)showVideoFramesOfRenderer:(DRRenderer *)renderer;

/// Shows on this renderer's maps a picture of what `renderer`'s matching maps show, so a copy of `renderer` shows them;
/// Core Animation does not draw native views. `renderer` is of the same class. Calls `completion` on the main thread.
- (void)showMapsOfRenderer:(DRRenderer *)renderer completion:(void (^)(void))completion;

@property (nonatomic, readonly, strong) DRRendererInfo *info;

@property (nonatomic, weak) id<DRRendererDelegate> delegate;
@property (nonatomic, weak) id<DRRendererTextInputDelegate> textInputDelegate;

@property (nonatomic, readonly) diamond::engine::FrameNumber lastProcessedFrame;
@property (nonatomic, readonly) diamond::engine::FrameNumber frameNumber;
@property (nonatomic, readonly) diamond::engine::FrameNumber nextFrameNumber;

/**
 Once a timed action has been sent to the engine call this method to give control over to the renderer, which
 will progress the timed action through the rest of the states until it is rendered on screen.

 If you use the insertInsertionModel:priorityRender: API then the timedAction should be in state
 DRTimedActionStateStarted. It will transition when the insertionModelApplicator sends
 the action to the engine.

 If you don't use the priorityRenderer API then you must transition the timed action to
 the DRTimedActionStateSentToEngine state manually once you are certain the insertion model has
 been applied. It is possible this method will over-estimate the time by one frame, but it will
 not undermeasure the time.

 This is safe to call from background threads.

 @param timedAction The action to be tracked. See notes above about which state it should be in.
 */
- (void)trackAction:(DRTimedAction *)timedAction;

- (void)markTimedActionsAsSentToEngine;

/*
 This is safe to call from background threads. It is used by the Evaluator which takes actions
 we know have been sent to the engine and then tracks them as they progress through the pipeline
 and are renderered.
 */
- (void)transferOwnershipOfTimedActionsAlreadySentToEngine:(NSMutableArray<DRTimedAction *> *)timedActions;

// Returns the 'ideal' size of the rendererer based on the containing layer.
- (CGSize)naturalSize;

@end

@protocol DRRendererDelegate <NSObject>

- (void)renderer:(DRRenderer *)renderer updatedInfo:(DRRendererInfo *)info;
- (void)renderer:(DRRenderer *)renderer didRenderFrameNumber:(int64_t)identifier;
- (void)renderer:(DRRenderer *)renderer updatedDeviceOrientation:(diamond::engine::DeviceOrientation)deviceOrientation;
- (void)renderer:(DRRenderer *)renderer
  updatedInterfaceOrientation:(diamond::engine::InterfaceOrientation)interfaceOrientation;
- (void)renderer:(DRRenderer *)renderer
  updatedSupportedDeviceOrientations:(diamond::engine::DeviceOrientationMask)supportedDeviceOrientations;
- (void)renderer:(DRRenderer *)renderer
  updatedSupportedInterfaceOrientations:(diamond::engine::InterfaceOrientationMask)supportedInterfaceOrientations;
- (void)renderer:(DRRenderer *)renderer
  updatedDefaultInterfaceOrientation:(diamond::engine::InterfaceOrientation)defaultInterfaceOrientation;

@end

@protocol DRRendererTextInputDelegate <NSObject>

- (void)renderer:(DRRenderer *)renderer
  beganTextEditingWithText:(NSString *)initialText
                 multiLine:(BOOL)multiLine
              keyboardType:(const diamond::engine::KeyboardType)keyboardType
                     theme:(const diamond::engine::KeyboardTheme)theme
         spellcheckEnabled:(BOOL)spellcheckEnabled
              forLayerPath:(const diamond::engine::PatchIndexPath &)layerPath;
- (void)renderer:(DRRenderer *)renderer
  updateEditingText:(NSString *)editingText
       forLayerPath:(const diamond::engine::PatchIndexPath &)layerPath;
- (void)renderer:(DRRenderer *)renderer endedTextEditingForLayerPath:(const diamond::engine::PatchIndexPath &)layerPath;
- (void)renderer:(DRRenderer *)renderer
  switchTextEditingInputFromLayer:(const diamond::engine::PatchIndexPath &)fromLayer
                          toLayer:(const diamond::engine::PatchIndexPath &)toLayer
                     startingText:(NSString *)initialText
                        multiLine:(BOOL)multiLine
                     keyboardType:(const diamond::engine::KeyboardType)keyboardType
                            theme:(const diamond::engine::KeyboardTheme)theme
                spellcheckEnabled:(BOOL)spellcheckEnabled;
@end

NS_ASSUME_NONNULL_END
