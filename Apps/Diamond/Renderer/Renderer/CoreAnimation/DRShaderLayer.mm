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

#import "DRShaderLayer.h"

#import <array>
#import <vector>

#import <Metal/Metal.h>
#import <QuartzCore/CARenderer.h>

#import <DEReportObjC/DEReportObjC.h>

#import "DRShaderErrorLayer.h"

NS_ASSUME_NONNULL_BEGIN

using namespace diamond::engine;

namespace {
/// Maximum size of the uniform buffer in bytes.
/// This should be large enough to hold all uniforms a shader might need.
static constexpr size_t kMaxUniformBufferSize = 4096;

/// Rounds up offset to the given alignment (must be a power of 2).
size_t alignTo(size_t offset, size_t alignment)
{
  return (offset + alignment - 1) & ~(alignment - 1);
}

/// Size of built-in uniforms (iResolution as float3 with Metal padding = 16 bytes)
static constexpr size_t kBuiltinUniformsSize = 16;

static constexpr NSUInteger kEmptyChildTextureSize = 1;

/// Packs the built-in iResolution uniform to the start of the buffer.
/// Returns the offset after the built-in uniforms (for user uniforms).
///
/// iResolution is a float3 (width, height, 0) with Metal's 16-byte alignment.
/// The layerSize should already be in pixels (points * scale).
size_t packBuiltinUniforms(const FloatVec2 &layerSizePixels, uint8_t *buffer, size_t bufferSize)
{
  if (bufferSize < kBuiltinUniformsSize) {
    return 0;
  }

  // Pack iResolution as float3 (width, height, 0) + 4-byte padding = 16 bytes
  // layerSizePixels is already in pixels (points * scale)
  float iResolution[4] = {
    static_cast<float>(layerSizePixels.x),
    static_cast<float>(layerSizePixels.y),
    0.0f, // Reserved for scale or other use
    0.0f // Padding to 16 bytes
  };
  memcpy(buffer, iResolution, sizeof(iResolution));
  return kBuiltinUniformsSize;
}

/// Packs Unstructured uniform values into a byte buffer for Metal.
/// Returns the number of bytes written, or 0 if the uniforms array is empty.
///
/// The uniforms must be an ARRAY of {name, value} pairs in declaration order.
/// This is critical because Metal uniform buffers must be packed in the same
/// order as the struct declaration in the shader.
///
/// Each value is packed according to its type:
/// - Float: 4 bytes
/// - Integer: 4 bytes
/// - FloatVec2: 8 bytes (2 floats)
/// - FloatVec3: 12 bytes (3 floats), but Metal requires 16-byte alignment for float3
/// - FloatVec4: 16 bytes (4 floats)
///
/// Note: Metal requires float3 to be 16-byte aligned in uniform structs,
/// so we pad float3 to 16 bytes.
size_t packUniformsToBuffer(const Unstructured &uniforms, uint8_t *buffer, size_t bufferSize)
{
  // Uniforms should be an array of {name, value} pairs in declaration order
  if (uniforms.type() != UnstructuredType::ARRAY) {
    return 0;
  }

  const auto &uniformsArray = uniforms.asArray();
  if (uniformsArray.empty()) {
    return 0;
  }

  size_t offset = 0;

  for (const auto &uniformEntry : uniformsArray) {
    if (uniformEntry.type() != UnstructuredType::MAP) {
      continue;
    }

    const auto &entryMap = uniformEntry.asMap();
    auto valueIt = entryMap.find("value");
    if (valueIt == entryMap.end()) {
      continue;
    }

    const Unstructured &value = valueIt->second;

    switch (value.type()) {
      case UnstructuredType::UNDEFINED:
      case UnstructuredType::MAP:
      case UnstructuredType::ID:
      case UnstructuredType::STRING:
      case UnstructuredType::RESOURCE_REFERENCE:
      case UnstructuredType::BOOLEAN:
        // Unsupported types - skip
        break;

      case UnstructuredType::FLOAT: {
        offset = alignTo(offset, 4);
        if (offset + sizeof(float) > bufferSize) {
          return offset;
        }
        float f = static_cast<float>(value.asFloat());
        memcpy(buffer + offset, &f, sizeof(float));
        offset += sizeof(float);
        break;
      }

      case UnstructuredType::INTEGER: {
        offset = alignTo(offset, 4);
        if (offset + sizeof(int32_t) > bufferSize) {
          return offset;
        }
        int32_t i = static_cast<int32_t>(value.asInteger());
        memcpy(buffer + offset, &i, sizeof(int32_t));
        offset += sizeof(int32_t);
        break;
      }

      case UnstructuredType::ARRAY: {
        // Arrays of floats are used for vec2, vec3, vec4
        const auto &arr = value.asArray();
        if (arr.empty()) {
          break;
        }

        // Determine the vector size
        size_t vecSize = arr.size();

        if (vecSize == 2) {
          // float2: 8 bytes, requires 8-byte alignment
          offset = alignTo(offset, 8);
          if (offset + sizeof(float) * 2 > bufferSize) {
            return offset;
          }
          for (size_t i = 0; i < 2; ++i) {
            float f = static_cast<float>(arr[i].asFloat());
            memcpy(buffer + offset, &f, sizeof(float));
            offset += sizeof(float);
          }
        } else if (vecSize == 3) {
          // float3: Metal requires 16-byte alignment and occupies 16 bytes
          offset = alignTo(offset, 16);
          if (offset + sizeof(float) * 4 > bufferSize) {
            return offset;
          }
          for (size_t i = 0; i < 3; ++i) {
            float f = static_cast<float>(arr[i].asFloat());
            memcpy(buffer + offset, &f, sizeof(float));
            offset += sizeof(float);
          }
          // Pad to 16 bytes
          float pad = 0.0f;
          memcpy(buffer + offset, &pad, sizeof(float));
          offset += sizeof(float);
        } else if (vecSize >= 4) {
          // float4: 16 bytes, requires 16-byte alignment
          offset = alignTo(offset, 16);
          if (offset + sizeof(float) * 4 > bufferSize) {
            return offset;
          }
          for (size_t i = 0; i < 4; ++i) {
            float f = static_cast<float>(arr[i].asFloat());
            memcpy(buffer + offset, &f, sizeof(float));
            offset += sizeof(float);
          }
        }
        break;
      }
      default:
        break;
    }
  }

  return offset;
}

// Basic vertex shader for fullscreen quad rendering
static NSString *const kShaderLayerVertexShader = @R"(
#include <metal_stdlib>
using namespace metal;

struct ShaderVertexIn {
    float2 position [[attribute(0)]];
};

struct ShaderVertexOut {
    float4 position [[position]];
    float2 uv;
};

vertex ShaderVertexOut shader_layer_vertex(
    uint vertexID [[ vertex_id ]],
    constant ShaderVertexIn *vertices [[ buffer(0) ]]
) {
    ShaderVertexOut out;
    out.position = float4(vertices[vertexID].position, 0.0, 1.0);
    // Convert from clip space [-1, 1] to UV space [0, 1]
    out.uv = (vertices[vertexID].position + 1.0) * 0.5;
    // Flip Y for standard UV coordinates (top-left origin)
    out.uv.y = 1.0 - out.uv.y;
    return out;
}
)";

// Fallback fragment shader that renders transparent
// Note: ShaderVertexOut is already defined in kShaderLayerVertexShader, so we don't redefine it here
static NSString *const kFallbackFragmentShader = @R"(
fragment float4 shader_layer_fragment(ShaderVertexOut in [[stage_in]]) {
    return float4(0.0, 0.0, 0.0, 0.0);
}
)";
} // namespace

@implementation DRShaderLayer {
  // Metal pipeline state
  id<MTLRenderPipelineState> _pipelineState;
  id<MTLRenderPipelineState> _fallbackPipelineState;
  id<MTLBuffer> _vertexBuffer;
  id<MTLCommandQueue> _commandQueue;
  id<CAMetalDrawable> _currentDrawable;
  id<MTLSamplerState> _samplerState;

  // Depth/Stencil state (equivalent to MTKView's depthStencilPixelFormat)
  id<MTLTexture> _depthStencilTexture;
  id<MTLDepthStencilState> _depthStencilState;
  MTLPixelFormat _depthStencilPixelFormat;

  // Cached child texture state for the built-in iImage1 shader input
  id<MTLTexture> _childTexture;
  id<MTLTexture> _emptyChildTexture;
  CARenderer *_childRenderer;
  CALayer *_childCaptureRootLayer;

  // Track which shader is currently compiled
  NSString *_compiledShaderSource;

  // Visible error overlay shown when our SkSL → Metal translation produces
  // source the Metal compiler rejects. Lazily created.
  DRShaderErrorLayer *_errorLayer;

  // Cached uniforms
  Unstructured _uniforms;
  FloatVec2 _layerSize;
  BOOL _scheduleFollowUpChildRefreshAfterNextRender;
}

SYNTHESIZE_LAYER_STORAGE_PROTOCOL();

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  // Set depth/stencil format FIRST, before any property setters that might trigger layoutSublayers
  // This ensures the fallback pipeline is created with the correct format
  _depthStencilPixelFormat = MTLPixelFormatDepth32Float_Stencil8;

  [self setDevice:MTLCreateSystemDefaultDevice()];
  [self setOpaque:NO];

  if (@available(iOS 16.0, *)) {
    [self setWantsExtendedDynamicRangeContent:YES];
  }

  [self setPixelFormat:MTLPixelFormatRGBA16Float];
  CGColorSpaceRef colorspace = CGColorSpaceCreateWithName(kCGColorSpaceExtendedSRGB);
  [self setColorspace:colorspace];
  CGColorSpaceRelease(colorspace);

  [self setFramebufferOnly:NO];

  _commandQueue = [self.device newCommandQueue];
  _childCaptureRootLayer = [CALayer layer];
  _childCaptureRootLayer.masksToBounds = YES;
  _childCaptureRootLayer.opaque = NO;
  _childCaptureRootLayer.geometryFlipped = YES;
  CGColorRef clearColor = CGColorCreateGenericRGB(0.0, 0.0, 0.0, 0.0);
  _childCaptureRootLayer.backgroundColor = clearColor;
  CGColorRelease(clearColor);

  return self;
}

#pragma mark - Depth/Stencil Buffer Setup (equivalent to MTKView's depthStencilPixelFormat)

/// Sets the depth/stencil pixel format for the render pipeline.
/// This is equivalent to calling [MTKView setDepthStencilPixelFormat:].
///
/// Supported formats:
/// - MTLPixelFormatDepth32Float_Stencil8 (recommended for depth + stencil)
/// - MTLPixelFormatDepth32Float (depth only)
/// - MTLPixelFormatDepth16Unorm (depth only, lower precision)
/// - MTLPixelFormatStencil8 (stencil only)
/// - MTLPixelFormatInvalid (disable depth/stencil, default)
- (void)setDepthStencilPixelFormat:(MTLPixelFormat)format
{
  if (_depthStencilPixelFormat == format) {
    return;
  }

  _depthStencilPixelFormat = format;

  // Invalidate current depth/stencil resources so they get recreated
  _depthStencilTexture = nil;
  _depthStencilState = nil;
  _pipelineState = nil; // Pipeline needs to be recreated with new format
  _compiledShaderSource = nil; // Force recompile

  [self setNeedsLayout];
}

- (MTLPixelFormat)depthStencilPixelFormat
{
  return _depthStencilPixelFormat;
}

/// Creates or updates the depth/stencil texture to match the current drawable size.
/// This mimics what MTKView does internally when depthStencilPixelFormat is set.
- (void)_updateDepthStencilTextureIfNeeded
{
  if (_depthStencilPixelFormat == MTLPixelFormatInvalid) {
    // No depth/stencil needed
    _depthStencilTexture = nil;
    return;
  }

  CGSize drawableSize = self.drawableSize;
  if (drawableSize.width <= 0 || drawableSize.height <= 0) {
    return;
  }

  // Check if current texture matches drawable size
  if (_depthStencilTexture != nil && _depthStencilTexture.width == (NSUInteger)drawableSize.width &&
      _depthStencilTexture.height == (NSUInteger)drawableSize.height) {
    return; // Texture already matches
  }

  // Create new depth/stencil texture
  MTLTextureDescriptor *descriptor =
    [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:_depthStencilPixelFormat
                                                       width:(NSUInteger)drawableSize.width
                                                      height:(NSUInteger)drawableSize.height
                                                   mipmapped:NO];

  descriptor.usage = MTLTextureUsageRenderTarget;
  descriptor.storageMode = MTLStorageModePrivate; // GPU-only storage for efficiency

  _depthStencilTexture = [self.device newTextureWithDescriptor:descriptor];
  _depthStencilTexture.label = @"DRShaderLayer DepthStencil";
}

/// Creates or updates the depth/stencil state object.
/// This defines how depth/stencil testing is performed during rendering.
- (void)_updateDepthStencilStateIfNeeded
{
  if (_depthStencilPixelFormat == MTLPixelFormatInvalid) {
    _depthStencilState = nil;
    return;
  }

  if (_depthStencilState != nil) {
    return; // Already created
  }

  MTLDepthStencilDescriptor *descriptor = [[MTLDepthStencilDescriptor alloc] init];

  // Configure depth testing if format includes depth
  BOOL hasDepth =
    (_depthStencilPixelFormat == MTLPixelFormatDepth32Float_Stencil8 ||
     _depthStencilPixelFormat == MTLPixelFormatDepth32Float || _depthStencilPixelFormat == MTLPixelFormatDepth16Unorm);

  if (hasDepth) {
    descriptor.depthCompareFunction = MTLCompareFunctionLess;
    descriptor.depthWriteEnabled = YES;
  }

  // Configure stencil testing if format includes stencil
  BOOL hasStencil = (_depthStencilPixelFormat == MTLPixelFormatDepth32Float_Stencil8 ||
                     _depthStencilPixelFormat == MTLPixelFormatStencil8);

  if (hasStencil) {
    // Default stencil operations (can be customized if needed)
    MTLStencilDescriptor *stencilDescriptor = [[MTLStencilDescriptor alloc] init];
    stencilDescriptor.stencilCompareFunction = MTLCompareFunctionAlways;
    stencilDescriptor.stencilFailureOperation = MTLStencilOperationKeep;
    stencilDescriptor.depthFailureOperation = MTLStencilOperationKeep;
    stencilDescriptor.depthStencilPassOperation = MTLStencilOperationReplace;
    stencilDescriptor.readMask = 0xFF;
    stencilDescriptor.writeMask = 0xFF;

    descriptor.frontFaceStencil = stencilDescriptor;
    descriptor.backFaceStencil = stencilDescriptor;
  }

  _depthStencilState = [self.device newDepthStencilStateWithDescriptor:descriptor];
}

#pragma mark - Built-in child texture

- (BOOL)_setupSamplerStateIfNeeded
{
  if (_samplerState != nil) {
    return YES;
  }

  MTLSamplerDescriptor *descriptor = [[MTLSamplerDescriptor alloc] init];
  descriptor.minFilter = MTLSamplerMinMagFilterLinear;
  descriptor.magFilter = MTLSamplerMinMagFilterLinear;
  descriptor.sAddressMode = MTLSamplerAddressModeClampToEdge;
  descriptor.tAddressMode = MTLSamplerAddressModeClampToEdge;

  _samplerState = [self.device newSamplerStateWithDescriptor:descriptor];
  return _samplerState != nil;
}

- (id<MTLTexture>)_emptyChildTexture
{
  if (_emptyChildTexture != nil) {
    return _emptyChildTexture;
  }

  MTLTextureDescriptor *descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:self.pixelFormat
                                                                                        width:kEmptyChildTextureSize
                                                                                       height:kEmptyChildTextureSize
                                                                                    mipmapped:NO];
  descriptor.usage = MTLTextureUsageShaderRead;
  descriptor.storageMode = MTLStorageModeShared;

  _emptyChildTexture = [self.device newTextureWithDescriptor:descriptor];
  if (_emptyChildTexture == nil) {
    return nil;
  }

  static constexpr std::array<uint16_t, 4> kTransparentPixel = {0, 0, 0, 0};
  [_emptyChildTexture replaceRegion:MTLRegionMake2D(0, 0, 1, 1)
                        mipmapLevel:0
                          withBytes:kTransparentPixel.data()
                        bytesPerRow:sizeof(uint16_t) * kTransparentPixel.size()];

  return _emptyChildTexture;
}

- (BOOL)_hasRenderableShaderChildLayers
{
  return _shaderChildLayers.count > 0;
}

- (BOOL)_updateChildTextureIfNeededForDrawableSize:(CGSize)drawableSize
{
  const NSUInteger width = (NSUInteger)ceil(drawableSize.width);
  const NSUInteger height = (NSUInteger)ceil(drawableSize.height);
  if (width == 0 || height == 0) {
    return NO;
  }

  if (_childTexture != nil && _childTexture.width == width && _childTexture.height == height) {
    return YES;
  }

  MTLTextureDescriptor *descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:self.pixelFormat
                                                                                        width:width
                                                                                       height:height
                                                                                    mipmapped:NO];
  descriptor.usage = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead;
  descriptor.storageMode = MTLStorageModePrivate;

  _childTexture = [self.device newTextureWithDescriptor:descriptor];
  if (_childTexture == nil) {
    _childRenderer = nil;
    return NO;
  }

  _childTexture.label = @"DRShaderLayer ChildTexture";
  _childRenderer = [CARenderer rendererWithMTLTexture:_childTexture
                                              options:@{kCARendererMetalCommandQueue : _commandQueue}];
  return _childRenderer != nil;
}

- (BOOL)_clearChildTexture
{
  if (_childTexture == nil) {
    return NO;
  }

  MTLRenderPassDescriptor *passDescriptor = [MTLRenderPassDescriptor renderPassDescriptor];
  passDescriptor.colorAttachments[0].texture = _childTexture;
  passDescriptor.colorAttachments[0].loadAction = MTLLoadActionClear;
  passDescriptor.colorAttachments[0].storeAction = MTLStoreActionStore;
  passDescriptor.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);

  id<MTLCommandBuffer> commandBuffer = [_commandQueue commandBuffer];
  if (commandBuffer == nil) {
    return NO;
  }

  id<MTLRenderCommandEncoder> commandEncoder = [commandBuffer renderCommandEncoderWithDescriptor:passDescriptor];
  if (commandEncoder == nil) {
    return NO;
  }

  [commandEncoder endEncoding];
  [commandBuffer commit];
  return YES;
}

- (BOOL)_renderChildLayersToTextureWithScale:(CGFloat)scale
{
  if (![self _hasRenderableShaderChildLayers]) {
    return NO;
  }

  if (![self _updateChildTextureIfNeededForDrawableSize:self.drawableSize] || _childRenderer == nil) {
    return NO;
  }

  _childRenderer.layer = _childCaptureRootLayer;
  const CGRect pixelBounds = CGRectMake(0, 0, self.drawableSize.width, self.drawableSize.height);
  _childRenderer.bounds = pixelBounds;

  [CATransaction begin];
  [CATransaction setDisableActions:YES];

  _childCaptureRootLayer.anchorPoint = CGPointZero;
  _childCaptureRootLayer.position = CGPointZero;
  _childCaptureRootLayer.bounds = CGRectMake(0, 0, self.bounds.size.width, self.bounds.size.height);
  _childCaptureRootLayer.contentsScale = scale;
  _childCaptureRootLayer.transform = CATransform3DMakeScale(scale, scale, 1.0);
  _childCaptureRootLayer.sublayers = _shaderChildLayers;

  if (![self _clearChildTexture]) {
    [CATransaction commit];
    return NO;
  }

  const CFTimeInterval time = CACurrentMediaTime();
  [_childRenderer beginFrameAtTime:time timeStamp:nil];
  [_childRenderer addUpdateRect:pixelBounds];
  [_childRenderer render];
  [_childRenderer endFrame];

  [CATransaction commit];
  return YES;
}

#pragma mark - Pipeline Setup

- (BOOL)_setupFallbackPipeline
{
  if (_fallbackPipelineState != nil) {
    return YES;
  }

  NSError *error = nil;
  // Build fallback shader source by combining vertex shader with fallback fragment shader
  NSString *shaderSource = [NSString stringWithFormat:@"%@\n%@", kShaderLayerVertexShader, kFallbackFragmentShader];

  id<MTLLibrary> library = [self.device newLibraryWithSource:shaderSource options:[MTLCompileOptions new] error:&error];
  if (error) {
    DEReportMustFix(@"DRShaderLayer: Error creating fallback shader library:\n%@", error);
    return NO;
  }

  MTLRenderPipelineDescriptor *pipelineDescriptor = [MTLRenderPipelineDescriptor new];
  pipelineDescriptor.vertexFunction = [library newFunctionWithName:@"shader_layer_vertex"];
  pipelineDescriptor.fragmentFunction = [library newFunctionWithName:@"shader_layer_fragment"];
  pipelineDescriptor.colorAttachments[0].pixelFormat = self.pixelFormat;

  // Disable alpha blending to preserve HDR/EDR values (values > 1.0)
  // Alpha blending with premultiplied factors clamps extended range colors
  pipelineDescriptor.colorAttachments[0].blendingEnabled = NO;

  // Configure depth/stencil formats (MUST match render pass descriptor)
  if (_depthStencilPixelFormat != MTLPixelFormatInvalid) {
    BOOL hasDepth = (_depthStencilPixelFormat == MTLPixelFormatDepth32Float_Stencil8 ||
                     _depthStencilPixelFormat == MTLPixelFormatDepth32Float ||
                     _depthStencilPixelFormat == MTLPixelFormatDepth16Unorm);
    BOOL hasStencil = (_depthStencilPixelFormat == MTLPixelFormatDepth32Float_Stencil8 ||
                       _depthStencilPixelFormat == MTLPixelFormatStencil8);

    if (hasDepth) {
      pipelineDescriptor.depthAttachmentPixelFormat = _depthStencilPixelFormat;
    }
    if (hasStencil) {
      pipelineDescriptor.stencilAttachmentPixelFormat = _depthStencilPixelFormat;
    }
  }

  // Setup vertex descriptor
  MTLVertexDescriptor *vertexDescriptor = [MTLVertexDescriptor vertexDescriptor];
  vertexDescriptor.attributes[0].format = MTLVertexFormatFloat2;
  vertexDescriptor.attributes[0].offset = 0;
  vertexDescriptor.attributes[0].bufferIndex = 0;
  vertexDescriptor.layouts[0].stride = sizeof(float) * 2;
  vertexDescriptor.layouts[0].stepRate = 1;
  vertexDescriptor.layouts[0].stepFunction = MTLVertexStepFunctionPerVertex;
  pipelineDescriptor.vertexDescriptor = vertexDescriptor;

  _fallbackPipelineState = [self.device newRenderPipelineStateWithDescriptor:pipelineDescriptor error:&error];
  if (error) {
    DEReportMustFix(@"DRShaderLayer: Error creating fallback pipeline state:\n%@", error);
    return NO;
  }

  return YES;
}

- (BOOL)_setupVertexBuffer
{
  if (_vertexBuffer != nil) {
    return YES;
  }

  // Fullscreen quad vertices (triangle strip)
  static constexpr std::array<float, 8> vertices = {
    -1.f,
    -1.f,
    1.f,
    -1.f,
    -1.f,
    1.f,
    1.f,
    1.f,
  };

  _vertexBuffer = [self.device newBufferWithBytes:vertices.data()
                                           length:vertices.size() * sizeof(float)
                                          options:MTLResourceStorageModeShared];

  return _vertexBuffer != nil;
}

- (void)_setShaderCompilationError:(BOOL)hasError
{
  if (hasError) {
    if (_errorLayer == nil) {
      _errorLayer = [[DRShaderErrorLayer alloc] init];
      _errorLayer.contentsScale = self.contentsScale;
    }
    if (_errorLayer.superlayer != self) {
      [self addSublayer:_errorLayer];
    }
    _errorLayer.frame = self.bounds;
  } else if (_errorLayer != nil && _errorLayer.superlayer != nil) {
    [_errorLayer removeFromSuperlayer];
  }
}

- (BOOL)_setupRenderPipelineWithShader:(NSString *)shaderSource
{
  if (shaderSource.length == 0) {
    // No shader provided, use fallback
    _pipelineState = nil;
    _compiledShaderSource = nil;
    [self _setShaderCompilationError:NO];
    return YES;
  }

  // Check if we already compiled this shader
  if ([_compiledShaderSource isEqualToString:shaderSource] && _pipelineState != nil) {
    [self _setShaderCompilationError:NO];
    return YES;
  }

  NSError *error = nil;

  // The SKSL compiler generates a complete Metal shader with:
  // - #include <metal_stdlib> and using namespace metal
  // - struct Uniforms { ... }
  // - fragmentMain(..., constant Uniforms& uniforms [[buffer(0)]], texture2d<half> iImage1Texture [[texture(0)]], sampler iImage1Sampler [[sampler(0)]])
  // We need to prepend our vertex shader and use the generated fragmentMain.
  NSString *fullShaderSource = [NSString stringWithFormat:@"%@\n%@", kShaderLayerVertexShader, shaderSource];

  id<MTLLibrary> library = [self.device newLibraryWithSource:fullShaderSource
                                                     options:[MTLCompileOptions new]
                                                       error:&error];
  if (error) {
    DEReportMustFix(@"DRShaderLayer: Error compiling shader:\n%@\nSource:\n%@", error, shaderSource);
    _pipelineState = nil;
    _compiledShaderSource = nil;
    [self _setShaderCompilationError:YES];
    return NO;
  }

  MTLRenderPipelineDescriptor *pipelineDescriptor = [MTLRenderPipelineDescriptor new];
  pipelineDescriptor.vertexFunction = [library newFunctionWithName:@"shader_layer_vertex"];
  // SKSL compiler generates fragment function named "fragmentMain"
  id<MTLFunction> fragmentFunction = [library newFunctionWithName:@"fragmentMain"];

  if (!fragmentFunction) {
    _pipelineState = nil;
    _compiledShaderSource = nil;
    [self _setShaderCompilationError:YES];
    return NO;
  }

  pipelineDescriptor.fragmentFunction = fragmentFunction;
  pipelineDescriptor.colorAttachments[0].pixelFormat = self.pixelFormat;

  // Disable alpha blending to preserve HDR/EDR values (values > 1.0)
  // Alpha blending with premultiplied factors clamps extended range colors
  pipelineDescriptor.colorAttachments[0].blendingEnabled = NO;

  // Configure depth/stencil formats for the pipeline (like MTKView does internally)
  if (_depthStencilPixelFormat != MTLPixelFormatInvalid) {
    // Determine if format has depth and/or stencil
    BOOL hasDepth = (_depthStencilPixelFormat == MTLPixelFormatDepth32Float_Stencil8 ||
                     _depthStencilPixelFormat == MTLPixelFormatDepth32Float ||
                     _depthStencilPixelFormat == MTLPixelFormatDepth16Unorm);
    BOOL hasStencil = (_depthStencilPixelFormat == MTLPixelFormatDepth32Float_Stencil8 ||
                       _depthStencilPixelFormat == MTLPixelFormatStencil8);

    if (hasDepth) {
      pipelineDescriptor.depthAttachmentPixelFormat = _depthStencilPixelFormat;
    }
    if (hasStencil) {
      pipelineDescriptor.stencilAttachmentPixelFormat = _depthStencilPixelFormat;
    }
  }

  // Setup vertex descriptor
  MTLVertexDescriptor *vertexDescriptor = [MTLVertexDescriptor vertexDescriptor];
  vertexDescriptor.attributes[0].format = MTLVertexFormatFloat2;
  vertexDescriptor.attributes[0].offset = 0;
  vertexDescriptor.attributes[0].bufferIndex = 0;
  vertexDescriptor.layouts[0].stride = sizeof(float) * 2;
  vertexDescriptor.layouts[0].stepRate = 1;
  vertexDescriptor.layouts[0].stepFunction = MTLVertexStepFunctionPerVertex;
  pipelineDescriptor.vertexDescriptor = vertexDescriptor;

  id<MTLRenderPipelineState> newPipelineState = [self.device newRenderPipelineStateWithDescriptor:pipelineDescriptor
                                                                                            error:&error];

  if (error) {
    DEReportMustFix(@"DRShaderLayer: Error creating pipeline state:\n%@", error);
    _pipelineState = nil;
    _compiledShaderSource = nil;
    [self _setShaderCompilationError:YES];
    return NO;
  }

  _pipelineState = newPipelineState;
  _compiledShaderSource = [shaderSource copy];
  [self _setShaderCompilationError:NO];
  return YES;
}

#pragma mark - Rendering

- (void)layoutSublayers
{
  [super layoutSublayers];

  // Update drawable size to match layer bounds
  CGSize boundsSize = self.bounds.size;
  CGFloat scale = self.contentsScale;

  // Skip if bounds are not set yet
  if (boundsSize.width <= 0 || boundsSize.height <= 0 || scale <= 0) {
    return;
  }

  self.drawableSize = CGSizeMake(boundsSize.width * scale, boundsSize.height * scale);

  // Ensure we have a vertex buffer
  if (![self _setupVertexBuffer]) {
    return;
  }

  // Ensure we have a fallback pipeline
  if (![self _setupFallbackPipeline]) {
    return;
  }

  // Update depth/stencil resources if needed (like MTKView does)
  [self _updateDepthStencilTextureIfNeeded];
  [self _updateDepthStencilStateIfNeeded];

  // Try to compile the user's shader
  BOOL shaderCompiled = [self _setupRenderPipelineWithShader:_shaderSource];

  // Keep the error overlay sized to current bounds (no-op if not visible).
  if (_errorLayer != nil && _errorLayer.superlayer == self) {
    _errorLayer.frame = self.bounds;
  }

  // Determine which pipeline to use
  id<MTLRenderPipelineState> pipelineToUse = nil;
  if (shaderCompiled && _pipelineState != nil) {
    pipelineToUse = _pipelineState;
  } else {
    pipelineToUse = _fallbackPipelineState;
  }

  if (pipelineToUse == nil) {
    return;
  }

  // Get drawable
  id<CAMetalDrawable> drawable = [self nextDrawable];
  if (!drawable) {
    return;
  }

  id<MTLTexture> texture = drawable.texture;
  const BOOL scheduleFollowUpChildRefreshAfterNextRender = _scheduleFollowUpChildRefreshAfterNextRender;
  _scheduleFollowUpChildRefreshAfterNextRender = NO;

  // Create render pass descriptor
  MTLRenderPassDescriptor *passDescriptor = [MTLRenderPassDescriptor renderPassDescriptor];
  passDescriptor.colorAttachments[0].texture = texture;
  passDescriptor.colorAttachments[0].loadAction = MTLLoadActionClear;
  passDescriptor.colorAttachments[0].storeAction = MTLStoreActionStore;
  passDescriptor.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);

  // Attach depth/stencil texture if configured (like MTKView does)
  if (_depthStencilTexture != nil) {
    BOOL hasDepth = (_depthStencilPixelFormat == MTLPixelFormatDepth32Float_Stencil8 ||
                     _depthStencilPixelFormat == MTLPixelFormatDepth32Float ||
                     _depthStencilPixelFormat == MTLPixelFormatDepth16Unorm);
    BOOL hasStencil = (_depthStencilPixelFormat == MTLPixelFormatDepth32Float_Stencil8 ||
                       _depthStencilPixelFormat == MTLPixelFormatStencil8);

    if (hasDepth) {
      passDescriptor.depthAttachment.texture = _depthStencilTexture;
      passDescriptor.depthAttachment.loadAction = MTLLoadActionClear;
      passDescriptor.depthAttachment.storeAction = MTLStoreActionDontCare;
      passDescriptor.depthAttachment.clearDepth = 1.0;
    }

    if (hasStencil) {
      passDescriptor.stencilAttachment.texture = _depthStencilTexture;
      passDescriptor.stencilAttachment.loadAction = MTLLoadActionClear;
      passDescriptor.stencilAttachment.storeAction = MTLStoreActionDontCare;
      passDescriptor.stencilAttachment.clearStencil = 0;
    }
  }

  // Create command buffer and encoder
  id<MTLCommandBuffer> commandBuffer = [_commandQueue commandBuffer];
  id<MTLRenderCommandEncoder> commandEncoder = [commandBuffer renderCommandEncoderWithDescriptor:passDescriptor];

  // Set viewport to match drawable size
  MTLViewport viewport = {
    .originX = 0.0,
    .originY = 0.0,
    .width = static_cast<double>(texture.width),
    .height = static_cast<double>(texture.height),
    .znear = 0.0,
    .zfar = 1.0,
  };
  [commandEncoder setViewport:viewport];

  // Set pipeline and vertex buffer
  [commandEncoder setRenderPipelineState:pipelineToUse];
  [commandEncoder setVertexBuffer:_vertexBuffer offset:0 atIndex:0];

  // Set depth/stencil state if configured (like MTKView does)
  if (_depthStencilState != nil) {
    [commandEncoder setDepthStencilState:_depthStencilState];
  }

  // Pack and pass uniforms to fragment shader
  // SKSL-generated shaders always expect a Uniforms buffer at index 0.
  // The buffer starts with built-in uniforms (iResolution) followed by user uniforms.
  uint8_t uniformBuffer[kMaxUniformBufferSize] = {0};

  // Pack built-in uniforms first (iResolution as float3 padded to 16 bytes)
  FloatVec2 layerSizePixels = {static_cast<float>(self.drawableSize.width),
                               static_cast<float>(self.drawableSize.height)};
  size_t builtinOffset = packBuiltinUniforms(layerSizePixels, uniformBuffer, kMaxUniformBufferSize);

  // Pack user uniforms after the built-in uniforms
  packUniformsToBuffer(_uniforms, uniformBuffer + builtinOffset, kMaxUniformBufferSize - builtinOffset);

  // Pass the combined uniform buffer to the fragment shader
  [commandEncoder setFragmentBytes:uniformBuffer length:kMaxUniformBufferSize atIndex:0];

  if (pipelineToUse == _pipelineState) {
    if (![self _setupSamplerStateIfNeeded]) {
      [commandEncoder endEncoding];
      return;
    }

    id<MTLTexture> childTexture = [self _emptyChildTexture];
    if (_usesBuiltinImageInput) {
      if ([self _renderChildLayersToTextureWithScale:scale]) {
        childTexture = _childTexture ?: childTexture;
      }
    }

    if (childTexture == nil) {
      [commandEncoder endEncoding];
      return;
    }

    [commandEncoder setFragmentTexture:childTexture atIndex:0];
    [commandEncoder setFragmentSamplerState:_samplerState atIndex:0];
  }

  // Draw fullscreen quad
  [commandEncoder drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4];

  [commandEncoder endEncoding];

  // Present and commit
  auto __weak weakSelf = self;
  [commandBuffer addCompletedHandler:^(id<MTLCommandBuffer>) {
    if (auto strongSelf = weakSelf) {
      strongSelf->_currentDrawable = drawable;
      if (scheduleFollowUpChildRefreshAfterNextRender) {
        dispatch_async(dispatch_get_main_queue(), ^{
          [strongSelf setNeedsLayout];
        });
      }
    }
  }];
  if (self.presentsWithTransaction) {
    // The frame then goes with the current Core Animation transaction, as an offscreen capture needs.
    [commandBuffer commit];
    [commandBuffer waitUntilScheduled];
    [drawable present];
  } else {
    [commandBuffer presentDrawable:drawable];
    [commandBuffer commit];
  }
}

#pragma mark - Properties

- (void)setShaderSource:(nullable NSString *)shaderSource
{
  if ([_shaderSource isEqualToString:shaderSource]) {
    return;
  }

  _shaderSource = [shaderSource copy];

  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf setNeedsLayout];
  });
}

- (void)setUniforms:(Unstructured)uniforms
{
  _uniforms = uniforms;

  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf setNeedsLayout];
  });
}

- (Unstructured)uniforms
{
  return _uniforms;
}

- (void)setShaderChildLayers:(NSArray<CALayer<DRCALayerStorageProtocol> *> *)shaderChildLayers
{
  if ([_shaderChildLayers isEqualToArray:shaderChildLayers]) {
    return;
  }

  _shaderChildLayers = [shaderChildLayers copy];

  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  _childCaptureRootLayer.sublayers = _shaderChildLayers;
  [CATransaction commit];

  [self requestChildTextureRefresh];
}

- (void)setUsesBuiltinImageInput:(BOOL)usesBuiltinImageInput
{
  if (_usesBuiltinImageInput == usesBuiltinImageInput) {
    return;
  }

  _usesBuiltinImageInput = usesBuiltinImageInput;

  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf setNeedsLayout];
  });
}

- (void)setLayerSize:(diamond::engine::FloatVec2)layerSize
{
  _layerSize = layerSize;

  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf setNeedsLayout];
  });
}

- (diamond::engine::FloatVec2)layerSize
{
  return _layerSize;
}

- (void)requestChildTextureRefresh
{
  _scheduleFollowUpChildRefreshAfterNextRender = YES;

  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf setNeedsLayout];
  });
}

@end

NS_ASSUME_NONNULL_END
